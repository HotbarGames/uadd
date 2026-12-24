-- UADD - Wuber: our words in Wuber's own word table, and its functions that fill a line with values.
--
-- Wuber reads every text as W.L["English"], W.LC(context, "English"), W.Lf(key, ...) or W.Plural(n, one, many, ...).
-- Nothing is written into W.L: its missing-key answer becomes ours, so one flag (ns.Wanted) switches all of it, and
-- ns.InEnglish(fn) makes a text in English in the middle of a Ukrainian screen. Locale.Use("ruRU", an empty pack) is
-- only the inner code for the grammar: the 2-4 form, 1,5, short dates; no Russian word is loaded.
--
-- No half lines: with a value that is an English text (one of Wuber's keys, a place with no Ukrainian name, words in
-- small letters) the whole line stays English. The data does not say what a slot holds, so the value itself is asked.
-- A block's reason is such a text: ours whole when Wuber wrote it, the whole line English when a player typed it.

local _, ns = ...
local U = UADD

local type, pcall, select, find, gsub, match = type, pcall, select, string.find, string.gsub, string.match
local unpack = unpack
local T = ns.T or {}
ns.T = T
local state = ns.state
local Cyr = ns.Cyr
local FREE = "безкоштовно"               -- W.Money(0) is the bare word "free", in sent lines too: only the slot is ours
ns.FREE = FREE
local REASON = { ["%s is blocked (%s). Click to undo."] = 2, ["Blocked: %s"] = 1 }     -- which slot holds the reason

-- English texts Wuber read for which we have none: in a slot they keep the line English.
local missed, missedN = {}, 0
-- The same words in both languages, and the line that is saved as it is: fine in a slot.
local SAME = {}
for _, w in ipairs({ "", "Wuber", "WUBER", "Eats", "OpenMap", "CurseForge", "Discord", "PvE", "PvP", "RP", "OK", "GG",
    "Thank you, {driver}! o/" }) do SAME[w] = true end

local function Miss(text)
    if missed[text] or SAME[text] or not find(text, "%a") or Cyr(text) then return end
    missedN = missedN + 1
    if missedN > 3000 then missed, missedN = {}, 1 end
    missed[text] = true
end
ns.MissedWord = Miss                     -- Names.lua: a place without a Ukrainian name

local function Ours(key, en)
    local uk = T[key]
    if type(uk) == "string" then return uk end
    return ns.GameWord and ns.GameWord(key, en) or nil
end

-- ── One text ──────────────────────────────────────────────────────────────────────────────────

local function Answer(key, en)
    if not state.on or state.deep > 0 or type(key) ~= "string" then return nil end
    local uk = Ours(key, en)
    if state.held then
        if uk then ns.ReadHeld(en, uk) end
        return nil
    end
    if uk then ns.Read(uk, en) else Miss(en) end
    return uk
end

local function Index(_, key)
    local ok, uk = pcall(Answer, key, key)
    if ok then return uk or key end
    ns.Fail(uk)
    return key
end

local function LC(_, context, text)
    if type(context) ~= "string" or type(text) ~= "string" then return false end
    local uk = Answer(context .. ": " .. text, text)
    return uk ~= nil, uk
end

-- ── Filled lines ──────────────────────────────────────────────────────────────────────────────

local Fmt                                -- Wuber's own W.Format
function ns.Fill(fmt, ...) return Fmt(fmt, ...) end

local function Fill(fmt, ...)
    local ok, text = pcall(Fmt, fmt, ...)
    if not ok or type(text) ~= "string" then return nil end
    if text == fmt and find(fmt, "%%%d+%$") then return nil end   -- a slot it had no value for: Wuber gives the format
    return text
end

local function KeywordOf()
    local DR = ns.W and ns.W.Drive
    return type(DR) == "table" and type(DR.Keyword) == "function" and DR.Keyword() or "summon"
end

