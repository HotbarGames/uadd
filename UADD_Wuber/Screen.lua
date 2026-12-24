-- UADD - Wuber: all its labels, hover tips and search rows at once: the hold key, on and off.
--
-- Wuber's theme lists all its font strings (T.allText), so nothing is walked: the visible ones turn at once, the hidden
-- ones a few milliseconds a frame, then Wuber's own refresh redraws what it has open. One label or tip: Labels.lua.

local _, ns = ...
local U = UADD

local type, pcall, pairs, ipairs, next = type, pcall, pairs, ipairs, next
local weak = { __mode = "k" }
local BUDGET = 4                          -- milliseconds a frame for the hidden labels

-- Words Settings keeps and draws later: what its search looks through and shows, and the name of each badge
-- (UI/Settings/Panel.lua:713).
local rows = setmetatable({}, weak)
local ROW, BADGE = { "label", "desc", "tip" }, { "badgeName" }
local function Index(ours, how)
    local Rows = ns.Mod("UI.Settings.Rows")
    local st = Rows and Rows.st
    local function Turn(all, names)
        for _, rec in ipairs(type(all) == "table" and all or {}) do
            if type(rec) == "table" then
                local list = rows[rec] or {}
                for _, field in ipairs(names) do ns.TurnSlot(list, rec, field, ours, how) end
                rows[rec] = not ours and list or nil
            end
        end
    end
    if type(st) ~= "table" then return end
    Turn(st.index, ROW)
    Turn(st.badges, BADGE)
end

local turn = 0                            -- the newest turn; an older one's slices stop
local rest = {}

local function Held(fn, ...)              -- Wuber lays each card out once, at the end
    local T = ns.Theme()
    if T and type(T.LayoutsHeld) == "function" then return T.LayoutsHeld(fn, ...) end
    return fn(...)
end

local function Clock() return type(debugprofilestop) == "function" and debugprofilestop() or 0 end

local function Slice(mine, ours, how)
    if mine ~= turn then return end
    if U.AfterCombat(function() ns.Guard(Slice)(mine, ours, how) end) then return end
    Held(function()
        local start, n = Clock(), 0
        local fs = next(rest)
        while fs do
            rest[fs] = nil
            pcall(ns.TurnLabel, fs, ours, how)
            n = n + 1
            if n >= 400 or Clock() - start > BUDGET then break end
            fs = next(rest)
        end
    end)
    if next(rest) then C_Timer.After(0, function() ns.Guard(Slice)(mine, ours, how) end) end
end

local REFRESH = {
    { "UI", "Refresh", true }, { "Driver", "Refresh", true }, { "Map", "Refresh" }, { "UI", "UpdateSettings" },
    { "UI", "UpdateTrips" }, { "UI", "UpdateStatusBar" }, { "Eats", "RefreshCard" }, { "Eats", "RefreshConsole" },
    { "Stow", "RefreshShelf" },
}

-- Wuber's own redraws: words only, the open page, tab and scroll stay.
function ns.Redraw()
    local W = ns.W
    local function Do(owner, name, arg)
        local fn = type(owner) == "table" and owner[name]
        if type(fn) == "function" then pcall(fn, arg) end
    end
    for _, r in ipairs(REFRESH) do Do(W[r[1]], r[2], r[3]) end
    Do(type(W.Drive) == "table" and W.Drive.Button, "Refresh")
    local T = ns.Theme()
    if not T then return end
    local ok, owner = false, nil
    if type(T.TipOwner) == "function" then ok, owner = pcall(T.TipOwner) end
    if ok and owner then Do(T, "RefreshTip", owner) end
end

-- Every label and tip to ours, or to the English. all: the hidden ones now too (off). how: see ns.TurnLabel.
function ns.LabelsTo(ours, all, how)
    local T = ns.Theme()
    turn = turn + 1
    rest = {}
    if not T or type(T.allText) ~= "table" then return end
    local now = {}
    for fs in pairs(T.allText) do         -- first the list: a new text may add a label to it
        local seen = all
        if not seen then
            local ok, v = pcall(fs.IsVisible, fs)
            seen = ok and U.Yes(v)
        end
        if seen then now[#now + 1] = fs else rest[fs] = true end
    end
    Held(function()
        for i = 1, #now do pcall(ns.TurnLabel, now[i], ours, how) end
    end)
    ns.TipOf(rawget(_G, "WuberDriveButton"))        -- its tip is written by hand (Drive/Button.lua:1446)
    for frame in pairs(ns.TipFrames) do pcall(ns.TurnTip, frame, ours, how) end
    pcall(Index, ours, how)
    local mine = turn
    if next(rest) then C_Timer.After(0, function() ns.Guard(Slice)(mine, ours, how) end) end
end

-- Off: labels that still show our words (their English is not known) keep a font with our letters (Net.lua).
function ns.LeftOvers()
    local T = ns.Theme()
    local n = 0
    for fs in pairs(T and T.allText or {}) do
        local t = ns.IsLabel(fs) and ns.ShowsOurs(fs)
        if t then
            n = n + 1
            pcall(ns.FontFollows, fs)
            pcall(U.Lost, "wub", t, "no English back")
        end
    end
    return n
end

-- For the checks: hidden labels still waiting for their turn.
function ns.LabelsWaiting()
    local n = 0
    for _ in pairs(rest) do n = n + 1 end
    return n
end
