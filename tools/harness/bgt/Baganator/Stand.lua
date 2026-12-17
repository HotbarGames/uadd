-- Harness stand-in for Baganator (not the addon): its frame names and shapes, made-up English.
-- Shapes it copies (map A, local/new-addon/Baganator-map-A.md): windows named by the skin ("Baganator_...ViewFramedark",
-- "BaganatorCustomiseDialogFramedark", made after login or on first open), pooled "BGR..." buttons, a title with a
-- player's name in a slot, category and section headers glued with a colour code and a count, a toolbar button whose
-- tooltip header is read from a BAGANATOR_L_* global when the button is made (XML-fed), a keybinding global, a chat print
-- with a prefix, and the options window whose Layout/Common tab finds the lock checkbox by comparing its drawn text to its
-- English (CustomiseDialog/Main.lua:1076) and breaks when that compare fails.
-- S.T        the made-up texts by role (the flow reads them; real English is fed at run time by flow_bgt.py)
-- S.Late()   one of its named windows made after login (the bank); S.Tip() GameTooltip lines from this file
-- S.Say(text) one print with its prefix; S.Redraw() every text set again
-- S.Options(), S.OptionsTab(2)  the options window and its lazily built tab; S.lockOk / S.optErr tell what the compare saw
local S = {}
BaganatorStandIn = S
-- The game's colour objects wrap a text in a colour code (the harness's CreateColor returns the text bare).
local function Wrap(hex) return { WrapTextInColorCode = function(_, t) return "|cff" .. hex .. t .. "|r" end } end
LINK_FONT_COLOR = Wrap("71d5ff")
S.LIGHTGRAY = Wrap("d3d3d3")
S.PREFIX = LINK_FONT_COLOR:WrapTextInColorCode("Baganator") .. ": "        -- Utilities.Message's prefix, as it builds it
S.T = { title = "Wobbly gizmo board", tab = "Plonk tab", button = "Plonk the gizmo", late = "Wobbly bank gizmos",
    say = "Gizmo plonked", tip = "Click to plonk a gizmo", lock = "Lock gizmo windows", reset = "Reset gizmo spots",
    header = "Wobbly gizmos", opt = "Gizmo options", optTab = "Gizmo layout", named = "Gizmos of %s",
    glob = "Sort the gizmos", bind = "Toggle the gizmo bank", tipText = "Plonks every gizmo at once" }
S.COUNT, S.COLOR = 12, "33ccff"

-- The addon's own globals: the key binding name and the XML-fed words (written at its ADDON_LOADED, before ours).
BINDING_HEADER_BAGANATOR = "Baganator"
BINDING_NAME_BAGANATOR_TOGGLE_BANK = S.T.bind
BAGANATOR_L_SORT = S.T.glob
BAGANATOR_L_SORT_TEXT = S.T.tipText

local function Label(parent, text, y)
    local fs = parent:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    fs:SetPoint("TOPLEFT", parent, "TOPLEFT", 10, y)
    fs:SetText(text)
    return fs
end

local function Window(name, w, h)
    local f = CreateFrame("Frame", name, UIParent)
    f:SetSize(w, h)
    f:SetPoint("CENTER")
    return f
end

-- BagLayout.lua: a collapsed section is its coloured label, a space and the count in light grey, as the addon builds it.
function S.Collapsed(label, count)
    return "|cff" .. S.COLOR .. label .. "|r " .. S.LIGHTGRAY:WrapTextInColorCode("(" .. (count or S.COUNT) .. ")")
end

function S.Build()
    if S.main then return end
    local f = Window("Baganator_SingleViewBackpackViewFramedark", 400, 300)
    S.main = f
    S.title = Label(f, S.T.title, -8)
    local tab = CreateFrame("Button", "BGRItemViewCommonTabButton1", f)         -- a pooled button, its own name
    tab:SetSize(80, 20)
    tab:SetPoint("TOPLEFT", f, "BOTTOMLEFT", 0, 0)
    tab.fs = Label(tab, S.T.tab, -2)
    S.tab = tab
    S.button = Label(f, S.T.button, -40)
    S.headers = { Label(f, "|cff" .. S.COLOR .. S.T.header .. "|r", -70),                       -- category header
        Label(f, S.Collapsed(S.T.header), -90) }                                                -- collapsed section
    S.named = Label(f, S.T.named:format("Quix"), -110)                                              -- a name in a slot
    S.box = CreateFrame("EditBox", "BaganatorStandSearch", f)                                       -- the search box
    S.box:SetSize(100, 20)
    S.box:SetText("my own words")
    S.box:ClearFocus()                                                      -- a new edit box here starts with the keyboard
    f:Show()
