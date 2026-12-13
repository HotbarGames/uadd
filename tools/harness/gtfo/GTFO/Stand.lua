-- Harness stand-in for GTFO (not the addon): its real global names and shapes, made-up English.
--   GTFOLocal                  the addon's text table (its real key names; the module never writes to it)
--   GTFO_MainFrame             the options canvas "GTFO": header, GTFO_EnabledButton (+Text), GTFO_HighTestButton,
--                              GTFO_IgnoreTimeSlider (+Text), GTFO_ChannelText; tooltips are `self.tooltip` shown by OnEnter
--   GTFO_IgnoreOptionsFrame    the "Special Alerts" sub-canvas (built later, by S.Late): GTFO_IgnoreAlertButton_<key>
--   GTFO_ChatPrint(str)        DEFAULT_CHAT_FRAME:AddMessage("[GTFO] "..str, r, g, b)
--   StaticPopupDialogs.GTFO_POPUP_MESSAGE  text = GTFOLocal.LoadingPopup_Message, button1 = YES, button2 = NO
--   AddonCompartmentFrame:RegisterAddon({text = "GTFO", funcOnEnter = MenuUtil.ShowTooltip(...)})
-- S.T        the made-up texts by role (the flow reads them; real English is fed at run time by flow_gtfo.py)
-- S.Late()   the Special Alerts page made after login; S.Redraw() every text set again
-- S.Say(text) one GTFO_ChatPrint; S.Tip() tooltip lines as GTFO's code sets them (a check
--            box's own tooltip comes from the game's template: the flow calls its OnEnter, as the client does)
-- S.Popup() StaticPopup_Show; S.MenuTip() the compartment menu's tooltip as its funcOnEnter makes it
local S = {}
GTFOStandIn = S
S.PREFIX = "[GTFO] "
S.VERSION = "6.0.0"
S.T = {
    head = "Wobbly gizmo board", enabled = "Plonk the gizmo", test = "Test plonk", seconds = "plonks",
    late = "Wobbly late gizmo", say = "Gizmo plonked", tip = "Click to plonk a gizmo",
    ignore = "Plonk now ignores gizmo #%s: %s", popup = "Plonk the gizmo settings now, friend?",
    menu = "Open the gizmo board", channel = "Plonk channel",
}
local T = S.T

GTFO = { Version = S.VERSION, UIRendered = false, Settings = { Active = true } }
GTFOLocal = {
    UI_Enabled = T.enabled, UI_EnabledDescription = T.tip, UI_Test = T.test, UI_TestDescription = T.tip,
    UI_IgnoreTime_Seconds = T.seconds, UI_IgnoreAlertDescription = T.late, Help_Options = T.menu,
    UI_ChannelName = T.channel, UI_IgnoreSpell_Add = T.ignore, LoadingPopup_Message = T.popup,
    Loading_LoadedSuspended = T.say,
}

function GTFO_ChatPrint(str)
    DEFAULT_CHAT_FRAME:AddMessage(S.PREFIX .. tostring(str), 0.25, 1.0, 0.25)
end
function S.Say(text) GTFO_ChatPrint(text) end

local function Label(parent, name, text, y)
    local fs = parent:CreateFontString(name, "OVERLAY", "GameFontNormal")
    fs:SetPoint("TOPLEFT", parent, "TOPLEFT", 10, y)
    fs:SetText(text)
    return fs
end

local function Hover(self)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:SetText(self.tooltip, nil, nil, nil, nil, true)
end

-- a check button as ChatConfigCheckButtonTemplate makes it: a global "<name>Text" label; its OnEnter is the
-- template's (the game's code, not GTFO's files: GTFOStandInTemplate, set by the flow before the game starts)
local function Check(name, parent, text, y)
    local b = CreateFrame("CheckButton", name, parent)
    b:SetSize(24, 24)
    b:SetPoint("TOPLEFT", 10, y)
    b.tooltip = GTFOLocal.UI_EnabledDescription
    b.text = Label(b, name .. "Text", text, 0)
    b:SetScript("OnEnter", GTFOStandInTemplate and GTFOStandInTemplate.CheckEnter or Hover)
    b:SetScript("OnLeave", function() GameTooltip:Hide() end)
    return b
