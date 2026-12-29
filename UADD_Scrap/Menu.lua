-- UADD - Scrap: the rows of its four menus (the game's MenuUtil), each known by the tag Scrap2 gives its root:
-- the item filters, a tag's options, the item lists, the tag picker. The window walk never sees menu rows, and the
-- menu lends them out locked (lesson 38).
--   * Menu.PopulateDescription builds every menu: a post-hook there (lesson 72) adds one initializer to each row that is
--     ours. It runs after the row's own, which has set the English by then. Ours only in our font (U.MenuRow).
--   * The title of a tag's options and the picker's rows are tags' names: Scrap2's own in our words, the player's as
--     typed (lesson 13), by the set of tags. The item lists are named by the player: there only the title, the list
--     with the game's own default name and the "new list" row are asked.
--   * A row with a line of tag buttons at its end (the item filters) gives the menu its width itself, by the English:
--     our initializer gives it again by our text, the same way (menus.lua tagSwitch).
--   * Hold key: a shown row of ours shows its English, ours again on release while our font is on it. Text only, so
--     safe in combat. A menu's width stays until it opens again.
-- Any error leaves the English as it was.

local _, ns = ...
local U = UADD
local find, sub = string.find, string.sub

local Mn = {}
ns.Menu = Mn

local KEY = "scrap"
local MAXROWS, MAXDEPTH, MAXUP = 120, 3, 8
local MARK, GAP, PAD = 20, 4, 4               -- menus.lua tagSwitch: a tag's button, the first one's place, the end
local TAGS = { Scrap2_ItemFilters = "filters", Scrap2_TagOptions = "tag", Scrap2_ListManagement = "lists",
    Scrap2_Picker = "picker" }

local hooked, drawn = false, 0
local shown = setmetatable({}, { __mode = "k" })      -- a row's FontString -> { en, uk }, for the open menu only
local rows = setmetatable({}, { __mode = "k" })       -- the open menu's row frames: their tooltips are Scrap2's (Tips.lua)

local function GetText(d)
    if MenuUtil and type(MenuUtil.GetElementText) == "function" then
        local ok, t = pcall(MenuUtil.GetElementText, d)
        if ok then return t end
    end
    return type(d) == "table" and rawget(d, "text") or nil
end

-- Is this frame a row of an open menu of Scrap2, or a button on one?
function Mn.Owned(o)
    if next(rows) == nil then return false end
    for _ = 1, MAXUP do
        if type(o) ~= "table" then return false end
        if rows[o] then return true end
        o = U.ParentOf(o)
    end
    return false
end

local function Draw(button, en, uk)
    local fs = U.MenuRow(button, en, uk)
    if not fs then return end
    shown[fs] = { en, U.Plain(fs:GetText()) or uk }                 -- as drawn (CharFix may swap a mark)
    drawn = drawn + 1
end

-- The tag buttons at the end of a filter's row: as many as this row's own code put there.
local function Marks(row)
    local n = 0
    for _, c in ipairs(U.Children(row)) do
        local ok, up = pcall(function() return c:GetObjectType() == "Button" and c:IsShown() end)
        if ok and U.Yes(up) then n = n + 1 end
    end
    return n
end

local function Width(row)
    local fs = row.fontString
    local n = fs and shown[fs] and Marks(row) or 0
    if n == 0 then return nil end
    return math.ceil(fs:GetStringWidth()) + GAP + n * MARK + PAD, math.max(fs:GetHeight(), 16)
end

local function Drawer(d, en, uk, wide)
    local put = uk and U.MenuDrawer(KEY, Draw, en, uk, ns.WordsWanted) or nil
    d:AddInitializer(function(button)
        if type(button) ~= "table" then return end
        rows[button] = true
        if not put then return end
        put(button)
        if not wide then return end
        local ok, w, h = pcall(Width, button)
        if ok and w then return w, h end
    end)
end

-- Our text for a row: kind (whose menu), its depth, its place among the rows of that depth.
local function Ours(kind, t, depth, i)
    local W = ns.Words
    if kind == "picker" then
        if i == 1 then return (W.Item(t)) end
        local name, gap = t:match("^(.-)(%s*)$")                    -- Scrap2 pads the name for the icon after it
        local uk = ns.Tags.Name(name)
        return uk and uk ~= name and uk .. gap or nil
    elseif kind == "tag" and depth == 1 and i == 1 then
        local uk = ns.Tags.Name(t)
        return uk ~= t and uk or nil
    elseif kind == "lists" and depth == 1 and i > 1 then
        if t == rawget(_G, "DEFAULT") then return W.FirstList(t) end
        if not find(t, "|cn", 1, true) then return nil end          -- the player's list
    end
    return (W.Translate(t))
end

local function HasRows(d)
    if type(d.HasElements) ~= "function" then return false end
    local ok, yes = pcall(d.HasElements, d)
    return ok and U.Yes(yes)
end

local function Rows(kind, root, depth, n)
    if depth > MAXDEPTH or type(root) ~= "table" or type(root.EnumerateElementDescriptions) ~= "function" then
        return n
    end
    local ok, it, st, at = pcall(root.EnumerateElementDescriptions, root)
    if not ok or type(it) ~= "function" then return n end          -- a row with no submenu
    local i = 0
    for _, d in it, st, at do
        n, i = n + 1, i + 1
        if n > MAXROWS then return n end
        if type(d) == "table" and type(d.AddInitializer) == "function" then
            local t = U.Plain(GetText(d))
            local uk = t and t ~= "" and Ours(kind, t, depth, i) or nil
            Drawer(d, t, uk, kind == "filters" and not HasRows(d))
        end
        if depth < MAXDEPTH then
            local okSub, m = pcall(Rows, kind, d, depth + 1, n)
            if okSub and type(m) == "number" then n = m end
        end
    end
    return n
end

local function RootTag(root)
    if type(root) ~= "table" or type(root.GetTag) ~= "function" then return nil end
    local ok, tag = pcall(root.GetTag, root)
    return ok and not U.IsSecret(tag) and type(tag) == "string" and sub(tag, 1, 7) == "Scrap2_" and TAGS[tag] or nil
end

-- The post-hook: cheap first (lesson 12): on, then the root's tag.
local function OnMenu(_, _, root)
    if not ns.On() then return end
    local kind = RootTag(root)
    if not kind then return end
    for fs in pairs(shown) do shown[fs] = nil end          -- a new menu: the old one's rows went back to the pool
    for r in pairs(rows) do rows[r] = nil end
    ns.Tips.Forget()
    Rows(kind, root, 1, 0)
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

function Mn.Sync()
    local want = ns.WordsWanted()
    for fs, r in pairs(shown) do
        local ok = pcall(function()
            local t = U.Plain(fs:GetText())
            if want and t == r[1] and U.IsCyrFont((fs:GetFont())) then U.MenuPut(fs, r[2])
            elseif not want and t == r[2] then U.MenuPut(fs, r[1]) end
        end)
        if not ok then shown[fs] = nil end
    end
end

function Mn.Remove()
    Mn.Sync()
    for fs in pairs(shown) do shown[fs] = nil end
    for r in pairs(rows) do rows[r] = nil end
end

function Mn.Count() return drawn end
