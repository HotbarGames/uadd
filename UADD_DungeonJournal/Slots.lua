-- Whole lines for the route's templates (journal 4.0.3; CLAUDE.md "No half translations", docs/LESSONS.md lesson 6).
-- The route's lines put a name into our words: a quest, a dungeon, a place, a creature, an item the game names in
-- English. Whole.lua sends each such line (KIND below, and every other key with a %s in ui/strings_route.lua and
-- ui/strings_late.lua) here after the journal's own FDJ.L made it:
--   * every name already ours: the line goes out as it is;
--   * a name still English: it is asked from the route of its own kind (lesson 20; ClassicUA first), else the whole
--     line goes out in English, and a name of ours in it goes back to the English it was made from.
-- A place's English is kept as FDJ.LocalizeFreeText was asked for it (S.Note); a quest's, a dungeon's and our own
-- words' come from the lists we have. Both in one bounded memo.
-- The route's questions (Popup.lua) are such lines too, and stay on screen: S.English and S.Ours give the other
-- language's text of one that is shown.

local _, ns = ...
local S = {}
ns.Slots = S

local CYR = "[\208-\210]"

-- The text without the game's marks (colours, pictures, links): what the player reads.
function S.Bare(t)
    t = t:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|cn[^:|]*:", ""):gsub("|T[^|]*|t", ""):gsub("|A[^|]*|a", "")
    t = t:gsub("|H[^|]*|h", ""):gsub("|[rhn]", "")
    return t
end
local function Latin(t) return S.Bare(t):find("%a") ~= nil end
function S.Half(t) return t:find(CYR) ~= nil and Latin(t) end

-- What kind of name each slot holds. A key with a %s that is not here: its names come ready, or the line is English.
S.KIND = {
    ROUTE_BUY_LINE = "item", ARROW_EQUIP = "item", ARROW_OPEN = "item",
    ARROW_KILL = "npc", ROUTE_DROP_KILL1 = "npc", ROUTE_DROP_KILL2 = "npc", ROUTE_DROP_KILL3 = "npc",
    ARROW_GET_FLIGHT_PATH = "place", ROUTE_FLIGHT_PATH = "place", ARROW_SWIM_TO = "place", ARROW_SWIM_FLY = "place",
    ARROW_TURNIN_ZONE = "place", ARROW_UNDERGROUND = "place",
    ROUTE_STEP_ENTER = "dungeon", ROUTE_FIND_GROUP = "dungeon", ROUTE_PYRON_FIRST = "dungeon",
    ROUTE_GROUP_FIRST = "dungeon", ROUTE_GROUP_NOW = "dungeon", ROUTE_ASK_STEP = "dungeon",
    ONY_ENTER_DUNGEON = "dungeon", ONY_KILL_DRAKKISATH = "dungeon",
}

local function FDJ() return rawget(_G, "ForeverDungeonJournal_NS") end
local function Route(name, en)
    local fn = UADD.UALL and UADD.UALL[name]
    if type(fn) == "function" then return (fn(en)) end
end
local function Place(en)
    local uk = ns.Whole.LocalizeFreeText(en)
    return uk ~= en and uk or Route("Zone", en)
end
local ASK = {
    item = function(en) return ns.Names.Item(en) or Route("Item", en) end,
    npc = function(en) return ns.Names.Boss(en) or Route("Npc", en) end,
    place = Place,
    dungeon = function(en) return ns.Names.Dungeon(en) or Place(en) end,
}

-- A name in the colour the journal gave it: the colour, the name, its end.
local function Split(p)
    local a, b, c = p:match("^(|c%x%x%x%x%x%x%x%x)([^|]*)(|r)$")
    if a then return a, b, c end
    return "", p, ""
end

local function PartUk(kind, p)
    if not Latin(p) then return p end
    local a, en, c = Split(p)
    local ask = ASK[kind]
    if not ask or en:find("[\128-\255|%[%(\n]") then return nil end       -- never asked of a route (lesson 25)
    local uk = ask(en)
    if type(uk) ~= "string" or uk == en or not uk:find(CYR) or uk:find("[%a|{}]") then return nil end
    return a .. uk .. c
end

-- ── The English of our names ─────────────────────────────────────────────────────────────────
-- Two halves of LIMIT entries each: when the new one is full it becomes the old one, so it never grows.
local LIMIT = 300
local function Memo() return { new = {}, old = {}, n = 0 } end
local function Put(m, k, v)
    if m.new[k] == nil then
        if m.n >= LIMIT then m.old, m.new, m.n = m.new, {}, 0 end
        m.n = m.n + 1
    end
    m.new[k] = v
end
local function Get(m, k)
    local v = m.new[k]
    if v == nil then v = m.old[k] end
    return v
end
local names, back, asked = Memo(), Memo(), Memo()      -- back: the English a question's name was put into -> ours

-- Whole.lua: a place FDJ gave in Ukrainian, and its English.
function S.Note(uk, en)
    if type(uk) == "string" and type(en) == "string" and uk ~= en and Get(names, uk) ~= en then Put(names, uk, en) end
