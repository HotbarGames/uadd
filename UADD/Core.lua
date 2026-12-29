-- UADD core: shared helpers, the list of modules and the /uadd command.
-- A module (for example UADD_Questie) is its own addon. It calls UADD.RegisterModule once,
-- keeps its settings in UADD.DB(key) and answers "/uadd <key> ...".

local ADDON = ...

UADD = UADD or {}
local U = UADD

local function Meta(addon, field)
    local get = (C_AddOns and C_AddOns.GetAddOnMetadata) or GetAddOnMetadata
    if type(get) ~= "function" then return nil end
    local ok, value = pcall(get, addon, field)
    return ok and value or nil
end
U.Meta = Meta
U.version = Meta(ADDON, "Version") or "?"

-- ── Chat output ───────────────────────────────────────────────────────────────────────────────

function U.Print(msg)
    if U.quiet then                      -- UADD/Safe.lua turns a module off without its chat lines
        if type(U.quietSink) == "function" then pcall(U.quietSink, msg) end   -- AllModules.lua reads them
        return
    end
    local frame = DEFAULT_CHAT_FRAME
    local text = "|cff4fc3f7UADD|r " .. tostring(msg)
    if U.ChatDraws and not U.ChatDraws(frame, text) then text = U.ChatLatin(text) end   -- never boxes (Print.lua)
    if frame and frame.AddMessage then frame:AddMessage(text) else print(text) end
end

-- ── SafeCall: pcall that reports each different error once ────────────────────────────────────
-- Reported once per place (file:line), at most 50 places a session: an error with a changing text
-- (a number, a name in it) must not grow the table or flood the chat. Each error also goes to
-- U.OnFault (UADD/Safe.lua): a module that keeps failing is turned off, its English back.

local reported, nReported, MAX_REPORTED = {}, 0, 50

function U.ReportError(err)
    err = tostring(err)
    U.lastError = err
    local at = err:match("^(.-:%d+):") or err:sub(1, 80)
    if not reported[at] and nReported < MAX_REPORTED then
        reported[at], nReported = true, nReported + 1
        U.Print("|cffff6060помилка:|r " .. err)
    end
end

local function Finish(ok, ...)
    if not ok then
        local err = tostring((...))
        U.ReportError(err)
        if U.OnFault then pcall(U.OnFault, err) end
    end
    return ok, ...
end
U.ReportedCount = function() return nReported end   -- for the checks

-- Returns ok, results... like pcall. Never throws.
function U.SafeCall(fn, ...)
    if type(fn) ~= "function" then return false, "not a function" end
    return Finish(pcall(fn, ...))
end

-- ── Plain: a text we may read, or nil ─────────────────────────────────────────────────────────
-- The client can hand our code "secret" strings (tooltip lines in combat, for example): any
-- index, match or compare on one throws. Plain(v) is v when it is a string we may read, else nil.
-- Use it on every text read back from the game (GetText and the like) before touching it.

local isSecret = rawget(_G, "issecretvalue")
local function IsEmpty(s) return s == "" end

-- Every hook of every module calls it, many times a line (lesson 84): the client's kind is decided once here.
if type(isSecret) == "function" then
    function U.Plain(v)
        if type(v) ~= "string" then return nil end
        local ok, secret = pcall(isSecret, v)
        if ok and not secret then return v end
        return nil
    end
else
    function U.Plain(v)
        if type(v) ~= "string" or not pcall(IsEmpty, v) then return nil end
        return v
    end
end

-- ── Secret: any value, not only a text (lesson 98) ────────────────────────────────────────────
-- Another addon's frame may answer IsVisible, IsShown, IsForbidden, GetOwner and the like with a secret value
-- (UADD 1.6.1, 2026-12-16: "attempt to perform boolean test on local 'yes' (a secret boolean value"). Even a
-- boolean test on one (`ok and yes`, `not no`, `if v`) throws, and it runs outside the pcall that read it.
-- U.Secret(v): true when v is secret (or the question throws). U.Yes(v): true only for a set value that is not
-- secret. Ask before any test of a value read from a frame; a secret one counts as "no" (not shown, no text).
-- U.IsSecret(v): the client's issecretvalue itself (a C call that takes any value), or a "no" without it. Busy paths
-- (a walk's or the key judge's question on every frame) keep it as a local and ask it straight: U.Secret's call and
-- pcall cost the key judge's press ~30k steps in the bench (lesson 84).
U.IsSecret = type(isSecret) == "function" and isSecret or function() return false end
if type(isSecret) == "function" then
    function U.Secret(v)
        local ok, secret = pcall(isSecret, v)
        if not ok or secret then return true end
        return false
    end
    function U.Yes(v)
        local ok, secret = pcall(isSecret, v)
        if not ok or secret then return false end
        return v and true or false
    end
