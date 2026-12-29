-- Harness stand-in for Shortest Path Forever (not the addon): its surfaces drawn the way it draws them (same frame
-- names, game font templates, parents, setter calls), with made-up English. SPF's own namespace is private, so
-- nothing here is reachable except by frame name, print, tooltip and menu, as in the game.
--   panel      ShortestPathForeverServicesPanel: header, sub-zone line, group headers (Game15Font_Shadow), rows with
--              Label (GameFontNormalMed3), Time (GameFontHighlight), Detail (GameFontHighlightSmall, "<name> · <title>"),
--              empty text (GameFontDisable); a ticker sets every row's Time again (as its REFRESH_TICKS does)
--   tab        ShortestPathForeverServicesTab with a GameTooltip on enter
--   button     the map button (no global name: a child of WorldMapFrame) with its tooltip
--   menu       Menu.ModifyMenu("MENU_WORLD_MAP_TRACKING", AddFilters): checkbox rows, a button row, a submenu title
--   settings   a canvas category "Shortest Path Forever" under the panel (SPF has no canvas; see BuildSettings) with a label, a
--              slider label ("%d min"-shaped) and a tooltip line glued from two sentences with a space
--   arrow      an unnamed frame (SPF names none) whose OnUpdate sets Distance/Lines every frame, only when the text
--              differs from GetText() (Arrow.lua) -- so a swapped text is set again every frame
--   print      ns.Print: NORMAL_FONT_COLOR-wrapped "Shortest Path Forever:" then a space, then the message
-- S.T        the made-up texts by role (flow_spf.lua reads them); the one real joiner is S.T.join (no words in it)
-- S.Late()   rows and a second group made after login; S.Redraw() every text set again (Refresh)
-- S.NamedRow(name, title) a row made after login for a name the flow gives; S.Paint(row, name, title) its repaint
local S = { calls = 0 }
ShortestPathForeverStandIn = S
S.PREFIX = "|cffffd100Shortest Path Forever:|r "
S.T = {
    header = "Wobbly gizmo board", zone = "Zorpvale", zone2 = "Wobbly Marsh", sub = "%s, %s",
    group1 = "Plonk reagents", group2 = "Flim innkeepers", empty = "No gizmos near you",
    npc = "Zorp Quix", title = "Plonk Vendor", unknownTitle = "Wibble Merchant", join = "%s · %s",
    time = "Plonked %d times", tab = "Wobbly services", search = "Search services and goods", tip = "Click to plonk a gizmo",
    mapTitle = "Wobbly gizmo services", mapLeft = "Left-click to plonk the gizmo.", mapRight = "Right-click to choose gizmos.",
    mFilter = "Show gizmo marks", mFlight = "Plonk Masters", mButton = "Gizmo stops", mSub = "Wobbly gizmos",
    setHead = "Plonk options", setCheck = "Plonk on arrival", setSlider = "Plonk delay: %d min",
    setTipA = "Plonks the gizmo when you arrive.", setTipB = "Wobbly gizmos stay put.",
    arrowDist = "Plonk %d", arrowLines = "Plonk the gizmo, then flim the quix.", say = "Gizmo plonked", late = "Late wobbly gizmo",
}

local function FS(parent, template, text, x, y)
    local fs = parent:CreateFontString(nil, "OVERLAY", template)
    fs:SetPoint("TOPLEFT", parent, "TOPLEFT", x or 8, y or -8)
    if text then fs:SetText(text) end
    return fs
end

-- ── The Nearby services panel ──────────────────────────────────────────────────────────────

local function Detail(name, title) return string.format(S.T.join, name, title) end

local function PaintRow(row, label, detail, n)
    row.n = n
    row.Label:SetText(label)
    row.Time:SetText(string.format(S.T.time, n))
    row.Detail:SetText(detail)
end

local function NewRow(panel, i)
    local row = CreateFrame("Frame", nil, panel)
    row:SetSize(300, 40)
    row:SetPoint("TOPLEFT", panel, "TOPLEFT", 8, -80 - 42 * i)
    row.Label = FS(row, "GameFontNormalMed3", nil, 0, 0)
    row.Time = FS(row, "GameFontHighlight", nil, 200, 0)
    row.Detail = FS(row, "GameFontHighlightSmall", nil, 0, -16)
    panel.rows[i] = row
    return row