end

function S.Redraw()
    S.title:SetText(S.T.title)
    S.tab.fs:SetText(S.T.tab)
    S.button:SetText(S.T.button)
    S.headers[1]:SetText("|cff" .. S.COLOR .. S.T.header .. "|r")
    S.headers[2]:SetText(S.Collapsed(S.T.header))
    S.named:SetText(S.T.named:format("Quix"))
end

function S.Late()                                    -- the bank window, made on first open
    if not S.late then
        local f = Window("Baganator_SingleViewBankViewFramedark", 200, 60)
        f:ClearAllPoints()
        f:SetPoint("TOP")
        S.late = f
        S.lateText = Label(f, S.T.late, -8)
    end
    S.late:Show()
    return S.lateText
end

-- The options window. Tab 1 is built with it; the Layout/Common tab (2) when it is first picked. Its lock checkbox is found
-- by comparing the drawn text to the English, as the addon does; nothing is found: the build throws (S.optErr).
local function CheckBox(parent, text, y)
    local f = CreateFrame("Frame", nil, parent)
    f:SetSize(200, 20)
    f:SetPoint("TOPLEFT", parent, "TOPLEFT", 10, y)
    f.checkBox = CreateFrame("CheckButton", nil, f)
    f.checkBox.text = Label(f.checkBox, text, 0)
    f.checkBox.GetText = function(self) return self.text:GetText() end
    return f
end

function S.BuildCommon(parent)
    local frame = CreateFrame("Frame", nil, parent)
    local all = { CheckBox(frame, "Sort the gizmos", -10), CheckBox(frame, S.T.lock, -40), CheckBox(frame, "Show gizmo icons", -70) }
    local anchor
    for _, f in ipairs(all) do if f.checkBox and f.checkBox:GetText() == S.T.lock then anchor = f break end end
    S.lockOk = anchor ~= nil
    S.resetAnchor = anchor
    local reset = CreateFrame("Button", nil, frame)
    reset:SetSize(100, 20)
    reset.fs = Label(reset, S.T.reset, 0)
    reset:SetPoint("LEFT", anchor, "CENTER", 55, 0)          -- throws when the compare found nothing, as the addon's does
    frame.reset = reset
    return frame
end

function S.Options()
    S.optErr, S.lockOk, S.common = nil, nil, nil
    local ok, err = pcall(function()
        local f = Window("BaganatorCustomiseDialogFramedark", 300, 200)
        S.opt = f
        S.optTitle = Label(f, S.T.opt, -8)
        local t1 = CreateFrame("Button", "BaganatorCustomiseDialogFramedarkTab1", f)
        t1:SetSize(70, 20)
        t1.fs = Label(t1, S.T.optTab, 0)
        S.optTabButton = t1
        f:Show()
        f.Tabs, f.optionFrames = { t1 }, {}              -- set when its build is done: the module's walk skips it before
    end)
    if not ok then S.optErr = err end
    return S.opt
end

function S.OptionsTab(n)
    if n ~= 2 or S.common then return S.common end
    local ok, res = pcall(S.BuildCommon, S.opt)
    if ok then S.common = res else S.optErr = res end
    return S.common
end

-- The toolbar button: its tooltip header is read from the XML-fed global when it is made, the text from a global too.
function S.Toolbar()
    local b = CreateFrame("Button", "BaganatorStandSortButton", S.main or UIParent)
    b.tooltipHeader, b.tooltipText = BAGANATOR_L_SORT, BAGANATOR_L_SORT_TEXT
    S.toolbar = b
    return b
end
function S.Hover()
    local b = S.toolbar
    GameTooltip:SetOwner(b or UIParent)
    GameTooltip:AddLine(b and b.tooltipHeader or S.T.glob)
    GameTooltip:AddLine(b and b.tooltipText or S.T.tipText)
    GameTooltip:Show()
end

-- owner: its main window by default (every SetOwner in its files is one of its frames); another to see the gate
function S.Tip(owner)
    GameTooltip:SetOwner(owner or S.main or UIParent)
    GameTooltip:AddLine(S.T.tip)
    GameTooltip:Show()
end

function S.Say(text) print(S.PREFIX .. text) end

local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_LOGIN")
ev:SetScript("OnEvent", function() S.Build() end)
