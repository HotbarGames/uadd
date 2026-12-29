-- UADD.WidgetMethods(kind): the method table that all widgets of one kind share ("Frame", "Button", ...),
-- for a hook on a method (CreateFontString) that covers every widget of that kind. nil when there is none.
--
-- It never makes an EditBox: a new one is shown with autoFocus on and takes the keyboard for good (Enter
-- no longer opens chat; docs/LESSONS2.md lesson 16). An EditBox's table comes from one the game already
-- has (the chat edit box). Other kinds are made once, hidden at once, and kept.

local U = UADD
local C = U.PerfN or {}                 -- call counts for /uadd cpu (UADD/Perf.lua)

local cache = {}
local EXISTING = { EditBox = { "ChatFrame1EditBox", "ChatFrame2EditBox", "ChatFrame3EditBox" } }

local function Methods(f)
    local mt = type(f) == "table" and getmetatable(f)
    local t = type(mt) == "table" and mt.__index
    return type(t) == "table" and t or nil
end

function U.WidgetMethods(kind)
    if type(kind) ~= "string" then return nil end
    if cache[kind] then return cache[kind] end
    local t
    if EXISTING[kind] then
        for _, name in ipairs(EXISTING[kind]) do
            local f = rawget(_G, name)
            if type(f) == "table" and f.IsObjectType and f:IsObjectType(kind) then
                t = Methods(f)
                if t then break end
            end
        end
    else
        local ok, f = pcall(CreateFrame, kind)
        if ok and f then
            f:Hide()
            t = Methods(f)
        end
    end
    cache[kind] = t
    return t
end

-- U.OnNewFrame(fn) and U.OnNewFontString(fn): fn(kind, name, parent) after each CreateFrame of the game, and
-- fn(frame) after each CreateFontString of a frame kind. Every frame the game makes passes here (a BG makes
-- hundreds: nameplates, raid frames), so there is one hook for all modules, each fn runs under U.SafeCall
-- (an error is counted for its module and goes no further, lesson 35), and each fn must leave at once, with a
-- type or table look-up, for a frame that is not its addon's. Odd arguments (nil, a number, a name with no
-- frame, a table that is no frame) reach fn as they came; a frame or parent we may not read reaches none.
local CanRead = U.CanRead
local onFrame, onFont, fontHooked = {}, {}, {}
local FONT_KINDS = { "Frame", "Button", "CheckButton", "StatusBar", "ScrollFrame", "Slider", "EditBox" }

-- Cheap on a busy path (lesson 84): each fn under a plain pcall, and an error goes to U.SafeCall (reported and
-- counted for its module, as a U.SafeCall of fn would). A frame of the game's busy families (U.GameMade, by its
-- own name) reaches no fn: each one left at once for it; for font strings that answer is kept per frame (weak).
local function Throw(err) error(err, 0) end
local Busy, busy = nil, setmetatable({}, { __mode = "k" })
-- With /uadd missed on each fan-out's time is noted once (Perf.lua frameMs / fontMs: the slowest frame or text, a
-- frame burst's sum), all handlers together: a clock read per handler cost more than most handlers (PerfPath.lua).
-- Its label, built once when a handler registers: how many handlers ran.
local frameWhat, fontWhat = "all 0 handlers", "all 0 handlers"
-- Recorder on: PerfPath.lua's U.PerfFan runs the same loop, timed; off: only the lean loop below.
local function RunFrame(kind, name, parent)
    if C.on then C.frame = (C.frame or 0) + 1 end
    if type(name) == "string" and Busy(name) then return end
    -- A parent we may not read (or the name of one) reaches no handler: its first index would throw (lesson 98 again).
    local p = parent
    if type(p) == "string" then p = U.Plain(p) and rawget(_G, p) end
    if type(p) == "table" and not CanRead(p) then return end
    if C.on then return U.PerfFan("frameMs", onFrame, frameWhat, Throw, kind, name, parent) end
    for i = 1, #onFrame do
        local ok, err = pcall(onFrame[i], kind, name, parent)
        if not ok then U.SafeCall(Throw, err) end
    end