end

local function DungeonEn(uk)
    local fdj = FDJ()
    for _, name in ipairs(fdj and type(fdj.HomeOrder) == "function" and fdj.HomeOrder() or {}) do
        if ns.Names.Dungeon(name) == uk then return name end
    end
end

local function WordEn(uk)          -- a word of our own in the slot (the name of a chain)
    local fdj = FDJ()
    local en = fdj and type(fdj.Locales) == "table" and fdj.Locales.enUS
    for k, v in pairs(type(ns.uiStrings) == "table" and type(en) == "table" and ns.uiStrings or {}) do
        if v == uk and type(rawget(en, k)) == "string" then return rawget(en, k) end
    end
end

local function QuestEn(uk)
    for id, name in pairs(ns.Names.maps.Quest) do
        local en = name == uk and ns.Whole.QuestEnglish(id)      -- two quests may share a name, one unknown
        if en then return en end
    end
end

-- The whole lists are read once for a name: the answer goes in the memo.
local function PartEn(p)
    if not p:find(CYR) then return p end
    local a, uk, c = Split(p)
    local en = Get(names, uk)
    if en == nil then
        en = DungeonEn(uk) or WordEn(uk) or QuestEn(uk)
        if type(en) == "string" and not en:find(CYR) then Put(names, uk, en) end
    end
    return type(en) == "string" and not en:find(CYR) and a .. en .. c or p
end

local function Each(fn, x, ...)
    local r, n = { ... }, select("#", ...)
    for i = 1, n do
        if type(r[i]) == "string" then
            local v = fn(x, r[i])
            if not v then return nil end
            r[i] = v
        end
    end
    return r, n
end
local function En(_, p) return PartEn(p) end

-- out: the line FDJ.L made of the names; L: FDJ's own L; English(key, ...): Whole.lua's whole English line.
local function Fix(out, key, L, English, ...)
    if type(out) ~= "string" or select("#", ...) == 0 then return out end       -- no names: the bare template
    if not (ns.Lang.Active() or ns.held and ns.Lang.Wants()) or not S.Half(out) then return out end
    if ns.Lang.Active() then
        local r, n = Each(PartUk, S.KIND[key], ...)
        local line = r and L(key, unpack(r, 1, n))
        if type(line) == "string" and not S.Half(line) then return line end
    end
    local r, n = Each(En, nil, ...)
    return English(key, unpack(r, 1, n))
end

-- The questions: what each shown one was made of.
local QUESTION = { ROUTE_ASK_TASTE = true, ROUTE_ASK_CHAIN = true, ROUTE_ASK_STEP = true, ROUTE_LOW_ONE = true,
    ROUTE_LOW_LEVEL = true }

function S.Fix(out, key, L, English, ...)
    local line = Fix(out, key, L, English, ...)
    if QUESTION[key] and type(line) == "string" then Put(asked, line, { key = key, n = select("#", ...), ... }) end
    return line
end

-- Is this key one of the route's templates with a name in it? (ui/strings_*.lua fill ns.slotKeys.)
function S.Has(key) return ns.slotKeys ~= nil and ns.slotKeys[key] == true end

-- ── A shown question in the other language ───────────────────────────────────────────────────
local NAME = "^(|c%x%x%x%x%x%x%x%x)([^|]*)(|r  |c%x%x%x%x%x%x%x%x%()([^|]-)(%)|r)$"   -- a skipped quest and its level

local function Made(text, uk)
    local m = Get(asked, text)
    if not m then return nil end
    if uk then return FDJ().L(m.key, unpack(m, 1, m.n)) end
    local r, n = Each(En, nil, unpack(m, 1, m.n))
    local en = ns.Whole.English(m.key, unpack(r, 1, n))
    if en ~= text then Put(asked, en, m) end       -- off and on again: ours is made of the same names
    return en
end

local function Name(name, uk)
    if uk then return Get(back, name) or name end
    local en = PartEn(name)
    if en ~= name then Put(back, en, name) end
    return en
end

-- word(line): the other language's text of a whole line without names (Popup.lua's list), or nil.
local function Turn(text, uk, word)
    local whole = Made(text, uk)
    if whole or not text:find("\n", 1, true) then return whole end
    local out = {}
    for line in (text .. "\n"):gmatch("([^\n]*)\n") do
        local a, name, b, level, c = line:match(NAME)
        local turned = line == "" and "" or word(line) or Made(line, uk)
        if not turned and a then
            level = Made(level, uk)
            turned = level and a .. Name(name, uk) .. b .. level .. c
        end
        if not turned then return nil end
        out[#out + 1] = turned
    end
    return table.concat(out, "\n")
end

function S.English(text, word)
    local en = Turn(text, false, word)
    return en and not en:find(CYR) and en or nil
end

function S.Ours(text, word)
    local uk = Turn(text, true, word)
    return uk and uk:find(CYR) and not S.Half(uk) and uk or nil
end

-- For the checks: how many names and questions are kept.
function S.Count() return names.n, asked.n, LIMIT end