else
    function U.Secret() return false end
    function U.Yes(v) return v and true or false end
end
-- A table we may not look into (not secret, yet any index throws, lesson 98 again): U.CanRead (UADD/Access.lua).

-- The client's language never changes in a session, and every module's ns.On() runs on each hook of a busy
-- path (lesson 84): it is read once here, and each module keeps this answer (true: an English client).
do
    local l = type(GetLocale) == "function" and GetLocale() or "enUS"
    U.EnglishClient = l == "enUS" or l == "enGB"
end

-- ── Saved settings ────────────────────────────────────────────────────────────────────────────

-- UADD_DB = { modules = { [key] = { ...module settings... } } }
function U.DB(key)
    if type(UADD_DB) ~= "table" then UADD_DB = {} end
    if type(UADD_DB.modules) ~= "table" then UADD_DB.modules = {} end
    if key == nil then return UADD_DB end
    local db = UADD_DB.modules[key]
    if type(db) ~= "table" then
        db = {}
        UADD_DB.modules[key] = db
    end
    return db
end

-- A Ukrainian name another module already saved (UADD_DB.modules.<key>.cache), or nil. Read only.
-- kind: "zones" (dungeons, wings, zones) or "Npc" (bosses), both keyed by the English name.
-- The Dungeon Journal's copy first (it has every dungeon and boss), then Questie's (zones only).
function U.CachedName(kind, en)
    if type(en) ~= "string" or type(UADD_DB) ~= "table" or type(UADD_DB.modules) ~= "table" then return nil end
    for _, key in ipairs({ "dj", "questie" }) do
        local m = UADD_DB.modules[key]
        local c = type(m) == "table" and type(m.cache) == "table" and m.cache[kind]
        local uk = type(c) == "table" and c[en]
        if type(uk) == "string" and uk ~= "" then return uk end
    end
    return nil
end

-- ── Modules ───────────────────────────────────────────────────────────────────────────────────

-- spec = { title = "Questie", Status = function() return "text" end,
--          Command = function(args) end, help = { "line", ... } }
U.modules, U.order = {}, {}

