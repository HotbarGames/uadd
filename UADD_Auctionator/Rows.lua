-- Result rows Auctionator makes after our last look, in Ukrainian on their first draw.
-- Its results tables (Source/Components/ResultsListing) make cells only when a row first scrolls into
-- view. Screen.lua finds cells that exist when it looks; a cell made later would stay English until
-- the next look. So two hooks catch each new cell and column header as it is filled:
--   * Every cell kind (string, price, item, tooltip cells) first calls AuctionatorCellMixin.Populate
--     through the global table, and only then sets its own text. hooksecurefunc on that one function
--     (it puts a wrapper in that field, the same way the game does; nothing else of Auctionator's
--     changes) runs before the cell's SetText: the cell's FontStrings get Texts.lua's hook there, so
--     that very first SetText already shows our words.
--   * Column headers: AuctionatorStringColumnHeaderTemplateMixin:Init sets the header's name with the
--     button's SetText (which does not call the FontString's SetText). A header made after the hook
--     gets it from the mixin; the hook hooks its FontString and puts our words on it at once. A
--     header named before its window was a root (or before this hook) gets our words when
--     Screen.lua's walk meets it (R.Header), shown or hidden. A narrow column's header gets its short
--     form (HeadName: ns.UA_HEAD); the same English anywhere else keeps the full words.
-- Cost: a cell or header seen before costs one table lookup per fill (the weak table `looked`). A new
-- one: a walk up its parents (Screen.Inside) and one hook per FontString, once. Never a walk over
-- frames. A cell found outside our roots is asked again only after Screen.lua finds a new root
-- (R.Forget): its window may be made after its first cells.
-- Item names (the item column's words R.ItemName, one item's name R.Item): Items.lua.
-- Bag group titles (Selling tab): AuctionatorGroupsViewGroupMixin:SetName sets a pooled group's
-- title with the button's SetText, so a post-hook on it puts our words on the title's FontString:
-- the game's item class names (Class: ns.UA_CLASS keeps our Ukrainian by the Enum.ItemClass name,
-- the English comes from GetItemClassInfo), else Auctionator's own texts (its Favourites group).
-- A number box's label (Selling tab: "Label" inside the edit box): Screen.lua never enters edit
-- boxes, so it hands the box here (R.BoxLabel); only that FontString changes, never what is typed.

local _, ns = ...
local U = UADD
local R = {}
ns.Rows = R

local looked = setmetatable({}, { __mode = "k" })   -- cell or header -> true: hooked; false: outside our roots
local installed, cells, headers, groups = false, 0, 0, 0
local headInit                                       -- the header mixin's Init before our hook

-- The item column's FontString: its Text, with an Icon next to it (the string cells have neither).
local function ItemText(cell)
    local t = rawget(cell, "Text")
    return rawget(cell, "Icon") and type(t) == "table" and t or nil
end

-- A new cell: hook its FontStrings (its own SetText comes right after this hook).
local function OnCell(cell)
    if looked[cell] ~= nil or not ns.On() then return end
    looked[cell] = ns.Screen.Inside(cell)
    if not looked[cell] or not cell.GetRegions then return end
    local item = ItemText(cell)
    local people = ns.People(cell)                       -- a seller or bidder cell: names, never noted as missed
    for _, g in ipairs(U.Regions(cell)) do
        if g.GetObjectType and g:GetObjectType() == "FontString" then
            ns.Texts.Hook(g, nil, g == item and R.ItemName or nil, g == item or people)
            cells = cells + 1
        end
    end
end

-- The game's item class name -> our Ukrainian, made on first use.
local classes
local function Classes()
    if classes then return classes end
    classes = {}
    local IC = type(Enum) == "table" and Enum.ItemClass
    local info = (type(C_Item) == "table" and C_Item.GetItemClassInfo) or rawget(_G, "GetItemClassInfo")
    for name, uk in pairs(type(IC) == "table" and type(info) == "function" and ns.UA_CLASS or {}) do
        local ok, en = pcall(info, IC[name])
        if ok and type(en) == "string" and en ~= "" and type(uk) == "string" and uk ~= "" and uk ~= en then
            classes[en] = uk
        end
    end
    return classes
end

-- A class name as Auctionator shows it ("Name", or "Name2" when two classes share a name), in
-- Ukrainian; nil for any other text. One lookup.
local function Class(t)
    local c = Classes()
    if c[t] then return c[t] end
    local base, n = t:match("^(.-)(%d+)$")
    return base and c[base] and (c[base] .. n) or nil
end

-- A bag group's title: the game's item class name, else one of Auctionator's texts.
local function GroupName(text, fs, combat)
    if type(text) ~= "string" then return nil end
    return Class(text) or (combat and ns.Words.Quick or ns.Words.Text)(text, fs)
end

