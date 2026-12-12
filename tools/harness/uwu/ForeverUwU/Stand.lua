-- Harness stand-in for Forever UwU (not the addon): the shapes UADD touches, made-up English except a few short labels.
--   * the window ForeverUwUOptions, built LATE on the first S.Open() (the addon's first /uwu): 3 tabs named
--     ForeverUwUOptionsTab1..3 fitted by PanelTemplates_TabResize at build, a General panel (a check box whose tip is
--     kept in a closure and shown from a HookScript OnEnter, a button 96 px wide, the preview box) and a Sounds panel
--     (hidden until its tab) whose rows are reused: each S.Refresh() puts SetFontObject on a row's label again;
--   * the StaticPopup FOREVERUWU_RESET_CRITS;
--   * the nameless Settings stub canvas (one text, one button) made at file load, before UADD's module;
--   * the nameless crit counter frame: main line in Mochiy Pop One by a SetFont path (no Cyrillic in that file), sub
--     line in a game font object;
--   * the preview's FitFont: it SetFonts the Latin path read at creation AFTER each text (lesson 83), also on the
--     Mochiy lines;
--   * the Mochiy bubble (caption + "#N" count), two frames reused;
--   * the login prints with the addon's prefix.
-- S.T the made-up texts by role (the flow reads them); S.Open() the window; S.Refresh() the rows; S.Redraw() every text
-- set again; S.Say(text) one print; S.Tip() a tooltip line from this file; S.Counter(n) / S.Bubble(text) / S.Popup().
-- S.MOCHIY the font file; S.mochiy() the font strings drawn in it.
local S = {}
ForeverUwUStandIn = S
S.PREFIX = "|cffff80c0Forever UwU|r: "
S.MOCHIY = "Interface\\AddOns\\ForeverUwU\\fonts\\MochiyPopOne-Regular.ttf"
S.LATIN = "Fonts\\FRIZQT__.TTF"
S.T = {
    title = "Wobbly gizmo board", tab = "General", tab2 = "Sounds", tab3 = "Emotes",
    button = "Play gizmo", late = "Wobbly late gizmo", say = "Gizmo plonked", tip = "Click to plonk a gizmo",
    check = "Wibble the doohickey", checktip = "Wobbles all gizmos on or off.", group = "Anime gizmos",
    clip = "cute plonk 2", about = "Opens the wobbly gizmo window with /uwu.", open = "Open Forever UwU",
    popup = "Reset this gizmo count to 0?", yes = "Yes", no = "No",
    sub = "12 total, best 5", main1 = "1 crit", mainN = "4,210 crits", mile = "1,000 CRITS!", sample = "kyaa!",
    login = "2 new gizmos, switched off.", cheer = "Crit gizmo",
}
local T = S.T
local mochiy = {}

local function Label(parent, font, text, x, y)
    local fs = parent:CreateFontString(nil, "OVERLAY", font)
    fs:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
    fs:SetText(text)
    return fs
end

-- A Mochiy line as the addon makes it: a file path, a size and flags, no object.
local function Mochiy(parent, size, flags, x, y)
    local fs = parent:CreateFontString(nil, "OVERLAY")
    fs:SetFont(S.MOCHIY, size, flags)
    fs:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
    mochiy[#mochiy + 1] = fs
    return fs
end
function S.mochiy() return mochiy end

-- Preview.lua's FitFont: set the file again, and shrink until the text fits.
local function FitFont(fs, path, size, flags, width)
    fs:SetFont(path, size, flags)
    while fs:GetStringWidth() > width and size > 8 do
        size = size - 1
        fs:SetFont(path, size, flags)
    end
end

-- Tooltips from a closure, as Options.lua's Tooltip(): the text is kept in the closure, shown at each hover.
local function Tooltip(frame, title, text)
    frame:HookScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(title)
        GameTooltip:AddLine(text, 1, 1, 1, true)
        GameTooltip:Show()
    end)
end
function S.Hover(frame) frame:GetScript("OnEnter")(frame) end

-- ── the window, built on the first open ──────────────────────────────────────────────────────────

function S.Open()
    if S.window then S.window:Show() return S.window end
    local f = CreateFrame("Frame", "ForeverUwUOptions", UIParent)
    f:SetSize(680, 480)
    f:SetPoint("CENTER")
    S.window = f
    S.title = Label(f, "GameFontNormal", T.title, 10, -8)
    S.tabs = {}
    local names = { T.tab, T.tab2, T.tab3 }
    for i = 1, 3 do
        local tab = CreateFrame("Button", "ForeverUwUOptionsTab" .. i, f)
        tab:SetSize(80, 24)
        tab:SetPoint("TOPLEFT", f, "BOTTOMLEFT", (i - 1) * 85, 0)
        tab.fs = Label(tab, "GameFontNormal", names[i], 4, -4)
        tab:SetFontString(tab.fs)
        PanelTemplates_TabResize(tab, 15, nil, 70)
        S.tabs[i] = tab
    end
    S.tab = S.tabs[1]
    -- General
    local g = CreateFrame("Frame", nil, f)
    g:SetAllPoints(f)
    S.general = g
    local cb = CreateFrame("CheckButton", nil, g)
    cb:SetSize(26, 26)
    cb:SetPoint("TOPLEFT", g, "TOPLEFT", 14, -40)
    cb.label = cb:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    cb.label:SetPoint("LEFT", cb, "RIGHT", 4, 0)
    cb.label:SetText(T.check)
    Tooltip(cb, T.check, T.checktip)
    S.cb = cb
    local b = CreateFrame("Button", nil, g, "UIPanelButtonTemplate")
    b:SetSize(96, 22)
    b:SetPoint("TOPLEFT", g, "TOPLEFT", 14, -80)
    b:SetText(T.button)
    S.button = b
    -- the preview box: nameless, a child of the General panel
    local pv = CreateFrame("Frame", nil, g)
    pv:SetSize(300, 120)
    pv:SetPoint("TOPLEFT", g, "TOPLEFT", 14, -120)
    S.preview = pv
    pv.text = Mochiy(pv, 22, "OUTLINE", 8, -8)
    pv.main = Mochiy(pv, 18, "OUTLINE", 8, -44)
    pv.sub = Label(pv, "GameFontHighlightSmall", T.sub, 8, -76)
    pv.subFont = { pv.sub:GetFont() }
    -- Sounds (hidden until its tab): rows made on demand and reused
    local sp = CreateFrame("Frame", nil, f)
    sp:SetAllPoints(f)
    S.sounds = sp
    S.rows = {}
    for i = 1, 2 do
        local row = CreateFrame("Frame", nil, sp)
        row:SetSize(300, 20)
        row:SetPoint("TOPLEFT", sp, "TOPLEFT", 14, -40 - 22 * i)
        row.label = row:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        row.label:SetPoint("LEFT", row, "LEFT", 0, 0)
        S.rows[i] = row
    end
    S.Refresh()
    sp:Hide()
    f:Show()
    return f
end

-- Options.lua's Refresh: heading rows and clip rows put their font object on again each time.
function S.Refresh()
    if not S.window then return end
    local head, clip = S.rows[1], S.rows[2]
    head.label:SetFontObject("GameFontNormal")
    head.label:SetText(T.group)
    clip.label:SetFontObject("GameFontHighlight")
    clip.label:SetText(T.clip)
    S.Preview()
end

-- Preview.lua's Refresh: the text first, then FitFont puts a file on every line.
function S.Preview()
    local pv = S.preview
    if not pv then return end
    pv.text:SetText(T.sample)
    FitFont(pv.text, S.MOCHIY, 22, "OUTLINE", 280)
    pv.main:SetText(T.mainN)
    FitFont(pv.main, S.MOCHIY, 18, "OUTLINE", 280)
    pv.sub:SetText(T.sub)
    FitFont(pv.sub, pv.subFont[1], pv.subFont[2], pv.subFont[3], 280)
end

function S.ShowSounds() S.general:Hide() S.sounds:Show() end
function S.ShowGeneral() S.sounds:Hide() S.general:Show() end

function S.Redraw()
    if S.window then
        S.title:SetText(T.title)
        for i, k in ipairs({ "tab", "tab2", "tab3" }) do S.tabs[i].fs:SetText(T[k]) end
        S.cb.label:SetText(T.check)
        S.button:SetText(T.button)
        S.Refresh()
    end
    if S.counter then S.Counter(S.n or 4210) end
    if S.canvas then S.canvas.about:SetText(T.about) S.canvas.button:SetText(T.open) end
end

-- ── the popup ────────────────────────────────────────────────────────────────────────────────────

StaticPopupDialogs["FOREVERUWU_RESET_CRITS"] = { text = T.popup, button1 = T.yes, button2 = T.no,
    OnAccept = function() S.reset = true end, whileDead = true, hideOnEscape = true }
function S.Popup() return StaticPopup_Show("FOREVERUWU_RESET_CRITS") end

-- ── the nameless Settings stub canvas, made at load ──────────────────────────────────────────────

do
    local c = CreateFrame("Frame")
    c.title = Label(c, "GameFontHighlightHuge", T.title, 16, -16)
    c.about = Label(c, "GameFontHighlight", T.about, 16, -60)
    c.about:SetWidth(500)
    c.button = CreateFrame("Button", nil, c, "UIPanelButtonTemplate")
    c.button:SetSize(160, 22)
    c.button:SetPoint("TOPLEFT", c, "TOPLEFT", 16, -120)
    c.button:SetText(T.open)
    S.canvas = c
    S.category = Settings.RegisterCanvasLayoutCategory(c, T.title)
    Settings.RegisterAddOnCategory(S.category)
end
function S.OpenSettings() SettingsPanel:Show() SettingsPanel:SelectCategory(S.category) end

-- ── the crit counter (nameless), built at login ──────────────────────────────────────────────────

function S.BuildCounter()
    if S.counter then return end
    local f = CreateFrame("Frame", nil, UIParent)
    f:SetSize(160, 50)
    f:SetPoint("CENTER", UIParent, "CENTER", 300, 200)
    f.main = Mochiy(f, 18, "OUTLINE", 6, -4)
    f.sub = Label(f, "GameFontHighlightSmall", T.sub, 6, -28)
    f:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:AddLine(T.tip)
        GameTooltip:Show()
    end)
    S.counter = f
