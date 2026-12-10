-- UADD - Details! Damage Meter: its own tooltips and menus (the framework's cooltip: two frames, GameCooltipFrame1 and 2, with
-- pooled lines). Its toolbar menus, its option tips (filled on hover, lesson 53) and its button tips show there.
--   * A second core walker (U.Walk) on the two frames: each line's SetText and SetFontObject hooks, our font
--     (U.CyrOnLocked) read back, the English back on hold and off where ours still shows (lessons 2, 23, 32).
--   * The cooltip sets its line font by hand right after the text, in the same call (the core's font hook comes a
--     frame later, and no ShowCooltip walk runs in a fight): each line we answered gets our own SetFont post-hook.
--     While ours shows and the new file is not Cyrillic, the walker puts ours on again (its font object, else our
--     file at its size, read back: lessons 44, 45) or the English back. The addon's new font is the walker's record,
--     so off gives it back (lesson 32). Never on UADD's own font calls (a flag; U.Hooks.Busy).
--   * The cooltip is the framework's, shared by every addon built on it: a line is ours only while the cooltip's
--     host is a frame of Details (its name, or a frame its windows' walker knows). No answer is kept per line, so
--     a line another addon fills with the same English keeps it (lesson 1).
--   * A segments menu line that names a combat session: its NPC or zone through the routes (Names.lua Session).
--   * Lines it makes for a new menu: post-hooks on the library calls ShowCooltip and ShowSub (lesson 49: never a
--     HookScript on a library frame) walk the two frames, never in a fight (lesson 36: its lines already known keep
--     working by their own hooks). Each post-hook body runs under U.SafeCall.
-- Any error leaves the English as it was.

local _, ns = ...
local U = UADD
local find = string.find

local C = {}
ns.Cooltip = C

local FRAMES = { "GameCooltipFrame1", "GameCooltipFrame2" }
local DEPTH = 12

local function Fighting() return type(InCombatLockdown) == "function" and InCombatLockdown() end

local function Cool()
    local t = rawget(_G, "GameCooltip")
    return type(t) == "table" and t or nil
end

-- Is this frame (or one of its parents) a frame of Details?
local function Host(f)
    local known = ns.Screen and ns.Screen.W and ns.Screen.W.Known
    for _ = 1, DEPTH do
        if type(f) ~= "table" then return false end
        if known and known(f) then return true end
        local okN, name = pcall(f.GetName, f)
        name = okN and U.Plain(name) or nil
        if name and find(name, "^Details") then return true end
        local okP, p = pcall(f.GetParent, f)
        if not okP then return false end
        f = p
    end
    return false
end
C.Host = Host

local function Ours()
    local t = Cool()
    return t ~= nil and Host(rawget(t, "Host"))
end

local W
-- The addon set a line's font by hand while ours shows: ours again (read back), else the English (Walk.lua Apply).
local fontHooked, refixing = setmetatable({}, { __mode = "k" }), false
local function Refont(fs)
    if refixing or not W.Ours(fs) or (U.Hooks and U.Hooks.Busy()) then return end
    local ok, path = pcall(fs.GetFont, fs)
    if ok and U.IsCyrFont(path) then return end
    refixing = true
    local okA, err = pcall(W.Apply, fs)
    refixing = false
    if not okA then error(err, 0) end
end
local function OnFont(fs)
    local ok, err = pcall(Refont, fs)
    if ok then return end
    pcall(U.ReportError, tostring(err))
    pcall(U.Fault, "dt", tostring(err))
end
local function HookFont(fs)
    if fontHooked[fs] or not ns.On() or type(fs) ~= "table" or type(fs.SetFont) ~= "function" or U.Locked(fs) then return end
    fontHooked[fs] = true
    hooksecurefunc(fs, "SetFont", OnFont)
end
C.Refont = Refont

W = U.Walk({
    key = "dt",
    title = "Details! Damage Meter (cooltip)",
    On = function() return ns.On() end,
    Wanted = function() return ns.WordsWanted() end,
    roots = FRAMES,
    Lookup = function(en, fs)
        if not Ours() then return nil, false end
        local uk = ns.Words.Translate(en)
        if not uk then uk = ns.Names.Session(en) end             -- a session's NPC or zone (Names.lua)
        if not uk then ns.Screen.Miss(en, fs) end
        if uk then pcall(HookFont, fs) end
        return uk, false
    end,
    prefix = "GameCooltipFrame",
    font = true,
})
C.W = W

-- After the cooltip drew: walk its two frames for lines met the first time.
local function Shown()
    if not ns.On() or Fighting() then return end
    for _, name in ipairs(FRAMES) do
        local f = rawget(_G, name)
        if type(f) == "table" then W.Walk(f) end
    end
end
C.Shown = Shown

local hooked = false
local function HookCool()
    if hooked or not ns.On() then return end
    local t = Cool()
    if not t or type(hooksecurefunc) ~= "function" then return end
    hooked = true
    for _, m in ipairs({ "ShowCooltip", "ShowSub" }) do
        if type(rawget(t, m)) == "function" then
            hooksecurefunc(t, m, function() U.SafeCall(Shown) end)
        end
    end
end

function C.Install()
    if not ns.On() then return end
    U.SafeCall(HookCool)
    W.Install()
end
function C.Sync() W.Sync() end
function C.Remove()
    W.Sync()
    W.Remove()
    W.Forget()
end
function C.Count() return W.Count() end
