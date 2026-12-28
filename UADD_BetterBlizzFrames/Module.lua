-- UADD - BetterBlizzFrames: start-up, on and off, the status line and "/uadd bbf ...".
--
-- Words.lua knows ours by the hash of each English text; Turn.lua reads the lines the addon glues. Where they show:
--   * its settings pages and windows: Screen.lua (the core walker); measured places: Fit.lua; its search: Search.lua;
--   * its page names in the game's settings list, the hint of the game's search box: Pages.lua;
--   * its menus: Menu.lua; its popups: Popups.lua; its few words outside the settings: Hud.lua;
--   * its chat and tooltip lines: Chat.lua.
-- Off, and while the hold key is held: its English everywhere it went in. Its text table, its saved data and the game's
-- globals are never written. On a client that is not English the module does nothing.
-- Its own "English only" setting on: the module steps aside as if off, and comes back when it goes off (decision 2).

local ADDON, ns = ...
local U = UADD
local db
local ready, forced = false, false
local KEY, TITLE, TARGET = "bbf", "BetterBlizzFrames", "BetterBlizzFrames"

local function Say(msg) U.Print(TITLE .. ": " .. msg) end

local english = U.EnglishClient == true          -- the core read the client's language once (lesson 84)
local function EnglishClient() return english end

local function Loaded(name)
    local fn = (C_AddOns and C_AddOns.IsAddOnLoaded) or IsAddOnLoaded
    if type(fn) ~= "function" then return false end
    local ok, yes = pcall(fn, name)
    return ok and yes and true or false
end

function ns.On() return ready and db ~= nil and db.enabled == true and english and not forced end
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
local Chat, Menu, Popups, Hud, Search, Pages = ns.Chat, ns.Menu, ns.Popups, ns.Hud, ns.Search, ns.Pages

local function Sync()
    U.SafeCall(Screen.Sync)
    U.SafeCall(Pages.Sync)
    U.SafeCall(Popups.Sync)
    U.SafeCall(Hud.Sync)
    U.SafeCall(Menu.Sync)
end
ns.Sync = Sync

local function Forced()                          -- its own setting: its texts in English, whatever the client
    local saved = rawget(_G, "BetterBlizzFramesDB")
    return type(saved) == "table" and saved.forceEnglishGUI and true or false
end

-- Begun in combat ("/uadd bbf on" in a fight): the walker waits for the fight's end by a 1 s poll (U.AfterCombat).
-- At PLAYER_REGEN_ENABLED it walks at once (lesson 36), so ours shows as the fight ends, not up to a second later.
local waited = false

local function Begin()
    forced = Forced()
    if not ns.On() then return end
    if type(InCombatLockdown) == "function" and InCombatLockdown() then waited = true end
    U.SafeCall(Chat.Install)
    U.SafeCall(Menu.Install)
    U.SafeCall(Popups.Install)
    U.SafeCall(Hud.Install)
    U.SafeCall(Screen.Install)
    U.SafeCall(Pages.Install)
    Sync()
end

-- Off (ns.On() is false by now): everything of ours out.
local function End()
    U.SafeCall(Chat.Remove)
    U.SafeCall(Menu.Remove)
    U.SafeCall(Popups.Remove)
    U.SafeCall(Hud.Remove)
    U.SafeCall(Search.Remove)
    U.SafeCall(Pages.Remove)
    U.SafeCall(Screen.Remove)
    W.Forget()
end
ns.Begin, ns.End = Begin, End

-- Its "English only" setting was clicked, or may have changed: step aside, or come back.
function ns.Language()
    local now = Forced()
    if now == forced then return end
    local was = ns.On()
    forced = now
    if was and not ns.On() then
        if U.FontsForced then U.FontsForced(End) else End() end
    elseif ns.On() then
        Begin()
    end
end

-- Texts it keeps English on purpose, for U.Missed: a line with no small letters, the names of its profiles, and the
-- texts of these keys (tools/bbf_rules.py STAY_KEYS: cast bar words of the game, two error lines, two editions).
local STAY = { "Label_Frostbolt", "Label_Seduction", "Label_Stunned", "Print_Masque_Skin_Failed",
    "Print_Error_In_Custom_Code", "Profile_Forever", "Profile_Retail" }
local function Keep(_, plain)
    if type(plain) ~= "string" or not plain:find("%l") or W.Person(plain) then return true end
    for i = 1, #STAY do if W.Value(STAY[i]) == plain then return true end end
    return false
end
ns.Keep = Keep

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
        -- Frames it makes at login, and a newer copy of its popup library: again on the next frame.
        if ready and C_Timer and C_Timer.After then C_Timer.After(0, function() U.SafeCall(Begin) end) end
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
    if not ready then return "чекає: BetterBlizzFrames не завантажено" end
    if not db.enabled then return "вимкнено (/uadd bbf on)" end
    if forced then return "чекає: у BetterBlizzFrames увімкнено лише англійську" end
    return ("увімкнено: BetterBlizzFrames українською; рядків у вікнах: %d"):format(Screen.Count())
end

-- ── Commands ──────────────────────────────────────────────────────────────────────────────────

local HELP = {
    "/uadd bbf on - BetterBlizzFrames українською",
    "/uadd bbf off - вимкнути, BetterBlizzFrames знову англійською",
}

local function Command(args)
    if not db then return Say("ще не завантажено.") end
    local cmd = (args or ""):lower():match("^(%S*)")
    if cmd == "on" then
        if db.enabled then return Say("вже увімкнено.") end
        db.enabled = true
        Begin()
        Say(forced and "увімкнено, але в BetterBlizzFrames вибрано лише англійську." or "увімкнено.")
    elseif cmd == "off" then
        if not db.enabled then return Say("вже вимкнено.") end
        db.enabled = false
        End()
        Say("вимкнено. BetterBlizzFrames знову англійською.")
    else
        Say(Status())
        for _, line in ipairs(HELP) do U.Print("  " .. line) end
    end
end

U.RegisterModule(KEY, { title = TITLE, Status = Status, Command = Command })

-- For the checks (tools/harness): the module's parts, by name.
ns.Status, ns.Command = Status, Command
