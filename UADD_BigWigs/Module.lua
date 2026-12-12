-- UADD - BigWigs: start-up, on and off, the status line and "/uadd bw ...".
--
-- Words.lua knows ours by the hash of each English text. Where they show:
--   * its fight texts (messages, timer bars, info box, countdown, anchors): Swap.lua (what it sends stays English);
--   * its options windows: Gui.lua (BigWigs_Options loads on the first /bw);
--   * any named window of its own: Screen.lua (the core walker, U.Walk);
--   * its prints, its tooltip lines and its chat copy of messages: Chat.lua (U.PrintHook, U.TipLines, U.ChatLines).
-- Off, and while the hold key is held: its English everywhere it went in. Its saved data, its locale tables and the
-- game's globals are never written. It takes its language from the client (no setting of its own), so on a client
-- that is not English the module does nothing. No English of BigWigs is stored here.

local ADDON, ns = ...
local U = UADD
local db
local ready = false
local KEY, TITLE, TARGET = "bw", "BigWigs", "BigWigs"
local CORE, PLUGINS = "BigWigs_Core", "BigWigs_Plugins"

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

-- ns.Guard is in Words.lua (the first file: Swap.lua uses it while it loads).

local Screen, W = ns.Screen, ns.Words
local Chat, Swap = ns.Chat, ns.Swap

-- Gui.lua is another part's file: each call only when it is there.
local function GuiCall(name)
    local G = ns.Gui
    local fn = type(G) == "table" and G[name]
    if type(fn) == "function" then U.SafeCall(fn) end
end

local function Sync()
    U.SafeCall(Screen.Sync)
    U.SafeCall(Chat.Sync)
    U.SafeCall(Swap.Sync)
    GuiCall("Sync")
end
ns.Sync = Sync

-- Begun in combat ("/uadd bw on" in a fight): the walker waits for the fight's end by a 1 s poll (U.AfterCombat).
-- At PLAYER_REGEN_ENABLED it walks at once (lesson 36), so ours shows as the fight ends, not up to a second later.
local waited = false

local function Begin()
    if not ns.On() then return end
    if type(InCombatLockdown) == "function" and InCombatLockdown() then waited = true end
    U.SafeCall(Chat.Install)
    U.SafeCall(Swap.Install)
    U.SafeCall(Screen.Install)
    GuiCall("Begin")
    Sync()
end

-- Off (db.enabled is false by now): everything of ours out.
local function End()
    U.SafeCall(Chat.Remove)
    U.SafeCall(Swap.Remove)
    GuiCall("End")
    U.SafeCall(Screen.Remove)
    W.Forget(true)                               -- our data is the same: Gui.lua's kept answers stay good
end
ns.Begin, ns.End = Begin, End

-- Texts it keeps English on purpose, for U.Missed: a line with no small letters. Its other English-on-purpose texts
-- (what it sends, its update news, its developer lines) have no key of ours, so U.Missed lists them for a look.
local function Keep(_, plain)
    return type(plain) ~= "string" or not plain:find("%l")
end

local function Ready()
    if ready or not db or not Loaded(TARGET) then return end
    ready = true
    U.SafeCall(U.MissedModule, KEY, { addon = TARGET, keep = Keep,
        test = function(t) return W.Text(t) ~= nil end })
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
        elseif name == CORE then                      -- its plugins load next: their frames are noted (Find.lua)
            if not Loaded(PLUGINS) then U.SafeCall(ns.Find.Open) end
            return
        elseif name == PLUGINS then                   -- the window ends: their texts hooked, when on
            U.SafeCall(ns.Find.Close)
            return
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
    if not ready then return "чекає: BigWigs не завантажено" end
    if not db.enabled then return "вимкнено (/uadd bw on)" end
    local G = ns.Gui
    local gui = type(G) == "table" and type(G.Count) == "function" and G.Count() or 0
    return ("увімкнено: BigWigs українською; рядків у бою: %d, у вікнах: %d"):format(Swap.Count(),
        Screen.Count() + gui)
end

-- ── Commands ──────────────────────────────────────────────────────────────────────────────────

local HELP = {
    "/uadd bw on - BigWigs українською",
    "/uadd bw off - вимкнути, BigWigs знову англійською",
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
        Say("вимкнено. BigWigs знову англійською.")
    else
        Say(Status())
        for _, line in ipairs(HELP) do U.Print("  " .. line) end
    end
end

U.RegisterModule(KEY, { title = TITLE, Status = Status, Command = Command })

-- For the checks (tools/harness): the module's parts, by name.
ns.Status, ns.Command = Status, Command
