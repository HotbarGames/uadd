-- Scenes for flow_scrap.py: each opens one window, page, menu, tooltip or pop-up of the real Scrap2 (scrap_client.py)
-- as the player does, by its own buttons and calls. The same scenes run without UADD_Scrap (the English that off and the
-- hold key must give back) and with it. Run before the game starts. HARNESS.scrapflow: NAMES (the scenes in order),
-- open(name), snap() (every text of the scene: { text, font file, in an edit box }), close(), key(down), wait(s).
-- Item, tag and list names here are made up; one tag of the player's is named like a tag of Scrap2's own (lesson 13).
local H, SC = HARNESS, HARNESS.sc
local M, S, NAMES = {}, {}, {}
H.scrapflow, M.NAMES = M, NAMES

for i = 1, 6 do SC.item(100 + i, "Wobbly Gizmo " .. i, i % 3, 15, 7 * i) end
SC.bags = { [0] = { 101, 102, 103, 104 } }

local function Add(name, open) NAMES[#NAMES + 1] = name S[name] = open end
function M.wait(seconds) for _ = 1, math.ceil(seconds / 0.05 - 1e-6) do H.step(0.05) end end
function M.key(down)
    H.keys.SHIFT = down
    H.fire("MODIFIER_STATE_CHANGED", "LSHIFT", down and 1 or 0)
    M.wait(0.6)
end

-- What a scene shows: the texts in its frames, or its rows, or its tooltip's lines.
local roots
local function Texts(f, out, seen)
    if seen[f] or not f.__shown then return end
    seen[f] = true
    if f.__type == "FontString" and f.__text and f.__text ~= "" then
        local up = f.__parent
        out[#out + 1] = { f.__text, (f:GetFont()), up and up.__type == "EditBox" or false }
    end
    local r = {}
    for c in pairs(f.__children or {}) do r[#r + 1] = c end
    table.sort(r, function(a, b) return a.__id < b.__id end)
    for _, c in ipairs(r) do Texts(c, out, seen) end
end
local function Tip()
    local r = {}
    for _, l in ipairs(SC.tip()) do r[#r + 1] = l[1] r[#r + 1] = l[2] end
    return r
end
local function Menus()
    local r = {}
    for _, row in ipairs(SC.rows()) do r[#r + 1] = row.fs end
    return r
end
function M.rows() return SC.rows() end
function M.snap()
    local out, seen = {}, {}
    for _, f in ipairs(type(roots) == "function" and roots() or roots) do Texts(f, out, seen) end
    return out
end
function M.close()
    SC.close()
    SC.held, SC.over, SC.free = nil, nil, nil
    GameTooltip:Hide()
    local s = LibStub("Sushi-3.3", true)
    while s and s.Popup and s.Popup.Active[1] do s.Popup.Active[1]:Release("closed") end
    if CustomTutorials1 then CustomTutorials1:Hide() end
    SettingsPanel:Hide()
    MerchantFrame:Hide()
    GuildBankFrame:Hide()
    local w = Scrap2.Frame
    if w then
        if w.SearchBox:GetText() ~= "" then M.search("") end
        w.EditPopup:Hide()
        if w:IsVisible() then Scrap2:ToggleWindow() end
    end
    roots = {}
    M.wait(0.2)
end
function M.open(name)
    M.close()
    roots = S[name]()
    M.wait(0.5)
end
function M.search(t)
    local box = Scrap2.Frame.SearchBox
    box:SetText(t)
    box:GetScript("OnTextChanged")(box, true)
    M.wait(0.3)
end

-- ── Its window ──────────────────────────────────────────────────────────────────────────────────

local function Window()
    if not (Scrap2.Frame and Scrap2.Frame:IsVisible()) then Scrap2:ToggleWindow() end
    return Scrap2.Frame
end
local function Row(id)
    local row
    Window().TagsBox:ForEachFrame(function(b) if b.tag and b.tag.id == id and b:IsShown() then row = b end end)
    return row
end
local function Enter(b) b:GetScript("OnEnter")(b) return Tip end

Add("window: items", function()
    Scrap2.List[102], Scrap2.List[103] = 5, 5
    local w = Window()
    Row(5):Click("LeftButton")
    return { w }
end)
Add("window: an empty tag", function() local w = Window() Row(10):Click("LeftButton") return { w } end)
Add("window: nothing found", function()
    local w = Window()
    Row(1001):Click("LeftButton")
    M.search("zzz")
    return { w }
end)
Add("new tag", function() local w = Window() w.NewTag:Click("LeftButton") return { w.EditPopup } end)
Add("tag tooltip", function() return Enter(Row(5)) end)
Add("player's tag tooltip", function() return Enter(Row(1001)) end)
Add("dragged item tooltip", function()
    local w = Window()
    Row(15):Click("LeftButton")
    GameTooltip:Hide()
    SC.held, SC.over = 101, w.ItemsBox
    return Tip
end)

-- ── Menus ───────────────────────────────────────────────────────────────────────────────────────

Add("filters menu", function() SC.drop(Window().FiltersDropdown) return Menus end)
for _, id in ipairs({ 5, 25, 1000, 1001 }) do
    Add("options of tag " .. id, function() Row(id):Click("RightButton") return Menus end)
end
Add("lists menu", function() Window().ProfileButton:Click("LeftButton") return Menus end)
Add("picker", function()
    GameTooltip:SetOwner(UIParent, "ANCHOR_RIGHT")
    GameTooltip:SetItemByID(102)
    GameTooltip:Show()
    Scrap2.Picker:Open()
    return Menus
end)
-- The tooltip of a menu's row: the at-th row that has one.
local function RowTip(name, menu, at)
    Add(name, function()
        menu()
        local n = 0
        for _, r in ipairs(SC.rows()) do
            if r.desc.tooltip then
                n = n + 1
                if n == at then return Enter(r.part) end
            end
        end
        error("no such tooltip")
    end)
end
for i = 1, 2 do RowTip("filters tooltip " .. i, function() SC.drop(Window().FiltersDropdown) end, i) end
for i = 1, 3 do RowTip("merchant options tooltip " .. i, function() Row(5):Click("RightButton") end, i) end

-- ── Welcome window, settings page ───────────────────────────────────────────────────────────────

for i = 1, 3 do
    Add("welcome " .. i, function()
        C_AddOns.LoadAddOn("Scrap_Config")
        Scrap2.Welcome:Open()
        local w = CustomTutorials1
        for _ = 1, 3 do if w.i < i then w.Next:Click() elseif w.i > i then w.Prev:Click() end end
        return { w }
    end)
end
Add("settings", function()
    SettingsPanel:Show()
    C_AddOns.LoadAddOn("Scrap_Config")
    for cat, layout in pairs(SettingsPanel.categoryLayouts) do
        if cat.name:find("Scrap2", 1, true) then
            SettingsPanel:SelectCategory(cat)
            M.page = layout.frame
        end
    end
    return { M.page }
end)
Add("settings: answers open", function()
    S.settings()
    M.answers = 0
    for _ = 1, 9 do                                 -- each click builds the page again
        local list = {}
        local function Find(f)
            if not f.__shown then return end
            if f.__type == "Button" and f.Right and f.SetExpanded and not f:GetChecked() then list[#list + 1] = f end
            for c in pairs(f.__children or {}) do Find(c) end
        end
        Find(M.page)
        if not list[1] then break end
        table.sort(list, function(a, b) return a.__id < b.__id end)
        M.answers = M.answers + 1
        list[1]:Click("LeftButton")
    end
    return { M.page }
end)

-- ── Buttons at the merchant and the bank ────────────────────────────────────────────────────────

local function Button(tag)
    for b in pairs(Scrap2.Buttons.buttons) do if b.tag == tag then return b end end
end
Add("merchant button", function()
    MerchantFrame:Show()
    Scrap2.List[101], Scrap2.List[102] = 5, 5
    return Enter(Button(5))
end)
Add("bank button", function() return Enter(Button(25)) end)
Add("guild bank button", function()
    GuildBankFrame:Show()
    if SC.waits then                                -- the game's guild bank window loads when it first opens
        local name, made = SC.waits[1], SC.waits[2]
        SC.waits = nil
        made()
        H.fire("ADDON_LOADED", name)
    end
    return { Button(35) }
end)
Add("guild bank tooltip", function() GuildBankFrame:Show() return Enter(Button(35)) end)
Add("item over the merchant button", function() SC.held = 104 return Enter(Button(5)) end)
Add("item over the bank button", function() SC.held = 102 return Enter(Button(25)) end)

-- ── Pop-ups ─────────────────────────────────────────────────────────────────────────────────────

local function Active() return LibStub("Sushi-3.3").Popup.Active end
local function Pick(menu, at)                       -- a menu's row, counted from the end
    menu()
    local rows = SC.rows()
    SC.pick(rows[#rows - at])
    return Active
end
Add("pop-up: a new list", function() return Pick(function() Window().ProfileButton:Click("LeftButton") end, 1) end)
Add("pop-up: delete a tag", function() return Pick(function() Row(1000):Click("RightButton") end, 0) end)
Add("pop-up: delete a list", function()
    Window().ProfileButton:Click("LeftButton")
    for _, r in ipairs(SC.rows()) do
        for _, c in ipairs({ r.row:GetChildren() }) do
            if c:GetScript("OnClick") and c:GetScript("OnEnter") then c:Click("LeftButton") return Active end
        end
    end
    error("no delete button")
end)
Add("pop-up: destroy an item", function()
    SC.free = 0
    Scrap2.List[101], Scrap2.List[102] = nil, 5
    Scrap2.Tags[5].autoClean = true
    H.fire("BAG_UPDATE_DELAYED")
    return Active
end)
Add("pop-up: a web page", function()                 -- a click on a card of its settings page with a link
    S.settings()
    M.wait(0.3)
    local function Find(f)
        for c in pairs(f.__children or {}) do
            if c.__type == "Button" and c.Indicator and c:GetText() == "Patreon" and c:IsVisible() then return c end
            local got = c.__children and Find(c)
            if got then return got end
        end
    end
    Find(M.page):Click("LeftButton")
    return Active
end)
