-- UADD - TellMeWhen: start-up, on and off, the hold key, the status line and "/uadd tmw ...".
--
-- TellMeWhen keeps its words in an AceLocale table keyed by name. Where ours go in:
--   * Swap.lua: ours into that table; all it reads later (its options, prints, help) is ours.
--   * Static.lua: the keys it filled once at its load, built again from our templates.
--   * Copies.lua: the texts it copied out of the table at its load (conditions, icon types, handlers, DogTag docs).
--   * Game.lua: the game globals it shows (MANA, the stats, its Okay button), with their glossary words.
--   * Fonts.lua: a Cyrillic font wherever its windows show our words.
--   * Popup.lua: its restart question in the game's StaticPopup (U.Popups).
-- Its prints (AceConsole) read L when they print, so they are ours with no chat hook; while held or off, English.
-- Off, and while the hold key is held: English everywhere, in the order English first, then the fonts (lesson 45).
-- Its saved data and the game's globals are never written. On a client that is not English it does nothing.
-- No English of TellMeWhen is stored here.

local ADDON, ns = ...
local U = UADD
local db
local ready = false
local KEY, TITLE, TARGET = "tmw", "TellMeWhen", "TellMeWhen"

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

local Swap, Static, Copies, Fonts, Redraw, Popup = ns.Swap, ns.Static, ns.Copies, ns.Fonts, ns.Redraw, ns.Popup

local function Fight() return type(InCombatLockdown) == "function" and InCombatLockdown() end

-- The built lines (Static.Build) and the copies' walk (up to 30000 tables): never in combat (lesson 36); once at the
-- fight's end, with the last state. The table swap (Swap.Apply) is cheap: at once.
local buildWaiting = false
local tries = 0
local Retry
local function Build()
    if Fight() then buildWaiting = true return end
    local ok, waits = pcall(Static.Build)
    if ok and type(waits) == "number" and waits > 0 then Retry() end
    U.SafeCall(Copies.Fix)
end

-- The spell routes may answer "not yet" before UALL Forever or ClassicUA are ready: build again a few times.
Retry = function()
    tries = tries + 1
    if tries > 5 or not (C_Timer and C_Timer.After) then return end
    C_Timer.After(5, function()
        if not ns.WordsWanted() then return end
        if Fight() then buildWaiting = true return end
        local ok, waits = pcall(Static.Build)
        if ok and type(waits) == "number" and waits > 0 then Retry() end
    end)
end

-- Its open windows redrawn with the words of now, then the fonts (Redraw.lua, Fonts.lua). Both walk frames:
-- never in combat (lesson 36); once at the fight's end, with the last state.
local fontsWaiting = false
local function FontsSync()
    if Fight() then fontsWaiting = true return end
    U.SafeCall(Redraw.Run)
    U.SafeCall(Fonts.Sync)
end

local function Apply(on)
    if on then
        U.SafeCall(Swap.Apply)
        Build()
    else
        buildWaiting = false
        U.SafeCall(Copies.Restore)
        U.SafeCall(Static.Restore)
        U.SafeCall(Swap.Restore)
    end
    FontsSync()
    U.SafeCall(Popup.Sync)                -- its restart question (Popup.lua): the core keeps combat out
end
ns.Apply = Apply

-- Its options load on demand: the conditions and copies they add, and their frames, once they are there.
local optionsHook = false
local function OptionsLoaded()
    if not ns.WordsWanted() then return end
    if Fight() then buildWaiting = true else U.SafeCall(Copies.Fix) end
    FontsSync()
end

local function Begin()
    if not ns.On() then return end
    local TMW = rawget(_G, "TMW")
    if not optionsHook and type(TMW) == "table" and type(TMW.RegisterCallback) == "function" then
        optionsHook = pcall(TMW.RegisterCallback, TMW, "TMW_OPTIONS_LOADED", ns.Guard(OptionsLoaded))
    end
    U.SafeCall(Fonts.Install)
    U.SafeCall(ns.ChatLines.Start)
    Apply(ns.WordsWanted())
