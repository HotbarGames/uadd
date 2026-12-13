-- UADD - GTFO: start-up, on and off, the status line and "/uadd gtfo ...".
--
-- Words.lua knows ours by the hash of each English text. Where they show:
--   * its windows: Screen.lua (the core walker, U.Walk);
--   * its settings pages' tooltips: Tooltip.lua (by the tooltip's owner);
--   * its chat lines, its own tooltip lines and its popup: Chat.lua (U.ChatHook, U.TipLines, U.Popups).
-- Off, and while the hold key is held: its English everywhere it went in. Its saved data, GTFOLocal and the game's
-- globals are never written. On a client that is not English the module does nothing (GTFO has no language setting
-- of its own: it follows the client). No English of GTFO is stored here.

local ADDON, ns = ...
local U = UADD
local db
local ready = false
local KEY, TITLE, TARGET = "gtfo", "GTFO", "GTFO"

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
local Chat, Tip = ns.Chat, ns.Tooltip
-- A shown settings tooltip's English and font back (off, the hold key): under ns.Guard, also after an off for errors.
local TipSync = ns.Guard(function(show) return Tip.Sync(show) end)

local function Sync()
    U.SafeCall(Screen.Sync)
    U.SafeCall(Chat.Sync)
    TipSync(not ns.WordsWanted())
end
ns.Sync = Sync

-- Begun in combat ("/uadd gtfo on" in a fight): the walker waits for the fight's end by a 1 s poll (U.AfterCombat).
-- At PLAYER_REGEN_ENABLED it walks at once (lesson 36), so ours shows as the fight ends, not up to a second later.
local waited = false

local function Begin()
    if not ns.On() then return end
    if type(InCombatLockdown) == "function" and InCombatLockdown() then waited = true end
    U.SafeCall(Chat.Install)
    U.SafeCall(Tip.Install)
    U.SafeCall(Screen.Install)
    Sync()
end

-- Off (db.enabled is false by now): everything of ours out.
local function End()
    TipSync(true)
    U.SafeCall(Chat.Remove)
    U.SafeCall(Screen.Remove)
    W.Forget()
end
ns.Begin, ns.End = Begin, End

-- Texts it keeps English on purpose, for U.Missed: a line with no small letters; its debug and scan lines; its ignore
-- list's lines and the ones naming a spell (game names, lesson 9); its page header and menu title "GTFO <version>".
-- (The STAY texts of tools/gtfo_rules.py are Retail's or other addons': WoW Forever never shows them.)
local function Keep(_, plain)
    if type(plain) ~= "string" or not plain:find("%l") then return true end
    if plain:find("^%[GTFO:") or plain:find("^  %d+: ") then return true end
    if plain:find("Spell #", 1, true) or plain:find("Spell ID #", 1, true) then return true end
    return plain:find("^GTFO [%w%.%-]+$") ~= nil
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
    if not ready then return "чекає: GTFO не завантажено" end
    if not db.enabled then return "вимкнено (/uadd gtfo on)" end
    return ("увімкнено: GTFO українською; рядків у вікнах: %d"):format(Screen.Count())
end

-- ── Commands ──────────────────────────────────────────────────────────────────────────────────

local HELP = {
    "/uadd gtfo on - GTFO українською",
    "/uadd gtfo off - вимкнути, GTFO знову англійською",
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
        Say("вимкнено. GTFO знову англійською.")
    else
        Say(Status())
        for _, line in ipairs(HELP) do U.Print("  " .. line) end
    end
end

U.RegisterModule(KEY, { title = TITLE, Status = Status, Command = Command })

-- For the checks (tools/harness): the module's parts, by name.
ns.Status, ns.Command = Status, Command
