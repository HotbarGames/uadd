-- UADD - Flight Path Fitness: start-up, on and off, the status line and "/uadd fpf ...".
--
-- Words.lua knows ours by the hash of each English text (Glued.lua: its lines glued from pieces; Routes.lua: its routes,
-- taxi names through UALL Forever or ClassicUA). Where they show:
--   * its windows: Screen.lua (the core walker, U.Walk); Born.lua: its new FontStrings at birth (ours inside its SetText,
--     before it reads a height), and UADD's font on the player's own Cyrillic there;
--   * its dropdown lists: Menu.lua;
--   * its prints and its tooltip lines: Chat.lua (U.PrintHook, U.TipLines).
-- Off, and while the hold key is held: its English everywhere it went in. Its saved data and the game's globals are
-- never written. On a client that is not English the module does nothing. It has no language setting of its own.
-- No English of Flight Path Fitness is stored here.

local ADDON, ns = ...
local U = UADD
local db
local ready = false
local KEY, TITLE, TARGET = "fpf", "Flight Path Fitness", "FlightPathFitness"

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
local Chat, Born = ns.Chat, ns.Born

-- Order: the walker first (texts), then the typed lines' fonts, the open list, chat.
local function Sync()
    U.SafeCall(Screen.Sync)
    U.SafeCall(Born.Sync)
    if ns.Menu then U.SafeCall(ns.Menu.Sync) end
    U.SafeCall(Chat.Sync)
end
ns.Sync = Sync

-- Begun in combat ("/uadd fpf on" in a fight): the walker waits for the fight's end by a 1 s poll (U.AfterCombat).
-- At PLAYER_REGEN_ENABLED it walks at once (lesson 36), so ours shows as the fight ends, not up to a second later.
local waited = false

local function Begin()
    if not ns.On() then return end
    if type(InCombatLockdown) == "function" and InCombatLockdown() then waited = true end
    U.SafeCall(Chat.Install)
    U.SafeCall(Born.Install)                     -- only while on (lesson 37); before the walk, so new texts are met at birth
    U.SafeCall(Screen.Install)
    if ns.Menu then U.SafeCall(ns.Menu.Install) end
    Sync()
end

-- Off (db.enabled is false by now): everything of ours out; the texts first, then the typed lines' fonts.
local function End()
    U.SafeCall(Chat.Remove)
    if ns.Menu then U.SafeCall(ns.Menu.Uninstall) end
    U.SafeCall(Screen.Remove)
    U.SafeCall(Born.Remove)
    W.Forget()
end
ns.Begin, ns.End = Begin, End

-- Texts it keeps English on purpose, for U.Missed: a line with no small letters, its name and chat prefix (the brand,
-- lead decision 2), and the player's own text (lesson 13).
local function Keep(_, plain)
    if type(plain) ~= "string" or not plain:find("%l") then return true end
    if plain == TITLE or plain:find("^FPF[%a ]*: ?$") then return true end
    local G = ns.Glued
    return G ~= nil and G.Typed(plain)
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
    if not ready then return "чекає: Flight Path Fitness не завантажено" end
    if not db.enabled then return "вимкнено (/uadd fpf on)" end
    return ("увімкнено: Flight Path Fitness українською; рядків у вікнах: %d"):format(Screen.Count())
end

-- ── Commands ──────────────────────────────────────────────────────────────────────────────────

local HELP = {
    "/uadd fpf on - Flight Path Fitness українською",
    "/uadd fpf off - вимкнути, Flight Path Fitness знову англійською",
}

local function Command(args)
    if not db then return Say("ще не завантажено.") end
    local cmd = (args or ""):lower():match("^(%S*)")
    if cmd == "on" then
        if db.enabled then return Say("вже увімкнено.") end
        db.enabled = true
        Begin()
        Say("увімкнено.")
    elseif cmd == "off" then
        if not db.enabled then return Say("вже вимкнено.") end
        db.enabled = false
        End()
        Say("вимкнено. Flight Path Fitness знову англійською.")
    else
        Say(Status())
        for _, line in ipairs(HELP) do U.Print("  " .. line) end
    end
end

U.RegisterModule(KEY, { title = TITLE, Status = Status, Command = Command })

-- For the checks (tools/harness): the module's parts, by name.
ns.Status, ns.Command = Status, Command
