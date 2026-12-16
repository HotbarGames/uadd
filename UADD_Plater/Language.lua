-- UADD - Plater: «Українська» in Plater's own language list (the dropdown at the top right of its options window;
-- lesson 101).
--
-- Plater makes that list with its framework (DetailsFramework.Language.CreateLanguageSelector) when its options
-- window is built, on the first open. The list's rows come from a function the dropdown asks at each open and each
-- pick (its `func`); we put ours over it on that one dropdown: its rows as they are (each pick of theirs first tells
-- us "another language"), then ours at the end, our name in our Cyrillic file (else "Ukrainian"). Its rows have no
-- flags or icons, so ours has none either.
--
-- Picking ours: our choice saved in OUR data (UADD_DB.modules.pl.choice = "uk"), the module on; if Plater is not on
-- its English, its own language call sets it (its own callback saves "enUS", a code it knows). Picking any other row
-- (its English too): choice "other", ours out first, then its own pick. Nothing saved (a first install): ours. Plater
-- reads its saved language at its load, so the choice holds across /reload; a language of its own seen (its pick,
-- a profile) is the player's pick of another language (Check). Only its own code writes its saved language.
-- A pick in combat: our part at once; our redraw of its dropdown waits for the fight's end (lesson 36).
-- The list stays ours while the module is off or another language is picked: that is how ours is picked again.

local _, ns = ...
local U = UADD

local G = {}
ns.Lang = G

local TARGET = "Plater"
G.VALUE = "uadd-ukUA"                 -- our row's value: never handed to Plater
G.NAME = "Українська"
G.EN_NAME = "Ukrainian"               -- our name when no Cyrillic font takes (never boxes)

local lists = setmetatable({}, { __mode = "k" })   -- its dropdown object -> its own row function under ours
local pressing = false                              -- we call its language function ourselves
local redrawWait = false

local function DFL()
    local DF = rawget(_G, "DetailsFramework")
    local L = type(DF) == "table" and rawget(DF, "Language")
    return type(L) == "table" and L or nil
end

local function Name()
    local path = U.CyrFontPath and U.CyrFontPath()
    if path then return G.NAME, path end
    return G.EN_NAME, nil
end

-- Ours in use: the module on (its On has Plater on English and no other language picked).
function G.Ours() return ns.On and ns.On() == true end

-- Plater on a language of its own (sure: a code it is set to, not English): the player's pick of another.
function G.Check()
    local db = ns.db
    if pressing or not db or db.choice == "other" or not U.EnglishClient then return end
    local lang = ns.PlaterLanguage and ns.PlaterLanguage()
    if type(lang) == "string" and lang ~= "enUS" and lang ~= "enGB" then db.choice = "other" end
end

