-- UADD - Syndicator: the rows of its search builder's menus (the add menu, a term's menu, an operator's menu). The
-- menus are the game's own (Menu:SetupMenu, Blizzard_Menu): the window walk never sees their rows, and the menu lends
-- them out locked (docs/LESSONS3.md lesson 38: never SetFont on one). They carry no tag, so a menu is known as
-- Syndicator's by one of its own rows at the top level (ANCHOR, by hash).
--   * Only the rows whose key is in ROWS get ours: the operators, the group headings over the search words, the item
--     level and auction rows, copy, cut, paste. The search words themselves (its keywords, and what matches the text the
--     player typed) stay as they are: the player types them (lesson 13); the game's own rows are the game's.
--   * Every menu is built by Menu.PopulateDescription: a post-hook there adds our initializer to each such row, in
--     submenus too (lesson 72: one initializer per row). The menu measures its width only after the initializers, so
--     our longer words fit. Ours only in our font, through U.MenuRow (U.CyrOnLocked, CharFix, read back); else the
--     row keeps its English. A menu is tried only when its owner is under the builder's host (names: cheap).
--   * Held key: a shown row of ours shows its English (in our font) and ours again on release, only while our font
--     is still on it. Off: its English back. Text only, so safe in combat.
-- Any error leaves the English as it was.

local _, ns = ...
local U = UADD
local find, sub, byte = string.find, string.sub, string.byte

local Mn = {}
ns.Menu = Mn

local KEY = "syn"
local MAXTOP, MAXROWS, MAXDEPTH = 40, 600, 3
-- Rows only its menus have at their top level (by their names in its locale table: Names.lua).
local ANCHOR = { "CUSTOM_SEARCH", "ITEM_LEVEL", "AUCTION_VALUE", "WRAP_WITH", "INSERT", "NO_MATCHING_KEYWORDS" }
local ROWS = {
    "ANY_UPPER", "ALL_UPPER", "NOT_UPPER", "CUSTOM_SEARCH", "ITEM_LEVEL", "ITEM_LEVEL_LESS", "ITEM_LEVEL_MORE",
    "ITEM_LEVEL_RANGE", "ITEM_LEVEL_EQUALS", "AUCTION_VALUE", "INSERT", "WRAP_WITH", "UNWRAP", "COPY", "CUT", "PASTE",
    "NO_MATCHING_KEYWORDS",
    "GROUP_ARMOR_TYPE", "GROUP_HOUSING", "GROUP_BATTLE_PET", "GROUP_EXPANSION", "GROUP_ITEM_DETAIL", "GROUP_ITEM_TYPE",
    "GROUP_GLYPH", "GROUP_QUALITY", "GROUP_SLOT", "GROUP_SOCKET", "GROUP_STAT", "GROUP_TRADE_GOODS",
    "GROUP_WEAPON_TYPE", "GROUP_RECIPE", "GROUP_CONSUMABLE", "GROUP_BINDING_TYPE", "GROUP_PROFESSION_TOOL",
    "GROUP_DAMAGE_TYPE",
}
Mn.ANCHOR, Mn.ROWS = ANCHOR, ROWS

local hooked, drawn = false, 0
local shown = setmetatable({}, { __mode = "k" })      -- a row's FontString -> { en, uk }, for the open menu only

local function GetText(d)
    if MenuUtil and type(MenuUtil.GetElementText) == "function" then
        local ok, t = pcall(MenuUtil.GetElementText, d)
        if ok then return t end
    end
    return type(d) == "table" and rawget(d, "text") or nil
end

-- A row's text without the one colour around it (its "no matching" title is red): the text, the colour or "".
local function Bare(t)
    if byte(t, 1) == 124 and byte(t, 2) == 99 and sub(t, -2) == "|r" and find(t, "^|c%x%x%x%x%x%x%x%x") then
        local inner = sub(t, 11, -3)
        if inner ~= "" and not find(inner, "|", 1, true) then return inner, sub(t, 1, 10) end
    end
    return t, ""
end

local function Put(fs, t)
    if type(fs.SetTextToFit) == "function" then fs:SetTextToFit(t) else fs:SetText(t) end
end

