-- UADD - Questie: «Українська» in Questie's own language list (its settings, Advanced, "Select UI Locale";
-- lesson 101), kept in step with our module.
--
-- Questie lists our language itself: its list reads QUESTIE_LOCALES_OVERRIDE.localeName each time it opens
-- (NativeOptionsAdvanced.lua _GetLanguages), and its "Automatic" is ours while that global is set. A change of
-- language asks for a /reload (its popup QUESTIE_LOCALE_CHANGE_CONFIRM_NATIVE); one that keeps the language in
-- force is applied at once. Its rows have no flags or icons, so ours has none either.
--   * Ours picked: our module on, choice "uk" in UADD_DB.modules.questie.choice, and its own setter gets its
--     English (a language it knows: its saved language is never ours). At load our wrap of l10n.InitializeUILocale
--     (QuestieInit.lua Stage 1) makes ours the one in force; the list then shows ours.
--   * "Automatic" picked: its own value, ours while our row is there: choice "uk".
--   * Another picked: choice "other"; after its /reload the module stands aside (Module.lua, state "aside"): that
--     language whole, only our row's name in our font (HeaderFont / ControlFont touch Cyrillic texts only).
--   * Choice nil (first install): ours, unless its saved settings name a language picked before.
--   * The wraps go on once at load while the module is on (lesson 37) and stay for the session (lesson 85).
--     After "/uadd questie off" they pass its calls through; picking ours turns the module on, for the /reload.
--   * A pick in combat: only our saved data changes here; its popup and /reload are its own.
-- Any error in our part: its own call runs as it was.

local _, ns = ...
local U = UADD
local Lc = ns.Locale
local G = {}
ns.Lang = G

G.KEY = "locale_dropdown"
G.DIALOG = "QUESTIE_LOCALE_CHANGE_CONFIRM_NATIVE"
G.EN_NAME = "Ukrainian"           -- our row's name when no Cyrillic font opens (never boxes)

local db, pick
local asked, wrapped = false, false

local function Say(msg) U.Print("Questie: " .. msg) end

local function Global()
    local ok, g = pcall(function() return Questie.db.global end)
    return ok and type(g) == "table" and g or nil
end

local function Module(name)
    local ok, mod = pcall(function() return QuestieLoader:ImportModule(name) end)
    return ok and type(mod) == "table" and mod or nil
end

-- Ours is wanted (not "other"): a first install too.
function G.Mine()
    return not (db and db.choice == "other")
end

-- Ours is the language in force now, with the module on.
local function InForce()
    return Lc.state == "on" and G.Mine() and Lc.IsActive()
end

-- Our row's name: in Cyrillic only while ours puts our font on it (HeaderFont / ControlFont: not after
-- "/uadd questie off"; in combat too, ControlFont puts ours on at once) and our font opens (U.CyrFontPath sets it
-- on a probe and reads it back). Else the plain name: never boxes.
function G.Name()
    local HF = ns.HeaderFont
    if not (HF and HF.Active()) then return G.EN_NAME end
    local ok, path = pcall(U.CyrFontPath)
    if ok and path and U.IsCyrFont(path) then return Lc.LOCALE_NAME end
    return G.EN_NAME
end

local function Named()
    local o = QUESTIE_LOCALES_OVERRIDE
    if type(o) ~= "table" or o ~= Lc.override then return end
    o.localeName = G.EN_NAME                -- an error below leaves the plain name, never Cyrillic in its font
    o.localeName = G.Name()
end

-- "auto" is ours while our row is in its list.
local function Ours(lang) return lang == Lc.LOCALE or lang == "auto" end

local function Took(lang)
    if not db then return end
    if Ours(lang) then
        db.enabled, db.choice = true, "uk"
    else
        db.choice = "other"
    end
end

-- After its setter: no popup asked means it applied the pick at once (or had nothing to change): taken now. Ours
-- taken while the module is not on needs the /reload that starts it.
local function After(lang)
    if asked then return end
    Took(lang)
    pick = nil
    if Ours(lang) and Lc.state ~= "on" then Say("введіть /reload, щоб Questie заговорив українською.") end
end

