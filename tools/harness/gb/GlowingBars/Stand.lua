-- Harness stand-in for Glowing Bars (not the addon): its real global names and the shapes the module looks at, made-up
-- English (a few short real labels). Private `ns`: nothing here is reachable but by frame name, print, tooltip, slash command.
--   GlowingBarsOptions    the settings window, made at PLAYER_LOGIN (as the addon's first login): a tab bar whose buttons are
--                         sized ONCE from the text width at creation, checkbox rows (hit width set at creation) with a tooltip
--   GlowingBarsLooks      the spell table, made on first open: tab bar, a view button, a header row (GameFontNormalSmall)
--   GlowingBarsProfiles, GlowingBarsAddedSpells   two more windows, made on first open (opened by a top-left button)
--   the Settings canvas   a nameless panel with one button, registered at PLAYER_LOGIN
--   WowkitNotices         {frame, text = FontString, entries}, made at the FIRST notice; S.Notice(lines) = one SetText of the
--                         lines joined "\n" (each line coloured |cffRRGGBB..|r, as the addon's)
--   GlowingBarsAPI, SlashCmdList.GLOWINGBARS ("" toggles the table, "settings" opens the options)
-- S.T the made-up texts by role (the flow reads them); S.Late() a named window made after login; S.Tip() GameTooltip lines
-- from this file; S.Say(text) one print with its prefix; S.Redraw() every text set again.
local S = {}
GlowingBarsStandIn = S
S.PREFIX = "|cff66ccffGlowing Bars|r: "
S.T = {
    title = "Wobbly gizmo board", tab = "Plonk tab", button = "Plonk the gizmo", late = "Wobbly late gizmo",
    say = "Gizmo plonked", tip = "Click to plonk a gizmo",
    tabWelcome = "Zorp tab", tabNews = "What's New", tabGeneral = "Flim tab", tabHelp = "Wibble tab",
    news = "Whatsit fresh: the gizmo plonks now", check1 = "Plonk the gizmo", check2 = "Zorp the whatsit",
    btnProfiles = "Plonk sets", btnTable = "Zorp table", btnAdded = "Gizmo list", btnSettings = "Flim options", view = "Plonk view",
    view2 = "Zorp view", looksTitle = "Wobbly gizmo table", colA = "Gizmo name", colB = "Plonk type", colC = "Zorp hue",
    tabBuffs = "Plonk bars", tabDebuffs = "Zorp bars", tabHelpTable = "Wibble help", profTitle = "Wobbly plonk sets",
    addedTitle = "Wobbly gizmo list", canvasButton = "Open the gizmo settings", canvasTip = "Opens the wobbly gizmo options",
    low = "Running low", buff = "Missing gizmo", cd = "Gizmo ready", custom = "Player wrote these words", other = "Another addon: plonk",
}
S.WORDS = { "low", "buff", "cd" }               -- the type words a notice line starts with
S.TABS = { "tabWelcome", "tabNews", "tabGeneral", "tabHelp" }
S.TABLE_TABS = { "tabBuffs", "tabDebuffs", "tabHelpTable" }
S.hit, S.tabs, S.table_tabs = {}, {}, {}        -- checkbox hit widths, tab buttons of each window (as the addon measures them)
S.state = { tab = 3, tableTab = 1, advanced = false }   -- what the addon keeps (the table's tab and view are saved by it)
GlowingBarsDB = GlowingBarsDB or { tableTab = "buffs", isTableAdvanced = false }

local function Label(parent, text, x, y, font)
    local fs = parent:CreateFontString(nil, "OVERLAY", font or "GameFontNormal")
    fs:SetPoint("TOPLEFT", parent, "TOPLEFT", x or 10, y)
    fs:SetText(text)
    return fs
end

local function Window(name, w, h)
    local f = CreateFrame("Frame", name, UIParent)
    f:SetSize(w, h)
    f:SetPoint("CENTER")
    f:SetFrameStrata("DIALOG")
    f:Hide()
    return f
end

-- The addon's tab bar: a button as wide as its words (+22, at least 64), measured ONCE when it is made.
local function AddTab(window, list, title, onClick, top)
    local b = CreateFrame("Button", nil, window, "UIPanelButtonTemplate")
    b:SetText(title)
    b:SetSize(math.max(64, (b:GetTextWidth() or 0) + 22), 24)
    b:SetPoint("TOPLEFT", window, "TOPLEFT", 22 + #list * 100, top or -46)
    b:SetScript("OnClick", onClick)
    list[#list + 1] = b
    return b
end
local function Select(list, i)
    for k, b in ipairs(list) do b:SetEnabled(k ~= i) end
end

local function Button(parent, text, x, y, onClick, anchor)
    local b = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    b:SetSize(100, 22)
    b:SetPoint(anchor or "TOPLEFT", parent, anchor or "TOPLEFT", x, y)
    b:SetText(text)
    b:SetScript("OnClick", onClick)
    return b
end

local function Check(parent, text, y, i)
    local cb = CreateFrame("CheckButton", nil, parent)
    cb:SetPoint("TOPLEFT", parent, "TOPLEFT", 10, y)
    cb.label = Label(parent, text, 40, y - 4)
    S.hit[i] = 30 + cb.label:GetStringWidth()         -- the hit width, once, from the text drawn now (as the addon's)
    cb:SetSize(S.hit[i], 24)
    cb:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(S.T.tip, 1, 1, 1, 1, true)
        GameTooltip:Show()
    end)
    cb:SetScript("OnLeave", function() GameTooltip:Hide() end)
    return cb
end

-- ── The settings window ──────────────────────────────────────────────────────────────────────

function S.Build()
    if S.main then return end
    local f = Window("GlowingBarsOptions", 520, 400)
    S.main = f
    S.title = Label(f, S.T.title, 200, -16, "GameFontNormalLarge")
    S.tabsBar = f
    for i, k in ipairs(S.TABS) do
        AddTab(f, S.tabs, S.T[k], function() S.SelectTab(i) end)
    end
    S.button = Button(f, S.T.btnTable, -34, -9, function() f:Hide() S.OpenLooks() end, "TOPRIGHT")
    S.profiles = Button(f, S.T.btnProfiles, 12, -9, function() f:Hide() S.OpenProfiles() end, "TOPLEFT")
    S.content = {}
    S.resets = 0                                          -- a trap: a Defaults button the audit must never click
    Button(f, S.T.btnProfiles, -22, 16, function() S.resets = S.resets + 1 end, "BOTTOMRIGHT")
    local general = CreateFrame("Frame", nil, f)
    general:SetSize(480, 200)
    general:SetPoint("TOPLEFT", f, "TOPLEFT", 22, -90)
    S.check = { Check(general, S.T.check1, 0, 1), Check(general, S.T.check2, -30, 2) }
    local news = CreateFrame("Frame", nil, f)
    news:SetSize(480, 200)
    news:SetPoint("TOPLEFT", f, "TOPLEFT", 22, -90)
    S.newsText = Label(news, S.T.news, 10, 0)
    local welcome = CreateFrame("Frame", nil, f)
    welcome:SetSize(480, 200)
    welcome:SetPoint("TOPLEFT", f, "TOPLEFT", 22, -90)
    S.welcomeText = Label(welcome, S.T.late, 10, 0)
    local help = CreateFrame("Frame", nil, f)
    help:SetSize(480, 200)
    help:SetPoint("TOPLEFT", f, "TOPLEFT", 22, -90)
    S.helpText = Label(help, S.T.late, 10, 0)
    S.content = { welcome, news, general, help }
    S.SelectTab(3)
end

function S.SelectTab(i)
    S.state.tab = i
    for k, c in ipairs(S.content) do c:SetShown(k == i) end
    Select(S.tabs, i)
end

function S.OpenOptions()
    S.Build()
    if S.looks then S.looks:Hide() end
    S.main:Show()
    S.SelectTab(S.state.tab)
    return S.main
end

-- ── The spell table (made on first open) ─────────────────────────────────────────────────────

function S.OpenLooks()
    if not S.looks then
        local f = Window("GlowingBarsLooks", 640, 360)
        S.looks = f
        S.looksTitle = Label(f, S.T.looksTitle, 250, -16, "GameFontNormalLarge")
        for i, k in ipairs(S.TABLE_TABS) do
            AddTab(f, S.table_tabs, S.T[k], function()
                S.state.tableTab = i
                GlowingBarsDB.tableTab = ({ "buffs", "debuffs", "help" })[i]
                Select(S.table_tabs, i)
                for k, group in ipairs(S.tabRows) do
                    for _, fs in ipairs(group) do fs:SetShown(k == i) end
                end
            end, -42)
        end
        -- rows of each table tab (the help tab shows the most text, so the audit's last page is that tab)
        S.tabRows = { {}, { Label(f, S.T.colA, 10, -130, "GameFontNormalSmall") },
            { Label(f, S.T.colA, 10, -130, "GameFontNormalSmall"), Label(f, S.T.colB, 10, -150, "GameFontNormalSmall"),
              Label(f, S.T.colC, 10, -170, "GameFontNormalSmall") } }
        for k, group in ipairs(S.tabRows) do
            for _, fs in ipairs(group) do fs:SetShown(k == S.state.tableTab) end
        end
        Select(S.table_tabs, S.state.tableTab)
        S.settingsButton = Button(f, S.T.btnSettings, -34, -9, function() f:Hide() S.OpenOptions() end, "TOPRIGHT")
        S.viewButton = Button(f, S.T.view, -140, -9, function()
            S.state.advanced = not S.state.advanced
            GlowingBarsDB.isTableAdvanced = S.state.advanced
            S.viewButton:SetText(S.state.advanced and S.T.view2 or S.T.view)
        end, "TOPRIGHT")
        S.addedButton = Button(f, S.T.btnAdded, 12, -9, function() f:Hide() S.OpenAdded() end, "TOPLEFT")
        S.headers = { Label(f, S.T.colA, 10, -80, "GameFontNormalSmall"), Label(f, S.T.colB, 160, -80, "GameFontNormalSmall"),
            Label(f, S.T.colC, 250, -80, "GameFontNormalSmall") }
        S.rowType = Label(f, S.T.buff, 160, -110, "GameFontNormalSmall")
    end
    if S.looks:IsShown() then S.looks:Hide() else
        if S.main then S.main:Hide() end
        S.looks:Show()
    end
    return S.looks
end

function S.OpenProfiles()
    if not S.prof then
        S.prof = Window("GlowingBarsProfiles", 420, 260)
        Label(S.prof, S.T.profTitle, 150, -16, "GameFontNormalLarge")
        Button(S.prof, S.T.btnTable, 12, -9, function() S.prof:Hide() S.OpenOptions() end, "TOPLEFT")
        S.profName = Label(S.prof, "Quix profile", 10, -60)             -- a name the player typed
        S.edit = CreateFrame("EditBox", nil, S.prof)                    -- a box holding the player's own text
        S.edit:SetSize(200, 20)
        S.edit:SetPoint("TOPLEFT", S.prof, "TOPLEFT", 10, -100)
        S.edit:SetFontObject("ChatFontNormal")
        S.edit:SetAutoFocus(false)
        S.edit:ClearFocus()
        S.edit:SetText(S.T.check1)
    end
    S.prof:Show()
    return S.prof
end

function S.OpenAdded()
    if not S.added then
        S.added = Window("GlowingBarsAddedSpells", 420, 260)
        Label(S.added, S.T.addedTitle, 150, -16, "GameFontNormalLarge")
        Button(S.added, S.T.btnTable, 12, -9, function() S.added:Hide() S.OpenLooks() end, "TOPLEFT")
    end
    S.added:Show()
    return S.added
end

function S.Redraw()
    S.title:SetText(S.T.title)
    for i, k in ipairs(S.TABS) do S.tabs[i]:SetText(S.T[k]) end
    S.button:SetText(S.T.btnTable)
    S.profiles:SetText(S.T.btnProfiles)
    S.check[1].label:SetText(S.T.check1)
    S.check[2].label:SetText(S.T.check2)
    S.newsText:SetText(S.T.news)
    if S.looks then
        S.looksTitle:SetText(S.T.looksTitle)
        for i, k in ipairs(S.TABLE_TABS) do S.table_tabs[i]:SetText(S.T[k]) end
        S.headers[1]:SetText(S.T.colA)
        S.headers[2]:SetText(S.T.colB)
        S.headers[3]:SetText(S.T.colC)
        S.viewButton:SetText(S.state.advanced and S.T.view2 or S.T.view)
    end
end

-- A window made on first open (a listed root: its name prefix starts the walk, lesson 2) and, as the addon builds its row
-- frames and choice lists, a NAMELESS frame under UIParent made then, not a listed root and under no walked window: only
-- the module's hook at birth (Screen.lua Born) reaches its text.
function S.Late()
    if not S.late then
        local f = CreateFrame("Frame", "GlowingBarsMessage", UIParent)
        f:SetSize(200, 60)
        f:SetPoint("TOP")
        S.late = f
        S.lateText = Label(f, S.T.late, 10, -8)
        local row = CreateFrame("Frame", nil, UIParent)
        row:SetSize(200, 20)
        row:SetPoint("BOTTOM")
        S.lateRow = Label(row, S.T.colB, 10, -4)
    end
    S.late:Show()
    return S.lateText
end

