-- Harness stand-in for WoW Forever Fitness (not the addon): its real global frame names and the shapes of its windows,
-- made-up English only. No text of the addon is here.
-- Shapes it copies (docs map): main window with fixed-width tabs; a stat block (label + value in one SetText);
-- a F.A.Q. category header made with string.upper; a bullet line; a History row whose title is drawn in the latin-only
-- FRIZQT font from a SAVED debt Type (storage stays English); a bankruptcy-like popup with bullets and a mid-sentence
-- line break; a late window (Quick Bets, built on first open); an edit box with the player's own text; a print with
-- its prefix; a tooltip filled on enter.
-- S.T        the made-up texts by role (the flow reads them; real English is fed at run time by flow_wff.py)
-- S.Late()   a window made after login; S.Tip(...) GameTooltip lines from this file; S.Say(text) one print with its prefix
-- S.Redraw() every text set again; S.Rows() the History and header texts set again
local S = {}
WoWForeverFitnessStandIn = S
S.PREFIX = "|cff6fd36f[WFF]|r "
S.T = {
    title = "Wobbly gizmo board", tab = "Plonk tab", button = "Plonk the gizmo", late = "Wobbly late gizmo",
    say = "Gizmo plonked", tip = "Click to plonk a gizmo",
    stat = "Plonked: %d gizmos", named = "Gizmo of %s", head = "Wobbly category", bullet = "• Plonk a gizmo first",
    debtType = "Wobbly Challenge", pop = "Pay off %s gizmos?\n\nIt costs:\n• No plonks\n• A wobble\n\nThen all is well.",
    yes = "Plonk it", no = "Not now",
}
S.Upper = string.upper(S.T.head)
-- the addon's SAVED data: the debt Type is English in storage and compared by code (never rewritten)
WFF_GlobalDB = WFF_GlobalDB or { debts = { { Type = S.T.debtType, Tier = 2 } } }
S.STORED = S.T.debtType

local function Label(parent, text, y, font)
    local fs = parent:CreateFontString(nil, "OVERLAY", font or "GameFontNormal")
    fs:SetPoint("TOPLEFT", parent, "TOPLEFT", 10, y)
    fs:SetText(text)
    return fs
end

StaticPopupDialogs = StaticPopupDialogs or {}
StaticPopupDialogs["WFF_BANKRUPTCY"] = { text = S.T.pop, button1 = S.T.yes, button2 = S.T.no, timeout = 0 }

function S.Build()
    if S.main then return end
    local f = CreateFrame("Frame", "WFF_MainFrame", UIParent)
    f:SetSize(400, 300)
    f:SetPoint("CENTER")
    S.main = f
    S.title = Label(f, S.T.title, -8)
    local tab = CreateFrame("Button", "WFF_MainFrameTab1", f)
    tab:SetSize(60, 20)                              -- fixed width, as the addon's tabs
    tab:SetPoint("TOPLEFT", f, "BOTTOMLEFT", 0, 0)
    tab.fs = Label(tab, S.T.tab, -2)
    S.tab = tab
    S.button = Label(f, S.T.button, -40)
    S.stat = Label(f, string.format(S.T.stat, 12), -60)
    S.named = Label(f, string.format(S.T.named, "Quix"), -80)
    S.bullet = Label(f, S.T.bullet, -100)
    -- FAQ-like header built with string.upper (Lua does not upper-case Cyrillic)
    local faq = CreateFrame("Frame", "WFF_FAQFrame", UIParent)
    faq:SetSize(300, 200)
    faq:SetPoint("LEFT")
    S.faq = faq
    S.header = Label(faq, S.Upper, -8)
    -- a History row: the title is the saved debt Type in a latin-only font
    local row = CreateFrame("Frame", "WFF_HistoryRow1", f)
    row:SetSize(300, 20)
    row:SetPoint("TOPLEFT", f, "TOPLEFT", 0, -140)
    S.row = row
    S.rowTitle = row:CreateFontString(nil, "OVERLAY")
    S.rowTitle:SetFont("Fonts\\FRIZQT__.TTF", 16, "OUTLINE")
    S.rowTitle:SetPoint("TOPLEFT", row, "TOPLEFT", 10, 0)
    S.rowTitle:SetText(WFF_GlobalDB.debts[1].Type)
    -- the player's own text in an edit box (a bet note): never changed
    S.note = CreateFrame("EditBox", "WFF_QBNote", f)
    S.note:SetSize(200, 20)
    S.note:SetPoint("TOPLEFT", f, "TOPLEFT", 10, -170)
    S.note:SetText(S.T.say)
    S.note:ClearFocus()                              -- the harness's SetText takes the keyboard; the game's does not
    f:Show()
    faq:Show()