-- A group was given its name: our words on its title now.
local function OnGroup(group)
    if not ns.On() then return end
    local b = rawget(group, "GroupTitle")
    local fs = type(b) == "table" and (b.GetFontString and b:GetFontString() or b) or nil
    if type(fs) ~= "table" or not (fs.GetObjectType and fs:GetObjectType() == "FontString") then return end
    if looked[group] == nil then
        looked[group] = ns.Screen.Inside(group)
        if not looked[group] then return end
        ns.Texts.Hook(fs, nil, GroupName)
        groups = groups + 1
    elseif not looked[group] then
        return                                     -- a group outside our roots
    end
    ns.Texts.Apply(fs, false, ns.Screen.WaitCombat())
end

-- A column header's words: its short form when ui/locale.lua's ns.UA_HEAD has one for that English
-- (the first key by name wins, as in Words.lua), else Words.lua's (Quick in combat).
local short
local function HeadName(t, fs, combat)
    if not short then
        short = {}
        local keys = {}
        for key in pairs(ns.UA_HEAD or {}) do keys[#keys + 1] = key end
        table.sort(keys)
        for _, key in ipairs(keys) do
            local en, uk = ns.Words.English(key), ns.UA_HEAD[key]
            if en and short[en] == nil and type(uk) == "string" and uk ~= "" then short[en] = uk end
        end
    end
    return (type(t) == "string" and short[t]) or (combat and ns.Words.Quick or ns.Words.Text)(t, fs)
end

-- A header was given its name: our words on it now (and its next names through the hook).
local function OnHeader(header)
    if not ns.On() then return end
    local fs = header.GetFontString and header:GetFontString()
    if type(fs) ~= "table" or not fs.SetText then return end
    local was = looked[header]
    if was == nil then
        looked[header] = ns.Screen.Inside(header)
        if not looked[header] then return end
        ns.Texts.Hook(fs, nil, HeadName)
        headers = headers + 1
    elseif not was or not ns.Texts.Hooked(fs) then
        return                                     -- a header outside our roots
    end
    ns.Texts.Apply(fs, false, ns.Screen.WaitCombat())
end

-- Screen.lua's walk met f inside a root: when f is a column header, our words on it now, even while
-- it is hidden. A header gets its name once (Init, when its table is built), often before its window
-- is one of our roots or inside a hidden panel (the Selling tab's two history tables): with no later
-- SetText, a hook alone would leave it English when that panel shows.
function R.Header(f)
    if looked[f] or not headInit then return end
    local i = rawget(f, "Init")
    if i == nil or (i ~= headInit and i ~= rawget(AuctionatorStringColumnHeaderTemplateMixin, "Init")) then return end
    local fs = f.GetFontString and f:GetFontString()
    if type(fs) ~= "table" or not fs.SetText then return end
    looked[f] = true
    ns.Texts.Hook(fs, nil, HeadName)
    headers = headers + 1
    ns.Texts.Apply(fs, false, ns.Screen.WaitCombat())
end

-- Screen.lua's walk met an edit box f (it never enters one): its own "Label" FontString only gets
-- our words (hooked; shown now if it is shown).
function R.BoxLabel(f)
    if not (f.IsObjectType and f:IsObjectType("EditBox")) or (f.IsProtected and f:IsProtected()) then return end
    local g = rawget(f, "Label")
    if type(g) ~= "table" or not (g.GetObjectType and g:GetObjectType() == "FontString") then return end
    ns.Texts.Hook(g)
    if g:IsVisible() then ns.Texts.Apply(g) end
end

-- Once Auctionator is loaded and the module is on. The hooks stay; while the module is off they
-- return at once.
function R.Install()
    if installed then return end
    local cell = rawget(_G, "AuctionatorCellMixin")
    local head = rawget(_G, "AuctionatorStringColumnHeaderTemplateMixin")
    if type(cell) == "table" and type(rawget(cell, "Populate")) == "function" then
        installed = true
        hooksecurefunc(cell, "Populate", function(self) U.SafeCall(OnCell, self) end)
    end
    if type(head) == "table" and type(rawget(head, "Init")) == "function" then
        installed = true
        headInit = rawget(head, "Init")
        hooksecurefunc(head, "Init", function(self) U.SafeCall(OnHeader, self) end)
    end
    local group = rawget(_G, "AuctionatorGroupsViewGroupMixin")
    if type(group) == "table" and type(rawget(group, "SetName")) == "function" then
        installed = true
        hooksecurefunc(group, "SetName", function(self) U.SafeCall(OnGroup, self) end)
    end
end

-- Screen.lua found a new root: the cells and headers found outside are asked again.
function R.Forget()
    for f, v in pairs(looked) do
        if not v then looked[f] = nil end
    end
end

-- For the checks: FontStrings of new cells and headers hooked here.
function R.Count() return cells, headers end
-- For the checks: bag group titles hooked here.
function R.Groups() return groups end
