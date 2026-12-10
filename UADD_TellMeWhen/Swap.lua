-- Our words in TellMeWhen's own locale table, and its English back.
--   * TellMeWhen's L is AceLocale's table ("TellMeWhen"); its keys are names, not English, so our data is keyed
--     by "L." .. UADD.Hash(key). Everything TellMeWhen reads from L after now (its options, prints, help) gets ours.
--   * STAY keys are never written: chat commands, patterns it matches, names it saves into the player's
--     profile (lesson 14), spell names (lesson 9), and the changelog (lesson 43).
--   * Keys TellMeWhen formats at its load (StaticFormats.lua) are Static.lua's: never written here.
--   * The English of each key is kept from the first look. Off and held: the English back, only while the value
--     is still ours (lesson 23). The English -> ours map (W.Translate) serves Copies.lua: one English of two keys
--     with two different Ukrainian words gives nothing (that copy stays English).

local _, ns = ...
local U = UADD
local W = {}
ns.Swap = W
ns.AL = ns.AL or {}
ns.SORT = ns.SORT or {}

-- Not U.Safe (lesson 19): hooks that also put the English back must run after an off for errors. An error is
-- reported and counted as U.Safe does (5 turn the module off); it never throws. Here, as the first code file:
-- Fonts.lua makes its hooks with it at load.
function ns.Guard(fn)
    return function(...)
        local ok, err = pcall(fn, ...)
        if ok then return end
        err = tostring(err)
        pcall(U.ReportError, err)
        if type(U.Fault) == "function" then pcall(U.Fault, "tmw", err) end
    end
end

local STAY_PREFIX = { "SUG_PATTERNMATCH_", "TEXTLAYOUTS_DEFAULTS_", "TEXTLAYOUTS_fSTRING", "DR-" }
local STAY = {
    CMD_OPTIONS = true, CMD_ENABLE = true, CMD_DISABLE = true, CMD_TOGGLE = true, CMD_PROFILE = true,
    CMD_CHANGELOG = true,
    SUG_MATCH_WPNENCH_ENCH = true, GCD = true, CODESNIPPETS_DEFAULTNAME = true, TEXTLAYOUTS_UNNAMED = true,
    CHANGELOG = true, CHANGELOG_DESC = true, CHANGELOG_LAST_VERSION = true, CHANGELOG_INFO2 = true,
    ECLIPSE = true, ICONMENU_LIGHTWELL = true, ICONMENU_CHOOSENAME_WPNENCH_DESC = true,
    NONE = true, CASTERFORM = true,       -- its profile upgrade compares saved stance keys with these (lesson 14)
}

