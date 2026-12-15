-- UADD - Flight Path Fitness: the list rows of its 13 dropdowns (lead decision 1; pattern UADD_GearQuestForever/Menu.lua).
--   * Each list draws in the game's shared DropDownList1. Only while it is open for one of its own dropdowns (8 named,
--     5 nameless on the custom exercise form: known by their frame chain up to its main window or its settings
--     canvas) are its rows touched: a row whose whole text is ours (Words.Maybe, then Translate) gets our Ukrainian
--     and a Cyrillic face (U.CyrFix, every state of the row's button: lesson 46).
--   * When the list hides, or another menu opens, each row gets its English and its own font back first
--     (U.FontsForced, also while the key is held), so no other menu ever gets our words or our font.
--   * The selected text on each dropdown (UIDropDownMenu_SetText) is a text of its frames: Screen.lua's walker has it.
--   * Labels are never saved by the addon (only `.value`), so nothing it keeps is touched (lesson 14).
-- Each hook runs under a plain pcall, counts its errors (U.Fault) and follows the state (lesson 19): after off it
-- still puts the English back. A row that can not get a Cyrillic face goes back to its whole English.

local _, ns = ...
local U = UADD
local find = string.find

local Mn = {}
ns.Menu = Mn

local KEY = "fpf"
local LIST, MAXROWS, DEPTH = "DropDownList1", 40, 8
local ROOTS = { "FlightPathFitnessMainFrame", "FlightPathFitnessOptionsPanel" }
local CYR = "[\208-\210]"                         -- the first byte of a Cyrillic letter (as UADD/AceFont.lua)

local kept = setmetatable({}, { __mode = "k" })   -- row text -> its own font, while ours is on it
local rows = {}                                    -- row text of the open list -> { its English, ours or false }
local listHooked, installed, active = false, false, false

local function Guard(fn)
    return function(...)
        local ok, err = pcall(fn, ...)
        if ok then return end
        err = tostring(err)
        pcall(U.ReportError, err)
        if type(U.Fault) == "function" then pcall(U.Fault, KEY, err) end
    end
end

local function GetText(fs)
    local ok, t = pcall(fs.GetText, fs)
    return ok and U.Plain(t) or nil
end
local function SetRaw(fs, t) return (pcall(fs.SetText, fs, t)) end
local function Shown(f)
    local ok, yes = pcall(f.IsShown, f)
    return ok and yes and true or false
end

-- One of its 13 dropdowns? By the frame chain (the custom form's have no name), asked again at each ToggleDropDownMenu:
-- a frame may be reused or moved, so nothing of an earlier open decides a later one.
local function Ours(frame)
    if type(frame) ~= "table" then return false end
    local f = frame
    for _ = 1, DEPTH do
        local ok, p = pcall(f.GetParent, f)
        if not ok or type(p) ~= "table" then return false end
        for _, name in ipairs(ROOTS) do
            if rawget(_G, name) == p then return true end
        end
        f = p
    end
    return false
end

-- Our word as the row's file can draw it (core U.CharFix, lessons 51/76): a mark that file lacks (ʼ · −) becomes
-- its look-alike or goes; no font switch (a row of the shared list). A letter it can not draw: nil (whole English).
local function Drawable(fs, uk)
    local CF = U.CharFix
    if not CF then return uk end
    local path = fs:GetFont()
    local s, _, uses = CF.Fix(uk, path, true)
    for _, u in ipairs(uses or {}) do
        if u[2] == "keep" then return nil end
    end
    pcall(CF.Note, uses, KEY, path)
    return type(s) == "string" and s or nil
end

-- One row on the side of now, its font with it. r = { its English, our word or false, our word as drawn }.
local function Side(fs, on)
    local t = GetText(fs)
    if not t or t == "" then return end
    local r = rows[fs]
    if not r or (t ~= r[1] and t ~= r[2] and t ~= r[3]) then    -- a text of this open: ask our words once
        local W = ns.Words
        local uk = not find(t, CYR) and W.Maybe(t) and W.Translate(t) or nil
        r = { t, type(uk) == "string" and uk or false }
        rows[fs] = r
    end
    local en, uk = r[1], r[2]
    if on and uk then
        if t == en and SetRaw(fs, uk) then t = uk end
        if t == uk or t == r[3] then
            local ok, yes = pcall(U.CyrFix, fs, kept)
            local okD, s = false, nil
            if ok and yes then okD, s = pcall(Drawable, fs, uk) end
            if okD and s and (t == s or SetRaw(fs, s)) and GetText(fs) == s then r[3] = s return end
            SetRaw(fs, en)                                   -- no Cyrillic face, or a letter lost: its whole English
        end
    elseif uk and (t == uk or t == r[3]) then
        SetRaw(fs, en)
    end
    pcall(U.CyrUnfix, fs, kept)
end

-- The list is the game's shared one: once its menu is gone the rows are the next menu's, so their English and
-- fonts go back also while the key is held (U.FontsForced; lesson 32 again).
local function RowsGone()
    for fs, r in pairs(rows) do
        rows[fs] = nil
        local t = GetText(fs)
        if r[2] and (t == r[2] or t == r[3]) then SetRaw(fs, r[1]) end
        pcall(U.CyrUnfix, fs, kept)
    end
end
local function RowsBack()
    if next(rows) ~= nil then U.FontsForced(RowsGone) end
end

local function SyncRows(on)
    local list = rawget(_G, LIST)
    if type(list) ~= "table" then return end
    for i = 1, math.min(tonumber(rawget(list, "numButtons")) or 0, MAXROWS) do
        local fs = rawget(_G, LIST .. "Button" .. i .. "NormalText")
        if type(fs) == "table" then Side(fs, on) end
    end
end

local function OnMenu(level, _, frame)
    if not active or not Ours(frame) then return RowsBack() end
    local list = rawget(_G, LIST)
    if (tonumber(level) or 1) ~= 1 or type(list) ~= "table" or not Shown(list) then return end
    if not listHooked and type(list.HookScript) == "function" then
        listHooked = true
        list:HookScript("OnHide", Guard(RowsBack))
    end
    RowsBack()                                               -- a row left from its last list: back first
    SyncRows(ns.WordsWanted())
end

-- ── Install and switch (Module.lua calls these) ─────────────────────────────────────────────────

function Mn.Install()
    if not ns.On() then return end                           -- lesson 37
    active = true
    if installed then return end
    if type(rawget(_G, "ToggleDropDownMenu")) ~= "function" or type(hooksecurefunc) ~= "function" then return end
    installed = true
    hooksecurefunc("ToggleDropDownMenu", Guard(OnMenu))
end

-- Off: an open list of its own gets its English and fonts back now; the hook stays, idle, until on again.
function Mn.Uninstall()
    active = false
    local ok, err = pcall(RowsBack)
    if not ok then pcall(U.ReportError, tostring(err)) end
end

-- The hold key and on again (after Screen.lua's pass): an open list of its own follows the state.
function Mn.Sync(on)
    if not active or next(rows) == nil then return end
    if on == nil then on = ns.WordsWanted() end
    local ok, err = pcall(SyncRows, on)
    if not ok then
        pcall(U.ReportError, tostring(err))
        if type(U.Fault) == "function" then pcall(U.Fault, KEY, tostring(err)) end
    end
end

function Mn.Count() local n = 0 for _ in pairs(rows) do n = n + 1 end return n end   -- for the checks
Mn.Ours = Ours
