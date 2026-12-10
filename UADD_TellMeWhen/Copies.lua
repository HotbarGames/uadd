-- Texts TellMeWhen copied out of L while it loaded (before our swap): condition names and tips, condition
-- categories, icon types and views, event handlers, data processors, DogTag docs, sort lists. They sit in its
-- registries, so they are found there, by where they are (the registry and the field), never by walking frames.
--   * A field is ours when its whole text is the English of one key (Swap.W.Translate; two keys with two words:
--     English), or a glued line whose every part is: TellMeWhen joins parts with " - " and blank lines. A part may
--     be a game global (HEALTH, MANA, a stat: Game.lua) with its glossary word, only while that global is English
--     (lesson 15); in a glued line the global's sense wins over a key of the same English.
--     A part is asked through Swap.Part: a STAY key of the same English does not count there, and a number
--     template it formatted ("... #1") is ours with its number. One unknown part: the whole line stays English
--     (lesson 6).
--   * Each field keeps its English and ours; off and held give the English back only while ours is still there
--     (lesson 23). Its saved profile (TMW.db) is never walked.
-- Lists TellMeWhen keeps only in a local of a function (the aura filter list of the Buff icon type) are out of
-- reach: they stay English, whole.
-- Its options (load on demand) copy L after our swap, so their copies hold ours from the start: a field that holds
-- exactly ours of one English (Swap.Back) is adopted, and a table keyed by ours (the Loss of Control type list) has
-- that key moved, so held and off give their English back too. Out of reach: the event handlers' operation lists
-- (locals), formatted or glued copies (the backup's description, the meta and buffcontainer panel titles).

local _, ns = ...
local U = UADD
local C = {}
ns.Copies = C

-- The fields that hold a shown text in TellMeWhen's registries.
local FIELDS = {
    text = true, tooltip = true, desc = true, name = true, title = true, bitFlagTitle = true, valueName = true,
    handlerName = true, handlerDesc = true, tabText = true, tabTooltip = true, doc = true, category = true,
    label = true, menuText = true, tooltipText = true, tooltiptext = true, tooltipTitle = true,
    headerText = true, helpText = true, displayText = true, displayDescription = true, Export_DescriptionPrepend = true,
}
-- TellMeWhen's blank line is CR LF twice (written as byte escapes: never in our own texts); ours joins with "\n\n".
local SEPS = { "\13\10\13\10", " - " }    -- widest first (lesson 7)
local OUT = { ["\13\10\13\10"] = "\n\n" }  -- sep -> our joiner, where it differs
-- Game globals TellMeWhen puts in its lines (HEALTH, MANA, the stats), with their glossary meaning: Game.lua.
local DEPTH, MAX = 4, 30000

local rec = setmetatable({}, { __mode = "k" })   -- table -> { field -> { en, ua } }
local find = string.find

local function Global(part) return ns.Game.Word(part) end

local function Split(s, sep)
    local out, at = {}, 1
    while true do
        local i, j = find(s, sep, at, true)
        if not i then out[#out + 1] = s:sub(at) break end
        out[#out + 1] = s:sub(at, i - 1)
        at = j + 1
    end
    return out
end

-- part: one piece of a glued line. There a game global comes first: "Focus - Max" is the resource (FOCUS), while
-- a whole "Focus" is its own word (the focus unit, ICONMENU_FOCUS).
local function Glued(s, level, part)
    local ua
    if part then ua = Global(s) or ns.Swap.Part(s) else ua = ns.Swap.Translate(s) or Global(s) end
    if ua then return ua end
    local sep = SEPS[level]
    if not sep then return nil end
    if not find(s, sep, 1, true) then return Glued(s, level + 1, part) end
    local parts = Split(s, sep)
    for i = 1, #parts do
        local one = parts[i] ~= "" and Glued(parts[i], level + 1, true)
        if not one then return nil end
        parts[i] = one
    end
    return table.concat(parts, OUT[sep] or sep)
end

-- Ours for one copied English text, whole, or nil.
function C.Translate(en)
    if type(en) ~= "string" or en == "" or find(en, "[\208\209]") then return nil end
    return Glued(en, 1)
end

local function Get(t, k)
    local ok, v = pcall(function() return t[k] end)
    return ok and type(v) == "table" and v or nil
end

-- A table with more than n entries (a spell cache), counted only up to n + 1.
local function Big(t, n)
    local c = 0
    for _ in next, t do
        c = c + 1
        if c > n then return true end
    end
    return false
end

-- TellMeWhen's registries, each a table of objects that hold copied texts: { table, depth to start at }. The options'
-- copies first: an icon type's Config sits too deep under TMW.Types, and a table already seen is not walked again.
-- whole: tables whose every string value is a shown word (the anchor point names).
local whole = setmetatable({}, { __mode = "k" })
local function Roots()
    local TMW = rawget(_G, "TMW")
    if type(TMW) ~= "table" then return {} end
    local list = {}
    local function Add(t, depth) if type(t) == "table" then list[#list + 1] = { t, depth or 1 } end end
    if type(TMW.Types) == "table" then
        for _, ty in next, TMW.Types do if type(ty) == "table" then Add(rawget(ty, "Config")) end end
    end
    Add(rawget(TMW, "operators"))
    for _, name in ipairs({ "points", "justifyPoints", "justifyVPoints" }) do
        local t = rawget(TMW, name)
        if type(t) == "table" then whole[t] = true Add(t) end
    end
    local SUG = rawget(TMW, "SUG")
    local mods = type(SUG) == "table" and rawget(SUG, "modules")
    if type(mods) == "table" then
        for _, m in next, mods do                      -- its own fields only; a short list of rows, never a cache
            if type(m) == "table" then
                Add(m, DEPTH)
                local rows = rawget(m, "table")
                if type(rows) == "table" and not Big(rows, 200) then Add(rows, DEPTH - 1) end
            end
        end
    end
    local Cl = TMW.C or TMW.Classes
    local IS = type(Cl) == "table" and Get(Cl, "ImportSource")
    local sources = IS and Get(IS, "types")
    if sources then
        for _, s in next, sources do if type(s) == "table" then Add(s, DEPTH) end end
    end
    local CNDT = TMW.CNDT
    if type(CNDT) == "table" then
        Add(CNDT.ConditionsByType)
        Add(CNDT.CategoriesByID)
        -- Its condition sets (the "Conditions: N" tab reads tabText): their own fields only, never their defaults.
        Add(rawget(CNDT, "ConditionSets"), DEPTH - 1)
    end
    Add(TMW.Types)
    Add(TMW.Views)
    Add(TMW.EventList)
    if type(Cl) == "table" then
        Add(type(Cl.EventHandler) == "table" and rawget(Cl.EventHandler, "instancesByName"))
        Add(type(Cl.IconDataProcessor) == "table" and rawget(Cl.IconDataProcessor, "ProcessorsByName"))
    end
    local DogTag = LibStub and LibStub("LibDogTag-3.0", true)
    if type(DogTag) == "table" and type(DogTag.Tags) == "table" then Add(DogTag.Tags["TMW"]) end
    return list
end

local function Frame(t)
    if type(rawget(t, 0)) == "userdata" then return true end
    local ok, get = pcall(function() return t.GetObjectType end)
    return not ok or type(get) == "function"
end

-- One pass over the registries: fix(t, field, value) for each shown-text field; key(t, k) for each Cyrillic key
-- that holds a table (after the walk: a table is never changed while it is walked).
local function Walk(fix, key)
    local TMW = rawget(_G, "TMW")
    local seen, keys = {}, {}
    local L = ns.Swap.Locale()
    if L then seen[L] = true end
    if type(TMW) == "table" then
        seen[TMW] = true
        if type(TMW.db) == "table" then seen[TMW.db] = true end
    end
    local n = 0
    local function Visit(t, depth)
        if seen[t] or n >= MAX or depth > DEPTH then return end
        seen[t] = true
        n = n + 1
        if Frame(t) then return end
        local all = whole[t]
        for k, val in next, t do
            local kind = type(val)
            if kind == "string" then
                if FIELDS[k] or all then fix(t, k, val) end
            elseif kind == "table" then
                if type(k) == "string" and find(k, "[\208\209]") then keys[#keys + 1] = { t, k } end
                Visit(val, depth + 1)
            end
        end
    end
    for _, root in ipairs(Roots()) do Visit(root[1], root[2]) end
    for i = 1, #keys do key(keys[i][1], keys[i][2]) end
    return n
end

-- Ours -> its English, for labels drawn from a copy (Redraw.lua); kept after Restore; two English: nothing.
local back = {}
function C.Back(ua)
    local en = type(ua) == "string" and back[ua]
    return en or nil
end

-- Per registry object, ours -> its English, kept after Restore (weak): a menu row TellMeWhen drew from that object
-- (its arg1 / arg2) knows its English even where two English share our word (ICONMENU_SPELLCOOLDOWN, SPELLCOOLDOWN:
-- lesson 23, a drawn text keeps its key). Two fields of one object with one word and two English: nothing.
local kept = setmetatable({}, { __mode = "k" })
function C.BackIn(t, ua)
    local k = type(t) == "table" and type(ua) == "string" and kept[t]
    local en = k and k[ua]
    return en or nil
end

-- The one English of a text that is exactly ours (an options copy made after our swap), or nil.
local function English(ua)
    if type(ua) ~= "string" or not find(ua, "[\208\209]") then return nil end
    return ns.Swap.Back(ua) or back[ua] or nil
end

local function Fix(t, key, val)
    local r = rec[t] and rec[t][key]
    if r and val == r.ua then return end
    local ua, en = C.Translate(val), val
    if not ua then                                   -- ours already (copied after our swap): adopted, not written
        en = English(val)
        if not en then return end
        ua = val
    end
    if ua == en then return end
    rec[t] = rec[t] or {}
    rec[t][key] = { en = en, ua = ua }
    local b = back[ua]
    if b == nil then back[ua] = en elseif b ~= en then back[ua] = false end
    local k = kept[t] or {}
    kept[t] = k
    if k[ua] == nil then k[ua] = en elseif k[ua] ~= en then k[ua] = false end
    if ua ~= val then rawset(t, key, ua) end
end

-- Keys of ours (a list keyed by its shown words): table -> { ours -> English }, kept after Restore, so on gives
-- ours back. A key moves only while the other name is free (lesson 23).
local keyrec = setmetatable({}, { __mode = "k" })
local function Key(t, ua)
    if keyrec[t] and keyrec[t][ua] then return end
    local en = English(ua)
    if not en or rawget(t, en) ~= nil then return end
    keyrec[t] = keyrec[t] or {}
    keyrec[t][ua] = en
end

local function Move(t, from, to)
    local v = rawget(t, from)
    if v == nil or rawget(t, to) ~= nil then return end
    rawset(t, to, v)
    rawset(t, from, nil)
end

function C.Fix()
    if not ns.WordsWanted() then return end
    ns.Game.Refresh()
    Walk(Fix, Key)
    for t, keys in pairs(keyrec) do for ua, en in pairs(keys) do Move(t, en, ua) end end
end

-- The English back, field by field, only where ours still is (lesson 23).
function C.Restore()
    for t, fields in pairs(rec) do
        for key, r in pairs(fields) do
            if rawget(t, key) == r.ua then rawset(t, key, r.en) end
            fields[key] = nil
        end
        rec[t] = nil
    end
    for t, keys in pairs(keyrec) do for ua, en in pairs(keys) do Move(t, ua, en) end end
end

function C.Count()
    local c = 0
    for _, fields in pairs(rec) do for _ in pairs(fields) do c = c + 1 end end
    return c
end
