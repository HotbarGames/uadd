-- UADD - Plater: start-up, on and off, the status line and "/uadd pl ...".
--
-- Words.lua knows ours by the hash of each English text. Where they show:
--   * its windows: Screen.lua (the core walker, U.Walk);
--   * its own tooltips and menus (the framework's cooltip): Cooltip.lua (a second walker, only for Plater's hosts);
--   * the framework's prompt windows, while they show a Plater message: Prompt.lua (a third walker);
--   * its prints, its game tooltip lines and its popup: Chat.lua (Plater:Msg, U.PrintHook, U.TipLines, U.Popups).
-- Never touched: its nameplates (names, numbers, their fonts) and its hidden scan tooltips.
-- Off, and while the hold key is held: its English everywhere it went in; off gives each text its own font back.
-- Its saved data (PlaterDB, PlaterLanguage), its language table, its option tables and the game's globals are never
-- written, so what it saves, compares or searches stays English. Three function fields are, as hooks: Plater.Msg (a
-- wrap, put back at off while ours is on top: Chat.lua), GameCooltip2.ShowCooltip/ShowSub and the framework's
-- BuildMenuVolatile (hooksecurefunc post-hooks: Cooltip.lua, Screen.lua). Plater has a language picker of its own: the
-- module is ours only while Plater's language is English (read at login and after each change of it; a change made
-- while ours shows gives the English back first). Its list has «Українська» too (Language.lua): picked, Plater's own
-- language call sets its English (its callback saves it). On a client that is not English the module does nothing.
-- No English of Plater is stored here.

local ADDON, ns = ...
local U = UADD
local db
local ready = false
local KEY, TITLE, TARGET = "pl", "Plater", "Plater"
local platerEnglish = true

local function Say(msg) U.Print(TITLE .. ": " .. msg) end

local english = U.EnglishClient == true          -- the core read the client's language once (lesson 84)
local function EnglishClient() return english end

local function Loaded(name)
    local fn = (C_AddOns and C_AddOns.IsAddOnLoaded) or IsAddOnLoaded
    if type(fn) ~= "function" then return false end
    local ok, yes = pcall(fn, name)
    return ok and yes and true or false
end

-- Plater's own language (read only): the framework's answer for it, else its saved pick, else the client's.
local function PlaterLanguage()
    local DF = rawget(_G, "DetailsFramework")
    local L = type(DF) == "table" and rawget(DF, "Language")
    local fn = type(L) == "table" and rawget(L, "GetLanguageIdForAddonId")
    if type(fn) == "function" then
        local ok, lang = pcall(fn, TARGET)
        if ok and type(lang) == "string" and lang ~= "" then return lang end
    end
    local saved = rawget(_G, "PlaterLanguage")
    local lang = type(saved) == "table" and rawget(saved, "language")
    if type(lang) == "string" and lang ~= "" then return lang end
    return "enUS"
end
ns.PlaterLanguage = PlaterLanguage

-- db.choice: «Українська» or another language picked in Plater's own list (Language.lua); nil (never picked) is ours.
function ns.On() return ready and platerEnglish and db ~= nil and db.enabled == true and db.choice ~= "other" and english end
function ns.WordsWanted() return ns.On() and not U.originalShown end

-- Not U.Safe (lesson 19): hooks that also put the English back must run after an off for errors. An error is
-- reported and counted as U.Safe does (5 turn the module off); it never throws.
function ns.Guard(fn)
    return function(...)
        local ok, err = pcall(fn, ...)
        if ok then return end
        err = tostring(err)
        pcall(U.ReportError, err)
        if type(U.Fault) == "function" then pcall(U.Fault, KEY, err) end
    end
end

local Screen, W = ns.Screen, ns.Words
local Chat, Cool, Prompt = ns.Chat, ns.Cooltip, ns.Prompt

local function Sync()
    U.SafeCall(Screen.Sync)
    U.SafeCall(Cool.Sync)
    U.SafeCall(Prompt.Sync)
    U.SafeCall(Chat.Sync)
end
ns.Sync = Sync

-- Begun in combat ("/uadd pl on" in a fight): the walker waits for the fight's end by a 1 s poll (U.AfterCombat).
-- At PLAYER_REGEN_ENABLED it walks at once (lesson 36), so ours shows as the fight ends, not up to a second later.
local waited = false

local function Begin()
    if not ns.On() then return end
    if type(InCombatLockdown) == "function" and InCombatLockdown() then waited = true end
    U.SafeCall(Chat.Install)
    U.SafeCall(Screen.Install)
    U.SafeCall(Cool.Install)
    U.SafeCall(Prompt.Install)
    Sync()
end

