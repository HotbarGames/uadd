-- UADD - Baganator: the rows of its game menus (MenuUtil: the options window's dropdowns, the saved searches menu,
-- the bag and category menus). The window walk never sees their rows, and the menu lends them out locked
-- (docs/LESSONS3.md lesson 38: never SetFont on one). Its menus carry no tag of their own, so a menu is known as its
-- own by its owner: a frame named with its prefix, or under one (up to 12 parents), or its Settings page.
--   * Every menu is built by Menu.PopulateDescription: a post-hook there (lesson 72, never ModifyMenu's order) adds
--     our initializer to each row that is a whole text of ours (submenus too). The row's own initializer has set its
--     English by then, and the menu measures its width after them all, so our longer words fit. Ours only in our
--     font: U.MenuRow (our font object, read back); else the row keeps its English.
--   * The player's own names (a profile, a saved search, a category) stay as typed (lesson 13): Words.lua W.Screen.
--   * Held key: a shown row of ours shows its English and ours again on release, only while our font is still on
--     it. Off: its English back. Text only, so safe in combat.
-- Any error leaves the English as it was.

local _, ns = ...
local U = UADD
local sub = string.sub

local Mn = {}
ns.Menu = Mn

local KEY = "bgt"
local MAXROWS, MAXDEPTH, MAXUP = 120, 3, 12

local hooked, drawn = false, 0
local shown = setmetatable({}, { __mode = "k" })      -- a row's FontString -> { en, uk }, for the open menu only

local function GetText(d)
    if MenuUtil and type(MenuUtil.GetElementText) == "function" then
        local ok, t = pcall(MenuUtil.GetElementText, d)
        if ok then return t end
    end
    return type(d) == "table" and rawget(d, "text") or nil
end

local function Call(x, m)
    if type(x) ~= "table" or type(x[m]) ~= "function" then return nil end
    local ok, v = pcall(x[m], x)
    return ok and v or nil
end

-- Is the menu's owner one of its frames? Names first (cheap), then its Settings page.
local function Ours(owner)
    local page = ns.Screen and ns.Screen.Canvas and ns.Screen.Canvas() or nil
    local x = owner
    for _ = 1, MAXUP do
        if type(x) ~= "table" then return false end
        if x == page then return true end
        local name = Call(x, "GetName")
        if type(name) == "string" and (sub(name, 1, 9) == "Baganator" or sub(name, 1, 3) == "BGR") then return true end
        x = Call(x, "GetParent")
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

local function Rows(root, depth, n)
    if depth > MAXDEPTH or type(root) ~= "table" or type(root.EnumerateElementDescriptions) ~= "function" then
        return n
    end
    local ok, it, st, at = pcall(root.EnumerateElementDescriptions, root)
    if not ok or type(it) ~= "function" then return n end          -- a row with no submenu
    for _, d in it, st, at do
        n = n + 1
        if n > MAXROWS then return n end
        local t = U.Plain(GetText(d))
        local uk = t and t ~= "" and ns.Words.Screen(t)
        if uk and type(d) == "table" and type(d.AddInitializer) == "function" then
            d:AddInitializer(U.MenuDrawer(KEY, Draw, t, uk, ns.WordsWanted))
        end
        if depth < MAXDEPTH then
            local okSub, m = pcall(Rows, d, depth + 1, n)                  -- its submenu, if any
            if okSub and type(m) == "number" then n = m end
        end
    end
    return n
end

-- The post-hook: cheap first (lesson 12): wanted, then the owner is one of its frames.
local function OnMenu(_, owner, root)
    if not ns.WordsWanted() or type(root) ~= "table" or not Ours(owner) then return end
    for fs in pairs(shown) do shown[fs] = nil end          -- a new menu: the old one's rows went back to the pool
    Rows(root, 1, 0)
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
