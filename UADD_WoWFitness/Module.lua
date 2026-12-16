-- UADD - WoW Fitness: start-up, on and off, the status line and "/uadd wfit ...".
--
-- Words.lua knows ours by the hash of each English text. Where they show:
--   * its windows: Screen.lua (the core walker, U.Walk);
--   * its prints, its tooltip lines and its popups: Chat.lua (U.PrintHook, U.TipLines, U.Popups);
--   * its game menus and dropdown lists: Menu.lua (a post-hook on Menu.PopulateDescription).
-- Off, and while the hold key is held: its English everywhere it went in. Its saved data and the game's globals are
-- never written; its own locale (WoWFitness.L, ApplyLocale) is never used: what Share sends stays English. On a client
-- that is not English, or with its own Language setting on another language, the module does nothing (status says so).
-- No English of WoW Fitness is stored here.

local ADDON, ns = ...
local U = UADD
local db
local ready = false
local KEY, TITLE, TARGET = "wfit", "WoW Fitness", "WoWFitness"

local function Say(msg) U.Print(TITLE .. ": " .. msg) end

local english = U.EnglishClient == true          -- the core read the client's language once (lesson 84)
local function EnglishClient() return english end

local function Loaded(name)
    local fn = (C_AddOns and C_AddOns.IsAddOnLoaded) or IsAddOnLoaded
    if type(fn) ~= "function" then return false end
    local ok, yes = pcall(fn, name)
    return ok and yes and true or false
end

-- Its own Language setting (applies after a reload): our words only while it draws English (WoWFitness.lang).
local function AddonEnglish()
    local A = rawget(_G, "WoWFitness")
    local lang = type(A) == "table" and rawget(A, "lang")
    return lang == nil or lang == false or lang == "enUS"
end

-- db.choice (Language.lua): "other" when the player picked another language in its own list.
function ns.On() return ready and db ~= nil and db.enabled == true and english and AddonEnglish() and db.choice ~= "other" end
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
local Chat, Mn = ns.Chat, ns.Menu

local function Sync()
    U.SafeCall(Screen.Sync)
    U.SafeCall(Chat.Sync)
    U.SafeCall(Mn.Sync)
end
ns.Sync = Sync

-- Begun in combat ("/uadd wfit on" in a fight): the walker waits for the fight's end by a 1 s poll (U.AfterCombat).
-- At PLAYER_REGEN_ENABLED it walks at once (lesson 36), so ours shows as the fight ends, not up to a second later.
local waited = false

local function Begin()
    if not ns.On() then return end
    if type(InCombatLockdown) == "function" and InCombatLockdown() then waited = true end
    U.SafeCall(Chat.Install)
    U.SafeCall(Mn.Install)
    U.SafeCall(Screen.Install)
    Sync()
end

-- Off (db.enabled is false by now): everything of ours out.
local function End()
    U.SafeCall(Chat.Remove)
    U.SafeCall(Mn.Remove)
    U.SafeCall(Screen.Remove)
    W.Forget()
end
ns.Begin, ns.End = Begin, End

-- Texts it keeps English on purpose, for U.Missed: a line with no small letters, a character's key (Name-Realm), and
-- the ones tools/wfit_rules.py STAY keeps English that may show (by hash: its name, its chat prefix, the Ko-fi link,
-- the supporters' names, the unknown character's key).
ns.STAY = {
    ["Code.041e2716"] = true, ["Code.26d0c19e"] = true, ["Code.74ea8bb7"] = true, ["Code.9b3bb635"] = true,
    ["Code.c497e3fc"] = true, ["Code.c5d0fb1d"] = true, ["Code.f8735555"] = true,
}
local function Keep(_, plain)
    if type(plain) ~= "string" or not plain:find("%l") then return true end
    if plain:find("^%u[^%s%-]*%-%S+$") then return true end
    return ns.STAY["Code." .. U.Hash(plain)] == true
end

local function Ready()
    if ready or not db or not Loaded(TARGET) then return end
    ready = true
    -- Drawn in another language at load: the player's pick (its list), until «Українська» is picked there.
    if not AddonEnglish() and db.choice ~= "other" then db.choice = "other" end
    if english then U.SafeCall(ns.Lang.Install) end  -- ours in its language list, whatever the choice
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
    if not ready then return "чекає: WoW Fitness не завантажено" end   -- SayOn glues these after ", але "
    if not AddonEnglish() then return "не працює: у WoW Fitness вибрано не англійську мову" end
    if not db.enabled then return "вимкнено (/uadd wfit on)" end
    if db.choice == "other" then return "не працює: у списку мов WoW Fitness обрано іншу мову («Українська» там - знову)" end
    return ("увімкнено: WoW Fitness українською; рядків у вікнах: %d"):format(Screen.Count())
end

-- ── Commands ──────────────────────────────────────────────────────────────────────────────────

local HELP = {
    "/uadd wfit on - WoW Fitness українською",
    "/uadd wfit off - вимкнути, WoW Fitness знову англійською",
}

-- "On" only when it works: a client or its own Language not English (or WoW Fitness not loaded) says why it does not.
local function SayOn(head)
    if ns.On() then return Say(head .. ".") end
    Say(head .. ", але " .. Status() .. ".")
end

local function Command(args)
    if not db then return Say("ще не завантажено.") end
    local cmd = (args or ""):lower():match("^(%S*)")
    if cmd == "on" then
        if db.enabled and db.choice ~= "other" then return SayOn("вже увімкнено") end
        db.enabled = true
        if db.choice == "other" then db.choice = "uk" end   -- "on" also takes back another language picked
        Begin()
        SayOn("увімкнено")
    elseif cmd == "off" then
        if not db.enabled then return Say("вже вимкнено.") end
        db.enabled = false
        End()
        Say("вимкнено. WoW Fitness знову англійською.")
    else
        Say(Status())
        for _, line in ipairs(HELP) do U.Print("  " .. line) end
    end
end

U.RegisterModule(KEY, { title = TITLE, Status = Status, Command = Command })

-- For the checks (tools/harness): the module's parts, by name.
ns.Status, ns.Command = Status, Command
