-- UADD - WoW Fitness: the rows of its game menus (MenuUtil: the quick panel's Pause and preset menus, the Share menu,
-- and its dropdowns: the settings' choices and the exercise lists). The window walk never sees their rows, and the
-- menu lends them out locked (docs/LESSONS3.md lesson 38: never SetFont on one). The addon gives them no tag, so a menu
-- is known as its own by its owner: a frame under one of its windows (Screen.lua roots).
--   * Every menu is built by Menu.PopulateDescription: a post-hook there (lesson 72) adds our initializer to each row
--     that is a whole text of ours (also in submenus). The row's own initializer has set its English by then, and the
--     menu measures its width after them all, so our longer words fit. Ours only in our font: U.MenuRow (our font
--     object, read back); else the row keeps its English.
--   * The player's own names stay as typed (lesson 13), by source: a custom exercise's name (its entry is custom) and,
--     in a preset menu, a saved preset's name; the saved first preset's English is ours, by display only (lesson 14).
--   * Held key: a shown row of ours shows its English and ours again on release, only while our font is still on it.
--     Off: its English back. Text only, so safe in combat.
-- Any error leaves the English as it was.

local _, ns = ...
local U = UADD

local Mn = {}
ns.Menu = Mn

local KEY = "wfit"
local ROOTS = { "WoWFitnessMainFrame", "WoWFitnessQuickPanel", "WoWFitnessAlertAnchor" }
local MAXROWS, MAXDEPTH, MAXUP = 80, 3, 12

local hooked, drawn = false, 0
local shown = setmetatable({}, { __mode = "k" })      -- a row's FontString -> { en, uk }, for the open menu only

local function GetText(d)
    if MenuUtil and type(MenuUtil.GetElementText) == "function" then
        local ok, t = pcall(MenuUtil.GetElementText, d)
        if ok then return t end
    end
    return type(d) == "table" and rawget(d, "text") or nil
end

local function Parent(x)
    if type(x) ~= "table" or type(x.GetParent) ~= "function" then return nil end
    local ok, p = pcall(x.GetParent, x)
    return ok and type(p) == "table" and p or nil
end

-- Is the menu's owner one of its frames (a window of the addon, or under one)?
local function Ours(owner)
    local wins = {}
    for _, name in ipairs(ROOTS) do
        local f = rawget(_G, name)
        if type(f) == "table" then wins[f] = true end
    end
    local x = owner
    for _ = 1, MAXUP do
        if type(x) ~= "table" then return false end
        if wins[x] then return true end
        x = Parent(x)
    end
    return false
end

-- A preset menu: the quick panel's preset button, or the settings' preset dropdown (its row has Rename).
local function PresetOwner(owner)
    local q = rawget(_G, "WoWFitnessQuickPanel")
    if type(q) == "table" and rawget(q, "preset") == owner then return true end
    local up = Parent(owner)
    return up ~= nil and rawget(up, "dd") == owner and rawget(up, "rename") ~= nil
end

local function Saved(t)
    local db = rawget(_G, "WoWFitnessDB")
    local list = type(db) == "table" and rawget(db, "presets")
    if type(list) ~= "table" then return false end
    for i = 1, 20 do
        local p = rawget(list, i)
        if type(p) ~= "table" then return false end
        if rawget(p, "name") == t then return true end
    end
    return false
end

local function CyrFont(fs) return U.IsCyrFont((fs:GetFont())) end

-- One drawn row: U.MenuRow (our font, read back, then our word); kept for the hold key and off.
local function Draw(button, en, uk)
    local fs = U.MenuRow(button, en, uk)
    if not fs then return end
    shown[fs] = { en, U.Plain(fs:GetText()) or uk }                 -- as drawn (CharFix may swap a mark)
    drawn = drawn + 1
end

-- Our word for a row, or nil (its English).
local function Word(t, preset)
    if ns.Words.Custom(t) then return nil end
    if preset and Saved(t) then return ns.Words.PresetName(t) end
    return ns.Words.Translate(t)
end

local function Rows(root, preset, depth, n)
    if depth > MAXDEPTH or type(root) ~= "table" or type(root.EnumerateElementDescriptions) ~= "function" then
        return n
    end
    local ok, it, st, at = pcall(root.EnumerateElementDescriptions, root)
    if not ok or type(it) ~= "function" then return n end          -- a row with no submenu
    for _, d in it, st, at do
        n = n + 1
        if n > MAXROWS then return n end
        local t = U.Plain(GetText(d))
        local uk = t and t ~= "" and Word(t, preset)
        if uk and type(d) == "table" and type(d.AddInitializer) == "function" then
            d:AddInitializer(U.MenuDrawer(KEY, Draw, t, uk, ns.WordsWanted))
        end
        if depth < MAXDEPTH then
            local okSub, m = pcall(Rows, d, preset, depth + 1, n)          -- its submenu, if any
            if okSub and type(m) == "number" then n = m end
        end
    end
    return n
end

-- The post-hook: cheap first (lesson 12): wanted, then the owner is one of its frames.
local function OnMenu(_, owner, root)
    if not ns.WordsWanted() or type(root) ~= "table" or not Ours(owner) then return end
    for fs in pairs(shown) do shown[fs] = nil end          -- a new menu: the old one's rows went back to the pool
    Rows(root, PresetOwner(owner), 1, 0)
end

-- Only while ns.On() (Module.lua's Begin); once. The hook stays (hooksecurefunc); off, it does nothing.
function Mn.Install()
    if hooked or not ns.On() or type(Menu) ~= "table" or type(Menu.PopulateDescription) ~= "function"
        or type(hooksecurefunc) ~= "function" then
        return
    end
    hooked = true
    hooksecurefunc(Menu, "PopulateDescription", ns.Guard(OnMenu))
end

-- The hold key and off: a shown row of ours shows its English; ours again only while wanted and our font is on.
function Mn.Sync()
    local want = ns.WordsWanted()
    for fs, r in pairs(shown) do
        local ok = pcall(function()
            local t = U.Plain(fs:GetText())
            if want and t == r[1] and CyrFont(fs) then U.MenuPut(fs, r[2])
            elseif not want and t == r[2] then U.MenuPut(fs, r[1]) end
        end)
        if not ok then shown[fs] = nil end
    end
end

function Mn.Remove()
    Mn.Sync()
    for fs in pairs(shown) do shown[fs] = nil end
end

function Mn.Count() return drawn end
