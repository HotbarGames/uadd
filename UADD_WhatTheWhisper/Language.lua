-- UADD - WhatTheWhisper: «Українська» in WhatTheWhisper's own language list (its settings, the Language row).
--
-- Its list is a dropdown its settings window fills from Options.LocaleOptions() each time it builds its page, and
-- shows the value Options.Get gives for the row's path; a pick goes through Options.Set (lesson 101: the list made
-- when the page is, never kept). Ours is one more option there, named in our Cyrillic font (its options carry a
-- font file each, as its Korean and Chinese do); "Ukrainian" when no Cyrillic file opens. Its rows have no flags
-- or icons (only a tick on the one in use), so ours has none either.
--   * Ours picked: its own Options.Set puts English in (a language it knows), our module on. Our choice is saved
--     in UADD_DB.modules.wtw.choice: nil (never picked: ours, as on a first install), "uk" or "other".
--   * Another picked (its English, its auto choice, any language): choice "other", the module steps aside and that
--     language is whole, also its English.
--   * Its saved language is only ever one of its own values: our row's value (TAG) never reaches its Set.
--   * The three wraps go on once, while the module is on (lesson 37), and stay for the session (lesson 85: one
--     function under ours, never taken again); off, each passes its call through as it was, but the list keeps
--     our row, and picking it turns the module on again (as Mastercraft's).
--   * A pick in combat: our choice at once, its own Set runs as it would; the redraw waits (Module.lua, lesson 36).
-- Any error in our part: its own call runs as it was, a pick of ours falls back to its English.

local _, ns = ...
local U = UADD
local L = {}
ns.Lang = L

L.PATH = "appearance.locale"
L.TAG = "ukUA"                   -- our row's value: never written into its settings
L.NAME = "Українська"
L.EN_NAME = "Ukrainian"           -- the row's name when no Cyrillic font opens (never boxes)

local wrapped, inside = false, false

-- Ours is wanted (not "other"): a first install too.
function L.Mine()
    local db = ns.db
    return not (db and db.choice == "other")
end

-- Ours is the language in force in it now: the list shows our row as the one in use.
local function Shown()
    return ns.On() and L.Mine() and ns.Swap.Active() == "enUS"
end

-- Our row, as its own rows: { value, label, font }. The font file is read back (U.CyrFontPath sets it on a probe
-- and reads it again); no file that is ours: the English name, in its own font.
function L.Row()
    local ok, path = pcall(U.CyrFontPath)
    if ok and path and U.IsCyrFont(path) then return { value = L.TAG, label = L.NAME, font = path } end
    return { value = L.TAG, label = L.EN_NAME }
end

-- Its list with ours at the end: only a list we know (an English row, none of ours, no Ukrainian of its own).
local function AddRow(out)
    if type(out) ~= "table" then return end
    local en = false
    for _, o in ipairs(out) do
        if type(o) ~= "table" then return end
        if o.value == L.TAG or o.value == "ukUA" or o.value == "ukUK" then return end
        if o.value == "enUS" then en = true end
    end
    if en then out[#out + 1] = L.Row() end
end

local function Redo()
    if ns.On() and ns.Sync then ns.Sync() end
end

-- Ours picked: on, choice "uk", its English through its own Set (its own redraw when it changes), then ours.
local function Pick(set)
    local db = ns.db
    if not db then return set(L.PATH, "enUS") end
    local was = db.enabled
    db.enabled, db.choice = true, "uk"
    local ok, err = pcall(set, L.PATH, "enUS")
    if not was and ns.Begin then ns.Begin() else Redo() end
    if not ok then error(err, 0) end
end

-- Another picked: choice "other" before its Set, so its redraw (Module.lua AfterApply) takes ours out.
local function Other(set, value, ...)
    if ns.db then ns.db.choice = "other" end
    set(L.PATH, value, ...)
    Redo()
end

-- Its Options table: three wraps, once a session.
function L.Install()
    if wrapped or not ns.On() then return end
    local a = ns.Swap.Addon()
    local O = a and a.Options
    if type(O) ~= "table" then return end
    local get, set, list = rawget(O, "Get"), rawget(O, "Set"), rawget(O, "LocaleOptions")
    if type(get) ~= "function" or type(set) ~= "function" or type(list) ~= "function" then return end
    wrapped = true
    O.LocaleOptions = function(...)
        local out = list(...)
        pcall(AddRow, out)
        return out
    end
    O.Get = function(path, ...)
        local v = get(path, ...)
        if path ~= L.PATH or inside then return v end
        inside = true
        local ok, yes = pcall(Shown)
        inside = false
        if ok and yes then return L.TAG end
        return v
    end
    O.Set = function(path, value, ...)
        if path ~= L.PATH or inside then return set(path, value == L.TAG and "enUS" or value, ...) end
        inside = true
        local ok, err
        if value == L.TAG then ok, err = pcall(Pick, set) else ok, err = pcall(Other, set, value, ...) end
        inside = false
        if not ok then
            pcall(U.ReportError, tostring(err))
            if value == L.TAG and get(L.PATH) ~= "enUS" then return set(L.PATH, "enUS") end
        end
    end
end

function L.Wrapped() return wrapped end     -- for the checks