local orig = {}        -- locale key -> its English (first look, never ours)
local live = {}        -- locale key -> true while ours is in the table
local rev = {}         -- English -> ours, or false (two keys, two words; or a STAY key's English)
local hash = {}        -- locale key -> "L." .. hash

function W.Locale()
    local AL = LibStub and LibStub("AceLocale-3.0", true)
    local t = AL and type(AL.apps) == "table" and AL.apps["TellMeWhen"]
    return type(t) == "table" and t or nil
end

local function Row(k)
    local h = hash[k]
    if not h then
        h = "L." .. U.Hash(k)
        hash[k] = h
    end
    return h
end
W.Row = Row

function W.Stay(k)
    if type(k) ~= "string" or STAY[k] then return true end
    for i = 1, #STAY_PREFIX do
        local p = STAY_PREFIX[i]
        if k:sub(1, #p) == p then return true end
    end
    return false
end

-- A template TellMeWhen fills when it shows it, with a slot that holds a game name or other English of its own
-- (ns.SORT "n", "u"): never in the table, the whole line stays English (no half lines).
local function EnglishSlot(k)
    local sort = ns.SORT[Row(k)]
    return type(sort) == "string" and sort:find("[nu]") ~= nil
end

local function Skip(k)
    return W.Stay(k) or (ns.Static and ns.Static.Owns(k)) or EnglishSlot(k)
end

-- Ours for one locale key (the raw row: a template for Static's keys), or nil.
function W.Ours(k)
    if W.Stay(k) then return nil end
    local ua = ns.AL[Row(k)]
    return type(ua) == "string" and ua ~= "" and ua or nil
end

function W.English(k) return orig[k] end

-- One English text -> ours; a second pair from Static.lua (its formatted English -> our built line).
-- Ours -> English too (W.Back, Redraw.lua): ours of two different English gives nothing (lesson 23).
local back = {}
local function Pair(en, ua)
    if type(en) ~= "string" or en == "" then return end
    local had = rev[en]
    if had == nil then rev[en] = ua or false
    elseif had ~= ua then rev[en] = false end
    if type(ua) == "string" and ua ~= "" then
        local b = back[ua]
        if b == nil then back[ua] = en elseif b ~= en then back[ua] = false end
    end
end

function W.Back(ua)
    local en = type(ua) == "string" and back[ua]
    return en or nil
end
W.Pair = Pair

-- Lines it glues from two keys with a space at its load (the Buff/Debuff icon type's name where auras are secret:
-- "<type> (combat restricted)"): the pair whole, only when both are ours (lesson 6).
local GLUE = { { "ICONMENU_BUFFDEBUFF", "ICONMENU_BUFFDEBUFF_RESTRICTED" } }

-- Parts of a line it glues in code (ICONMENU_BUFF - DURATION, Copies.lua): a STAY key's English does not count there.
-- A STAY key (a text layout's default name, TEXTLAYOUTS_DEFAULTS_DURATION) is kept English as a whole text it
-- saves or compares (lesson 14); inside a glued line the same English is only a word, so it took the line English with it (lesson 6
-- again, 2026-12-10). Two keys of other kinds with two words still give nothing.
local part = {}        -- English -> ours, or false
local function PartPair(en, ua)
    if type(en) ~= "string" or en == "" then return end
    local had = part[en]
    if had == nil then part[en] = ua or false elseif had ~= ua then part[en] = false end
end

-- Templates whose only slots are numbers (TOOLTIPSCAN2), formatted in code and glued as a part: the
-- English with each number as %d -> ours. Only one with no other % code and no other digit, in English and ours.
local num = {}
local function Numbered(k, en, ua)
    if type(ua) ~= "string" or not en:find("%d", 1, true) then return end
    local sort = ns.SORT[Row(k)]
    if type(sort) == "string" and sort:find("[^v]") then return end
    local eb, n = en:gsub("%%d", "")
    local ub, m = ua:gsub("%%d", "")
    if n ~= m or n > 4 or eb:find("[%%%d]") or ub:find("[%%%d]") then return end
    local had = num[en]
    if had == nil then num[en] = ua elseif had ~= ua then num[en] = false end
end

local built = false
local function Learn(L)
    for k, v in pairs(L) do
        if type(k) == "string" and type(v) == "string" and orig[k] == nil then
            local ua = ns.AL[Row(k)]
            if v ~= ua then orig[k] = v end
        end
    end
    if built then return end
    built = true
    for k, en in pairs(orig) do
        if W.Stay(k) or EnglishSlot(k) then Pair(en, false)
        elseif not (ns.Static and ns.Static.Owns(k)) then
            local ua = W.Ours(k)
            Pair(en, ua)
            PartPair(en, ua)
            Numbered(k, en, ua)
        end
    end
    for _, g in ipairs(GLUE) do
        local a, b, ua, ub = orig[g[1]], orig[g[2]], W.Ours(g[1]), W.Ours(g[2])
        if a and b and ua and ub then Pair(a .. " " .. b, ua .. " " .. ub) end
    end
end

-- Ours for one English text TellMeWhen copied at load (exact, whole), or nil.
function W.Translate(en)
    local ua = type(en) == "string" and rev[en]
    return ua or nil
end

-- A filled number template ("... #1"): ours with the same numbers, or nil.
function W.Number(en)
    if type(en) ~= "string" or #en > 200 or not en:find("%d") then return nil end
    local shape, n = en:gsub("%d+", "%%d")
    local ua = n <= 4 and num[shape]
    if not ua then return nil end
    local nums = {}
    for d in en:gmatch("%d+") do nums[#nums + 1] = tonumber(d) end
    local ok, out = pcall(string.format, ua, (table.unpack or unpack)(nums))
    return ok and out or nil
end

-- Ours for one part of a line it glued in code: exact, a STAY key's English not counted, or a number template.
function W.Part(en)
    if type(en) ~= "string" then return nil end
    return rev[en] or part[en] or W.Number(en) or nil
end

function W.Apply()
    local L = W.Locale()
    if not L then return end
    Learn(L)
    for k, en in pairs(orig) do
        if not Skip(k) then
            local ua = W.Ours(k)
            if ua and rawget(L, k) == en then
                rawset(L, k, ua)
                live[k] = true
            end
        end
    end
end

function W.Restore()
    local L = W.Locale()
    if not L then return end
    for k in pairs(live) do
        if rawget(L, k) == W.Ours(k) then rawset(L, k, orig[k]) end
        live[k] = nil
    end
end

-- Texts of ours in its locale table now.
function W.Count()
    local n = 0
    for _ in pairs(live) do n = n + 1 end
    return n
end
