-- Lua helpers for flow_fqp.py: Forever Quest Pins' settings pages under its main one (since 1.1) and its quest
-- tracker's sort and filter names and right-click menu, its pin filters in the World Map's tracking menu. Run after
-- flow_fqp.lua and menu_compositor.lua, before the game starts.
local H = HARNESS
local M = H.fqp
local CYR = "[\208-\211]"

-- Its pages under the main one: linked as the game links them (SettingsCategoryMixin: the parent's
-- GetSubcategories, the child's GetParentCategory, SetName), which the shared stand-in does not do.
M.subs = {}
Settings.RegisterCanvasLayoutSubcategory = function(parent, frame, name)
    local c, layout = Settings.RegisterCanvasLayoutCategory(frame, name)
    c.ID = {}                                    -- the game's subcategories are not found by their name
    c.parentCategory = parent
    c.GetParentCategory = function(s) return s.parentCategory end
    c.SetName = function(s, n) s.name = n end
    if type(parent) == "table" then
        parent.subcategories = parent.subcategories or {}
        table.insert(parent.subcategories, c)
        parent.GetSubcategories = function(s) return s.subcategories end
    end
    M.subs[#M.subs + 1] = c
    return c, layout
end

-- The World Map's tracking menu (since 1.2 its pin filters are there, Config.lua TryRegisterWorldMapDropdown), drawn
-- on the compositor's lent rows (menu_compositor.lua, loaded before this file): reading SetFont on a row throws, as in
-- the client (lesson 38); each checkbox draws the text it was made with, then the initializers added to it (lesson 33).
local C = H.compositor
local compose = MenuUtil.CreateContextMenu        -- the compositor's (the tracker's menu below gets its own)
local MAP = "MENU_WORLD_MAP_TRACKING"
local mapMenus, modify = {}, Menu.ModifyMenu
Menu.ModifyMenu = function(tag, fn)
    if tag == MAP then mapMenus[#mapMenus + 1] = fn return end
    return modify(tag, fn)
end
MenuUtil.CreateCheckbox = function(text)
    local d = { text = text, inits = {}, items = {} }
    function d:AddInitializer(fn) self.inits[#self.inits + 1] = fn end
    function d:SetEnabled() end
    return d
end

-- The client's right-click menus (Tracker.lua's ns.OpenTrackerMenu): the last one built, as its texts.
M.context = nil
MenuUtil.CreateContextMenu = function(_, gen)
    local items = {}
    local function Add(t) items[#items + 1] = { text = t } end
    local root = { SetTag = function() end, CreateDivider = function() end,
        CreateTitle = function(_, t) Add(t) end, CreateCheckbox = function(_, t) Add(t) end,
        CreateRadio = function(_, t) Add(t) end, Insert = function(_, d) Add(d and d.text) end }
    gen(nil, root)
    M.context = items
    return root
end

-- The quest tracker page's help line as Forever Quest Pins 1.1.4 to 1.1.6 drew it (its two sentences joined by a
-- space; 1.1.8 draws only the first): drawn once on that page, so the walk still meets a joined text (lesson 15).
local open, joined = M.openCanvas, nil
function M.openCanvas()
    open()
    local L = ForeverQuestPins.L
    for _, c in ipairs(M.subs) do
        if not joined and c.frame and c.frame.name == "Quest tracker" then
            joined = c.frame:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
            joined:SetText(L["Group tracked quests by zone and add sort and filter options to Blizzard's tracker."]
                .. " " .. L["Beta feature, off by default."])
        end
    end
    open()
end
function M.joinedText() return joined and joined:GetText() or nil end

-- Its quest tracker's "no quest matches the filter" line (1.1.8, AddFilterEmptyBlock): a stand-in of its module
-- frame with that block, drawn from L as the addon draws it. M.filterLine(text): another text on it.
local tracker
function M.filterLine(text)
    if not tracker then
        local f = CreateFrame("Frame", "FQPQuestObjectiveTracker", UIParent)
        local block = CreateFrame("Frame", nil, f)
        block.HeaderText = block:CreateFontString(nil, "ARTWORK", "GameTooltipText")
        f.usedBlocks = { ObjectiveTrackerBlockTemplate = { ["fqp-filter-empty"] = block } }
        tracker = block
    end
    tracker.HeaderText:SetText(text or ForeverQuestPins.L["No tracked quests match this filter."])
end
function M.filterText() return tracker and tracker.HeaderText:GetText() or nil end

-- How many pages are under the main one, and how many of them are built.
function M.pages()
    local built = 0
    for _, c in ipairs(M.subs) do if c.frame and c.frame.built then built = built + 1 end end
    return #M.subs, built
end

-- The names of its pages in the settings tree, "|"-joined, and how many have Cyrillic.
function M.catNames()
    local out, n = {}, 0
    for _, c in ipairs(M.subs) do
        out[#out + 1] = c:GetName()
        if c:GetName():find(CYR) then n = n + 1 end
    end
    return table.concat(out, " | "), n
end

-- Its tracker's sort and filter names (Config.lua's tables, read by its drop-downs and Tracker.lua's menu):
-- "|"-joined, how many, how many with Cyrillic.
function M.trackerLabels()
    local fqp, out, n = rawget(_G, "ForeverQuestPins"), {}, 0
    for _, name in ipairs({ "TrackerSortLabels", "TrackerFilterLabels" }) do
        local t = fqp and fqp[name] or {}
        local keys = {}
        for k in pairs(t) do keys[#keys + 1] = k end
        table.sort(keys)
        for _, k in ipairs(keys) do
            out[#out + 1] = t[k]
            if t[k]:find(CYR) then n = n + 1 end
        end
    end
    return table.concat(out, " | "), #out, n
end

-- Its quest tracker's right-click menu, opened as Tracker.lua opens it: (texts "|"-joined, how many, Cyrillic).
function M.trackerMenu()
    M.context = nil
    local fqp = rawget(_G, "ForeverQuestPins")
    if not (fqp and fqp.OpenTrackerMenu and fqp.OpenTrackerMenu(UIParent)) then return "", 0, 0 end
    local out, n = {}, 0
    for _, d in ipairs(M.context or {}) do
        if d.text then
            out[#out + 1] = d.text
            if d.text:find(CYR) then n = n + 1 end
        end
    end
    return table.concat(out, " | "), #out, n
end

-- The game's Menu.PopulateDescription(generator, owner, root, ...): the generator (it tags the root), then every
-- modifier of the root's tag (Menu.lua; a post-hook there sees the built menu). The client keeps a tag's modifiers in
-- a callback registry and runs them in its own order, not the order added (lesson 72): M.clientOrder = true runs
-- them as it may, ours first, then Forever Quest Pins', then a block of Shortest Path Forever's (1.51.5 adds one to
-- this menu: a divider, then its rows; M.spfRow, an English label it may share with Forever Quest Pins, stays its own).
M.clientOrder, M.spfRow = false, nil
local function SpfLike(_, root)
    root:Insert({ text = nil, inits = {}, items = {} })                 -- its divider: no text
    local d = MenuUtil.CreateCheckbox(M.spfRow)
    root:Insert(d)
end
local function Modifiers()
    if not M.clientOrder then return mapMenus end
    local out = {}
    for i = #mapMenus, 1, -1 do out[#out + 1] = mapMenus[i] end       -- ours before its own
    out[#out + 1] = SpfLike
    return out
end
function Menu.PopulateDescription(generator, owner, root, ...)
    generator(owner, root, ...)
    local tag = type(root) == "table" and type(root.GetTag) == "function" and root:GetTag() or nil
    if tag == MAP then for _, fn in ipairs(Modifiers()) do fn(owner, root, ...) end end
end

-- The World Map's tracking menu opened as the client opens it: a game row of its own, then each ModifyMenu callback
-- (in the order added: Forever Quest Pins', then ours; or as M.clientOrder), each row drawn on a lent button. Its rows
-- after its title up to the next divider read: ("|"-joined, how many, how many show Cyrillic in a Cyrillic font, how
-- many show Cyrillic in a font without it); M.spfShown: the Shortest Path Forever row as drawn, or nil. The menu is
-- closed after (its rows get their own font back, as in the client).
M.game = "Show Quest Objectives"                 -- the client's own row before its part: never touched
function M.menu()
    C.close()
    local items
    compose(WorldMapFrame, function(owner, root)
        root.Insert = function(self, d) self.items[#self.items + 1] = d end
        root.EnumerateElementDescriptions = function(self) return ipairs(self.items) end
        root.GetTag = function() return MAP end
        Menu.PopulateDescription(function(_, r) r:CreateCheckbox(M.game) end, owner, root)
        items = root.items
    end)
    local rows, out, n, cyr, box, after, spf = C.rows(), {}, 0, 0, 0, false, nil
    for i = 1, #(items or {}) do
        local fs = rows[i]
        local t = fs and fs:GetText()
        if i == 1 and t ~= M.game then box = box + 1 end
        if items[i].text == nil then after = false end                -- a divider: the next block
        if not after and M.spfRow and items[i].text == M.spfRow then spf = t end
        if t == "Forever Quest Pins" then
            after = true
        elseif after and t and t ~= "" then
            out[#out + 1], n = t, n + 1
            if t:find(CYR) then
                if UADD.IsCyrFont((fs:GetFont())) then cyr = cyr + 1 else box = box + 1 end
            end
        end
    end
    C.close()
    M.spfShown = spf
    return table.concat(out, " | "), n, cyr, box
end
-- Our part of the menu throws (only our callback; its own rows are drawn as before).
local retext
function M.menuThrow(on)
    local Mn = H.ns["UADD_ForeverQuestPins"].Menu
    if on then
        retext = retext or Mn.Retext
        Mn.Retext = function() error("harness: our menu part fails") end
    elseif retext then
        Mn.Retext, retext = retext, nil
    end
end
