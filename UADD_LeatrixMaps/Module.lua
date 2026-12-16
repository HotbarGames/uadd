-- UADD - Leatrix Maps: start-up, on and off, the status line and "/uadd lm ...".
--
-- Leatrix Maps has a language setting of its own (its language drop-down: 1 the automatic setting, 2 English, 3 and up
-- other languages; it takes effect after a reload). UADD_LeatrixMaps is ours only while that setting is unset,
-- automatic or English, on an English client. Its saved data (LeaMapsDB) is loaded before its own code runs, so the setting is read
-- once when both addons are loaded, and said once when it turns the module off. Its own text table is private: ours
-- goes in where a text is drawn.
-- Words.lua knows ours by the hash of each English text. Where they show:
--   * its options windows (the main panel, the option panels, the language list): Screen.lua (U.Walk);
--   * its chat lines and its option tooltips: Chat.lua (U.ChatLines, U.TipLines). It has no popups of its own;
--   * its world map parts (its own tooltips, pins, zone menus): Pins.lua (ns.Pins.On and ns.Pins.Off, called here on
--     on, off and the hold key); the two menu buttons on the map's title bar: Menu.lua (ns.Menu, the same calls).
-- Off, and while the hold key is held: its English everywhere it went in. Its saved data and the game's globals are
-- never written. On a client that is not English the module does nothing. No English of Leatrix Maps is stored here.

local ADDON, ns = ...
local U = UADD
local db
local ready = false
local lmEnglish = false
local KEY, TITLE, TARGET = "lm", "Leatrix Maps", "Leatrix_Maps"

local function Say(msg) U.Print(TITLE .. ": " .. msg) end

local english = U.EnglishClient == true          -- the core read the client's language once (lesson 84)
local function EnglishClient() return english end

-- Its language setting: nil (never chosen), 1 (automatic: the client's, English here) or 2 (English). Any other value,
-- or saved data we cannot read, is not English: the module stays off (the English as it is).
local function LmEnglish()
    local saved = rawget(_G, "LeaMapsDB")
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
    return ready and lmEnglish and db ~= nil and db.enabled == true and db.choice ~= "other" and english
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
U.SafeCall(Screen.Watch)          -- its windows' names, noted from our load, on or off (lesson 66)
local Chat = ns.Chat

-- Pins.lua's and Menu.lua's On and Off (each may be missing, or not loaded yet): each under the core's safe call.
local function Pins(what)
    for _, p in ipairs({ ns.Pins, ns.Menu }) do
        if type(p) == "table" and type(p[what]) == "function" then U.SafeCall(p[what]) end
    end
end

local function Sync()
    U.SafeCall(Screen.Sync)
    U.SafeCall(Chat.Sync)
end
ns.Sync = Sync

-- Begun in combat ("/uadd lm on" in a fight): the walker waits for the fight's end by a 1 s poll (U.AfterCombat).
-- At PLAYER_REGEN_ENABLED it walks at once (lesson 36), so ours shows as the fight ends, not up to a second later.
local waited = false

local function Begin()
    if not ns.On() then return end
    if type(InCombatLockdown) == "function" and InCombatLockdown() then waited = true end
    U.SafeCall(Chat.Install)
    U.SafeCall(Screen.Install)
    Sync()
    if ns.WordsWanted() then Pins("On") end
end

-- Off (db.enabled is false by now): everything of ours out.
local function End()
    Pins("Off")
    U.SafeCall(Chat.Remove)
    U.SafeCall(Screen.Remove)
    W.Forget()
end
ns.Begin, ns.End = Begin, End

-- Texts it keeps English on purpose, for U.Missed: a line with no small letters, a line with Cyrillic (ours, or its own
-- Russian language name), and its STAY texts (data: an English row kept on purpose has no Ukrainian, so the build
-- leaves it out of T; tools/lm_rules.py STAY and EXCLUDE give the reasons).
local function Keep(_, plain)
    return type(plain) ~= "string" or not plain:find("%l") or plain:find("[\208-\210]") ~= nil
end

local function Ready()
    if ready or not db or not Loaded(TARGET) then return end
    ready = true
    lmEnglish = LmEnglish()
    U.SafeCall(ns.Pick.Start)                         -- its saved language another one: the player's pick
    if EnglishClient() then U.SafeCall(ns.Pick.Install) end   -- «Українська» in its list, on or not
    if not lmEnglish then
        if EnglishClient() and db.enabled then
            Say("мова Leatrix Maps не англійська, тож переклад вимкнено. Після зміни мови - /reload.")
        end
        return
    end
    U.SafeCall(U.MissedModule, KEY, { addon = TARGET, keep = Keep,
        test = function(t) return W.Raw(t) ~= nil end })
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
            ns.Pick.Setup({ key = KEY, saved = "LeaMapsDB" })
        elseif name ~= TARGET then
            return
        end
        U.SafeCall(Ready)
    else
        U.SafeCall(Ready)
        -- Frames it makes at login (its option panels): walk again on the next frame (its language drop-down too).
        if ns.On() and C_Timer and C_Timer.After then C_Timer.After(0, function() U.SafeCall(Begin) end) end
        if ready and EnglishClient() and C_Timer and C_Timer.After then
            C_Timer.After(0, function() U.SafeCall(ns.Pick.Install) end)
        end
    end
end)

-- The hold key: the walker gives its own texts back itself (U.Walk); the rest follows here. Pins.lua: off while held,
-- on again at the release.
if U.OnOriginal then
    U.OnOriginal(function()
        if not ns.On() then return end
        U.SafeCall(Sync)
        if U.originalShown then Pins("Off") else Pins("On") end
    end, TITLE)
end

-- ── Status ────────────────────────────────────────────────────────────────────────────────────

local function Status()
    if not db then return "ще не завантажено" end
    if not EnglishClient() then return "не працює: клієнт не англійський" end
    if not ready then return "чекає: Leatrix Maps не завантажено" end
    if not db.enabled then return "вимкнено (/uadd lm on)" end
    if db.choice == "other" then return "не працює: у списку мов Leatrix Maps вибрано іншу мову (/uadd lm on)" end
    if not lmEnglish then return "не працює: мова Leatrix Maps не англійська (після зміни - /reload)" end
    return ("увімкнено: Leatrix Maps українською; рядків у вікнах: %d"):format(Screen.Count())
end

-- ── Commands ──────────────────────────────────────────────────────────────────────────────────

local HELP = {
    "/uadd lm on - Leatrix Maps українською",
    "/uadd lm off - вимкнути, Leatrix Maps знову англійською",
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
        Say("вимкнено. Leatrix Maps знову англійською.")
    else
        Say(Status())
        for _, line in ipairs(HELP) do U.Print("  " .. line) end
    end
end

U.RegisterModule(KEY, { title = TITLE, Status = Status, Command = Command })

-- For the checks (tools/harness): the module's parts, by name.
ns.Status, ns.Command, ns.LmEnglish = Status, Command, LmEnglish
