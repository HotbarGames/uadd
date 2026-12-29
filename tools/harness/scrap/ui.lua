-- The game's frames the real Scrap2 stands on: showing and sizing as the client does it (OnShow, OnHide and OnSizeChanged
-- reach what is inside), its tooltip with lines, its settings window, its scroll lists and the templates Scrap2 and its
-- libraries name (SC.T: template -> what it builds). Scrap2's own templates come from its XML (scrap_client.py).
-- Run after api.lua, before the game starts.
local H, SC = HARNESS, HARNESS.sc
local W, def, defs = H.Widget, SC.def, SC.defs
local function none() end

-- ── Every frame ─────────────────────────────────────────────────────────────────────────────────

local function script(f, name, ...)
    local s = f.__scripts and f.__scripts[name]
    if s then H.call(name, s, f, ...) end
end
local function sorted(f)
    local r = {}
    for c in pairs(f.__children) do r[#r + 1] = c end
    table.sort(r, function(a, b) return a.__id < b.__id end)
    return r
end
local function down(f, name)      -- the client tells the children first: Sushi's pools hand a group to itself otherwise
    for _, c in ipairs(sorted(f)) do if c.__shown and c.__parent == f then down(c, name) end end
    script(f, name)
end
function W:Show()
    local was = self:IsVisible()
    self.__shown, self.__showed = true, true
    if not was and self:IsVisible() then down(self, "OnShow") end
end
function W:Hide()
    local was = self:IsVisible()
    self.__shown = false
    if was then down(self, "OnHide") end
end
local parent = W.SetParent
function W:SetParent(p)
    if type(p) == "string" then p = rawget(_G, p) end
    local was = self.__parent and self:IsVisible()
    parent(self, p)
    local now = self:IsVisible()
    if was == nil or was == now then return end
    down(self, now and "OnShow" or "OnHide")
end
local function sized(f, w, h)
    w, h = w or f.__w, h or f.__h
    if w == f.__w and h == f.__h then return end
    f.__w, f.__h = w, h
    script(f, "OnSizeChanged", w, h)
end
function W:SetSize(w, h) sized(self, w, h or w) end
function W:SetWidth(w) sized(self, w, nil) end
function W:SetHeight(h) sized(self, nil, h) end
function W:Click(button)
    if rawget(self, "__disabled") then return end
    if self.__type == "CheckButton" then self:SetChecked(not self:GetChecked()) end
    script(self, "OnClick", button or "LeftButton")
end
-- A text wraps at the width it was given (12 px a line), so our longer text asks for another height.
function W:GetStringHeight()
    local s = self:GetText()
    if not s or s == "" then return 0 end
    local w, n = self.__w or 0, 0
    local width = self:GetStringWidth()
    for _ in (s .. "\n"):gmatch("(.-)\n") do n = n + 1 end
    return 12 * math.max(n, w > 0 and math.ceil(width / w) or 1)
end
function W:GetTextWidth() local fs = self:GetFontString() return fs and fs:GetStringWidth() or 0 end
function W:GetTextHeight() local fs = self:GetFontString() return fs and fs:GetStringHeight() or 0 end
for name, f in pairs({ SetDesaturation = none, SetTextureSliceMargins = none, SetTextureSliceMode = none, SetFlipBookColumns = none,
    SetFlipBookRows = none, SetFlipBookFrames = none, SetPanExtent = none, RemoveMaskTexture = none, AddMaskTexture = none,
    SetHideIfUnscrollable = none, SetPanExtentPercentage = none, SetMutatorFunction = none, SetAtlas = function(t, a) t.__atlas = a end,
    GetAtlas = function(t) return t.__atlas end, GetVerticalScrollRange = function() return 0 end, SetDesaturated = none,
    SetBlockingLoadsRequested = none, SetPropagateKeyboardInput = none, SetIgnoreParentAlpha = none, SetVertexOffset = none,
    AdjustPointsOffset = none, SetRotation = none, GetPanExtent = function() return 20 end, SetPushedTextOffset = none,
    SetHitRectInsets = none, SetHyperlinksEnabled = none, SetFixedFrameLevel = none, SetFixedFrameStrata = none,
    SetAltArrowKeyMode = none, SetNumeric = none, SetPassword = none,SetFrameLevel = function(f, v) f.__level = v end, SetToplevel = none, SetVertTile = none, SetHorizTile = none }) do def(W, name, f) end
W.GetRight = function(f) return f.__w end

-- ── The tooltip ─────────────────────────────────────────────────────────────────────────────────

do
    local tip, n = GameTooltip, 0
    local function L(i) return _G["GameTooltipTextLeft" .. i] end
    local function R(i) return _G["GameTooltipTextRight" .. i] end
    local function Clear(self)
        for i = 1, 8 do L(i):SetText(nil) R(i):SetText(nil) end
        n, SC.tipItem = 0, nil
        script(self, "OnTooltipCleared")
    end
    tip.SetOwner = function(self, o) self.__owner = o Clear(self) end
    tip.GetOwner = function(self) return self.__owner end
    tip.ClearLines = Clear
    tip.NumLines = function() return n end
    tip.AddLine = function(_, t) if n < 8 then n = n + 1 L(n):SetText(t) end end
    tip.AddDoubleLine = function(_, l, r) if n < 8 then n = n + 1 L(n):SetText(l) R(n):SetText(r) end end
    tip.SetText = function(self, t) Clear(self) n = 1 L(1):SetText(t) end
    tip.SetItemByID = function(self, id)
        Clear(self)
        n, SC.tipItem = 1, id
        L(1):SetText((GetItemInfo(id)))
    end
    tip.GetItem = function() if SC.tipItem then return GetItemInfo(SC.tipItem) end end
    function SC.tip()
        local out = {}
        for i = 1, n do out[i] = { L(i), R(i) } end
        return out
    end
end
-- As in the game, only a tooltip has AddLine (U.Walk leaves a frame with AddLine to U.TipLines).
local create = CreateFrame
CreateFrame = function(kind, name, ...)
    local f = create(kind, name, ...)
    if kind ~= "GameTooltip" then rawset(f, "AddLine", false) end
    return f
end
GameTooltip_Hide = function() GameTooltip:Hide() end
GameTooltip_SetTitle = function(tip, t) tip:SetText(t) end
GameTooltip_AddNormalLine = function(tip, t) tip:AddLine(t) end
GameTooltip_AddInstructionLine, GameTooltip_AddHighlightLine = GameTooltip_AddNormalLine, GameTooltip_AddNormalLine

-- ── The game's windows ──────────────────────────────────────────────────────────────────────────

for name, size in pairs({ GameFontHighlightHuge = 20, ObjectiveFont = 13, GameFontHighlightLarge = 16, GameFontNormalLarge = 16,
    NumberFontNormal = 14, GameFontNormalLeft = 12, GameFontDisableLeft = 12, GameFontHighlightLeft = 12,
    GameFontHighlightSmallLeft = 10, GameFontDisableSmall = 10, GameFontNormalMed2 = 14, ChatFontNormal = 14 }) do
    if not rawget(_G, name) then CreateFont(name):SetFont("Fonts\\FRIZQT__.TTF", size, "") end
end

SettingsPanel.CategoryList = CreateFrame("Frame", nil, SettingsPanel)
SettingsPanel.CategoryList.CreateCategories = none
SettingsPanel.categoryLayouts = {}
local canvas = Settings.RegisterCanvasLayoutCategory
Settings.RegisterCanvasLayoutCategory = function(frame, name)
    local cat = canvas(frame, name)
    SettingsPanel.categoryLayouts[cat] = { frame = frame }
    frame:SetSize(635, 570)
    return cat
end
def(Settings, "RegisterAddOnCategory", none)

MerchantFrame:SetSize(336, 447)
MerchantFrame.numTabs, MerchantFrame.selectedTab = 2, 1
MerchantFrame.CloseButton = MerchantFrame.CloseButton or CreateFrame("Button", nil, MerchantFrame)
for i = 1, 2 do CreateFrame("Button", "MerchantFrameTab" .. i, MerchantFrame, "CharacterFrameTabButtonTemplate"):SetText("Tab " .. i) end
MerchantFrame.Tabs = { MerchantFrameTab1, MerchantFrameTab2 }
for _, name in ipairs({ "MerchantBuyBackItem", "MerchantRepairItemButton", "MerchantRepairAllButton", "MerchantGuildBankRepairButton" }) do
    if not rawget(_G, name) then CreateFrame("Button", name, MerchantFrame) end
end
if not rawget(_G, "MerchantRepairText") then MerchantFrame:CreateFontString("MerchantRepairText") end
defs(_G, { PanelTemplates_SetTab = function(f, i) f.selectedTab = i end, PanelTemplates_UpdateTabs = none, PanelTemplates_SetNumTabs = none,
    MerchantFrame_Update = none, GuildBankFrame = CreateFrame("Frame", "GuildBankFrame", UIParent) })
GuildBankFrame:Hide()
if not rawget(_G, "ChatFrameChannelButton") then CreateFrame("Button", "ChatFrameChannelButton", UIParent) end
if not rawget(_G, "AddonListForceLoad") then CreateFrame("CheckButton", "AddonListForceLoad", UIParent) end
defs(_G, { SetItemButtonQuality = none, ItemButtonMixin = { SetItemButtonQuality = none } })
for i = 1, 2 do
    for _, k in ipairs({ "LOOT", "MONEY", "SYSTEM" }) do _G["ChatFrame" .. i]:RegisterEvent("CHAT_MSG_" .. k) end
end

StaticPopup_DisplayedFrames = rawget(_G, "StaticPopup_DisplayedFrames") or {}
StaticPopupSpecial_Show = function(f) f:Show() end
StaticPopupSpecial_Hide = function(f) f:Hide() end
defs(_G, { StaticPopup_OnHide = none, StaticPopup_SetUpPosition = none })
ShowUIPanel = function(f) f:Show() end
HideUIPanel = function(f) f:Hide() end

-- ── Scroll lists ────────────────────────────────────────────────────────────────────────────────

local function View()
    local v = {}
    v.SetElementFactory = function(_, f) v.factory = f end
    v.SetElementInitializer = function(_, template, init) v.factory = function(make) make(template, init) end end
    v.SetElementExtent, v.SetPadding, v.SetElementExtentCalculator, v.SetPanExtent = none, none, none, none
    return v
end
CreateScrollBoxListLinearView, CreateScrollBoxListGridView = View, View
ScrollBoxConstants = { AlignBegin = 0, AlignCenter = 0.5, RetainScrollPosition = true, NoScrollInterpolation = true }

function CreateDataProvider(list)
    local p = { list = {}, watch = {} }
    local function changed()
        if p.less then table.sort(p.list, p.less) end
        for _, f in ipairs(p.watch) do f() end
    end
    for _, v in ipairs(list or {}) do p.list[#p.list + 1] = v end
    p.SetSortComparator = function(_, less) p.less = less changed() end
    p.Insert = function(_, ...) for _, v in ipairs({ ... }) do p.list[#p.list + 1] = v end changed() end
    p.InsertTable = function(_, t) for _, v in ipairs(t) do p.list[#p.list + 1] = v end changed() end
    p.Enumerate = function() return ipairs(p.list) end
    p.RemoveAllByPredicate = function(_, gone)
        for i = #p.list, 1, -1 do if gone(p.list[i]) then table.remove(p.list, i) end end
        changed()
    end
    p.GetSize = function() return #p.list end
    p.IsEmpty = function() return #p.list == 0 end
    p.Flush = function() p.list = {} changed() end
    p.ContainsByPredicate = function(_, f) for _, v in ipairs(p.list) do if f(v) then return true end end return false end
    return p
end

-- A list draws all its rows, from a pool per template (a row's frame goes to another item, as in the game).
local function ScrollBox(box)
    local free, used = {}, {}
    local function draw()
        for _, r in ipairs(used) do r[2]:Hide() local t = free[r[1]] t[#t + 1] = r[2] end
        used = {}
        if not box.view or not box.data then return end
        for _, item in box.data:Enumerate() do
            box.view.factory(function(template, init)
                free[template] = free[template] or {}
                local b = table.remove(free[template], 1) or CreateFrame(SC.kind(template), nil, box, template)
                b.GetElementData = function() return item end
                used[#used + 1] = { template, b }
                b:Show()
                init(b, item)
            end, item)
        end
    end
    box.Init = function(_, view) box.view = view draw() end
    box.SetDataProvider = function(_, data) box.data = data data.watch[#data.watch + 1] = draw draw() end
    box.GetDataProvider = function() return box.data end
    box.ForEachFrame = function(_, f) for _, r in ipairs(used) do f(r[2], r[2].GetElementData()) end end
    box.ScrollToBegin, box.FullUpdate, box.RegisterCallback = none, draw, none
    box.IsMouseOver = function() return SC.over == box end
    box.HasScrollableExtent = function() return false end
end
ScrollUtil.InitScrollBoxListWithScrollBar = function(box, _, view) box:Init(view) end
ScrollUtil.InitScrollFrameWithScrollBar, ScrollUtil.InitDefaultLinearDragBehavior = none, none

SC.scrollBox = ScrollBox