-- Off (db.enabled is false by now, or Plater's language is not English): everything of ours out, each text's
-- English first, then its font (lesson 45), also while the key is held (U.FontsForced, lesson 32).
local function Out()
    U.SafeCall(Chat.Remove)
    U.SafeCall(Prompt.Remove)
    U.SafeCall(Cool.Remove)
    U.SafeCall(Screen.Remove)
    W.Forget()
end
local function End()
    if type(U.FontsForced) == "function" then
        local ok, err = pcall(U.FontsForced, Out)
        if not ok then pcall(U.ReportError, tostring(err)) end
    else
        Out()
    end
end
ns.Begin, ns.End = Begin, End

-- Plater's language changed (its picker): ours only while it is English.
local function Language()
    if not ready then return end
    U.SafeCall(ns.Lang.Check)                     -- a language of its own: the player's pick of another
    local now = PlaterLanguage() == "enUS"
    if now == platerEnglish then return end
    platerEnglish = now
    if now then Begin() else End() end
end
ns.Language = Language

local langHooked = false
local function HookLanguage()
    if langHooked or not db or not db.enabled then return end
    local DF = rawget(_G, "DetailsFramework")
    local L = type(DF) == "table" and rawget(DF, "Language")
    if type(L) ~= "table" or type(rawget(L, "SetCurrentLanguage")) ~= "function" then return end
    langHooked = true
    hooksecurefunc(L, "SetCurrentLanguage", function(addonId)
        if addonId ~= TARGET then return end      -- another addon's language: nothing to do (cheap first)
        U.SafeCall(Language)
    end)
end

-- Texts it keeps English on purpose, for U.Missed: a line with no small letters, or one of its profile names.
-- Its other English-on-purpose texts (news, docs, profiling, plates) are on frames no walker of ours asks.
local function Keep(_, plain)
    return type(plain) ~= "string" or not plain:find("%l") or Screen.PlayerLabel(nil, plain)
end

local function Ready()
    if ready or not db or not Loaded(TARGET) then return end
    -- Its language is set at its load from its saved pick; it is known once its saved data is in.
    if type(IsLoggedIn) == "function" and not IsLoggedIn() then return end
    ready = true
    platerEnglish = PlaterLanguage() == "enUS"
    U.SafeCall(ns.Lang.Install)                  -- «Українська» in its own language list (Language.lua)
    U.SafeCall(HookLanguage)
    U.SafeCall(U.MissedModule, KEY, { addon = TARGET, keep = Keep,
        test = function(t) return W.Translate(t) ~= nil end })
    Begin()
end

local frame = CreateFrame("Frame")
frame:RegisterEvent("ADDON_LOADED")
frame:RegisterEvent("PLAYER_LOGIN")
frame:RegisterEvent("PLAYER_REGEN_ENABLED")
frame:SetScript("OnEvent", function(_, event, name)
    if event == "PLAYER_REGEN_ENABLED" then
        if not waited then return end
        waited = false
        if ns.On() then U.SafeCall(Screen.Install) end
    elseif event == "ADDON_LOADED" then
        if name == ADDON then
            db = U.DB(KEY)
            ns.db = db
            if db.enabled == nil then db.enabled = true end
        elseif name ~= TARGET then
            return
        end
        U.SafeCall(Ready)
    else
        U.SafeCall(Ready)
        -- Frames it makes at login: walk again on the next frame.
        if ns.On() and C_Timer and C_Timer.After then C_Timer.After(0, function() U.SafeCall(Begin) end) end
    end
end)

-- The hold key: the walkers give their own texts back themselves (U.Walk); the rest follows here.
if U.OnOriginal then
    U.OnOriginal(function()
        if not ns.On() then return end
        U.SafeCall(Sync)
    end, TITLE)
end

-- ── Status ────────────────────────────────────────────────────────────────────────────────────

local function Status()
    if not db then return "ще не завантажено" end
    if not EnglishClient() then return "не працює: клієнт не англійський" end
    if not ready then return "чекає: Plater не завантажено" end
    if not platerEnglish then return "не працює: мова Plater не англійська (її вибір у вікні Plater)" end
    if not db.enabled then return "вимкнено (/uadd pl on)" end
    if db.choice == "other" then return "не працює: у списку мов Plater вибрано іншу мову (там же «Українська»)" end
    return ("увімкнено: Plater українською; рядків у вікнах: %d"):format(Screen.Count() + Cool.Count() + Prompt.Count())
end

-- ── Commands ──────────────────────────────────────────────────────────────────────────────────

local HELP = {
    "/uadd pl on - Plater українською",
    "/uadd pl off - вимкнути, Plater знову англійською",
}

local function Command(args)
    if not db then return Say("ще не завантажено.") end
    local cmd = (args or ""):lower():match("^(%S*)")
    if cmd == "on" then
        if db.enabled and db.choice ~= "other" then return Say("вже увімкнено.") end
        db.enabled = true
        db.choice = "uk"                         -- "on" also takes back another language picked in its list
        U.SafeCall(HookLanguage)
        Begin()
        U.SafeCall(ns.Lang.Redraw)
        Say("увімкнено.")
    elseif cmd == "off" then
        if not db.enabled then return Say("вже вимкнено.") end
        db.enabled = false
        End()
        U.SafeCall(ns.Lang.Redraw)
        Say("вимкнено. Plater знову англійською.")
    else
        Say(Status())
        for _, line in ipairs(HELP) do U.Print("  " .. line) end
    end
end

U.RegisterModule(KEY, { title = TITLE, Status = Status, Command = Command })

-- For the checks (tools/harness): the module's parts, by name.
ns.Status, ns.Command = Status, Command
