-- UADD - PriceHead: our Ukrainian for the glued lines of its window (0.32.0) and for the price it adds to a loot line in
-- chat. Words.lua asks V.Line last, when no reader of its own knows the text. A line is, by its shape:
--   1. a date ("12 Nov", with a year or not), or a template with an age, a date or "today" in its slot;
--   2. a value and our words ("+12 other", "-5 that week"), or our word and a value ("Auction 861");
--   3. such parts with a middle dot between: all of them ours, or the line stays English (lessons 6, 27); ours are joined
--      with ", " or "; " (our font has no middle dot);
--   4. a line with an own character's name in it (its gold, a transfer, the header's plate, the count of what is
--      recorded): the name stays as it is, and must be one PriceHead keeps things of (lesson 7).
-- V.Cell(s): the first cell of a row, by its place in the table (Screen.lua, lesson 56): an expense, a transfer, or an
-- item's name (V.Name), which comes from ClassicUA or UALL Forever.
-- V.Tail(s): a loot line with the price after it: only the last word is ours to change, the rest is the game's. So only
-- where the game's own words are Ukrainian (UALL Forever, ClassicUA); an English loot line stays whole English.

local _, ns = ...
local find, sub, match, gsub = string.find, string.sub, string.match, string.gsub
local W = ns.Words
local P, Whole, Tpl = W.P, W.Whole, W.Tpl

local V = {}
ns.WindowWords = V

local DOT = " \194\183 "                           -- a middle dot between spaces
local GREY = "|cff949494"
local TAIL = " " .. GREY .. "\194\183"             -- how the price after a loot line starts
local MAXPARTS = 8

local function Fill(tpl, ...)
    local fill, i = { ... }, 0
    return (gsub(tpl, "%%s", function() i = i + 1 return fill[i] or "" end))
end

-- A number or a sum as it writes them: 1,234  5.9k  <1  45s  +12  a sign as wide as a plus. "1.5M" is said in our word.
local function Value(x)
    if not find(x, "^[%d+<\226]") or not find(x, "%d") then return nil end
    local m = match(x, "^([%d%.]+)M$")
    if m then
        local tpl = Tpl("%gM")
        return tpl and (gsub(tpl, "%%g", m)) or nil
    end
    return find(gsub(x, "\226\136\146", ""), "^[+<]?[%d,%.]+[gsck]?$") and x or nil
end

local function Day(x)
    local uk = Whole(x)
    if uk then return uk end
    local day, year = match(x, "^(%d+ %a+) (%d%d%d%d)$")
    uk = day and Whole(day)
    return uk and uk .. " " .. year or nil
end

-- "Bank seen 3 h ago", "since 12 Nov", "No change today": a template, then an age, a date or words of when.
local function When(x, deep)
    local uk = Day(x)
    if uk or deep then return uk end
    local at = 1
    for _ = 1, 4 do
        local p = find(x, " ", at, true)
        if not p then return nil end
        local tpl = Tpl(sub(x, 1, p) .. "%s")
        if tpl then
            local rest = sub(x, p + 1)
            local when = Day(rest)
            if not when and find(rest, " ", 1, true) then when = V.Since(rest) end
            return when and Fill(tpl, when) or nil
        end
        at = p + 1
    end
end
function V.Since(x)                                -- "since 12 Nov" after "No change "
    local word, rest = match(x, "^(%l+) (.+)$")
    local tpl = word and Tpl(word .. " %s")
    local day = tpl and Day(rest)
    return day and Fill(tpl, day) or nil
end

-- "+12g other", "300g still in the mailbox", "-5 that day", "+12 in 30 days", "120 a day"
local function Valued(x)
    local v, words = match(x, "^(%S+) (%l.*)$")
    v = v and Value(v)
    if not v then return nil end
    local tpl = Tpl("%s " .. words)
    if tpl then return Fill(tpl, v) end
    local uk = When(words)
    return uk and v .. " " .. uk or nil
end

-- "Auction 861", "other 157", "Purchases 12g"
local function Named(x)
    local name, v = match(x, "^(%a+) (%S+)$")
    v = v and Value(v)
    local uk = v and P.Exact(name)
    return uk and uk .. " " .. v or nil
end

-- The foot of a table: "1,234 items you can sell, 3 without a price"
local function Foot(x)
    local n, words = match(x, "^(%d[%d,]*) (.+)$")
    if not n then return nil end
    local tail, at = "", find(words, ", %d")
    if at then
        local m, rest = match(sub(words, at), "^, (%d[%d,]*) (.+)$")
        local tpl = m and Tpl(", %s " .. rest)
        if not tpl then return nil end
        tail, words = Fill(tpl, m), sub(words, 1, at - 1)
    end
    local uk = Whole(n .. " " .. words)
    if not uk then
        local tpl = Tpl("%s " .. words)
        uk = tpl and Fill(tpl, n)
    end
    return uk and uk .. tail or nil
end

local function Part(x) return When(x) or Named(x) or Valued(x) or Foot(x) end

-- "Income above: <part>": why a sum differs from its chart
local function Above(x)
    local head, rest = match(x, "^(%a+ %a+: )(.+)$")
    local tpl = head and Tpl(head .. "%s")
    local uk = tpl and Part(rest)
    return uk and Fill(tpl, uk) or nil
end