-- The value for our line, or nil: it is English text, so the line stays English.
local function Value(a)
    if type(a) ~= "string" or Cyr(a) then return a end
    if a == "free" then return FREE end
    local open, close = match(a, "^(|c%x%x%x%x%x%x%x%x)free(|r)$")
    if open then return open .. FREE .. close end
    if SAME[a] or not find(a, "%a") then return a end
    local name, isName = nil, false
    if ns.NameOf then name, isName = ns.NameOf(a) end     -- a place or an item: its name, or the line stays English
    if isName then return name end
    if missed[a] or T[a] then return nil end
    if (find(a, "^%l%l") or find(a, "^%d[%d%s%.,:]*%l%l%l")) and a ~= KeywordOf() then return nil end
    return a
end

-- The English line when a value is Ukrainian (a word read earlier and kept by Wuber); nil: no such value.
local function Turned(en, n, ...)
    local args
    for i = 1, n do
        local a = select(i, ...)
        if type(a) == "string" and Cyr(a) then
            args = args or { ... }
            local v, named = ns.NameSlot(en, i, a, (...))     -- a player may be called like a word of ours
            args[i] = named and v or ns.English(a, nil, true) or a
        end
    end
    if not args then return nil end
    return Fill(en, unpack(args, 1, n))
end

-- Our line of the format uk (en: its English), or nil and why.
local function Line(uk, en, n, ...)
    if not uk then return nil, "no words" end
    local args
    for i = 1, n do
        local a = select(i, ...)
        local v
        if REASON[en] == i then v = ns.Reason(a) end
        if v == nil then v = Value(a) end
        if v == nil and a ~= nil then return nil, "slot " .. i end
        if v ~= a then
            args = args or { ... }
            args[i] = v
        end
    end
    local text
    if args then text = Fill(uk, unpack(args, 1, n)) else text = Fill(uk, ...) end
    if not text then return nil, "format" end
    ns.Made(text, en, n, ...)
    return text
end

-- handled, text for a filled line; not handled: Wuber's own function makes the English one.
local function Filled(uk, en, ...)
    local n = select("#", ...)
    local wanted = ns.Wanted()
    if wanted then
        local text, why = Line(uk, en, n, ...)
        if text then return true, text end
        if uk then pcall(U.Lost, "wub", en, why) end
    end
    local text = Turned(en, n, ...)
    if not text and wanted then text = Fill(en, ...) end   -- Wuber's own would read our words again
    return text ~= nil, text
end

local function Lf(orig, key, ...)
    if type(key) ~= "string" then return false end
    local uk = T[key]
    if not uk and ns.Wanted() then Miss(key) end
    local done, text = Filled(uk, key, ...)
    if uk and state.on and state.held and state.deep == 0 then
        if not done then done, text = true, orig(key, ...) end
        ns.MadeHeld(text, "Lf", 2, select("#", ...) + 1, key, ...)
    end
    return done, text
end

local function Plural(_, n, one, many, ...)
    if type(one) ~= "string" or type(many) ~= "string" then return false end
    local en = n == 1 and one or many
    local form = ns.W.Locale.PluralForm(n, "ruRU")
    local uk = T[form == "one" and one or form == "few" and "plural few: " .. many or many]
    local done, text = Filled(uk, en, n, ...)
    if not done then                     -- Wuber's own takes the form of the inner language, not the English one
        text = Fill(en, n, ...)
        done = text ~= nil
    end
    if done and uk and state.on and state.held and state.deep == 0 then
        ns.MadeHeld(text, "Plural", 4, select("#", ...) + 3, n, one, many, ...)
    end
    return done, text
end

-- W.Format(W.LC(context, text), ...): the format is already ours, or already English.
local function Format(_, fmt, ...)
    if type(fmt) ~= "string" then return false end
    local n = select("#", ...)
    if not Cyr(fmt) then
        -- "%d %s" says nothing by itself: the same format for both languages
        if ns.Wanted() and not find((gsub(fmt, "%%[%d%$%.]*%a", "")), "%a") then return Filled(fmt, fmt, ...) end
        local text = Turned(fmt, n, ...)
        return text ~= nil, text
    end
    local en = ns.English(fmt)
    if not en then return false end
    if ns.Wanted() then return Filled(fmt, en, ...) end
    local text = Turned(en, n, ...) or Fill(en, ...)
    return text ~= nil, text
