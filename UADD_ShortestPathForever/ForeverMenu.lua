-- UADD - Shortest Path Forever: the right-click menus it draws in ForeverCore's own frames (Libs/ForeverCore/UI/
-- ContextMenu.lua: the level "ForeverCoreContextMenu", a submenu's "ForeverCoreContextMenu2", ...), not in the game's
-- menu: the journey tracker's menu (Guide me, Use Hearthstone, Lock the tracker, its Tracker submenu), its map pins',
-- its map button's. Menu.lua never sees them (no Menu.PopulateDescription), and no walker root holds them.
--   * A level's Draw sets each row's text by row:SetText(label), then measures the row and sizes the level to its
--     widest row. A post-hook on each row's own SetText (per object, lesson 77) puts ours on at once, in our font
--     (U.CyrFix: the label and every state object of its button, lesson 46), so the level is measured with ours: a
--     longer word fits, nothing is cut.
--   * Rows are known as they are made (U.OnNewFontString: a nameless Button on a level's scroll body; cheap tests
--     first, lesson 12), before their first SetText; rows made while off, by a short look at the levels at Install.
--   * Only a whole text of ours, its exact row first: "Use Hearthstone" is the menu's own row, not the tracker's
--     "Use <item>" step (Journey.lua). Clicks, ticks and submenu arrows stay the addon's: only the text changes.
--   * Held key: the English (in our font), ours on release; off: the English back, then its own font (lessons 23, 45).
-- Any error leaves the English as it was.

local _, ns = ...
local U = UADD

local P = {}
ns.ForeverMenu = P

local KEY = "spf"
local LEVEL = "ForeverCoreContextMenu"
local MAXLEVELS = 6
local find = string.find

local hooked = setmetatable({}, { __mode = "k" })   -- row -> true once its SetText is hooked
local shown = setmetatable({}, { __mode = "k" })    -- label -> { en, uk } while it holds a text of ours
local kept = setmetatable({}, { __mode = "k" })     -- label -> its own font (U.CyrFix)
local seen = setmetatable({}, { __mode = "k" })     -- a frame that made a text -> a row (true) or not (false)
local putting = false

local function Get(fs)
    local ok, t = pcall(fs.GetText, fs)
    return ok and U.Plain(t) or nil
end
local function Put(fs, t)
    putting = true
    pcall(fs.SetText, fs, t)
    putting = false
    return Get(fs) == t
end

local function Ours(en)
    if type(en) ~= "string" or en == "" then return nil end
    local W = ns.Words
    return W.P.Exact(en) or W.Translate(en)
end

-- Ours on one label, read back; else its English and its own font (never our word in a Latin file).
local function Draw(fs, en, uk)
    if not U.CyrFix(fs, kept) then return false end
    if Put(fs, uk) then return true end
    Put(fs, en)
    U.CyrUnfix(fs, kept)
    return false
end

local function Label(row)
    local ok, fs = pcall(row.GetFontString, row)
    return ok and type(fs) == "table" and fs or nil
end

local function Look(row)
    local fs = Label(row)
    if not fs then return end
    local t, r = Get(fs), shown[fs]
    if r and t == r[2] then return end              -- ours already
    shown[fs] = nil
    if t and find(t, "[\208\209][\128-\191]") then return end   -- Cyrillic (a title of ours): its font stays
    local uk = t and ns.On() and Ours(t)
    if not uk then
        if kept[fs] then U.CyrUnfix(fs, kept) end   -- English now: its own font back
        return
    end
    shown[fs] = { t, uk }
    if ns.WordsWanted() then Draw(fs, t, uk) end
end

-- The post-hook: a plain pcall, not U.Safe, so it still gives the font back after an off for errors (lesson 19).
local function OnText(row)
    if putting then return end
    local ok, err = pcall(Look, row)
    if ok then return end
    pcall(U.ReportError, tostring(err))
    if U.Fault then pcall(U.Fault, KEY, tostring(err)) end
end

local function Hook(row)
    if type(row) ~= "table" or hooked[row] or type(row.SetText) ~= "function" then return end
    hooked[row] = true
    hooksecurefunc(row, "SetText", OnText)
    OnText(row)                                      -- a row drawn before the hook
end

-- A row: a nameless Button on a level's body, the scroll frame's child; the level a frame named LEVEL..n.
local function IsRow(f)
    if f:GetName() ~= nil or f:GetObjectType() ~= "Button" then return false end
    local body = f:GetParent()
    local scroll = type(body) == "table" and body:GetParent()
    local level = type(scroll) == "table" and scroll:GetParent()
    local name = type(level) == "table" and level:GetName()
    return type(name) == "string" and find(name, LEVEL, 1, true) == 1
end

-- Every frame of every addon that makes a text passes here: one look per frame (lesson 84), hooked at once, so the
-- row's first SetText is ours already.
local function OnNewText(f)
    if type(f) ~= "table" or seen[f] ~= nil then return end
    local ok, yes = pcall(IsRow, f)
    seen[f] = ok and yes == true
    if seen[f] and ns.On() then U.SafeCall(Hook, f) end
end
U.OnNewFontString(OnNewText)

-- The levels made so far and their rows (each level keeps them in its own `rows`).
local function Rows(fn)
    for i = 1, MAXLEVELS do
        local f = rawget(_G, i == 1 and LEVEL or LEVEL .. i)
        if type(f) ~= "table" then return end
        local rows = rawget(f, "rows")
        if type(rows) == "table" then
            for _, row in ipairs(rows) do U.SafeCall(fn, row) end
        end
    end
end

-- Only while ns.On() (lesson 37): the rows made while off get their hook here.
function P.Install()
    if not ns.On() then return end
    Rows(Hook)
end

-- The hold key and off: a row of ours shows its English; ours again only while wanted.
function P.Sync()
    local want = ns.WordsWanted()
    for fs, r in pairs(shown) do
        local ok = pcall(function()
            local t = Get(fs)
            if want and t == r[1] then Draw(fs, r[1], r[2])
            elseif not want and t == r[2] then Put(fs, r[1]) U.CyrUnfix(fs, kept) end
        end)
        if not ok then shown[fs] = nil end
    end
end

function P.Remove()
    P.Sync()
    for fs in pairs(shown) do shown[fs] = nil end
end

P.IsRow = IsRow          -- for the checks
