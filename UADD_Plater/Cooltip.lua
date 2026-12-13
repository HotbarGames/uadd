-- UADD - Plater: its own tooltips and menus (the framework's cooltip: two frames, GameCooltipFrame1 and 2, with
-- pooled lines). Its option tips, its minimap menu and its script list menus show there.
--   * The cooltip is the framework's, shared with every addon built on it (UADD_Details walks the same two frames
--     with its own walker): a line is ours only while the cooltip's host is a frame of Plater, by its parent chain
--     (a name that starts with Plater, its minimap button, or a frame its windows' walker knows). No answer is kept
--     per line, so a line another addon fills with the same English keeps it (lesson 1).
--   * A second core walker (U.Walk) on the two frames: each line's SetText and SetFontObject hooks, our font
--     (U.CyrOnLocked) read back, the English back on hold and off where ours still shows (lessons 2, 23, 32).
--   * The cooltip sets a line's font by hand right after its text: each line we answered gets our own SetFont
--     post-hook (lesson 83), as UADD_Details' Cooltip.lua.
--   * Lines it makes for a new menu: post-hooks on the library calls ShowCooltip and ShowSub (lesson 49: never a
--     HookScript on a library frame) walk the two frames, never in a fight (lesson 36). hooksecurefunc writes the
--     cooltip's table: each of the two fields gets a wrapper that runs the library's own body first, unchanged, then
--     ours under U.SafeCall. Installed once, while on; it stays when off (its body then does nothing).
-- Any error leaves the English as it was.

local _, ns = ...
local U = UADD
local find = string.find

local C = {}
ns.Cooltip = C

local FRAMES = { "GameCooltipFrame1", "GameCooltipFrame2" }
local DEPTH = 24                                   -- its option widgets sit deep under the options window

local function Fighting() return type(InCombatLockdown) == "function" and InCombatLockdown() end

local function Cool()
    local t = rawget(_G, "GameCooltip2") or rawget(_G, "GameCooltip")
    return type(t) == "table" and t or nil
end

-- Is this frame (or one of its parents) a frame of Plater? Never a nameplate (their names start NamePlate).
local function Host(f)
    local known = ns.Screen and ns.Screen.W and ns.Screen.W.Known
    for _ = 1, DEPTH do
        if type(f) ~= "table" then return false end
        if known and known(f) then return true end
        local okN, name = pcall(f.GetName, f)
        name = okN and U.Plain(name) or nil
        if name and (find(name, "^Plater") or find(name, "^LibDBIcon10_Plater")) then return true end
        local okP, p = pcall(f.GetParent, f)
        if not okP then return false end
        f = p
    end
    return false
end
C.Host = Host

-- The last host asked and its answer (lesson 84: the walk asks on every line of one cooltip).
local lastHost, lastOurs = nil, false
local function Ours()
    local t = Cool()
    if not t then return false end
    local h = rawget(t, "Host")
    if h ~= lastHost then lastHost, lastOurs = h, Host(h) end
    return lastOurs
end
C.Ours = Ours

local W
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
    pcall(U.Fault, "pl", tostring(err))
end
local function HookFont(fs)
    if fontHooked[fs] or not ns.On() or type(fs) ~= "table" or type(fs.SetFont) ~= "function" or U.Locked(fs) then return end
    fontHooked[fs] = true
    hooksecurefunc(fs, "SetFont", OnFont)
end
C.Refont = Refont

W = U.Walk({
    key = "pl",
    title = "Plater (cooltip)",
    On = function() return ns.On() end,
    Wanted = function() return ns.WordsWanted() end,
    roots = FRAMES,
    Lookup = function(en, fs)
        if not Ours() then return nil, false end
        local uk = ns.Words.Translate(en)
        if not uk then ns.Screen.Miss(en, fs) return nil, false end
        -- The player's own text (a profile name; a script's name, desc or option shown for a row of its lists: asked
        -- by the cooltip's host, lesson 13) stays as typed.
        if ns.Player.Label(lastHost, en) then return nil, false end
        pcall(HookFont, fs)
        return uk, false
    end,
    prefix = "GameCooltipFrame",
    font = true,
})
C.W = W

-- The walker wakes at the first show for a host of Plater (lesson 84): till then no walker of ours is installed on
-- the cooltip (its new-frame handler ran on every frame the game makes), and a line of another host has no answer.
local awake = false
local function Wake()
    if awake then return end
    awake = true
    W.Install()
end

-- After the cooltip drew: walk its two frames for lines met the first time (only for a host of Plater).
local function Shown()
    lastHost = nil                                -- a new show: its host asked again
    if not ns.On() or Fighting() or not Ours() then return end
    Wake()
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
        if type(rawget(t, m)) == "function" then    -- t[m] becomes the wrapper (see the head of this file)
            hooksecurefunc(t, m, function() U.SafeCall(Shown) end)
        end
    end
end

function C.Install()
    if not ns.On() then return end
    U.SafeCall(HookCool)
    if awake then W.Install() end
end
function C.Sync() if awake or not ns.On() then W.Sync() end end   -- asleep and on: nothing of ours shows yet
function C.Remove()
    W.Sync()
    W.Remove()
    W.Forget()
end
function C.Count() return W.Count() end