end

local function NewHeader(panel, i, name, count)
    local h = CreateFrame("Frame", nil, panel)
    h:SetSize(300, 20)
    h:SetPoint("TOPLEFT", panel, "TOPLEFT", 8, -60 - 42 * i)
    h.Name = FS(h, "Game15Font_Shadow", name, 0, 0)
    h.Count = FS(h, "GameFontHighlightSmall", tostring(count), 200, 0)
    panel.headers[i] = h
    return h
end

function S.Build()
    if S.panel then return end
    local parent = rawget(_G, "QuestMapFrame") or WorldMapFrame or UIParent
    local p = CreateFrame("Frame", "ShortestPathForeverServicesPanel", parent)
    p:SetSize(320, 400)
    p:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, 0)
    p.rows, p.headers = {}, {}
    S.panel = p
    p.headerTitle = FS(p, "GameFontNormalLarge2", S.T.header, 8, -8)
    p.subtitle = FS(p, "GameFontHighlight", string.format(S.T.sub, S.T.zone, S.T.zone2), 8, -30)
    p.emptyText = FS(p, "GameFontDisable", S.T.empty, 8, -200)
    NewHeader(p, 1, S.T.group1, 2)
    PaintRow(NewRow(p, 1), S.T.group1, Detail(S.T.npc, S.T.title), 3)
    PaintRow(NewRow(p, 2), S.T.group1, Detail(S.T.npc, S.T.unknownTitle), 4)
    -- its search box (UI/ServicesPanel.lua): a SearchBoxTemplate whose grey hint is the Instructions text
    S.search = CreateFrame("EditBox", nil, p, "SearchBoxTemplate")
    S.search.Instructions:SetText(S.T.search)
    p:Show()
    S.tab =CreateFrame("Button", "ShortestPathForeverServicesTab", p)
    S.tab:SetSize(40, 40)
    S.tab:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:AddLine(S.T.tab)
        GameTooltip:Show()
    end)
    -- the map button: no global name
    S.mapButton = CreateFrame("Button", nil, WorldMapFrame)
    S.mapButton:SetSize(32, 32)
    S.mapButton:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        GameTooltip:AddLine(S.T.mapTitle)
        GameTooltip:AddLine(S.T.mapLeft)
        GameTooltip:AddLine(S.T.mapRight)
        GameTooltip:Show()
    end)
    -- the refresh ticker: every row's Time set again
    S.ticker = C_Timer.NewTicker(1, function() if S.panel:IsShown() then S.Tick() end end)   -- a window that is shut is not refreshed
end

function S.Tick()
    for _, row in ipairs(S.panel.rows) do row.Time:SetText(string.format(S.T.time, row.n)) end
end

function S.Late()
    local p = S.panel
    if #p.rows < 3 then
        NewHeader(p, 2, S.T.group2, 1)
        PaintRow(NewRow(p, 3), S.T.group2, Detail(S.T.npc, S.T.title), 7)
    end
    return p.rows[3]
end

function S.Redraw()
    local p = S.panel
    p.headerTitle:SetText(S.T.header)
    p.subtitle:SetText(string.format(S.T.sub, S.T.zone, S.T.zone2))
    p.emptyText:SetText(S.T.empty)
    p.headers[1].Name:SetText(S.T.group1)
    PaintRow(p.rows[1], S.T.group1, Detail(S.T.npc, S.T.title), 3)
    PaintRow(p.rows[2], S.T.group1, Detail(S.T.npc, S.T.unknownTitle), 4)
end

-- A row as its CreateRow makes it (a nameless Button under the panel), painted at once, for a name given by the flow:
-- the Ukrainian name UADD_Questie writes into the Questie database the addon reads.
function S.NamedRow(name, title, n)
    local p = S.panel
    local row = CreateFrame("Button", nil, p)
    row:SetSize(300, 40)
    row:SetPoint("TOPLEFT", p, "TOPLEFT", 8, -300)
    row.Label = FS(row, "GameFontNormalMed3", nil, 0, 0)
    row.Time = FS(row, "GameFontHighlight", nil, 200, 0)
    row.Detail = FS(row, "GameFontHighlightSmall", nil, 0, -16)
    PaintRow(row, S.T.group1, Detail(name, title), n or 5)
    return row
