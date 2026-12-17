-- UADD - Baganator: start-up, on and off, the status line and "/uadd bgt ...".
--
-- Words.lua knows ours by the hash of each English text. Where they show:
--   * its windows, its dialogs, its options window and its Settings page: Screen.lua (the core walker, U.Walk);
--   * its game menus (MenuUtil): Menu.lua;
--   * its prints and its tooltip lines: Chat.lua (U.PrintHook, U.TipLines);
--   * its key binding names in the game's Key Bindings window: Bindings.lua (the only globals written, guarded).
-- Off, and while the hold key is held: its English everywhere it went in. Its saved data is never written. On a
-- client that is not English the module does nothing. No English of Baganator is stored here.
-- Baganator has no language setting of its own (it follows the client's, GetLocale): nothing to add ours to (lesson 101).

local ADDON, ns = ...
local U = UADD
local db
local ready = false
local KEY, TITLE, TARGET = "bgt", "Baganator", "Baganator"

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
local Chat, Menu, Bindings = ns.Chat, ns.Menu, ns.Bindings

local function Sync()
    U.SafeCall(Screen.Sync)
    U.SafeCall(Chat.Sync)
    U.SafeCall(Menu.Sync)
    U.SafeCall(Bindings.Set, ns.WordsWanted())
end
ns.Sync = Sync

-- Begun in combat ("/uadd bgt on" in a fight): the walker waits for the fight's end by a 1 s poll (U.AfterCombat).
-- At PLAYER_REGEN_ENABLED it walks at once (lesson 36), so ours shows as the fight ends, not up to a second later.
local waited = false

local function Begin()
    if not ns.On() then return end
    if type(InCombatLockdown) == "function" and InCombatLockdown() then waited = true end
    U.SafeCall(Chat.Install)
    U.SafeCall(Screen.Install)
    U.SafeCall(Menu.Install)
    Sync()
end

-- Off (db.enabled is false by now): everything of ours out.
local function End()
    U.SafeCall(Chat.Remove)
    U.SafeCall(Screen.Remove)
    U.SafeCall(Menu.Remove)
    U.SafeCall(Bindings.Set, false)
    W.Forget()
end
ns.Begin, ns.End = Begin, End

-- Texts it keeps English on purpose, for U.Missed: a line with no small letters, and its STAY texts by hash
-- (tools/bgt_rules.py STAY: skin and addon names, its author line, a slash command, short corner marks).
local STAY = {}
for _, h in ipairs({ "04d5e265", "0b87d28e", "0b87da37", "0b87da3b", "0b87da4b", "0b883456", "0d1cd50a", "0e152d5e",
    "17d95044", "3a7e2f4a", "3c5d8258", "6213e134", "777f55cd", "7c840507", "7c8905d5", "7c8a9a3b", "84b9e54d",
    "87d0b42a", "b3bf9b93", "b6499080", "dc0fb6e7", "f95f452a" }) do STAY[h] = true end
ns.STAY = STAY
local function Keep(_, plain)
    if type(plain) ~= "string" or not plain:find("%l") then return true end
    local ok, h = pcall(U.Hash, plain)
    return ok and STAY[h] == true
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
    if not ready then return "чекає: Baganator не завантажено" end
    if not db.enabled then return "вимкнено (/uadd bgt on)" end
    return ("увімкнено: Baganator українською; рядків у вікнах: %d"):format(Screen.Count())
end

-- ── Commands ──────────────────────────────────────────────────────────────────────────────────

local HELP = {
    "/uadd bgt on - Baganator українською",
    "/uadd bgt off - вимкнути, Baganator знову англійською",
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
        Say("вимкнено. Baganator знову англійською.")
    else
        Say(Status())
        for _, line in ipairs(HELP) do U.Print("  " .. line) end
    end
end

U.RegisterModule(KEY, { title = TITLE, Status = Status, Command = Command })

-- For the checks (tools/harness): the module's parts, by name.
ns.Status, ns.Command = Status, Command