end

-- Off (db.enabled is false by now): everything of ours out, English first, then the fonts.
local function End()
    Apply(false)
    U.SafeCall(ns.ChatLines.Stop)
    U.SafeCall(Popup.Off)
    U.SafeCall(Fonts.Restore)
end
ns.Begin, ns.End = Begin, End

-- Texts it keeps English on purpose, for U.Missed: a line with no small letters.
local function Keep(_, plain)
    return type(plain) ~= "string" or not plain:find("%l")
end

local function Ready()
    if ready or not db or not Loaded(TARGET) or not Swap.Locale() then return end
    ready = true
    U.SafeCall(U.MissedModule, KEY, { addon = TARGET, keep = Keep,
        test = function(t) return Copies.Translate(t) ~= nil or ns.Game.Label(t) ~= nil end })
    Begin()
end

local frame = CreateFrame("Frame")
frame:RegisterEvent("ADDON_LOADED")
frame:RegisterEvent("PLAYER_LOGIN")
frame:RegisterEvent("PLAYER_REGEN_ENABLED")
frame:SetScript("OnEvent", function(_, event, name)
    if event == "PLAYER_REGEN_ENABLED" then
        if buildWaiting then
            buildWaiting = false
            if ns.WordsWanted() then Build() fontsWaiting = true end
        end
        if not fontsWaiting then return end
        fontsWaiting = false
        FontsSync()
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
        -- Its frames made at login, and conditions it registers then: once more on the next frame.
        if ns.On() and C_Timer and C_Timer.After then
            C_Timer.After(0, function() if ns.On() then Apply(ns.WordsWanted()) end end)
        end
    end
end)

-- The hold key: English while held, ours on release. Its open windows are redrawn (Redraw.lua); the fonts follow
-- each line's text.
if U.OnOriginal then
    U.OnOriginal(function()
        if not ns.On() then return end
        Apply(ns.WordsWanted())
    end, TITLE)
end

-- ── Status ────────────────────────────────────────────────────────────────────────────────────

local function Status()
    if not db then return "ще не завантажено" end
    if not EnglishClient() then return "не працює: клієнт не англійський" end
    if not ready then return "чекає: TellMeWhen не завантажено" end
    if not db.enabled then return "вимкнено (/uadd tmw on)" end
    return ("увімкнено: TellMeWhen українською; слів у таблиці: %d, готових рядків: %d, копій: %d")
        :format(Swap.Count() + Static.Count(), Static.Count(), Copies.Count())
end

-- ── Commands ──────────────────────────────────────────────────────────────────────────────────

local HELP = {
    "/uadd tmw on - TellMeWhen українською",
    "/uadd tmw off - вимкнути, TellMeWhen знову англійською",
}

local function Command(args)
    if not db then return Say("ще не завантажено.") end
    local cmd = (args or ""):lower():match("^(%S*)")
    if cmd == "on" then
        if db.enabled then return Say("вже увімкнено.") end
        db.enabled = true
        Begin()
        Say("увімкнено: TellMeWhen українською.")
    elseif cmd == "off" then
        if not db.enabled then return Say("вже вимкнено.") end
        db.enabled = false
        End()
        Say("вимкнено: TellMeWhen знову англійською.")
    else
        Say(Status())
        for _, line in ipairs(HELP) do U.Print("  " .. line) end
    end
end

-- The words it prints to the chat: its English while the chat's font has no Ukrainian letters (UADD/ChatTable.lua).
U.ChatTable(ns, { table = Swap.Locale, wrap = { { Swap, "Apply", "Restore" }, { Static, "Build", "Restore" } } })

U.RegisterModule(KEY, { title = TITLE, Status = Status, Command = Command })

-- For the checks (tools/harness): the module's parts, by name.
ns.Status, ns.Command = Status, Command