end

-- ── The inner language's own answers, English inside ns.InEnglish ─────────────────────────────

local function Active() return state.deep > 0, false end
local function ShortDate() return state.deep > 0, nil end
local function Decimal(orig, text)
    if state.deep > 0 then return true, text end
    local out = orig(text)
    if out ~= text and type(out) == "string" then ns.Same(out, text) end
    return true, out
end

-- ── In and out ────────────────────────────────────────────────────────────────────────────────

-- Wuber writes these three names for the game's key bindings list from its words. That list is the game's page in the
-- game's font, so they stay English.
local BINDINGS = { "BINDING_HEADER_WUBER", "BINDING_NAME_WUBER_TOGGLE", "BINDING_NAME_CLICK WuberDriveButton:LeftButton" }
local bindings
local function NoPack() end

local function Use(code)
    if not bindings then
        bindings = {}
        for i, name in ipairs(BINDINGS) do bindings[i] = _G[name] end
    end
    local ok, err = pcall(ns.W.Locale.Use, code, code ~= "enUS" and NoPack or nil)
    for i, name in ipairs(BINDINGS) do
        if type(bindings[i]) == "string" and _G[name] ~= bindings[i] then _G[name] = bindings[i] end
    end
    if not ok then ns.Fail(err) end
    return ok
end

local meta, indexWas

-- true: Wuber has everything this file needs, in the shape it knows.
function ns.WordsFit(W)
    local L, Loc = W.L, W.Locale
    if type(L) ~= "table" or type(Loc) ~= "table" then return false end
    for _, name in ipairs({ "LC", "Lf", "Plural", "Format" }) do
        if type(W[name]) ~= "function" then return false end
    end
    for _, name in ipairs({ "Use", "PluralForm", "Active", "Code" }) do
        if type(Loc[name]) ~= "function" then return false end
    end
    local m = getmetatable(L)
    return type(m) == "table" and type(m.__index) == "function"
end

-- Our words in. ns.state.on must be true already. false: something failed (Module.lua takes all of it out again).
function ns.WordsIn()
    local W = ns.W
    Fmt = ns.Orig(W, "Format")
    meta = getmetatable(W.L)
    if meta.__index ~= Index then indexWas, meta.__index = meta.__index, Index end
    ns.Field(W, "LC", LC)
    ns.Field(W, "Lf", Lf)
    ns.Field(W, "Plural", Plural)
    ns.Field(W, "Format", Format)
    ns.Field(W.Locale, "Active", Active)
    ns.Field(W.Locale, "ShortDate", ShortDate)
    ns.Field(W.Locale, "Decimal", Decimal)
    return Use(ns.Wanted() and "ruRU" or "enUS")
end

-- The flag changed (held or not): Wuber's kept word lists are read again.
function ns.WordsAgain() return Use(ns.Wanted() and "ruRU" or "enUS") end

-- Our words out: the lists in English, then the table's own answer back. The fields: ns.FieldsBack (Module.lua).
function ns.WordsOut()
    Use("enUS")
    if meta and meta.__index == Index then meta.__index = indexWas end
    local Loc = ns.W.Locale
    local packs = type(Loc.Packs) == "function" and Loc.Packs()
    if type(packs) == "table" and packs.ruRU == NoPack then packs.ruRU = nil end
    missed, missedN = {}, 0
end

-- fn(...) in full English: Wuber's kept word lists too (a report the player copies out). Rare: it reads them twice.
function ns.InFullEnglish(fn, ...)
    if not ns.Wanted() then return ns.InEnglish(fn, ...) end
    local n, args = select("#", ...), { ... }
    local ok, a = pcall(ns.InEnglish, function()
        Use("enUS")
        return fn(unpack(args, 1, n))
    end)
    Use("ruRU")
    if not ok then error(a, 0) end
    return a
end

-- For the checks and for U.MissedModule.
function ns.Knows(text) return T[text] ~= nil end
function ns.IsMissed(text) return missed[text] == true end