function U.RegisterModule(key, spec)
    if type(key) ~= "string" or type(spec) ~= "table" then return end
    key = key:lower()
    if not U.modules[key] then U.order[#U.order + 1] = key end
    U.modules[key] = spec
end

local function StatusOf(spec)
    if type(spec.Status) ~= "function" then return "" end
    local ok, text = U.SafeCall(spec.Status)
    return ok and tostring(text or "") or "стан невідомий"
end

-- The show-original key: the same lines as the login notice (UADD/Original.lua), or Shift without
-- UALL Forever and ClassicUA. Nothing when that code fails: the list still prints.
local function KeyLines()
    local ok, lines = U.SafeCall(function() return U.KeyNoticeLines() end)
    if not ok or type(lines) ~= "table" then return end
    if #lines == 0 then lines = { "Затисніть Shift — вікна аддонів покажуть англійський оригінал." } end
    for _, line in ipairs(lines) do U.Print(line) end
end

-- Testing: one window (TestPanel.lua). perf, cpu, missed, selftest and "test fonts" still work, unlisted.
local function TestLine() U.Print("  /uadd test — вікно перевірки для тестувальників: запис, перевірки, збереження") end

local function ListModules()
    U.Print("версія " .. U.version .. ". Модулі:")
    if #U.order == 0 then
        U.Print("  жодного. Увімкніть, наприклад, UADD - Questie у списку аддонів.")
        TestLine()
        KeyLines()
        return
    end
    for _, key in ipairs(U.order) do
        local spec = U.modules[key]
        U.Print(("  |cffffd200%s|r (%s): %s"):format(key, spec.title or key, StatusOf(spec)))
    end
    U.Print("Більше: /uadd <модуль>, наприклад /uadd " .. U.order[1])
    if U.AllHelp then U.Print("  " .. U.AllHelp) end
    U.Print("  /uadd combat on|off — чи діє клавіша оригіналу в бою (типово ні)")
    TestLine()
    KeyLines()
    if U.HealthLines then for _, line in ipairs(U.HealthLines()) do U.Print(line) end end
end

-- /uadd combat on: the show-original key does nothing in a fight (the default); off: it works there too.
local function CombatKey(arg)
    arg = (arg or ""):lower()
    if arg == "on" then U.DB().keyInCombat = nil elseif arg == "off" then U.DB().keyInCombat = true end
    if U.IgnoreKeyInCombat() then
        U.Print("У бою клавіша оригіналу не діє. Увімкнути її в бою: /uadd combat off")
    else
        U.Print("У бою клавіша оригіналу діє. Вимкнути її в бою: /uadd combat on")
    end
end

local function Ms(v) return v and ("%.2f"):format(v) or "—" end

-- /uadd perf: the time each module took on the last key down and up (UADD.originalPerf).
local function Perf()
    local perf = U.originalPerf or {}
    U.Print("Показ оригіналу, мс (клавіша вниз / вгору), останній раз:")
    local down, up, any = 0, 0, false
    for _, p in ipairs(perf) do
        U.Print(("  |cffffd200%s|r: %s / %s"):format(p.name, Ms(p.down), Ms(p.up)))
        down, up, any = down + (p.down or 0), up + (p.up or 0), any or p.down ~= nil
    end
    if any then U.Print(("  разом: %s / %s"):format(Ms(down), Ms(up)))
    else U.Print("  ще не було: затисніть клавішу оригіналу й спробуйте знову.") end
    U.Print("  UALL Forever: свій час не показує, його список написів закритий для інших аддонів.")
end

SLASH_UADD1 = "/uadd"
SlashCmdList.UADD = function(msg)
    msg = type(msg) == "string" and msg or ""
    local first, rest = msg:match("^%s*(%S*)%s*(.-)%s*$")
    first = (first or ""):lower()
    local spec = U.modules[first]
    if first == "perf" and not spec then
        Perf()
    elseif first == "cpu" and not spec and U.CpuCommand then
        U.SafeCall(U.CpuCommand)                    -- UADD's share of the addons' CPU time (Perf.lua)
    elseif first == "combat" and not spec then
        CombatKey(rest)
    elseif first == "missed" and not spec and U.MissedCommand then
        U.MissedCommand(rest)
        if U.TestPanel then U.SafeCall(U.TestPanel.Sync) end    -- an open /uadd test window shows the new state
    elseif first == "selftest" and not spec and U.SelfTestCommand then
        U.SafeCall(U.SelfTestCommand, rest)
    elseif first == "audit" and not spec and U.SelfTestCommand then
        U.SafeCall(U.SelfTestCommand, rest, true)   -- the selftest that lists English left and cut text (SelfTestAudit.lua)
    elseif first == "test" and not spec and (rest or ""):lower() == "fonts" and U.TestCommand then
        U.SafeCall(U.TestCommand, "")               -- the glyph window alone (TestWindow.lua), unlisted
    elseif first == "test" and not spec and U.TestPanelCommand then
        U.SafeCall(U.TestPanelCommand)              -- the tester's window (TestPanel.lua)
    elseif first == "all" and not spec and U.AllCommand then
        U.SafeCall(U.AllCommand, rest)              -- every module off or on (AllModules.lua)
    elseif spec and type(spec.Command) == "function" then
        -- "/uadd <key> on" installs the module: an error in it turns the module off at once (Safe.lua).
        U.installing = (rest or ""):lower():match("^on") and first or nil
        -- On, off or any command, also with the hold key held: each font given back really goes back (FontObject.lua).
        U.SafeCall(U.FontsForced, spec.Command, rest or "")
        U.installing = nil
    else
        ListModules()
    end
end

-- ── Events ────────────────────────────────────────────────────────────────────────────────────

local frame = CreateFrame("Frame")
frame:RegisterEvent("ADDON_LOADED")
frame:RegisterEvent("PLAYER_LOGIN")
-- Seconds after login before the key notice, so it comes after the game's and other addons' login lines.
local NOTICE_DELAY = 4

local function KeyNotice() if U.KeyNotice then U.SafeCall(U.KeyNotice) end end

frame:SetScript("OnEvent", function(_, event, name)
    if event == "ADDON_LOADED" and name == ADDON then
        U.DB()
        U.DB().version = U.version
    elseif event == "PLAYER_LOGIN" then
        -- Which key shows the English: once, and again when UALL Forever or ClassicUA comes or goes.
        if C_Timer and type(C_Timer.After) == "function" then
            pcall(C_Timer.After, NOTICE_DELAY, KeyNotice)
        else
            KeyNotice()
        end
    end
    -- LibSharedMedia may arrive with any later addon (Questie embeds it), so try each time.
    if U.RegisterFont then U.SafeCall(U.RegisterFont) end
end)