end

function S.RenderOptions()
    if S.main then return end
    local f = CreateFrame("Frame", "GTFO_MainFrame")
    f.name = "GTFO"
    f:SetSize(400, 400)
    S.main = f
    S.head = Label(f, nil, T.head, -10)
    S.enabled = Check("GTFO_EnabledButton", f, GTFOLocal.UI_Enabled, -35)
    local test = CreateFrame("Button", "GTFO_HighTestButton", f)
    test:SetSize(80, 22)
    test:SetPoint("TOPLEFT", 200, -35)
    test:SetText(GTFOLocal.UI_Test)
    test.tooltip = GTFOLocal.UI_TestDescription
    test:SetScript("OnEnter", Hover)
    S.test = test
    local slider = CreateFrame("Slider", "GTFO_IgnoreTimeSlider", f)
    slider:SetPoint("TOPLEFT", 12, -420)
    slider.tooltip = GTFOLocal.UI_EnabledDescription
    S.seconds = Label(slider, "GTFO_IgnoreTimeSliderText", "3 " .. GTFOLocal.UI_IgnoreTime_Seconds, 0)
    S.channel = Label(f, "GTFO_ChannelText", GTFOLocal.UI_ChannelName, -60)
    if Settings and Settings.RegisterCanvasLayoutCategory then
        local category = Settings.RegisterCanvasLayoutCategory(f, f.name)
        Settings.RegisterAddOnCategory(category)
    end
    GTFO.UIRendered = true
end

-- Special Alerts: made after login (its check buttons are named by their key)
function S.Late()
    if not S.ignorePanel then
        local f = CreateFrame("Frame", "GTFO_IgnoreOptionsFrame")
        f.name = "Special Alerts"
        f:SetSize(400, 300)
        S.ignorePanel = f
        S.lateButton = Check("GTFO_IgnoreAlertButton_Fatigue", f, T.late, -35)
    end
    S.ignorePanel:Show()
    return S.lateButton.text
end

function S.Redraw()
    S.enabled.text:SetText(GTFOLocal.UI_Enabled)
    S.test:SetText(GTFOLocal.UI_Test)
    S.head:SetText(T.head)
    S.seconds:SetText("3 " .. GTFOLocal.UI_IgnoreTime_Seconds)
    S.channel:SetText(GTFOLocal.UI_ChannelName)
    if S.lateButton then S.lateButton.text:SetText(T.late) end
end

function S.Tip()
    GameTooltip:SetOwner(UIParent)
    GameTooltip:SetText(T.tip)
    GameTooltip:Show()
end

StaticPopupDialogs["GTFO_POPUP_MESSAGE"] = {
    preferredIndex = 3, text = GTFOLocal.LoadingPopup_Message, button1 = YES or "Yes", button2 = NO or "No",
    OnAccept = function() end, OnCancel = function() end, timeout = 0, whileDead = true, hideOnEscape = true,
}
function S.Popup() return StaticPopup_Show("GTFO_POPUP_MESSAGE") end

-- the addon compartment menu: the row is "GTFO" (its name), its tooltip is SetText(name) + AddLine(Help_Options)
S.compartment = nil
if AddonCompartmentFrame and AddonCompartmentFrame.RegisterAddon then
    local reg = AddonCompartmentFrame.RegisterAddon
    S.registerWas = reg
end
function S.MenuTip()
    local tipOf = MenuUtil and MenuUtil.ShowTooltip
    local fill = function(tooltip)
        tooltip:SetText("GTFO " .. GTFO.Version)
        tooltip:AddLine("|cFFFFFFFF" .. GTFOLocal.Help_Options .. "|r")
    end
    -- the owner is the compartment menu's row button (the game's, nameless), never a frame of its pages
    -- (Classic/GTFO_Classic.lua: funcOnEnter(button) -> MenuUtil.ShowTooltip(button, ...))
    S.row = S.row or CreateFrame("Button", nil, UIParent)
    if tipOf then tipOf(S.row, fill) else GameTooltip:SetOwner(S.row) fill(GameTooltip) GameTooltip:Show() end
end

local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_LOGIN")
ev:SetScript("OnEvent", function() S.RenderOptions() GTFO_ChatPrint(T.say) end)