end

function S.Redraw()
    S.title:SetText(S.T.title)
    S.tab.fs:SetText(S.T.tab)
    S.button:SetText(S.T.button)
    S.Rows()
end
function S.Rows()
    S.stat:SetText(string.format(S.T.stat, 12))
    S.named:SetText(string.format(S.T.named, "Quix"))
    S.bullet:SetText(S.T.bullet)
    S.header:SetText(string.upper(S.T.head))
    S.rowTitle:SetFont("Fonts\\FRIZQT__.TTF", 16, "OUTLINE")      -- the addon sets it again with each row it draws
    S.rowTitle:SetText(WFF_GlobalDB.debts[1].Type)
end

function S.Late()
    if not S.late then
        local f = CreateFrame("Frame", "WFF_QuickBetsFrame", UIParent)
        f:SetSize(200, 60)
        f:SetPoint("TOP")
        S.late = f
        S.lateText = Label(f, S.T.late, -8)
    end
    S.late:Show()
    return S.lateText
end

-- the heat map window (made on first open): its cursor readout, set again on each mouse move
function S.HeatMap(text)
    if not S.heat then
        local f = CreateFrame("Frame", "WFF_HeatMapFrame", UIParent)
        f:SetSize(200, 200)
        f:SetPoint("CENTER")
        f.readout = f:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        f.readout:SetPoint("BOTTOM")
        S.heat = f
    end
    S.heat.readout:SetText(text)
    S.heat:Show()
    return S.heat.readout
end

function S.Tip(...)                                -- its line, then any more lines given (from this file too)
    GameTooltip:SetOwner(UIParent)
    GameTooltip:AddLine(S.T.tip)
    for i = 1, select("#", ...) do GameTooltip:AddLine((select(i, ...))) end
    GameTooltip:Show()
end

function S.Say(text) print(S.PREFIX .. text) end

function S.Pop(n) return StaticPopup_Show("WFF_BANKRUPTCY", n or "3") end

-- The daily picker, made as the addon makes it: the frame on its first show (late, after login), its title, help line
-- and buttons (UIPanelButtonTemplate, nameless) set by a step function; its skin's post-hook on the global show
-- function then gives the buttons its own Latin font objects, reserves room for a logo and lays the step out again
-- (Relayout: every text set again, the same English).
S.T.pickTitle, S.T.pickHelp = "Wobbly pick of today?", "Each gizmo today comes from this pick."
S.T.pickSide, S.T.pickNever = "Plonk side", "Never plonk again - random gizmos"
local pickFont
local function PickStep(f)
    local pad = f.headerPad or 0
    f.title:ClearAllPoints()
    f.title:SetPoint("TOP", f, "TOP", 0, -14 - pad)
    f.title:SetText(S.T.pickTitle)
    f.help:SetText(S.T.pickHelp)
    f.buttons[1]:SetText(S.T.pickSide)
    f.buttons[2]:SetText(S.T.pickNever)
end
function WFF_ShowCategoryPicker()
    local f = WFF_CategoryPicker
    if not f then
        f = CreateFrame("Frame", "WFF_CategoryPicker", UIParent)
        WFF_CategoryPicker = f
        f:SetSize(300, 260)
        f:SetPoint("CENTER")
        f.title = f:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
        f.help = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        f.help:SetWidth(260)
        f.buttons = {}
        for i = 1, 2 do
            local b = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
            b:SetSize(250, 26)
            b:SetPoint("TOP", 0, -80 - (i - 1) * 30)
            f.buttons[i] = b
        end
        f.Relayout = function(self) PickStep(self) end
    end
    PickStep(f)
    f:Show()
end
hooksecurefunc("WFF_ShowCategoryPicker", function()
    local f = WFF_CategoryPicker
    if not f or f.skinned then return end
    f.skinned = true
    if not pickFont then
        pickFont = CreateFont("WFF_StandInBtnFont")
        pickFont:SetFont("Fonts\\FRIZQT__.TTF", 12, "")
    end
    for _, b in ipairs(f.buttons) do b:SetNormalFontObject(pickFont) b:SetHighlightFontObject(pickFont) end
    f.headerPad = 44
    f:Relayout()
end)
function S.Picker() WFF_ShowCategoryPicker() return WFF_CategoryPicker end

local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_LOGIN")
ev:SetScript("OnEvent", function() S.Build() end)