-- Our name on its dropdown's label in our font. Its Selected sets the label's text, then its file by hand: the
-- language's font when the language changed since the label's last pick (it beats our row's font), so «Українська»
-- can sit in a Latin file (a pick of ours right after Plater's language changed, in combat too). Our object does not
-- take over a file set by hand, then our file by hand (lesson 44); read back, else the English name (never boxes).
-- Another row picked: its Selected sets that row's font itself, so its own font is back with its text.
local function Fix(m, opt)
    local lbl = rawget(m, "label")
    if type(lbl) ~= "table" or not lbl.GetText then return end
    local mine = type(opt) == "table" and rawget(opt, "value") == G.VALUE
    if not (mine or lbl:GetText() == G.NAME) or U.IsCyrFont((lbl:GetFont())) then return end   -- cheap test first
    if lbl:GetText() ~= G.NAME and lbl:GetText() ~= G.EN_NAME then lbl:SetText(G.NAME) end     -- (its cut of a long name)
    if lbl:GetText() ~= G.NAME then return end                                                 -- "Ukrainian": its font
    local was = U.SaveFont(lbl)
    local ok, took, tried = pcall(U.CyrOnLocked, lbl)
    if not (ok and took) then ok, took = pcall(U.CyrOnOwn, lbl, was, tried) end
    if not (ok and took and U.IsCyrFont((lbl:GetFont()))) then lbl:SetText(G.EN_NAME) end
end

-- Its dropdown's shown pick: ours while ours is in use, else its own language; our name read back.
local function Show(m)
    if G.Ours() then
        pcall(m.Select, m, G.VALUE)
        Fix(m)
    else
        local lang = ns.PlaterLanguage and ns.PlaterLanguage()
        if type(lang) == "string" then pcall(m.Select, m, lang) end
    end
end

function G.Redraw()
    if type(InCombatLockdown) == "function" and InCombatLockdown() then
        if not redrawWait then
            redrawWait = true
            U.AfterCombat(function() redrawWait = false U.SafeCall(G.Redraw) end)
        end
        return
    end
    for m in pairs(lists) do Show(m) end
end

local function Pick()
    local db = ns.db
    if not db then return end
    db.enabled = true
    db.choice = "uk"
    local L = DFL()
    if ns.PlaterLanguage() ~= "enUS" and L and type(rawget(L, "SetCurrentLanguage")) == "function" then
        pressing = true                              -- its own language call; its callback saves its English
        local ok, err = pcall(L.SetCurrentLanguage, TARGET, "enUS")
        pressing = false
        if not ok then pcall(U.ReportError, tostring(err)) end
    end
    if ns.Language then U.SafeCall(ns.Language) end
    if ns.Begin then U.SafeCall(ns.Begin) end
    G.Redraw()
end

local function Other()
    local db = ns.db
    if not db or pressing then return end
    local was = G.Ours()
    db.choice = "other"                              -- before its pick, so ours is gone and its language whole
    if was and ns.End then U.SafeCall(ns.End) end
end

-- Its rows as we know them: each a table with a string value, one of them its English, none a Ukrainian of its own.
local function Known(t)
    if type(t) ~= "table" or #t < 2 then return false end
    local en = false
    for _, o in ipairs(t) do
        if type(o) ~= "table" or type(rawget(o, "value")) ~= "string" then return false end
        if o.value == "enUS" then en = true end
        if o.value == "ukUA" or o.value == G.VALUE then return false end
    end
    return en
end

local function Rows(theirs, ...)
    local t = theirs(...)
    if not Known(t) then return t end
    local out = {}
    for i, o in ipairs(t) do
        local c = {}
        for k, x in pairs(o) do c[k] = x end
        local click = rawget(o, "onclick")
        if type(click) == "function" then
            c.onclick = function(...)
                pcall(Other)
                return click(...)
            end
        end
        out[i] = c
    end
    local name, font = Name()
    out[#out + 1] = { value = G.VALUE, label = name, font = font,
        onclick = function() local ok, err = pcall(Pick) if not ok then pcall(U.ReportError, tostring(err)) end end }
    return out
end

local function Adopt(m)
    if lists[m] then return end
    local theirs = rawget(m, "func")
    if type(theirs) ~= "function" or type(m.Select) ~= "function" then return end
    lists[m] = theirs
    m.func = function(...) return Rows(theirs, ...) end
    -- each Selected of its (a row's click, its Select, its timer): our name in our font at once, also in combat
    -- (putting our font on a Cyrillic text never waits: lesson 36 again); on this one object only
    if type(m.Selected) == "function" then
        pcall(hooksecurefunc, m, "Selected", function(self, opt) U.SafeCall(Fix, self, opt) end)
    end
    Show(m)
end

-- Plater's language list just made: its dropdown object is the newest frame of the parent that holds one with
-- Plater's id and the framework's language label (its own fields).
local function Made(addonId, parent)
    if addonId ~= TARGET or type(parent) ~= "table" then return end
    local found
    for _, kid in ipairs(U.Children(parent)) do
        local m = rawget(kid, "MyObject")
        if type(m) == "table" and rawget(m, "FixedValue") == TARGET and rawget(m, "languageLabel") ~= nil then
            found = m
        end
    end
    if found then Adopt(found) end
end

local hooked = false
function G.Install()
    G.Check()
    if hooked then return end
    local L = DFL()
    if not L or type(rawget(L, "CreateLanguageSelector")) ~= "function" then return end
    hooked = true
    hooksecurefunc(L, "CreateLanguageSelector", function(addonId, parent)
        if addonId ~= TARGET then return end         -- another addon's list (cheap first)
        U.SafeCall(Made, addonId, parent)
    end)
end

function G.Lists() return lists end              -- for the harness
