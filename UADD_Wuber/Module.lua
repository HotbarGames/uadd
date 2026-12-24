-- UADD - Wuber: start-up, on and off, the hold key, the status line and "/uadd wub ...".
--
-- One question decides everything (ns.Sync): are our words wanted now (the module on, Wuber not set to English by its own
-- switch), and is the hold key down. In: fonts first, then words, then what is already drawn. Out: the words at once
-- (tables only), then, not in a fight, what is drawn, and the fonts last. Wuber's saved data is never written, but for its
-- own language switch when the player uses it. On a client that is not English the module does nothing.

local ADDON, ns = ...
local U = UADD
local KEY, TITLE, TARGET = "wub", "Wuber", "Wuber"
local state = ns.state
local type, pcall = type, pcall

local db
local ready = false                       -- Wuber is there and has the shape we know
local strange = false                     -- it is there and has not
local shown = false                       -- our words are in
local dirty = false                       -- they are out, but what is drawn waits for the end of a fight

local function Say(msg) U.Print(TITLE .. ": " .. msg) end

local english = U.EnglishClient == true   -- the core read the client's language once (lesson 84)

local function Loaded(name)
    local fn = (C_AddOns and C_AddOns.IsAddOnLoaded) or IsAddOnLoaded
    if type(fn) ~= "function" then return false end
    local ok, yes = pcall(fn, name)
    return ok and yes and true or false
end

function ns.On() return ready and db ~= nil and db.enabled == true and english end

-- ── In and out ────────────────────────────────────────────────────────────────────────────────

local function Clean()
    if not dirty then return end
    if U.AfterCombat(function() ns.Guard(Clean)() end) then return end
    dirty = false
    if shown then return end
    ns.Guard(ns.LabelsTo)(false, true, true)
    ns.Guard(ns.Redraw)()
    ns.Guard(ns.LabelsTo)(false, true, true)       -- a word Wuber had kept and drew just now, before its font is back
    ns.Guard(ns.FontsOut)()
    ns.Guard(ns.LeftOvers)()
    ns.ForgetNames()                      -- the lines stay remembered (a bounded list): a new "on" shows them again
end

local function Leave(all)
    if shown then
        shown, dirty = false, true
        ns.Guard(ns.PopupsOut)()          -- it asks for the English of its texts: while the lines are remembered
        state.on, state.held = false, false
        ns.Guard(ns.WordsOut)()
    end
    ns.FieldsBack(all)
    Clean()
end

local function Enter()
    shown, dirty = true, false
    state.on, state.held = true, U.originalShown == true
    ns.SendsIn()                          -- the guards on what Wuber sends: before any word of ours
    ns.FontsIn() ns.PopupsIn() ns.NamesIn() ns.LabelsIn() ns.ChatIn()
    if not ns.WordsIn() then error("Wuber's words did not take ours", 0) end
    ns.LabelsTo(not state.held, false, true)
    ns.Redraw()
end

-- The key went down or up: the same words, the other language. What was built meanwhile is turned too (lesson 71).
local function Turn()
    state.held = U.originalShown == true
    ns.WordsAgain()
    ns.LabelsTo(not state.held)
    ns.Redraw()
    ns.PopupsAgain()
end

local started = false
function ns.Sync()
    local on = ns.On()
    local want = on and not ns.ShowsEnglish()
    if not want and not shown and not dirty and not on then return ns.FieldsBack(true) end
    if not want then
        Leave(not on)
        if on then ns.SettingsIn() end    -- its language switch stays ours, to come back by
        return
    end
    -- A label drawn in a fight could be the game's to keep: wait. The first time nothing is drawn yet.
    if started and U.AfterCombat(function() ns.Guard(ns.Sync)() end) then return end
    started = true
    ns.SettingsIn()
    if not shown then
        if not ns.Guard(Enter)() then Leave(true) end
    elseif state.held ~= (U.originalShown == true) then
        Turn()
    end
end
local Sync = ns.Guard(ns.Sync)

-- ── Start ─────────────────────────────────────────────────────────────────────────────────────

-- Texts it keeps English on purpose, for U.Missed: no small letters, or a line filled with a player's words.
local function Keep(text, plain)
    if ns.IsMissed(text) then return false end
    return type(plain) ~= "string" or not plain:find("%l")
end

local function Ready()
    if ready or strange or not db or not english or not Loaded(TARGET) then return end
    local W = _G[TARGET]
    local why = (type(W) ~= "table" or not ns.WordsFit(W)) and "its word functions" or nil
    if not why then
        ns.W = W
        why = ns.SendsMissing()           -- without a guard on every send no word of ours goes in
    end
    if why then
        strange, ns.W = true, nil
        U.ReportError("UADD_Wuber: Wuber has changed (" .. why .. "), the module steps aside")
        return
    end
    ready = true
    U.SafeCall(U.MissedModule, KEY, { addon = TARGET, keep = Keep, test = ns.Knows })
    ns.Guard(ns.SettingsListen)()
    Sync()
end

local frame = CreateFrame("Frame")
frame:RegisterEvent("ADDON_LOADED")
frame:RegisterEvent("PLAYER_LOGIN")
frame:SetScript("OnEvent", function(_, event, name)
    if event == "ADDON_LOADED" then
        if name == ADDON then
            db = U.DB(KEY)
            ns.db = db
            if db.enabled == nil then db.enabled = true end
        elseif name ~= TARGET then
            return
        end
        U.SafeCall(Ready)
        return
    end
    U.SafeCall(Ready)
    if not ns.On() then return end
    Sync()
    -- Names that were not ready at load (UALL Forever, ClassicUA): Wuber's kept lists are read once more.
    if shown and ns.NamesWaited() then ns.Guard(ns.WordsAgain)() end
end)

if U.OnOriginal then
    U.OnOriginal(function()
        if ns.On() then Sync() end
    end, TITLE)
end

-- ── Status and commands ───────────────────────────────────────────────────────────────────────

local function Status()
    if not db then return "ще не завантажено" end
    if not english then return "не працює: клієнт не англійський" end
    if strange then return "не працює: ця версія Wuber має інший вигляд" end
    if not ready then return "чекає: Wuber не завантажено" end
    if not db.enabled then return "вимкнено (/uadd wub on)" end
    if ns.ShowsEnglish() then return "увімкнено, але в самому Wuber вибрано англійську (/wuber language on)" end
    return "увімкнено: Wuber українською"
end

local HELP = {
    "/uadd wub on - Wuber українською",
    "/uadd wub off - вимкнути, Wuber знову англійською",
}

local function Command(args)
    if not db then return Say("ще не завантажено.") end
    local cmd = (args or ""):lower():match("^(%S*)")
    if cmd == "on" then
        if db.enabled then return Say("вже увімкнено.") end
        db.enabled = true
        Sync()
        Say("увімкнено.")
    elseif cmd == "off" then
        if not db.enabled then return Say("вже вимкнено.") end
        db.enabled = false
        Sync()
        Say("вимкнено. Wuber знову англійською.")
    else
        Say(Status())
        for _, line in ipairs(HELP) do U.Print("  " .. line) end
    end
end

U.RegisterModule(KEY, { title = TITLE, Status = Status, Command = Command })

-- For the checks (tools/harness): the module's parts, by name.
ns.Status, ns.Command = Status, Command
function ns.Shown() return shown end
