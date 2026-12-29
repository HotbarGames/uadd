-- UADD - PriceHead: our Ukrainian for one line it prints (Chat.lua). Its lines are glued: the name in its colour (and
-- maybe the version), then a phrase; or two spaces, then a phrase. A phrase is, in order:
--   1. a whole text, or a template whose slots are numbers (Words.lua);
--   2. a template with an auction house ("Alliance #110 EU"), ages ("5 min ago") and numbers in its slots;
--   3. a template with one word of ours in its slot (how a switch is set now);
--   4. two phrases with a middle dot between (the prices, the scan), a list with "; " between, or a line of /ph why.
-- A piece with no Ukrainian: nil, the whole line stays English. Its log lines and its error line match nothing here.

local _, ns = ...
local U = UADD
local find, sub, byte, match = string.find, string.sub, string.byte, string.match
local W = ns.Words
local P, Whole = W.P, W.Whole

local C = {}
ns.ChatWords = C

local BRAND = "|cff66ccffPriceHead"
local DOT = " \194\183 "
local WORDS = 14                                   -- a phrase has at most so many ages or numbers looked at

local function Given(_, slot) return slot.uk end
local function Fill(x, slots)
    local uk = P.FillWith(x, slots, Given)
    return uk and U.Plural(uk, true) or nil         -- "8 {предмет|предмети|предметів}"
end

-- The house's name and its region, as slots; false: a house whose side we do not know.
local function House(x, slots)
    local a, b = find(x, "%a+ #%d+")
    local uk
    if a then
        local side, id = match(sub(x, a, b), "^(%a+)( #%d+)$")
        side = P.Exact(side)
        if not side then return false end
        uk = side .. id
    else
        a = find(x, " ? ", 1, true)
        if not a then return nil end
        a, b, uk = a + 1, a + 1, "?"
    end
    slots[1] = { a = a, b = b, uk = uk }
    if byte(x, b + 1) ~= 32 then return b end
    local r = match(x, "^%a*", b + 2)
    slots[2] = { a = b + 2, b = b + 1 + #r, uk = r }
    return b + 1 + #r
end

local function Values(x)
    local slots = {}
    local at = House(x, slots)
    if at == false then return nil end
    local from = at and slots[1].a or #x + 1       -- the house's own range is not looked at again
    at = at or #x
    local i = 1
    for _ = 1, WORDS do
        local a, b = find(x, "%d+", i)
        if not a then break end
        if a >= from and a <= at then i = at + 1
        else
            local n = sub(x, a, b)
            local words = match(x, "^ (%a+ %a+)", b + 1)
            local age = words and W.Tpl("%d " .. words)
            if age then
                b = b + 1 + #words
                slots[#slots + 1] = { a = a, b = b, uk = (age:gsub("%%d", n)) }
            else
                slots[#slots + 1] = { a = a, b = b, d = true, uk = tonumber(n) }
            end
            i = b + 1
        end
    end
    if #slots == 0 then return nil end
    return Fill(x, slots)
end

-- "... (now: on)." or "save reminder: button (/ph ...": the word after a colon.
local function Switch(x)
    local a, word = match(x, "%(%a+: ()(%a+)%)%.$")
    if not a then a, word = match(x, "^[^:]*: ()(%a+) %(") end
    local uk = word and P.Exact(word)
    return uk and Fill(x, { { a = a, b = a + #word - 1, uk = uk } }) or nil
end

local function Simple(x) return Whole(x) or Values(x) or Switch(x) end

-- "<app> · <scan>.": the dot is not in our font, and a full stop may stand in the first part.
local function Pair(x)
    local a = find(x, DOT, 1, true)
    if not a or sub(x, -1) ~= "." then return nil end
    local app, scan = Simple(sub(x, 1, a - 1)), Simple(sub(x, a + #DOT, -2))
    return app and scan and app .. "; " .. scan .. "." or nil
end

local function Listed(x)
    local a, list = match(x, "^%a+: ()(.+)%.$")
    if not a or not W.Tpl(sub(x, 1, a - 1) .. "%s.") then return nil end
    local out, i = {}, 1
    while i <= #list + 1 do
        local e = find(list, "; ", i, true) or #list + 1
        local uk = Simple(sub(list, i, e - 1))
        if not uk or #out >= 10 then return nil end
        out[#out + 1] = uk
        i = e + 2
    end
    return Fill(x, { { a = a, b = #x - 1, uk = table.concat(out, "; ") } })
end

-- /ph why: the item and its raw link (its bars doubled, shown as they are), or a word for none.
local function Item(x)
    local id, n, a = match(x, "^%a+ ()(%d+), %a+ ()")
    if not id then return nil end
    local b, uk
    if sub(x, a, a + 1) == "||" then
        b = select(2, find(x, "^.*||r", a))
        uk = b and sub(x, a, b)
    else
        local word = match(x, "^%a+", a)
        uk = word and P.Exact(word)
        b = word and a + #word - 1
    end
    if not uk then return nil end
    return Fill(x, { { a = id, b = id + #n - 1, d = true, uk = tonumber(n) }, { a = a, b = b, uk = uk } })
end

-- /ph why: "...: <whose prices>, ...; ...: <the scan>."
local function Prices(x)
    local a, whose, b, scan = match(x, "^[^:;]*: ()([^;]*), [^,;]*; [^:;]*: ()(.*)%.$")
    if not a then return nil end
    local uk1, uk2 = Simple(whose), Simple(scan)
    if not uk1 or not uk2 then return nil end
    return Fill(x, { { a = a, b = a + #whose - 1, uk = uk1 }, { a = b, b = b + #scan - 1, uk = uk2 } })
end

local function Phrase(x)
    if x == "" then return nil end
    local uk = Simple(x) or Pair(x) or Listed(x) or Item(x) or Prices(x) or ns.WindowWords.Recorded(x)
    if uk or sub(x, -1) ~= "." then return uk end
    uk = Simple(sub(x, 1, -2))                       -- a state line alone, with the full stop /ph status adds
    return uk and uk .. "." or nil
end

-- One printed line, or nil.
function C.Line(s)
    if sub(s, 1, #BRAND) == BRAND then
        local uk = Whole(s)
        if uk then return uk end
        local at = match(s, "^[ %d%.%-%w]*|r:? ()", #BRAND + 1)
        uk = at and Phrase(sub(s, at))
        return uk and sub(s, 1, at - 1) .. uk or nil
    end
    local uk = Phrase(s)
    if uk then return uk end
    local at = match(s, "^ +()")
    uk = at and Phrase(sub(s, at))
    return uk and sub(s, 1, at - 1) .. uk or nil
end

-- May a printed line be one of its? Its name in its colour, or a line that starts with a space (no lookup).
function C.May(s)
    local c = byte(s, 1)
    return c == 32 or (c == 124 and sub(s, 1, #BRAND) == BRAND)
end
function C.Branded(s) return sub(s, 1, #BRAND) == BRAND end
