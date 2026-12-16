-- UADD - Leatrix Sounds: start-up, on and off, the status line and "/uadd ls ...".
--
-- Leatrix Sounds has a language setting of its own (its language list: 1 Automatic, 2 English, 3 and up other
-- languages; it takes effect after a reload). UADD_LeatrixSounds is ours only while that setting is unset, Automatic
-- or English, on an English client; read once after login, from its saved data (LeaSoundsDB), and said once when it
-- turns the module off. Its own text table is private: ours goes in where a text is drawn.
-- Words.lua knows ours by the hash of each English text. Where they show:
--   * its windows (the main panel and all inside it, its two pop-ups on UIParent): Screen.lua (U.Walk);
--   * its chat lines: Chat.lua (U.ChatLines). It has no popups, and its own tooltip never shows a text;
--   * its button in the game's right-click menus: Menu.lua (an initializer on its own button).
-- Off, and while the hold key is held: its English everywhere it went in. Its saved data and the game's globals are
-- never written. On a client that is not English the module does nothing. No English of Leatrix Sounds is stored here.

local ADDON, ns = ...
local U = UADD
local db
local ready = false
local lsEnglish = false
local KEY, TITLE, TARGET = "ls", "Leatrix Sounds", "Leatrix_Sounds"

local function Say(msg) U.Print(TITLE .. ": " .. msg) end

local english = U.EnglishClient == true          -- the core read the client's language once (lesson 84)
local function EnglishClient() return english end

-- Its language setting: nil (never chosen), 1 (Automatic: the client's, English here) or 2 (English). Any other
-- value, or saved data we cannot read, is not English: the module stays off (the English as it is).
local function LsEnglish()
    local saved = rawget(_G, "LeaSoundsDB")
    if saved == nil then return true end
    if type(saved) ~= "table" then return false end
    local choice = rawget(saved, "AddonLanguage")
    return choice == nil or choice == 1 or choice == 2
end

local function Loaded(name)
    local fn = (C_AddOns and C_AddOns.IsAddOnLoaded) or IsAddOnLoaded
    if type(fn) ~= "function" then return false end
    local ok, yes = pcall(fn, name)
    return ok and yes and true or false
end

-- db.choice (Lang.lua, its Language drop-down): nil (first install: ours), "uk", or "other" (another language picked).
function ns.On()
    return ready and lsEnglish and db ~= nil and db.enabled == true and db.choice ~= "other" and english
end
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
local Chat, Menu = ns.Chat, ns.Menu

local function Sync()
    U.SafeCall(Screen.Sync)
    U.SafeCall(Chat.Sync)
end
ns.Sync = Sync

-- Begun in combat ("/uadd ls on" in a fight): the walker waits for the fight's end by a 1 s poll (U.AfterCombat).
-- At PLAYER_REGEN_ENABLED it walks at once (lesson 36), so ours shows as the fight ends, not up to a second later.
local waited = false

local function Begin()
    if not ns.On() then return end
    if type(InCombatLockdown) == "function" and InCombatLockdown() then waited = true end
    U.SafeCall(Chat.Install)
    U.SafeCall(Screen.Install)
    U.SafeCall(Menu.Install)
    Sync()
end

-- Off (db.enabled is false by now): everything of ours out.
local function End()
    U.SafeCall(Chat.Remove)
    U.SafeCall(Screen.Remove)
    W.Forget()
end
ns.Begin, ns.End = Begin, End

-- Texts it keeps English on purpose, for U.Missed: a line with no small letters outside its colour codes (a kit
-- number and its count, a percent), a line with Cyrillic (ours, or its own Russian language name), a sound file
-- (a "#" or a "/" in it), and its STAY texts (data: an English row kept on purpose has no Ukrainian, so the build
-- leaves it out of T; tools/ls_rules.py gives the reasons: game names, its native language names, its brand).
local function Keep(_, plain)
    if type(plain) ~= "string" then return true end
    local bare = plain:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
    if not bare:find("%l") or plain:find("[\208-\210]") then return true end
    return plain:find("#", 1, true) ~= nil or plain:find("/", 1, true) ~= nil
end

local function Ready()
    if ready or not db or not Loaded(TARGET) then return end
    -- Its saved data (and so its language) is known once the player is in the world; before that, wait.
    if type(IsLoggedIn) == "function" and not IsLoggedIn() then return end
    ready = true
    lsEnglish = LsEnglish()
    U.SafeCall(ns.Pick.Start)                         -- its saved language another one: the player's pick
    if EnglishClient() then U.SafeCall(ns.Pick.Install) end   -- «Українська» in its list, on or not
    if not lsEnglish then
        if EnglishClient() and db.enabled then
            Say("мова Leatrix Sounds не англійська, тож переклад вимкнено. Після зміни мови - /reload.")
        end
        return
    end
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
            ns.Pick.Setup({ key = KEY, saved = "LeaSoundsDB", any = true })   -- its only DropdownButton
        elseif name ~= TARGET then
            return
        end
        U.SafeCall(Ready)
    else
        U.SafeCall(Ready)
        -- Frames it makes at login: walk again on the next frame (its language drop-down too).
        if ns.On() and C_Timer and C_Timer.After then C_Timer.After(0, function() U.SafeCall(Begin) end) end
        if ready and EnglishClient() and C_Timer and C_Timer.After then
            C_Timer.After(0, function() U.SafeCall(ns.Pick.Install) end)
        end
    end
end)

-- The hold key: the walker gives its own texts back itself (U.Walk); the rest follows here.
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
    if not ready then return "чекає: Leatrix Sounds не завантажено" end
    if not db.enabled then return "вимкнено (/uadd ls on)" end
    if db.choice == "other" then return "не працює: у списку мов Leatrix Sounds вибрано іншу мову (/uadd ls on)" end
    if not lsEnglish then return "не працює: мова Leatrix Sounds не англійська (після зміни - /reload)" end
    return ("увімкнено: Leatrix Sounds українською; рядків у вікнах: %d"):format(Screen.Count())
end

-- ── Commands ──────────────────────────────────────────────────────────────────────────────────

local HELP = {
    "/uadd ls on - Leatrix Sounds українською",
    "/uadd ls off - вимкнути, Leatrix Sounds знову англійською",
}

local function Command(args)
    if not db then return Say("ще не завантажено.") end
    local cmd = (args or ""):lower():match("^(%S*)")
    if cmd == "on" then
        if db.enabled and db.choice ~= "other" then return Say("вже увімкнено.") end
        db.enabled = true
        if db.choice == "other" then db.choice = "uk" end   -- "on" takes back another language picked in its list
        Begin()
        U.SafeCall(ns.Pick.Redraw)
        Say("увімкнено.")
    elseif cmd == "off" then
        if not db.enabled then return Say("вже вимкнено.") end
        db.enabled = false
        End()
        U.SafeCall(ns.Pick.Redraw)
        Say("вимкнено. Leatrix Sounds знову англійською.")
    else
        Say(Status())
        for _, line in ipairs(HELP) do U.Print("  " .. line) end
    end
end

U.RegisterModule(KEY, { title = TITLE, Status = Status, Command = Command })

-- For the checks (tools/harness): the module's parts, by name.
ns.Status, ns.Command = Status, Command