local function Cyr(t) return type(t) == "string" and find(t, "[\208\209][\128-\191]") ~= nil end
local function CyrFont(fs) return U.IsCyrFont((fs:GetFont())) end

-- One drawn row: U.MenuRow (our font, read back, then our word through CharFix: no boxes, lesson 76); kept for the
-- hold key and off.
local function Draw(button, en, uk)
    local fs = type(button) == "table" and button.fontString or nil
    if type(fs) ~= "table" or U.Plain(fs:GetText()) ~= en then return end   -- not the row we were given: left alone
    fs = U.MenuRow(button, en, uk)
    if not fs then return end
    shown[fs] = { en, U.Plain(fs:GetText()) or uk }                 -- as drawn (CharFix may swap a mark)
    drawn = drawn + 1
end

-- Our initializer (U.MenuDrawer): after the row's own, before the menu measures its width. An error counts and the
-- row shows its English (never our word in a font without our letters).
local function Drawer(en, uk)
    return U.MenuDrawer(KEY, Draw, en, uk, ns.WordsWanted)
end

-- Is the menu's owner its builder? The builder lives in Baganator's customise dialog (Screen.lua's HOST, one named
-- frame per skin): the owner or a parent up to MAXUP is so named. Names only: cheap (lesson 12).
local HOST = "BaganatorCustomiseDialogFrame"
local MAXUP = 12
local function Owned(owner)
    local x = owner
    for _ = 1, MAXUP do
        if type(x) ~= "table" or type(x.GetName) ~= "function" then return false end
        local ok, name = pcall(x.GetName, x)
        if ok and type(name) == "string" and sub(name, 1, #HOST) == HOST then return true end
        local okP, p = pcall(x.GetParent, x)
        if not okP then return false end
        x = p
    end
    return false
end
Mn.Owned = Owned

local function Key(t)
    local bare = Bare(t)
    return "Code." .. U.Hash(bare)
end

-- Our rows of one level, and of its submenus below (to MAXDEPTH): { description, English } each.
local function Collect(desc, depth, out, mine)
    if depth > MAXDEPTH or type(desc.EnumerateElementDescriptions) ~= "function" then return end
    for _, d in desc:EnumerateElementDescriptions() do
        if #out >= MAXROWS then return end
        if type(d) == "table" then
            local t = U.Plain(GetText(d))
            if t and t ~= "" and #t <= 120 and not Cyr(t) and mine[Key(t)] and type(d.AddInitializer) == "function" then
                out[#out + 1] = { d, t }
            end
            Collect(d, depth + 1, out, mine)
        end
    end
end

-- The post-hook. Cheap first (lesson 12): its owner is in the builder's host (names), then one of its first top rows
-- is an anchor (Baganator's own menus there have none).
local function OnMenu(_, owner, root)
    if not ns.WordsWanted() or type(root) ~= "table" or type(root.EnumerateElementDescriptions) ~= "function"
        or not Owned(owner) then
        return
    end
    local n, mine, anchors = 0, false, ns.Names.Set(ANCHOR)
    for _, d in root:EnumerateElementDescriptions() do
        n = n + 1
        if n > MAXTOP then break end
        local t = U.Plain(GetText(d))
        if t and t ~= "" and #t <= 120 and anchors[Key(t)] then mine = true break end
    end
    if not mine then return end
    local rows = {}
    Collect(root, 1, rows, ns.Names.Set(ROWS))
    for fs in pairs(shown) do shown[fs] = nil end          -- a new menu: the old one's rows went back to the pool
    for i = 1, #rows do
        local d, en = rows[i][1], rows[i][2]
        local bare, colour = Bare(en)
        local uk = ns.Words.Translate(bare)
        if uk then
            if colour ~= "" then uk = colour .. uk .. "|r" end
            d:AddInitializer(Drawer(en, uk))
        end
    end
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
            if want and t == r[1] and CyrFont(fs) then Put(fs, r[2])
            elseif not want and t == r[2] then Put(fs, r[1]) end
        end)
        if not ok then shown[fs] = nil end
    end
end

function Mn.Remove()
    Mn.Sync()
    for fs in pairs(shown) do shown[fs] = nil end
end

function Mn.Count() return drawn end
