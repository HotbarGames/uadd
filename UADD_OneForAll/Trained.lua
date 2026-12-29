-- UADD - OneForAll: its trainer window (UI/TrainerSpells.lua, 6.8.0), lines its code glues (lessons 6, 9, 20, 31).
--   its title "Class trainer - <class>" (and "Class quests - ", "Weapon skills - "; `className`: the game's class
--     word): the class from the glossary (class.*, lesson 17); any other class word: the whole title English. A text
--     with Cyrillic in it never reaches a reader (W.Translate), so the game's own class word is left as it shows.
--   its rows "<spell>[   |cff9d9d9dRank <n>|r][   |cff9d9d9d<n> TP|r][  |cff9d9d9d(talent)|r][  <side>(only Alliance)|r]
--     [   |cffa38ad6<demon>|r]" (`refresh`, `refreshPet`, `refreshDemon`): the spell through the Spell route,
--     "Rank %s" and "%s TP" our templates of values, the tags ours, a demon through the Npc route. One part unknown:
--     the whole row English. A spell name alone (no tail) is known by its row only: W.TrainedBare, called by Screen.lua.
--   its footer "Available now: %d  |  Cost: %s%s": Routed.lua's Coins (its last slot "" or " + ?").
--   Each must fit its room (W.TrainedFit below, called by Fit.lua; lesson 5).
-- Loaded after Tames.lua; both readers go first in W.ROUTED: Routed.lua's Beasts would take "<spell>  |cff9d9d9d(talent)|r"
-- as beasts and keep it English.

local _, ns = ...
local U = UADD
local find, sub = string.find, string.sub
local W = ns.Words
local P = W.P
local J = W.Pieces
local ROUTED = W.ROUTED

local function Template(en)                        -- our text for one of its templates, and its slot sorts
    local k = "Code." .. U.Hash(en)
    local t = ns.OFA[k]
    return type(t) == "string" and t or nil, ns.SORT[k]
end