end
function S.Paint(row, name, title) PaintRow(row, S.T.group1, Detail(name, title), row.n) end

function S.Panel() return S.panel end

-- ── The tooltips from its files ────────────────────────────────────────────────────────────

function S.TabTip() S.tab:GetScript("OnEnter")(S.tab) end
function S.MapTip() S.mapButton:GetScript("OnEnter")(S.mapButton) end
function S.Tip()
    GameTooltip:SetOwner(UIParent)
    GameTooltip:AddLine(S.T.tip)
    GameTooltip:Show()
end

-- A tooltip line its files fill from a template and a key name (JourneyInput.lua: "<key>-click to plan a journey here").
function S.KeyTip(text)
    GameTooltip:SetOwner(UIParent)
    GameTooltip:AddLine(text)
    GameTooltip:Show()
end

-- ── Map Filter menu rows ───────────────────────────────────────────────────────────────────

local function AddFilters(_, root)
    root:CreateCheckbox(S.T.mFilter)
    root:CreateCheckbox(S.T.mFlight)
    root:CreateButton(S.T.mButton)
    root:CreateTitle(S.T.mSub)
end
S.AddFilters = AddFilters
if type(Menu) == "table" and type(Menu.ModifyMenu) == "function" then
    Menu.ModifyMenu("MENU_WORLD_MAP_TRACKING", AddFilters)
end

-- ── The settings page ──────────────────────────────────────────────────────────────────────

function S.BuildSettings()
    if S.settings then return S.settings end
    -- SPF 1.51.5 has no such canvas (its page is a vertical layout of secure rows, left English): this frame stands for
    -- the same kinds of text in its walked windows, so it hangs under the panel, a root the module walks.
    local f = CreateFrame("Frame", "ShortestPathForeverSettingsCanvas", S.panel or UIParent)
    f:SetSize(500, 300)
    S.settings = f
    f.head = FS(f, "GameFontNormalLarge", S.T.setHead, 8, -8)
    f.check = FS(f, "GameFontHighlight", S.T.setCheck, 8, -40)
    f.slider = FS(f, "GameFontHighlightSmall", string.format(S.T.setSlider, 5), 8, -70)
    f.tip = FS(f, "GameFontHighlightSmall", S.T.setTipA .. " " .. S.T.setTipB, 8, -100)
    f.tip:SetWidth(300)
    if Settings and Settings.RegisterCanvasLayoutCategory then
        S.category = Settings.RegisterCanvasLayoutCategory(f, "Shortest Path Forever")
    end
    f:Show()
    return f
end

-- ── The arrow: set every frame, only when the shown text differs (Arrow.lua) ───────────────

function S.BuildArrow()
    if S.arrow then return S.arrow end
    local a = CreateFrame("Frame", nil, UIParent)
    a:SetSize(120, 60)
    a:SetPoint("CENTER")
    a.idle = 0                           -- set before its first text, as Arrow.lua Create does
    a.Mover = a:CreateTexture(nil, "BACKGROUND")
    a.Distance = FS(a, "GameFontNormal", nil, 0, 0)
    a.Lines = FS(a, "GameFontHighlightSmall", nil, 0, -20)
    a.yd = 120
    a:SetScript("OnUpdate", function(self)
        local d = string.format(S.T.arrowDist, self.yd)
        if self.Distance:GetText() ~= d then S.calls = S.calls + 1 self.Distance:SetText(d) end
        if self.Lines:GetText() ~= S.T.arrowLines then S.calls = S.calls + 1 self.Lines:SetText(S.T.arrowLines) end
    end)
    S.arrow = a
    return a
end

-- ── Print ──────────────────────────────────────────────────────────────────────────────────

function S.Say(text) print(S.PREFIX .. text) end

local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_LOGIN")
ev:SetScript("OnEvent", function() if not HARNESS.spfLate then S.Build() end end)    -- late: S.Activate (Late.lua)
