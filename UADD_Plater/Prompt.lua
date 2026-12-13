-- UADD - Plater: the framework's prompt windows (a yes/no prompt, a prompt with a text box, an error window). They
-- are the framework's, made once and reused by every addon built on it (Details too), so:
--   * The message is ours when it is a whole text of ours (a Plater text: Words.lua knows only Plater's English).
--   * The other texts of that window (its buttons, its title) are ours only while the message shows ours (read back:
--     a Plater text whose Ukrainian could not be drawn keeps the window whole English); when the next message is not,
--     they get their English back (lessons 23, 27: the window is reused, its last state must not stay). No answer is
--     kept per text. No other UADD module walks these windows (UADD_Details walks only Details' own named windows).
--   * A third core walker (U.Walk) on the three windows: SetText hooks, our font read back, the English back on
--     hold and off. The message's SetText post-hook makes the buttons follow (Follow). The framework's own show
--     functions are never wrapped (they are embedded in several addons' tables); the walk starts by the windows'
--     names (a new frame so named) and on their OnShow (the walker's own root hook).
--   * The text box's typed text is never touched (hints only).
-- Any error leaves the English as it was.

local _, ns = ...
local U = UADD
local find = string.find

local PR = {}
ns.Prompt = PR

local FRAMES = { "DetailsFrameworkPromptSimple", "DetailsFrameworkPrompt", "DetailsFrameworkErrorMessagePanel" }
PR.FRAMES = FRAMES
local MSG = { DetailsFrameworkPromptSimple = "prompt", DetailsFrameworkPrompt = "prompt",
    DetailsFrameworkErrorMessagePanel = "errorLabel" }

local function Gloss(id)
    local Gl = U.Glossary
    local fn = type(Gl) == "table" and Gl.Text
    if type(fn) ~= "function" then return nil end
    local ok, uk = pcall(fn, id)
    return ok and type(uk) == "string" and uk ~= "" and uk or nil
end

local W
local giving = false                             -- Follow gives a button its English (the walker's off branch)

local function NameOf(f)
    if type(f) ~= "table" then return nil end
    local ok, name = pcall(f.GetName, f)
    return ok and U.Plain(name) or nil
end

-- The prompt window a text sits in, and its message FontString.
local function Window(fs)
    local f = fs
    for _ = 1, 6 do
        if type(f) ~= "table" then return nil end
        local name = NameOf(f)
        if name and MSG[name] then
            local msg = rawget(f, MSG[name])
            return f, type(msg) == "table" and msg or nil
        end
        local ok, p = pcall(f.GetParent, f)
        if not ok then return nil end
        f = p
    end
    return nil
end

-- Shown now? A closed window asks nothing (lesson 12: its texts are set before it shows; its show walks it).
local function Open(frame)
    local ok, yes = pcall(frame.IsShown, frame)
    return ok and yes and true or false
end

-- Does this window show a Plater message now (the English we know, or ours of it)? Closed: no.
local function Mine(frame)
    if type(frame) ~= "table" or not Open(frame) then return false end
    local name = NameOf(frame)
    local msg = name and MSG[name] and rawget(frame, MSG[name])
    if type(msg) ~= "table" then return false end
    local ok, t = pcall(msg.GetText, msg)
    t = ok and U.Plain(t) or nil
    if not t or t == "" then return false end
    local r = W and W.Ours(msg)
    if r and r.uk == t then return true end
    return ns.Words.Translate(t) ~= nil
end
PR.Mine = Mine

-- Does the message show ours now (the walker's own, its font read back)? The buttons and title follow only that, never
-- "a Plater message": one whose Ukrainian could not be drawn stays English, and so do they (whole one or the other).
local function MsgOurs(msg)
    local r = type(msg) == "table" and W.Ours(msg)
    if not r then return false end
    local ok, t = pcall(msg.GetText, msg)
    return ok and U.Plain(t) == r.uk
end

local HookMessages
local function Lookup(en, fs)
    local frame, msg = Window(fs)
    if not frame or not Open(frame) then return nil, false end
    HookMessages()                               -- a window met first by a walk: its message hook goes on now
    if fs ~= msg then
        if not msg or not Mine(frame) then return nil, false end
        W.Hook(msg)                              -- the message first (a walk may meet a button before it)
        if not MsgOurs(msg) then return nil, false end
    end
    local uk = ns.Words.Translate(en)
    -- Its no button: by exact English (its hash is shared with a switch label, so no data row has it).
    if not uk and fs ~= msg and U.Plain(en) == "No" then uk = Gloss("ui.no") end
    return uk, false
end

W = U.Walk({
    key = "pl",
    title = "Plater (prompt)",
    On = function() return ns.On() end,
    Wanted = function() return ns.WordsWanted() and not giving end,
    roots = FRAMES,
    Lookup = Lookup,
    hints = true,
    prefix = FRAMES,
    font = true,
})
PR.W = W

-- Every text of the window but its message.
local function Others(frame, msg)
    local out, todo, n, seen = {}, { frame }, 1, 0
    while n > 0 and seen < 200 do
        local f = todo[n]
        todo[n], n = nil, n - 1
        seen = seen + 1
        local okR, regions = pcall(U.Regions, f)
        if okR and type(regions) == "table" then
            for _, r in ipairs(regions) do
                if r ~= msg and type(r.GetText) == "function" then out[#out + 1] = r end
            end
        end
        local okC, kids = pcall(U.Children, f)
        if okC and type(kids) == "table" then
            for _, k in ipairs(kids) do n = n + 1 todo[n] = k end
        end
    end
    return out
end

-- The message changed: the other texts follow it. Ours on the message (read back): each gets ours (the walker asks
-- again); else ours goes, its English back (only where ours still shows: the walker's off branch, lesson 23). A
-- Cyrillic message not yet ours is our own SetText in flight: the call around it decides.
local function Follow(frame)
    if type(frame) ~= "table" then return end
    local name = NameOf(frame)
    if not (name and MSG[name]) then return end
    local msg = rawget(frame, MSG[name])
    local mine = false
    if type(msg) == "table" and ns.WordsWanted() and ns.On() then
        local ok, t = pcall(msg.GetText, msg)
        if ok and type(t) == "string" and find(t, "[\208-\211]") and not W.Ours(msg) then return end
        if Mine(frame) then
            W.Hook(msg)
            mine = MsgOurs(msg)
        end
    end
    for _, fs in ipairs(Others(frame, msg)) do
        if mine then
            if ns.On() then W.Hook(fs) end
        elseif W.Ours(fs) then
            giving = true
            local ok, err = pcall(W.Apply, fs)
            giving = false
            if not ok then error(err, 0) end
        end
    end
end
PR.Follow = function(frame) U.SafeCall(Follow, frame) end

-- The message's SetText post-hook (on or off: it only gives back when off), one per window.
local msgHooked = setmetatable({}, { __mode = "k" })
function HookMessages()
    for _, name in ipairs(FRAMES) do
        local f = rawget(_G, name)
        local msg = type(f) == "table" and rawget(f, MSG[name])
        if type(msg) == "table" and not msgHooked[msg] and type(msg.SetText) == "function" and not U.Locked(msg) then
            msgHooked[msg] = true
            hooksecurefunc(msg, "SetText", function()
                local ok, err = pcall(Follow, f)
                if not ok then
                    pcall(U.ReportError, tostring(err))
                    pcall(U.Fault, "pl", tostring(err))
                end
            end)
        end
    end
end

-- The windows are made at their first use: the first one made wakes the walker (Wake.lua's gate, lesson 84), then the
-- walker's OnNewFrame starts a walk by name; the message hook goes on at the next install or sync, and on each walk of
-- a window (its OnShow).
function PR.Install()
    if not ns.On() or not ns.Wake.Ready("prompt") then return end   -- no prompt window yet: nothing to walk
    U.SafeCall(HookMessages)
    W.Install()
end
function PR.Sync()
    if ns.On() and not ns.Wake.Awake("prompt") then return PR.Install() end   -- asleep: nothing of ours shows yet
    if ns.On() then U.SafeCall(HookMessages) end  -- hooks go on only while on (lesson 37)
    W.Sync()
end
function PR.Remove()
    W.Sync()
    W.Remove()
    W.Forget()
end
function PR.Shown(frame)
    if not ns.On() then return end
    if not ns.Wake.Awake("prompt") then return PR.Install() end   -- wakes it: its install walks every window
    U.SafeCall(HookMessages)
    if type(frame) == "table" then W.Walk(frame) end
end
function PR.Count() return W.Count() end