local TITLES = { "Class trainer - ", "Class quests - ", "Weapon skills - " }
local function Title(s)
    local c = sub(s, 1, 1)
    if c ~= "C" and c ~= "W" then return nil end
    for i = 1, #TITLES do
        local head = TITLES[i]
        if sub(s, 1, #head) == head then
            local t, sort = Template(head .. "%s")
            if not t or sort ~= "n" then return nil end
            local uk = J.Class(sub(s, #head + 1))
            if not uk then return false end        -- a class the glossary lacks: never asked as an item
            local ok, out = pcall(string.format, t, uk)
            return ok and out or false
        end
    end
    return nil
end

-- Its row's tails, in the order its code glues them: { mark, kind }.
local GREY3, GREY2, DEMON = "   |cff9d9d9d", "  |cff9d9d9d", "   |cffa38ad6"
local TAILS = {
    { GREY3, "rank" }, { GREY3, "tp" }, { GREY2, "talent" },
    { "  |cff4a90ff", "(only Alliance)" }, { "  |cffff4a4a", "(only Horde)" }, { DEMON, "demon" },
}
local function Part(kind, inner)                   -- ours for one tail's text, nil when not that tail
    if kind == "rank" then
        local n = inner:match("^Rank (%d+)$")
        local t, sort = Template("Rank %s")
        if not n or not t or sort ~= "v" then return nil end
        local ok, out = pcall(string.format, t, n)
        return ok and out or nil
    elseif kind == "tp" then
        local n = inner:match("^(%d+) TP$")
        local t, sort = Template("%s TP")
        if not n or not t or sort ~= "v" then return nil end
        local ok, out = pcall(string.format, t, n)
        return ok and out or nil
    elseif kind == "talent" then
        return inner == "(talent)" and P.Exact(inner) or nil
    elseif kind == "demon" then
        return J.Npc(inner)
    end
    return inner == kind and P.Exact(inner) or nil
end

local function Row(s, id)                          -- id: the row's own spell, when it is known (W.TrainedBare)
    if #s > 300 then return nil end
    local a = find(s, "  |c", 1, true)
    if not a or a < 2 then return nil end
    if sub(s, a - 1, a - 1) == " " then a = a - 1 end
    local head, pos, at, out, n = sub(s, 1, a - 1), a, 1, {}, 0
    while pos <= #s do
        local hit
        for i = at, #TAILS do
            local mark = TAILS[i][1]
            if sub(s, pos, pos + #mark - 1) == mark then
                local r = find(s, "|r", pos + #mark, true)
                local inner = r and sub(s, pos + #mark, r - 1)
                local uk = inner and inner ~= "" and not find(inner, "|", 1, true) and Part(TAILS[i][2], inner)
                if uk then
                    hit, at = i, i + 1
                    n = n + 1
                    out[n] = mark .. uk .. "|r"
                    pos = r + 2
                    break
                end
            end
        end
        if not hit then return n > 0 and false or nil end   -- a tail not its: none read yet, not this line
    end
    if n == 0 or head == "" or find(head, "|", 1, true) or find(head, "%s$") then return nil end
    if id then
        local ok, name = pcall(GetSpellInfo, id)
        if not ok or name ~= head then id = nil end
    end
    local uk = J.Spell(head, id)
    if not uk then return false end                -- a spell no source knows: the whole row English
    return uk .. table.concat(out)
end

local WINDOW = "OneForAllTrainerSpells"
local function Num(f, m)
    local ok, v = pcall(f[m], f)
    return ok and tonumber(v) or 0
end

-- Its spell row with no tail at all (rank 0, no talent, no side: `refresh`), a spell name alone. Known by its row,
-- never by its words (lessons 13, 56): `row.name` of a row on the window's scroll child (`f.child`) whose `row.id` is
-- a number (only `refresh`, its spells, sets one; every other view sets it nil), and the text that row's own name
-- (`row.label`, or the game's name for `row.id`). Ours: the Spell route; a spell no source knows: English (false).
-- Each spell row asks with its own id, tails or none: ClassicUA's API answers by id at once, in combat too, where a
-- name alone may get "not now" (the owner's game of 2026-12-28: 11 rows English; lesson 103, Later.lua).
local function SpellRow(fs)
    local r = U.ParentOf(fs)
    if not r or rawget(r, "name") ~= fs or type(rawget(r, "id")) ~= "number" then return nil end
    local f, c = rawget(_G, WINDOW), U.ParentOf(r)
    if not U.CanRead(f) or c == nil or c ~= rawget(f, "child") then return nil end
    return r
end
function W.TrainedBare(fs, s)
    if type(fs) ~= "table" or type(s) ~= "string" or s == "" or #s > 300 then return nil end
    if find(s, "  |c", 1, true) then
        local r = SpellRow(fs)
        return r and Row(s, rawget(r, "id")) or nil      -- a miss: the readers as ever
    end
    if #s > 120 or find(s, "|", 1, true) or find(s, "^%s") or find(s, "%s$") then return nil end
    local r = SpellRow(fs)
    if not r then return nil end
    local okn, name = pcall(GetSpellInfo, rawget(r, "id"))
    if s ~= rawget(r, "label") and not (okn and s == name) then return nil end
    local uk = J.Spell(s, okn and s == name and rawget(r, "id") or nil)
    if type(uk) ~= "string" or uk == s or find(uk, "|", 1, true) then return false end
    return uk
end

-- Fit.lua (lesson 5): does ours fit where the trainer window draws it? nil: not one of its labels.
--   a row: its name box (290, no wrap: `row.name`); its title (`f.title`, size 20, no width): from after the crest
--   (16 + 46 + 12) to the close button (40 from the right). Ours within that room, else no wider than its English,
--   else English.
--   its footer (`f.total`, from the left 20) and legend (`f.legend`, to the right 20) share one line. Its own rule
--   (`refresh`) hides the legend when total + legend + 24 > width - 40, but only in a refresh: our swap of either
--   may come later (the first walk, the hold key, off and on), with the other drawn as it is. So beside the other,
--   shown: ours within width - 40 - the other's drawn width - 24, never only "no wider than its English". The other
--   hidden: ours within width - 40, else no wider than its English.
--   Its answer hangs on the other's drawn width, so it is never kept (W.TrainedPair: Screen.lua's Lookup, lesson 12).
--   Each the rule of Fit.Room (lesson 5 again, 2026-12-20): ours in its room, else no wider than an English that would
--   not fit there either; a window not laid out yet (width 0) is no room known: asked again, never a final no.
--   Returns its answer (true, false, nil: ask again) and true when fs is one of its labels.
local function Pair(fs)
    local f = U.ParentOf(fs)
    if not f then return nil end
    local okn, name = pcall(f.GetName, f)
    if not okn or name ~= WINDOW then return nil end
    if rawget(f, "total") == fs then return f, "legend" end
    if rawget(f, "legend") == fs then return f, "total" end
    return nil
end
function W.TrainedPair(fs) return type(fs) == "table" and Pair(fs) ~= nil end
local function Beside(f, other)
    local room = Num(f, "GetWidth") - 40
    local o = rawget(f, other)
    if type(o) == "table" then
        local ok, shown = pcall(o.IsShown, o)
        if ok and shown then return room - Num(o, "GetStringWidth") - 24, true end
    end
    return room, false
end
function W.TrainedFit(fs, s, uk)
    local Fit = ns.Fit
    if type(fs) ~= "table" or type(s) ~= "string" or not Fit then return nil end
    local pf, other = Pair(fs)
    if pf then
        local room = Beside(pf, other)
        return Fit.Room(fs, s, uk, Num(pf, "GetWidth") > 0 and room or nil), true
    end
    local f = U.ParentOf(fs)
    if f and rawget(f, "title") == fs then
        local okn, name = pcall(f.GetName, f)
        local fw = Num(f, "GetWidth")
        if okn and name == WINDOW then return Fit.Room(fs, s, uk, fw > 0 and fw - 74 - 40 or nil), true end
    end
    if SpellRow(fs) or (find(s, "  |c", 1, true) and type(Row(s)) == "string") then
        local box = Num(fs, "GetWidth")
        if box <= 0 then return nil, false end
        return Fit.Room(fs, s, uk, box), true
    end
    return nil, false
end

table.insert(ROUTED, 1, Row)
table.insert(ROUTED, 1, Title)