local function Parts(s)
    local out, names, at = {}, true, 1
    while at do
        local e = find(s, DOT, at, true)
        local x = sub(s, at, e and e - 1 or -1)
        local uk = Named(x)
        if not uk then
            names = false
            uk = at == 1 and Above(x) or Part(x)
        end
        if not uk or #out >= MAXPARTS then return nil end
        out[#out + 1] = uk
        at = e and e + #DOT
    end
    return table.concat(out, names and ", " or "; ")
end

-- A name of the player's own, as it is: a whole name (a surname, a realm) PriceHead keeps things of, or its first word.
local FIRST = "^[^%s-]+"
local function Own(name)
    if name == "" or #name > 60 or find(name, "[|%c]") then return nil end
    local db = rawget(_G, "PriceHeadDB")
    local chars = type(db) == "table" and db.chars
    if type(chars) ~= "table" then return nil end
    if chars[name] ~= nil then return name end
    for key in pairs(chars) do
        if type(key) == "string" and match(key, FIRST) == name then return name end
    end
end

-- "To <who>", "From <who>": its word for the shared bank, or an own character
local function Move(x)
    local head, who = match(x, "^(%u%l+ )(.+)$")
    local tpl = head and Tpl(head .. "%s")
    who = tpl and (P.Exact(who) or Own(who))
    return who and Fill(tpl, who) or nil
end

local function Whose(x)
    local name, words = match(x, "^([^%s]+)('s %l+)$")
    local tpl = name and Own(name) and Tpl("%s" .. words)
    return tpl and Fill(tpl, name) or nil
end

-- The header's plate: "<name and surname> . <side>" (the surname may be cut with an ellipsis)
local function Plate(x)
    local a = find(x, DOT, 1, true)
    if not a or find(x, DOT, a + 1, true) then return nil end
    local who, side = sub(x, 1, a - 1), sub(x, a + #DOT)
    local uk = find(side, "^%a+$") and P.Exact(side)
    local first = match(who, FIRST)
    if not uk or not first or #who > 90 or find(who, "[|%c]") then return nil end
    return Own(first) and who .. ", " .. uk or nil
end

-- "<its words for> <who>: <how many> <words>." (/ph status)
function V.Recorded(x)
    local head, who, rest = match(x, "^(%u%l+ %l+ )([^%s:]+)(: %d.*)$")
    if not head or not Own(who) then return nil end
    local tpl = Tpl(head .. "%s" .. rest)
    if tpl then return Fill(tpl, who) end
    local n, words = match(rest, "^: (%d[%d,]*)( .+)$")
    tpl = n and Tpl(head .. "%s: %s" .. words)
    return tpl and Fill(tpl, who, n) or nil
end

-- "<what the page is of> Warband bank: 12g, seen 3 h ago": a sentence, then the sum with its age
local function Shared(x)
    local a, b = find(x, "%. %u%l+ %l+: ")
    if not a then return nil end
    local money, seen = match(sub(x, b + 1), "^([%d,<]+[gsc]), (.+)$")
    local word, age = match(seen or "", "^(%l+) (.+)$")
    local tpl = word and Tpl("%s" .. sub(x, a + 1, b) .. "%s, " .. word .. " %s")
    local about, when = tpl and P.Exact(sub(x, 1, a)), tpl and Whole(age)
    return about and when and Fill(tpl, about, money, when) or nil
end

function V.Line(s)
    if find(s, "|", 1, true) then return V.Tail(s) end
    if find(s, "^[%d%.]+M$") then return Value(s) end
    if find(s, DOT, 1, true) then return Plate(s) or Parts(s) end
    return Part(s) or Above(s) or Shared(s) or Whose(s) or Move(s)
end

-- An item's name, maybe with the picture of its rank, then maybe in grey its level and how it is bound.
function V.Name(s)
    local body, tail = s, ""
    local a = find(s, GREY, 1, true)
    if a then
        local level, word = match(sub(s, a + #GREY), "^( ?%d*) ?(%l*)|r$")
        if not level then return nil end
        local uk = word ~= "" and P.Exact(word)
        if word ~= "" and not uk then return nil end
        body, tail = sub(s, 1, a - 1), GREY .. gsub(level, " $", "") .. (uk and " " .. uk or "") .. "|r"
    end
    local rank = find(body, " |A", 1, true)
    if rank then body, tail = sub(body, 1, rank - 1), sub(body, rank) .. tail end
    if body == "" or find(body, "|", 1, true) then return nil end
    local uk = W.Items(body)
    return uk and uk ~= body and uk .. tail or nil
end
function V.Cell(s) return P.Exact(s) or Move(s) or V.Name(s) end

-- The game's words around the item's link and the colours: Ukrainian? "x2" and a short name in Latin letters may stand there.
local function GameOurs(s)
    s = gsub(gsub(s, "|H[^|]*|h", ""), "%[[^%]]*%]", "")       -- the settings page's example has no link
    s = gsub(s, "|c%x%x%x%x%x%x%x%x", "")
    s = gsub(gsub(s, "|cn[^:|]*:", ""), "|r", "")
    return find(s, "[\208-\210]") and not find(s, "%a%a%a%a")
end

-- "<the game's line>" .. TAIL .. ... .. "auction|r": ours for that last word, or nil.
function V.Tail(s)
    local a = find(s, TAIL, 1, true)
    local word = a and match(sub(s, -40), GREY .. "(%l+)|r$")
    if not word or not GameOurs(sub(s, 1, a - 1)) then return nil end
    local uk = P.Exact(word)
    return uk and sub(s, 1, -#word - 3) .. uk .. "|r" or nil
end