-- Its list's row: our name read anew at each open, ours shown as the one in use while in force, a pick noted.
local function WrapItem(item)
    if type(item) ~= "table" or item.uaddWrapped then return end
    item.uaddWrapped = true
    local options, get, set = item.options, item.get, item.set
    if type(options) == "function" then
        item.options = function(...)
            pcall(Named)
            return options(...)
        end
    end
    if type(get) == "function" then
        item.get = function(...)
            local ok, yes = pcall(InForce)
            if ok and yes then return Lc.LOCALE end
            return get(...)
        end
    end
    if type(set) ~= "function" then return end
    item.set = function(lang, ...)
        local mine = lang == Lc.LOCALE
        local ok0, yes = pcall(InForce)
        if mine and ok0 and yes then return Took(lang) end
        pick, asked = lang, false
        local ok, err = pcall(set, mine and "enUS" or lang, ...)
        pcall(After, lang)
        if not ok then error(err, 0) end
    end
end

local function Wrap()
    if wrapped then return end
    wrapped = true
    local E = Module("QuestieOptionsEngine")
    local tab = E and type(E.tabs) == "table" and E.tabs.advanced
    if type(tab) == "table" and type(tab.Initialize) == "function" then
        local init = tab.Initialize
        tab.Initialize = function(...)
            local data = init(...)
            pcall(function() WrapItem(data.items[G.KEY]) end)
            return data
        end
    end
    local P = Module("QuestiePopup")
    local D = P and type(P.Dialogs) == "table" and P.Dialogs[G.DIALOG]
    if type(D) == "table" and type(D.OnAccept) == "function" and type(P.Show) == "function" then
        local show, accept, cancel = P.Show, D.OnAccept, D.OnCancel
        P.Show = function(key, ...)
            if key == G.DIALOG then asked = true end
            return show(key, ...)
        end
        D.OnAccept = function(...)
            pcall(G.Accepted)
            return accept(...)
        end
        if type(cancel) == "function" then
            D.OnCancel = function(...)
                pick = nil
                return cancel(...)
            end
        end
    end
    local l10n = Module("l10n")
    if l10n and type(l10n.InitializeUILocale) == "function" then
        local initUI = l10n.InitializeUILocale
        l10n.InitializeUILocale = function(...)
            initUI(...)
            if Lc.state == "on" and G.Mine() then pcall(l10n.SetUILocale, l10n, Lc.LOCALE) end
        end
    end
end

-- Its popup's "yes": the pick it confirms is ours to note before its reload.
function G.Accepted()
    if pick ~= nil then Took(pick) end
    pick = nil
end

-- At our ADDON_LOADED, the override set (Locale.lua): our choice, the wraps, our row's name. Returns true when
-- another language is picked: the module stands aside (Module.lua). Its saved settings are only read.
local function Start(d, HF, T)
    db = d
    local g = Global()
    local diff, lang = g and g.questieLocaleDiff, g and g.questieLocale
    if diff and lang == Lc.LOCALE then
        db.choice = "uk"                    -- ours, picked in its list under an older UADD
    elseif diff and db.choice == nil then
        db.choice = "other"                 -- first time: a language picked in its list before stands
    elseif not diff and db.choice == "other" then
        db.choice = "uk"                    -- "Automatic", picked while we were not there: ours
    end
    Named()
    Wrap()
    if G.Mine() then return false end
    Lc.state = "aside"
    if HF then U.SafeCall(HF.Start) end
    pcall(function()
        Questie.API.RegisterOnReady(function()
            U.SafeCall(T.RestoreFonts, db)
            if HF and Lc.state == "aside" then U.SafeCall(HF.Scan) end
        end)
    end)
    return true
end

function G.Aside(d)
    local ok, aside = pcall(Start, d, ns.HeaderFont, ns.Tracker)
    return ok and aside == true
end

-- "/uadd questie on": ours wanted again (our choice wins over its saved language at load).
function G.Want()
    if db then db.choice = "uk" end
end

-- "/uadd questie off" while aside: our row's font off; the row leaves its list at the /reload.
function G.Off()
    if ns.HeaderFont then U.SafeCall(ns.HeaderFont.Stop) end
    Lc.state = "off"
    Say("вимкнено. Після /reload української в списку мов Questie не буде.")
end

function G.Status()
    return "Questie показує іншу мову, вибрану в його налаштуваннях (українська там зветься «" .. Lc.LOCALE_NAME .. "»)"
end
