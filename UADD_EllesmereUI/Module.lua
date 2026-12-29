-- UADD - EllesmereUI: start-up, on and off, the hold key, the status line and "/uadd eui ...".
--
-- Words.lua knows ours by the hash of each English text. Where they show:
--   * nearly everything: through EllesmereUI's own translation calls, ours (Engine.lua), in our font (Fonts.lua);
--   * its few tooltip lines outside those calls: Chat.lua (U.TipLines);
--   * a mob's or an NPC's name on its enemy nameplates: Plates.lua (the name sources, never a player's name).
-- Off, and while the hold key is held: its English from the next call on; texts it drew already change at once
-- (Screen.lua walks its frames). Its open options page is built again with the words of now (its own page refresh,
-- never in a fight: lesson 36; the tab stays: lesson 67). Off gives its own font back after the English (lesson 45).
-- Its prints go to the chat as it writes them (not translated yet).
-- A language picked in EllesmereUI's own setting keeps its words and font: the module steps aside (Status says so).
-- Its language list has «Українська» too (Language.lua); our choice is saved in our data (db.choice).
-- Its saved data and the game's globals are never written. On a client that is not English the module does nothing.
-- No English of EllesmereUI is stored here.

local ADDON, ns = ...
local U = UADD
local db
local ready = false
local KEY, TITLE, TARGET = "eui", "EllesmereUI", "EllesmereUI"

local function Say(msg) U.Print(TITLE .. ": " .. msg) end

local english = U.EnglishClient == true          -- the core read the client's language once (lesson 84)
local function EnglishClient() return english end

local function Loaded(name)
    local fn = (C_AddOns and C_AddOns.IsAddOnLoaded) or IsAddOnLoaded
    if type(fn) ~= "function" then return false end
    local ok, yes = pcall(fn, name)
    return ok and yes and true or false
end

local function Eui()
    local eui = rawget(_G, "EllesmereUI")
    return type(eui) == "table" and eui or nil
end

-- A language of its own, picked in its settings (not English): it keeps that.
local function OwnLanguage()
    local eui = Eui()
    local loc = eui and eui.LOCALE
    return type(loc) == "string" and loc ~= "enUS" and loc ~= "enGB" and loc or nil
end

function ns.On() return ready and db ~= nil and db.enabled == true and db.choice ~= "other" and english end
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

local Screen, W, Engine, Fonts = ns.Screen, ns.Words, ns.Engine, ns.Fonts
local Chat, Tracker, Plates = ns.Chat, ns.Tracker, ns.Plates

-- Its options page with the words of now: the cached pages marked old, the open one built again in place
-- (EllesmereUI/EllesmereUI_Panel.lua:4695, 5453; a closed panel builds on its next open). Once per fight's end.
local pagesWait = false
local Pages
Pages = ns.Guard(function()
    local eui = Eui()
    if not eui then return end
    if type(InCombatLockdown) == "function" and InCombatLockdown() then
        if not pagesWait then
            pagesWait = true
            U.AfterCombat(function() pagesWait = false Pages() end)
        end
        return
    end
    if type(eui.InvalidatePageCache) == "function" then eui:InvalidatePageCache() end
    if type(eui.RefreshPage) == "function" then eui:RefreshPage(true) end
end)
ns.Pages = Pages

local function Sync()
    U.SafeCall(Tracker.Sync)                     -- first: its tracker's strings are Tracker.lua's (Screen skips them)
    U.SafeCall(Screen.Sync)
    U.SafeCall(Chat.Sync)
    U.SafeCall(Plates.Sync)
    Pages()
end
ns.Sync = Sync

-- Begun in combat ("/uadd eui on" in a fight): the walker waits for the fight's end by a 1 s poll (U.AfterCombat).
-- At PLAYER_REGEN_ENABLED it walks at once (lesson 36), so ours shows as the fight ends, not up to a second later.
local waited = false

local function Begin()
    if not ns.On() then return end
    if type(InCombatLockdown) == "function" and InCombatLockdown() then waited = true end
    U.SafeCall(Fonts.Install)
    U.SafeCall(ns.Typed.Install)                 -- before our L: the player's community names are known first
    U.SafeCall(Engine.Install)
    U.SafeCall(Chat.Install)
    U.SafeCall(Screen.Install)
    U.SafeCall(Tracker.Install)
    U.SafeCall(Plates.Install)
    Sync()
end

-- Off: the English back on its drawn texts, then its own font (lesson 45), then a line still ours keeps our font
-- (Screen.lua). Never in a fight (lesson 36): then once at its end, if still off. Runs after an off for errors too
-- (ns.Guard, not U.Safe: lesson 19).
local restoreWait = false
local Restore
Restore = ns.Guard(function()
    if ns.On() then return end
    if type(InCombatLockdown) == "function" and InCombatLockdown() then
        if not restoreWait then
            restoreWait = true
            local function Again()
                if U.AfterCombat(Again) then return end
                restoreWait = false
                Restore()
            end
            U.AfterCombat(Again)
        end
        return
    end
    Screen.Back()
    Tracker.Back()
    Fonts.Remove()
    Screen.Left()
end)

-- Off (db.enabled is false by now): everything of ours out.
local function End()
    U.SafeCall(Engine.Remove)
    U.SafeCall(ns.Typed.Remove)
    U.SafeCall(Chat.Remove)
    U.SafeCall(Screen.Remove)
    U.SafeCall(Plates.Remove)
    W.Forget()
    Engine.Forget()
    Restore()
    Pages()
end
ns.Begin, ns.End = Begin, End
function ns.Forget()                             -- for the checks: the words looked up again
    W.Forget()
    Engine.Forget()
    Plates.Forget()
end

-- Texts it keeps English on purpose, for U.Missed: a short line with no small letters (its abbreviations).
local function Keep(_, plain)
    return type(plain) ~= "string" or (not plain:find("%l") and #plain <= 4)
end

local function Ready()
    if ready or not db or not Loaded(TARGET) then return end
    ready = true
    U.SafeCall(ns.Lang.Install)                  -- «Українська» in its own language list (Language.lua)
    U.SafeCall(U.MissedModule, KEY, { addon = TARGET, keep = Keep,
        roots = function() return Screen.Top() end,
        test = function(t) return Engine.Tr(t) ~= nil or W.Translate(t) ~= nil end })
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
        if ns.On() then U.SafeCall(Begin) end          -- our font, then the walk (its own poll may come later)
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
        -- Its language is known by now (its own setting is read at its load): our parts again on the next frame.
        if ns.On() and C_Timer and C_Timer.After then C_Timer.After(0, function() U.SafeCall(Begin) end) end
    end
end)

-- The hold key: its next calls give the English by themselves (Engine reads the key); its open page is built again.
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
    if not ready then return "чекає: EllesmereUI не завантажено" end
    if not db.enabled then return "вимкнено (/uadd eui on)" end
    if db.choice == "other" then return "не працює: у списку мов EllesmereUI вибрано іншу мову (наша «Українська» там остання)" end
    local own = OwnLanguage()
    if own then return ("не працює: у налаштуваннях EllesmereUI вибрано мову %s"):format(own) end
    return ("увімкнено: EllesmereUI українською; наших рядків показано: %d"):format(Engine.Served())
end

-- ── Commands ──────────────────────────────────────────────────────────────────────────────────

local HELP = {
    "/uadd eui on - EllesmereUI українською",
    "/uadd eui off - вимкнути, EllesmereUI знову англійською",
}

local function Command(args)
    if not db then return Say("ще не завантажено.") end
    local cmd = (args or ""):lower():match("^(%S*)")
    if cmd == "on" then
        if db.enabled and db.choice ~= "other" then return Say("вже увімкнено.") end
        db.enabled = true
        db.choice = "uk"                         -- "on" also takes back another language picked in its list
        Begin()
        Say("увімкнено.")
    elseif cmd == "off" then
        if not db.enabled then return Say("вже вимкнено.") end
        db.enabled = false
        End()
        Say("вимкнено. EllesmereUI знову англійською, своїм шрифтом.")
    else
        Say(Status())
        for _, line in ipairs(HELP) do U.Print("  " .. line) end
    end
end

U.RegisterModule(KEY, { title = TITLE, Status = Status, Command = Command })

-- For the checks (tools/harness): the module's parts, by name.
ns.Status, ns.Command = Status, Command