end
local function RunFont(self)
    if C.on then C.font = (C.font or 0) + 1 end
    if type(self) == "table" then
        local b = busy[self]
        if b == nil then
            b = not CanRead(self)                      -- as RunFrame's parent; asked once per frame
            if not b then
                local ok, g = pcall(U.GameMade, self)  -- an odd table (its look-up throws): not the game's
                b = ok and g == true
            end
            busy[self] = b
        end
        if b then return end
    end
    if C.on then return U.PerfFan("fontMs", onFont, fontWhat, Throw, self) end
    for i = 1, #onFont do
        local ok, err = pcall(onFont[i], self)
        if not ok then U.SafeCall(Throw, err) end
    end
end
U.NewFrameRun, U.NewFontRun = RunFrame, RunFont                   -- for the checks

function U.OnNewFrame(fn)
    if type(fn) ~= "function" then return false end
    onFrame[#onFrame + 1] = fn
    frameWhat = "all " .. #onFrame .. " handlers"
    if #onFrame == 1 and type(hooksecurefunc) == "function" then
        local ok = pcall(hooksecurefunc, "CreateFrame", RunFrame)
        if not ok then onFrame[1] = nil return false end
    end
    return true
end

-- A frame of the game's busy families (nameplates, raid, party and arena frames: a BG makes them by the
-- hundred), told by its own name only: no parent walk. A module's CreateFontString hook leaves at once then.
local GAME = { "NamePlate", "CompactRaid", "CompactParty", "CompactArena", "CompactUnitFrame" }
Busy = function(name)                               -- a busy family's name (name: a string, maybe secret)
    if not U.Plain(name) then return false end
    for i = 1, #GAME do
        local g = GAME[i]
        if name:sub(1, #g) == g then return true end
    end
    return false
end
function U.GameMade(f)
    local get = CanRead(f) and f.GetName
    if type(get) ~= "function" then return false end
    local ok, name = pcall(get, f)
    return ok and type(name) == "string" and Busy(name)
end

-- Wait while the player is in combat (nothing of ours is worth a hitch then): true when fn was put off.
function U.AfterCombat(fn)
    if type(InCombatLockdown) ~= "function" or not InCombatLockdown() then return false end
    if C_Timer and C_Timer.After then C_Timer.After(1, fn) end
    return true
end

function U.OnNewFontString(fn)
    if type(fn) ~= "function" then return false end
    onFont[#onFont + 1] = fn
    fontWhat = "all " .. #onFont .. " handlers"
    for _, kind in ipairs(FONT_KINDS) do
        local t = U.WidgetMethods(kind)      -- never a new EditBox: it would take the keyboard
        if t and not fontHooked[t] and type(t.CreateFontString) == "function" then
            if pcall(hooksecurefunc, t, "CreateFontString", RunFont) then fontHooked[t] = true end
        end
    end
    return true
end

-- U.HookRefused(f): true when f's HookScript is a library's that refuses it, not the game's. LibQTip's tooltips
-- (RareScanner's map pins) have one: it calls the error handler itself, so a pcall cannot stop the report
-- (docs/LESSONS6.md lesson 49). Such a frame is never hooked by script: hook the library's own call instead.
-- A HookScript set on the frame itself (a wrapper of someone's) counts as refused too: the game's is never there.
function U.HookRefused(f)
    if type(f) ~= "table" then return true end
    local ok, h = pcall(function() return f.HookScript end)
    if not ok or type(h) ~= "function" or rawget(f, "HookScript") ~= nil then return true end   -- its own wrapper
    local libs = type(LibStub) == "table" and rawget(LibStub, "libs")
    for _, lib in pairs(type(libs) == "table" and libs or {}) do
        local p = type(lib) == "table" and rawget(lib, "tipPrototype")
        if type(p) == "table" and rawget(p, "HookScript") == h then return true end
    end
    return false
end

-- U.HookScript(f, script, fn): f:HookScript(script, fn) under pcall, only on a frame that allows it. True: hooked.
function U.HookScript(f, script, fn)
    if U.HookRefused(f) then return false end
    return (pcall(f.HookScript, f, script, fn))
end