end
function S.Counter(n)
    S.n = n
    S.BuildCounter()
    S.counter.main:SetText(n == 1 and T.main1 or T.mainN)
    S.counter.sub:SetText(T.sub)
end

-- ── the bubble over the player (Mochiy), two frames reused ───────────────────────────────────────

function S.Bubble(text, count)
    S.bubbles = S.bubbles or {}
    local f = table.remove(S.bubbles, 1)
    if not f then
        f = CreateFrame("Frame", nil, UIParent)
        f:SetSize(200, 50)
        f:SetPoint("CENTER")
        f.text = Mochiy(f, 30, "THICKOUTLINE", 0, 0)
        f.count = Mochiy(f, 16, "OUTLINE", 0, -34)
    end
    f.text:SetText(text or T.mile)
    f.count:SetText("#" .. (count or 128))
    f:Show()
    S.bubbles[#S.bubbles + 1] = f
    return f
end

-- ── prints and one tooltip ───────────────────────────────────────────────────────────────────────

function S.Say(text) print(S.PREFIX .. text) end
function S.Tip()
    GameTooltip:SetOwner(UIParent)
    GameTooltip:AddLine(T.tip)
    GameTooltip:Show()
end

local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_LOGIN")
ev:SetScript("OnEvent", function()
    S.BuildCounter()
    S.Counter(4210)
    S.Say(T.login)
end)
