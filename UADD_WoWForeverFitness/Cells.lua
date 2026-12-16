-- UADD - WoW Forever Fitness: cells and lines its code builds around our words, read when Words.lua found no whole
-- text, template or pieces of ours (Words.lua Look asks here; lessons 31, 50, 101). No English of the addon is here.
--   * A label cell: its row list (UI.lua WFF_SplitRow) cuts "Label: value" into a label cell "Label:" and a value
--     cell, so the label has no row of its own. Ours is the head of our template "<label>: %s" (or "%s (%s)",
--     "%s / %s") when our Ukrainian ends in that same tail; a profession's label is its name from the routes.
--   * Grouped numbers ("157,846", WFF_FormatNumber): the commas out, the line asked, the same commas back on each
--     number, so a template with a value slot matches (U.Shapes reads "157,846" as two numbers).
--   * Money ("329g 10s 21c", WFF_FormatMoney, always all three): one value while asked, then the money with our
--     letters (glossary game.money_short); no letters there: the line stays English.
--   * A profession in an n slot or a cell ("Tailoring", "Tailoring 225", "Tailoring (225)"): a game name, only from
--     U.UALL.Spell (ClassicUA, then UALL Forever; lessons 17, 20); one with no answer keeps the line English. Which
--     names are professions: the glossary's profession entries (their English), never our own list of words.
--   * The account roster card (the addon's global accountRosterText, one text of many lines): each character's name
--     line (one name in one colour) is kept as it is (lesson 13), told by that frame, never by its words; every other
--     line ours, else the whole card stays English.
-- All or nothing: one part not ours keeps the whole text English.

local _, ns = ...
local U = UADD
local find, sub, byte, match, gsub = string.find, string.sub, string.byte, string.match, string.gsub
local concat = table.concat

local C = {}
ns.Cells = C

local CYR = "[\208-\210]"
local MAXLINES, MAXROW, MAXLABEL, MAXMAP = 80, 200, 80, 24
local NONE = "Code.7c89bbd5"           -- the addon's word for "no profession" (our row of it)
local PROFS = { "alchemy", "blacksmithing", "enchanting", "engineering", "leatherworking", "tailoring",
    "jewelcrafting", "inscription", "mining", "herbalism", "skinning", "cooking", "first_aid", "fishing" }
local LABEL = { ": %s", ": %s (%s)", ": %s / %s" }
local ROWS = { { ": %s", "^(.+)$" }, { ": %s (%s)", "^(.-) %(([^()]*)%)$" }, { ": %s / %s", "^(.-) / (.+)$" } }

local function Key(s) return "Code." .. U.Hash(s) end
local function W() return ns.Words end

-- The glossary's profession names (English), built once.
local profSet
local function IsProf(x)
    if not profSet then
        profSet = {}
        local G = U.Glossary
        for _, id in ipairs(PROFS) do
            local e = type(G) == "table" and type(G.entries) == "table" and G.entries["prof." .. id]
            local en = type(e) == "table" and e.en
            if type(en) == "string" then en = { en } end
            if type(en) == "table" then for _, w in ipairs(en) do if type(w) == "string" then profSet[w] = true end end end
        end
    end
    return profSet[x] == true
end

-- A profession's name from the routes, or nil; "not now" marks the answer as asked (never kept: Words.Translate).
local function ProfName(x)
    if type(x) ~= "string" or not IsProf(x) then return nil end
    local R = U.UALL
    local f = type(R) == "table" and R.Spell
    if type(f) ~= "function" then return nil end
    local uk, wait = f(x)
    if wait then W().P.asked = true end
    if type(uk) ~= "string" or not find(uk, CYR) or find(uk, "%a") then return nil end
    return uk
end

-- A profession cell: a name, then maybe its skill ("225" or "(225)"); digits alone as U.Shapes' n slot takes them.
local function ProfCell(x)
    if match(x, "^%d+$") then return x end
    local name, n = match(x, "^(.-) (%(%d+%))$")
    if not name then name, n = match(x, "^(.-) (%d+)$") end
    local uk = ProfName(name or x)
    if not uk then return nil end
    return n and (uk .. " " .. n) or uk
end

local function Slot(letter, x)
    if letter == "n" then
        local uk = ProfCell(x)
        if uk then return uk end
        return Key(x) == NONE and W().P.Exact(x) or nil
    end
    if letter == "v" and x ~= "" and not W().Wordy(x) then return x end
    return nil
end

-- "<label>: <slots>" of a template of ours with an n slot (a profession): each slot by its letter.
local function ProfRow(l)
    if #l > MAXROW then return nil end
    local head, tail = match(l, "^([^:|\n]+): (.+)$")
    if not head then return nil end
    for _, r in ipairs(ROWS) do
        local k = Key(head .. r[1])
        local uk, sorts = ns.WFF[k], ns.SORT[k]
        if type(uk) == "string" and type(sorts) == "string" and find(sorts, "n", 1, true) and not find(sorts, "[^nv]")
            and not find(uk, "%%%%") then
            local vals = { match(tail, r[2]) }
            if #vals == #sorts then
                local i, bad = 0, false
                local out = gsub(uk, "%%s", function()
                    i = i + 1
                    local v = vals[i] and Slot(sub(sorts, i, i), vals[i])
                    if not v then bad = true return "" end
                    return v
                end)
                if not bad and i == #sorts then return U.Plural and U.Plural(out, true) or out end
            end
        end
    end
    return nil
end

-- A label cell "<label>:" (maybe in one colour): the head of our template, or a profession's name.
local function Label(l)
    local col, inner = match(l, "^(|c%x%x%x%x%x%x%x%x)([^|]+)|r$")
    if col then
        local uk = Label(inner)
        return uk and (col .. uk .. "|r") or nil
    end
    if #l > MAXLABEL or byte(l, #l) ~= 58 then return nil end
    local x = sub(l, 1, -2)
    if x == "" or find(x, "[:|\n%%]") then return nil end
    for _, t in ipairs(LABEL) do
        local uk = ns.WFF[Key(x .. t)]
        if type(uk) == "string" and #uk > #t and sub(uk, -#t) == t then
            local head = sub(uk, 1, -#t - 1)
            if not find(head, "[%%{|]") and find(head, CYR) then return head .. ":" end
        end
    end
    local uk = ProfName(x)
    return uk and (uk .. ":") or nil
end

local function One(l) return Label(l) or ProfRow(l) or ProfCell(l) end

-- Code ranges (colour, texture, link) of a text: digits in them are no value.
local function Ranges(s)
    local out, i = {}, 1
    while #out < 64 do
        local a = find(s, "|[cTH]", i)
        if not a then break end
        local k, b = sub(s, a + 1, a + 1), nil
        if k == "c" then b = a + 9
        else b = select(2, find(s, k == "T" and "|t" or "|h", a + 2, true)) or #s end
        out[#out + 1] = { a, b }
        i = b + 1
    end
    return out
end
local function Inside(r, a)
    for _, x in ipairs(r) do if a >= x[1] and a <= x[2] then return true end end
    return false
end
local function Runs(s)                  -- digit runs outside codes: { a, b, digits }
    local r, out, pos = Ranges(s), {}, 1
    while true do
        local a, b = find(s, "%d+", pos)
        if not a then break end
        if not Inside(r, a) then out[#out + 1] = { a, b, sub(s, a, b) } end
        pos = b + 1
    end
    return out
end

local function Coins()
    local G = U.Glossary
    local m = type(G) == "table" and type(G.Text) == "function" and G.Text("game.money_short")
    if type(m) ~= "string" then return nil end
    local g, s, c = match(m, "^(%S+) (%S+) (%S+)$")
    return g and { g, s, c } or nil
end

-- The line with each grouped number and each money as plain digits, and what each was: s2, map ({ digits, shown });
-- map nil: nothing to swap; s2 nil: a swap would be unsure (the line stays English).
local function Pre(s)
    if not find(s, "%d[,gsc]") then return s, nil end
    local map, n, coins = {}, 0, nil
    local s2 = gsub(s, "%f[%w](%d+)g (%d+)s (%d+)c%f[%W]", function(g, sv, c)
        coins = coins or Coins() or false
        local sn, cn = tonumber(sv), tonumber(c)
        if not coins or #g > 7 or sn > 99 or cn > 99 or n >= MAXMAP then return nil end
        n = n + 1
        map[n] = { tostring(tonumber(g) * 10000 + sn * 100 + cn), g .. coins[1] .. " " .. sv .. coins[2] .. " " .. c .. coins[3] }
        return map[n][1]
    end)
    s2 = gsub(s2, "%f[%d,]%d[%d,]*", function(x)
        local core = match(x, "^(.-),*$")
        if not find(core, ",", 1, true) or n >= MAXMAP then return nil end
        local rest = gsub(core, "^%d%d?%d?", "", 1)
        if rest == "" or gsub(rest, ",%d%d%d", "") ~= "" then return nil end
        n = n + 1
        local digits = gsub(core, ",", "")
        map[n] = { digits, core }
        return digits .. sub(x, #core + 1)
    end)
    if n == 0 then return s, nil end
    -- each swapped number must be the only one of its digits in the line, so it goes back to its own place
    local count = {}
    for _, r in ipairs(Runs(s2)) do count[r[3]] = (count[r[3]] or 0) + 1 end
    local want = {}
    for i = 1, n do want[map[i][1]] = (want[map[i][1]] or 0) + 1 end
    for d, k in pairs(want) do
        if count[d] ~= k then return nil end
        local first
        for i = 1, n do if map[i][1] == d then first = first or map[i][2] if map[i][2] ~= first then return nil end end end
    end
    return s2, map
end

-- Our line with each number of the map shown as the addon showed it; nil when one is not there.
local function Post(uk, map)
    local out, pos, used, left = {}, 1, {}, #map
    for _, r in ipairs(Runs(uk)) do
        for i = 1, #map do
            if not used[i] and map[i][1] == r[3] then
                used[i], left = true, left - 1
                out[#out + 1] = sub(uk, pos, r[1] - 1) .. map[i][2]
                pos = r[2] + 1
                break
            end
        end
    end
    if left > 0 then return nil end
    out[#out + 1] = sub(uk, pos)
    return concat(out)
end

-- Each line alone (names: the roster card's name lines kept as they are). Every line with words ours, or nil.
local function EachLine(s, names)
    local Wd, out, n, pos, len, any = W(), {}, 0, 1, #s, false
    while pos <= len + 1 do
        local a = find(s, "\n", pos, true)
        local l = sub(s, pos, (a or len + 1) - 1)
        local uk = l
        local inner = names and match(l, "^|c%x%x%x%x%x%x%x%x([^|]+)|r$")
        if inner and Wd.P.OneName(inner) then
            uk = l                                   -- a character's name (lesson 13)
        elseif Wd.Wordy(l) then
            uk = Wd.Look1(l) or One(l)
            if not uk then return nil end
            any = true
        end
        n = n + 1
        if n > MAXLINES then return nil end
        out[n] = uk
        if not a then break end
        pos = a + 1
    end
    return any and concat(out, "\n") or nil
end

local function Again(s, names)
    local Wd = W()
    local s2, map = Pre(s)
    if not s2 then return nil end
    local uk
    if map and not Wd.Wordy(s2) then
        uk = s2                                      -- a bare value: money, a grouped number
    elseif find(s2, "\n", 1, true) then
        uk = (map and not names and Wd.Look1(s2)) or EachLine(s2, names)
    else
        uk = (map and Wd.Look1(s2)) or One(s2)
    end
    if uk and map then return Post(uk, map) end
    return uk
end

-- The roster card's text, told by its frame (the addon's global), never by its words.
local function Roster(s)
    if byte(s, 1) ~= 124 then return false end
    local fs = rawget(_G, "accountRosterText")
    if type(fs) ~= "table" or type(fs.GetText) ~= "function" then return false end
    local ok, t = pcall(fs.GetText, fs)
    return ok and type(t) == "string" and U.Plain(t) == s
end

-- Words.lua's Look: the roster card first (its names kept), then Words.lua's own tries, then these readers.
function C.Look(s)
    if Roster(s) then return Again(s, true) end
    return W().Look2(s) or Again(s, false)
end

C.Pre, C.Post, C.Label, C.ProfRow, C.ProfCell = Pre, Post, Label, ProfRow, ProfCell     -- for the checks
