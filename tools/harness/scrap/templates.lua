-- The game's templates the real Scrap2 and its libraries name (SC.T: template -> what it builds in the frame), with only
-- the parts they use. Scrap2's own templates come from its XML (scrap_client.py, SC.xml). Run after ui.lua.
local H, SC = HARNESS, HARNESS.sc
local def = SC.def
local function none() end

local T = {}
SC.T = T
local function text(f, key, font) f[key] = f:CreateFontString(nil, "ARTWORK", font or "GameFontNormal") return f[key] end

function T.PortraitFrameTemplate(f)
    f.TitleContainer = CreateFrame("Frame", nil, f)
    text(f.TitleContainer, "TitleText")
    f.PortraitContainer = CreateFrame("Frame", nil, f)
    f.PortraitContainer.portrait = f.PortraitContainer:CreateTexture()
    f.CloseButton = CreateFrame("Button", nil, f)
end
function T.SettingsExpandableSectionTemplate(f)
    f.Button = CreateFrame("Button", nil, f)
    f.Button.Left, f.Button.Right = f.Button:CreateTexture(), f.Button:CreateTexture()
    text(f.Button, "Text")
end
T.DefaultPanelFlatTemplate, T.DefaultPanelTemplate = T.PortraitFrameTemplate, T.PortraitFrameTemplate
function T.InsetFrameTemplate(f) f.Bg = f:CreateTexture() end
function T.UIPanelSquareButton(f) f.icon = f:CreateTexture() end
function T.WowScrollBoxList(f) SC.scrollBox(f) end
function T.UnitPopupSliderTemplate(f) f.SetMutatorFunction = none end
function T.MinimalScrollBar(f)
    f.Track, f.Forward, f.Back = CreateFrame("Frame", nil, f), CreateFrame("Button", nil, f), CreateFrame("Button", nil, f)
    f.Track.Thumb = CreateFrame("Button", nil, f.Track)
end

function T.WowStyle1FilterDropdownTemplate(f)
    text(f, "Text", "GameFontHighlightSmall")
    f.SetText = function(_, t) f.Text:SetText(t) end
    f.GetText = function() return f.Text:GetText() end
    f.GetFontString = function() return f.Text end
    f.SetupMenu = function(_, gen) f.__gen = gen end
end

-- A button with a tooltip title and no text of its own.
function T.IconButtonTemplate(f)
    f:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip_SetTitle(GameTooltip, self.tooltipTitle)
        GameTooltip:Show()
    end)
end

function T.UIPanelButtonNoTooltipTemplate(f) H.applyTemplate(f, "UIPanelButtonTemplate") end

function T.IconSelectorPopupFrameTemplate(f)
    local b = CreateFrame("Frame", nil, f)
    f.BorderBox = b
    text(b, "EditBoxHeaderText", "GameFontHighlightSmall")
    text(b, "IconSelectionText", "GameFontHighlightSmall"):SetText(MACRO_POPUP_CHOOSE_ICON)
    b.IconTypeDropdown = CreateFrame("DropdownButton", nil, b)
    b.IconSelectorEditBox = CreateFrame("EditBox", nil, b)
    b.OkayButton = CreateFrame("Button", nil, b, "UIPanelButtonTemplate")
    b.CancelButton = CreateFrame("Button", nil, b, "UIPanelButtonTemplate")
    b.OkayButton:SetText(OKAY)
    b.CancelButton:SetText(CANCEL)
    b.OkayButton:SetScript("OnClick", function() f:OkayButton_OnClick() end)
    b.CancelButton:SetScript("OnClick", function() f:Hide() end)
    local area = CreateFrame("Frame", nil, b)
    b.SelectedIconArea = area
    area.SelectedIconButton = CreateFrame("Button", nil, area)
    area.SelectedIconButton.Icon = area.SelectedIconButton:CreateTexture()
    area.SelectedIconText = CreateFrame("Frame", nil, area)
    text(area.SelectedIconText, "SelectedIconHeader"):SetText(ICON_SELECTION_TITLE_CURRENT)
    f.IconSelector = CreateFrame("Frame", nil, f)
    for _, k in ipairs({ "SetSelectedCallback", "SetSetupCallback", "SetSelectionsDataProvider", "SetSelectedIndex",
        "ScrollToSelectedIndex" }) do
        f.IconSelector[k] = none
    end
end

-- One key binding's row: its name from the game's global, as Blizzard_Settings writes it when the row is set up.
KeyBindingFrameBindingTemplateMixin = { OnEnter = none, OnLeave = none, OnShow = none, OnHide = none }
CreateKeybindingEntryInitializer = function(index) return { data = { bindingIndex = index } } end
BindingButtonTemplate_SetupBindingButton = function(_, b) b:SetText("|cff808080" .. NOT_BOUND .. "|r") end
KeybindListener = { StopListening = none, StartListening = none, IsListening = function() return false end }
def(_G, "GetConvertedKeyOrButton", function(k) return k end)
function T.KeyBindingFrameBindingTemplate(f)
    f:SetSize(500, 26)
    text(f, "Label", "GameFontNormal")
    f.Highlight = CreateFrame("Frame", nil, f)
    f.Buttons, f.cbrHandles = {}, { Unregister = none, RegisterCallback = none, AddHandle = none }
    for i = 1, 2 do
        local b = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
        b.SlotIndex, b.SetSelected, b.SetCustomTooltipAnchoring, b.SetTooltipFunc = i, none, none, none
        f.Buttons[i], f["Button" .. i] = b, b
    end
    f.Init = function(self, init)
        self.initializer = init
        self.Label:SetText(GetBindingName((GetBinding(init.data.bindingIndex))))
        self:RenewBindings()
    end
    f.Release = function(self) self.initializer = nil end
    f.RenewBindings = function(self)
        for _, b in ipairs(self.Buttons) do BindingButtonTemplate_SetupBindingButton(nil, b) end
    end
end

local apply = H.applyTemplate
function H.applyTemplate(w, template)
    apply(w, template)
    if type(template) ~= "string" then return end
    for part in template:gmatch("[^,%s]+") do
        if T[part] then T[part](w) elseif SC.xml and SC.xml(part, w) then rawset(w, "__made", true) end
    end
end
