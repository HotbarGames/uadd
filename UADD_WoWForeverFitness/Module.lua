-- UADD - WoW Forever Fitness: start-up, on and off, the status line and "/uadd wff ...".
--
-- Words.lua knows ours by the hash of each English text. Where they show:
--   * its windows: Screen.lua (the core walker, U.Walk);
--   * its prints, its tooltip lines and its popups: Chat.lua (U.PrintHook, U.TipLines, U.Popups).
-- Off, and while the hold key is held: its English everywhere it went in. Its saved data and the game's globals are
-- never written. On a client that is not English the module does nothing (WoW Forever Fitness has no language setting of
-- its own: it is English only). No English of WoW Forever Fitness is stored here.
-- Stays English on purpose: its patch-notes and "WoW Forever Keeps" popups (news, lesson 43), what it sends to the
-- guild (its news lines, addon messages), the player's own texts (lesson 13), and its saved English where it is kept
-- (lesson 14: only drawn copies are swapped).

local ADDON, ns = ...
local U = UADD
local db
local ready = false
local KEY, TITLE, TARGET = "wff", "WoW Forever Fitness", "WoWForeverFitness"

local function Say(msg) U.Print(TITLE .. ": " .. msg) end

local english = U.EnglishClient == true          -- the core read the client's language once (lesson 84)
local function EnglishClient() return english end

local function Loaded(name)
    local fn = (C_AddOns and C_AddOns.IsAddOnLoaded) or IsAddOnLoaded
    if type(fn) ~= "function" then return false end
    local ok, yes = pcall(fn, name)
    return ok and yes and true or false
end

function ns.On() return ready and db ~= nil and db.enabled == true and english end
function ns.WordsWanted() return ns.On() and not U.originalShown end

local Screen, W = ns.Screen, ns.Words
local Chat = ns.Chat

local function Sync()
    U.SafeCall(Screen.Sync)
    U.SafeCall(Chat.Sync)
end
ns.Sync = Sync

-- Begun in combat ("/uadd wff on" in a fight): the walker waits for the fight's end by a 1 s poll (U.AfterCombat).
-- At PLAYER_REGEN_ENABLED it walks at once (lesson 36), so ours shows as the fight ends, not up to a second later.
local waited = false

local function Begin()
    if not ns.On() then return end
    if type(InCombatLockdown) == "function" and InCombatLockdown() then waited = true end
    U.SafeCall(Chat.Install)
    U.SafeCall(Screen.Install)
    Sync()
end

-- Off (db.enabled is false by now): everything of ours out.
local function End()
    U.SafeCall(Chat.Remove)
    U.SafeCall(Screen.Remove)
    W.Forget()
end
ns.Begin, ns.End = Begin, End

-- Texts it keeps English on purpose, for U.Missed: a line with no small letters, and the text of a shown news popup
-- (its patch notes, its "WoW Forever Keeps" notice: lesson 43), told by the popup's name, not by its words.
local NEWS = { WFF_PATCH_NOTES = true, WFF_KEEPS_NOTICE = true }
local function NewsShown(plain)
    for i = 1, 4 do
        local f = rawget(_G, "StaticPopup" .. i)
        if type(f) == "table" and NEWS[rawget(f, "which")] then
            local okS, shown = pcall(f.IsShown, f)
            local t = rawget(f, "text") or rawget(f, "Text")
            if okS and shown and type(t) == "table" then
                local okT, s = pcall(t.GetText, t)
                if okT and U.Plain(s) == plain then return true end
            end
        end
    end
    return false
end
local function Keep(_, plain)
    if type(plain) ~= "string" or not plain:find("%l") then return true end
    return NewsShown(plain)
end

local function Ready()
    if ready or not db or not Loaded(TARGET) then return end
    ready = true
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
    if not ready then return "чекає: WoW Forever Fitness не завантажено" end
    if not db.enabled then return "вимкнено (/uadd wff on)" end
    return ("увімкнено: WoW Forever Fitness українською; рядків у вікнах: %d"):format(Screen.Count())
end

-- ── Commands ──────────────────────────────────────────────────────────────────────────────────

local HELP = {
    "/uadd wff on - WoW Forever Fitness українською",
    "/uadd wff off - вимкнути, WoW Forever Fitness знову англійською",
}

local function Command(args)
    if not db then return Say("ще не завантажено.") end
    local cmd = (args or ""):lower():match("^(%S*)")
    if cmd == "on" then
        if db.enabled then return Say(ns.On() and "вже увімкнено." or Status()) end
        db.enabled = true
        Begin()
        Say(ns.On() and "увімкнено." or ("увімкнено, але " .. Status()))   -- the real state: not English, not loaded
    elseif cmd == "off" then
        if not db.enabled then return Say("вже вимкнено.") end
        db.enabled = false
        End()
        Say("вимкнено. WoW Forever Fitness знову англійською.")
    else
        Say(Status())
        for _, line in ipairs(HELP) do U.Print("  " .. line) end
    end
end

U.RegisterModule(KEY, { title = TITLE, Status = Status, Command = Command })

-- For the checks (tools/harness): the module's parts, by name.
ns.Status, ns.Command = Status, Command
