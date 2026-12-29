-- UADD - Scrap: start-up, on and off, the status line and "/uadd scrap ...". For Scrap2 (the addon Scrap, new since 1.0).
--
-- Words.lua knows ours by Scrap2's own locale keys and reads the English of each from its tables at run time. Where
-- they show:
--   * its windows, its welcome window, its settings page, its buttons at the bank: Screen.lua (the core walker);
--   * its menus: Menu.lua; its tooltips: Tips.lua; its chat lines: Chat.lua; its key bindings' names: Bindings.lua;
--   * its Sushi pop-ups: the core helper UADD/SushiPopups.lua.
-- Its window (Scrap_Window) and its settings (Scrap_Config) load later, on their own: each is walked when it loads.
-- Off, and while the hold key is held: its English everywhere it went in. Its saved data (tags, lists) is only read.
-- On a client that is not English the module does nothing. No English of Scrap2 is stored here. Scrap2 has no
-- language setting of its own (it follows the client's): nothing to add ours to (lesson 101).

local ADDON, ns = ...
local U = UADD
local db
local ready = false
local KEY, TITLE, TARGET = "scrap", "Scrap", "Scrap"
-- Parts that load later: its own two, and the game's guild bank (its button there is made then).
local LATER = { Scrap_Config = true, Scrap_Window = true, Blizzard_GuildBankUI = true }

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

local W, Screen, Menu, Tips, Chat, Bindings = ns.Words, ns.Screen, ns.Menu, ns.Tips, ns.Chat, ns.Bindings

-- ── On and off ────────────────────────────────────────────────────────────────────────────────

local function Sync()
    U.SafeCall(Bindings.Set, ns.WordsWanted())             -- first: the welcome window shows these names too
    U.SafeCall(Screen.Sync)
    U.SafeCall(Menu.Sync)
    U.SafeCall(Tips.Sync)
    U.SafeCall(U.SushiPopups.Sync, "scrap")
end
ns.Sync = Sync

-- Scrap2's own Sushi pop-ups (the core helper UADD/SushiPopups.lua): its code lives in these folders.
local OWNERS = { Scrap = true, Scrap_Config = true, Scrap_Window = true }

-- The font follows the text on a pop-up's texts, also later, when the library lends that text to another addon: with
-- Ukrainian on it ours, with anything else its own (U.CyrFollow, lesson 45).
local weak = { __mode = "k" }
local popFont, popHooked = setmetatable({}, weak), setmetatable({}, weak)
local Follow = ns.Guard(function(fs) U.CyrFollow(fs, popFont) end)
local function PopupFont(fs)
    if type(fs) ~= "table" then return end
    if not popHooked[fs] then
        popHooked[fs] = true
        hooksecurefunc(fs, "SetText", Follow)
    end
    Follow(fs)
end
local function PopupAfter(f)
    Screen.PopupItem(f)
    Screen.Fit(f)
end

-- Begun in combat ("/uadd scrap on" in a fight): at the fight's end the walker walks at once (lesson 36).
local waited = false

local function Begin()
    if not ns.On() then return end
    if type(InCombatLockdown) == "function" and InCombatLockdown() then waited = true end
    U.SafeCall(Tips.Install)
    U.SafeCall(Screen.Install)
    U.SafeCall(Menu.Install)
    U.SafeCall(Chat.Install)
    U.SafeCall(U.SushiPopups.Register, "scrap", { owners = OWNERS, wanted = ns.WordsWanted,
        uk = W.Popup, en = W.PopupEnglish, decide = PopupFont, after = PopupAfter })
    Sync()
end

-- Off (db.enabled is false by now): everything of ours out.
local function End()
    U.SafeCall(Bindings.Set, false)
    U.SafeCall(Chat.Remove)
    U.SafeCall(Tips.Remove)
    U.SafeCall(Menu.Remove)
    U.SafeCall(Screen.Remove)
    U.SafeCall(U.SushiPopups.Sync, "scrap")
    W.Forget()
end
ns.Begin, ns.End = Begin, End

-- Texts it keeps English on purpose, for U.Missed: one word alone (an item, a patron, a tag of the player's), a
-- line with no small letters.
local function Keep(_, plain)
    if type(plain) ~= "string" then return false end
    return not plain:find("%s") or not plain:find("%l")
end

local function Ready()
    if ready or not db or not Loaded(TARGET) or type(rawget(_G, "Scrap2")) ~= "table" then return end
    ready = true
    U.SafeCall(U.MissedModule, KEY, { addon = TARGET, keep = Keep,
        test = function(t) return W.Translate(t) ~= nil end })
    Begin()
end

-- A part that loaded later: its words, then its frames.
local function Later()
    W.Forget()
    if ns.On() then Begin() end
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
            U.SafeCall(Ready)
        elseif name == TARGET then
            U.SafeCall(Ready)
        elseif LATER[name] and ready and C_Timer and C_Timer.After then
            U.SafeCall(Screen.Rows)                     -- at once: its welcome window may open in this same frame
            C_Timer.After(0, function() U.SafeCall(Later) end)
        end
    else
        U.SafeCall(Ready)
        -- What it makes at login (its bindings' names, its buttons): again on the next frame.
        if C_Timer and C_Timer.After then C_Timer.After(0, function() U.SafeCall(Later) end) end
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
    if not ready then return "чекає: Scrap не завантажено" end
    if not db.enabled then return "вимкнено (/uadd scrap on)" end
    return ("увімкнено: Scrap українською; текстів наших: %d, змінено у вікнах: %d"):format(W.Count(), Screen.Count())
end

-- ── Commands ──────────────────────────────────────────────────────────────────────────────────

local HELP = {
    "/uadd scrap on - Scrap українською",
    "/uadd scrap off - вимкнути, Scrap знову англійською",
    "Назви предметів - з UALL Forever або ClassicUA; яких у них немає, лишаються англійською.",
    "Мітки, які ви створили самі, лишаються такими, як ви їх назвали.",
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
        Say("вимкнено. Scrap знову англійською.")
    else
        Say(Status())
        for _, line in ipairs(HELP) do U.Print("  " .. line) end
    end
end

U.RegisterModule("scrap", { title = TITLE, Status = Status, Command = Command })

-- For the checks (tools/harness): the module's parts, by name.
ns.Status, ns.Command = Status, Command
