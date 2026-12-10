-- Harness stand-in for Details! Damage Meter (not the addon): the shapes that matter, made-up English.
--   main window   DetailsBaseFrame1: a title bar text and rows, in fonts without Cyrillic (Accidental / FRIZQT)
--   Cooltip       GameCooltipFrame1: AddLine fills lines, its own font set after a language probe, refilled on hover
--   options       DetailsOptionsWindow: built at the first open, 3 pages of which 2 are hidden; DF-like label,
--                 dropdown (rows built at each open) and slider (value text digits); a tip refilled on hover
--   report        DetailsReportWindow, and a builder that sends lines (built from Loc, never from a frame) by the
--                 global SendChatMessage, read at call time
--   chat          S.Say: print(prefix .. text, "", "", ...) as Details:Msg does (extra empty values)
--   tools window  DetailsPluginContainerWindow: its Spell List (DetailsForgePanel, a list page made at a click) and
--                 its status bar (S.Forge, S.ForgePage in Tools.lua)
-- S.T        the made-up texts by role (the flow reads them; real English is fed at run time by flow_dt.py)
-- S.Orig     each font string's face as the addon set it (the flow compares after off)
local S = {}
DetailsStandIn = S

S.PREFIX = "|cffffaeaeDetails!:|r "
S.T = { title = "Wobbly gizmo board", tab = "Plonk tab", button = "Plonk the gizmo", late = "Wobbly late gizmo",
    say = "Gizmo plonked", tip = "Click to plonk a gizmo",
    total = "Plonk total", sec1 = "Wobbly display", sec2 = "Plonk rows", sec3 = "Gizmo bars",
    toggle = "Plonk the wibbles", dropdown = "Gizmo mode", modeA = "Fast plonk", modeB = "Slow plonk",
    slider = "Gizmo size", desc = "Makes every gizmo wobble more", tipHead = "Gizmo breakdown", tipLine = "Plonk hits",
    report = "Gizmo report for the board", send = "Send gizmo report", count = "%d gizmos plonked" }
S.NAME = "Quix"                                   -- a player's name: never ours

local MAIN, SMALL, PLAIN = "Fonts\\SKURRI.TTF", "Fonts\\FRIZQT__.TTF", "Fonts\\FRIZQT__.TTF"
S.MAIN, S.SMALL = MAIN, SMALL
S.Orig = setmetatable({}, { __mode = "k" })
S.sentN = 0

-- AceLocale-like table, read at call time: (the module never writes into it)
local Loc = setmetatable({}, { __index = function(_, k) return k end })
for k, v in pairs(S.T) do Loc[k] = v end
Details = { Loc = Loc }
-- As the addon's boot.lua defines it: its prefix, the text, five more values (empty when not given).
function Details:Msg(str, arg1, arg2, arg3, arg4, arg5)
    print(S.PREFIX .. (str or ""), arg1 or "", arg2 or "", arg3 or "", arg4 or "", arg5 or "")
end
S.Loc = Loc

local function FS(parent, face, size, text, point, y)
    local fs = parent:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    fs:SetPoint(point or "TOPLEFT", parent, point or "TOPLEFT", 10, y or 0)
    fs:SetFont(face, size or 12, "")
    S.Orig[fs] = fs:GetFont()
    if text then fs:SetText(text) end
    return fs
end
S.FS = FS

-- ── Cooltip ───────────────────────────────────────────────────────────────────────────────────

local Cool = { n = 0, lines = {} }
S.Cool = Cool
GameCooltip = Cool                                 -- the framework's global, shared by every addon built on it
function Cool:SetHost(f) self.Host = f end
function Cool:Build()
    if self.frame then return end
    local f = CreateFrame("Frame", "GameCooltipFrame1", UIParent)
    f:SetSize(240, 120)
    f:SetPoint("CENTER", UIParent, "CENTER", 200, 0)
    f:Hide()
    self.frame = f
    for i = 1, 6 do
        self.lines[i] = { L = FS(f, SMALL, 11, nil, nil, -4 - i * 16), R = FS(f, SMALL, 11, nil, "TOPRIGHT", -4 - i * 16) }
    end
end
function Cool:Reset()
    self:Build()
    self.n = 0
    for i = 1, 6 do self.lines[i].L:SetText("") self.lines[i].R:SetText("") end
end
-- Its own font is set after a language probe, every time a line is filled (the English face: FRIZQT, no Cyrillic).
local function Probe() return GetLocale() == "enUS" and SMALL or MAIN end
function Cool:AddLine(l, r)
    self:Build()
    if self.n >= 6 then return end
    self.n = self.n + 1
    local row = self.lines[self.n]
    row.L:SetText(l or "") row.R:SetText(r or "")
    row.L:SetFont(Probe(), 11, "") row.R:SetFont(Probe(), 11, "")
end
function Cool:ShowCooltip() self:Build() self.frame:Show() end   -- the library call the module post-hooks
function Cool:Hide() self.Host = nil if self.frame then self.frame:Hide() end end

-- ── Main window ───────────────────────────────────────────────────────────────────────────────

local function RowTip(self)
    Cool:Reset()
    Cool:SetHost(self)
    Cool:AddLine(Loc.tipHead, "")
    Cool:AddLine(Loc.tipLine, "12")                    -- read now, at every hover
    Cool:AddLine(Loc.desc, "")
    Cool:ShowCooltip()
end

function S.Build()
    if S.main then return end
    local f = CreateFrame("Frame", "DetailsBaseFrame1", UIParent)
    f:SetSize(400, 300)
    f:SetPoint("CENTER")
    S.main = f
    S.title = FS(f, MAIN, 12, Loc.title, nil, -8)
    local tab = CreateFrame("Button", "DetailsBaseFrame1Tab1", f)
    tab:SetSize(80, 20)
    tab:SetPoint("TOPLEFT", f, "BOTTOMLEFT", 0, 0)
    tab.fs = FS(tab, SMALL, 12, Loc.tab, nil, -2)
    S.tab = tab
    S.button = FS(f, SMALL, 12, Loc.button, nil, -40)
    -- The bars live in a sibling frame (DetailsRowFrame1, as in the real one), not under the base frame.
    local rf = CreateFrame("Frame", "DetailsRowFrame1", UIParent)
    rf:SetSize(380, 100)
    rf:SetPoint("CENTER", UIParent, "CENTER", 0, -40)
    S.rowFrame, S.rows = rf, {}
    for i = 1, 4 do                                   -- 3 players and the total bar
        local row = CreateFrame("Button", "Details_Barra_1_" .. i, rf)
        row:SetSize(380, 16)
        row:SetPoint("TOPLEFT", rf, "TOPLEFT", 10, -i * 18)
        row.name = FS(row, PLAIN, 11, i < 4 and (i .. ". " .. S.NAME .. i) or Loc.total, nil, 0)
        row.value = FS(row, PLAIN, 11, tostring(100 * i), "TOPRIGHT", 0)
        row:SetScript("OnEnter", RowTip)
        row:SetScript("OnLeave", function() Cool:Hide() end)
        S.rows[i] = row
    end
    rf:Show()
    S.count = FS(f, PLAIN, 11, Loc.count:format(7), nil, -190)
    f:Show()
end

function S.Redraw()                               -- every text of the main window set again, as a refresh does
    S.title:SetText(Loc.title)
    S.tab.fs:SetText(Loc.tab)
    S.button:SetText(Loc.button)
    S.rows[4].name:SetText(Loc.total)
    S.count:SetText(Loc.count:format(7))
    if S.opt then S.opt.title:SetText(Loc.title) end
end

function S.Hover(i)
    local row = S.rows[i or 1]
    row:GetScript("OnEnter")(row)
end
function S.Unhover(i)
    local row = S.rows[i or 1]
    row:GetScript("OnLeave")(row)
end

-- A second window, made after login (DetailsBaseFrame2).
function S.Late()
    if not S.late then
        local f = CreateFrame("Frame", "DetailsBaseFrame2", UIParent)
        f:SetSize(200, 60)
        f:SetPoint("TOP")
        S.late = f
        S.lateText = FS(f, MAIN, 12, Loc.late, nil, -8)
    end
    S.late:Show()
    return S.lateText
end

-- ── Options: built at the first open, 3 pages (2 hidden), DF-like widgets ───────────────────────────────

local DF = {}
S.DF = DF
function DF.NewLabel(parent, key, y)               -- a label that keeps its key and reads Loc at call time
    local w = { key = key }
    w.widget = FS(parent, MAIN, 12, Loc[key], nil, y)
    function w:SetText(t) self.widget:SetText(t) end
    return w
end
function DF.NewDropDown(parent, key, values, y)    -- values() read at call time: {{label=Loc.x}, ...}
    local d = { values = values }
    d.label = DF.NewLabel(parent, key, y)
    d.text = FS(parent, MAIN, 12, nil, "TOPLEFT", y - 18)
    d.menu = CreateFrame("Frame", "DetailsDropdownMenu" .. y, parent)
    d.menu:Hide()
    function d:Select(i) self.text:SetText(self.values()[i].label) end
    function d:Open()                              -- rows built at each open
        local list = self.values()
        self.rows = self.rows or {}
        for n, v in ipairs(list) do
            self.rows[n] = self.rows[n] or FS(self.menu, SMALL, 11, nil, nil, -n * 14)
            self.rows[n]:SetText(v.label)
        end
        self.menu:Show()
    end
    return d
end
function DF.NewSlider(parent, key, y)
    local s = { value = 5 }
    s.label = DF.NewLabel(parent, key, y)
    s.amt = FS(parent, MAIN, 12, "5", "TOPRIGHT", y)
    function s:Set(v) self.value = v self.amt:SetText(tostring(v)) end
    return s
end
function DF.Tip(widget, frame, key)                -- the tip is filled at each hover, from Loc
    frame:SetScript("OnEnter", function(self) Cool:Reset() Cool:SetHost(self) Cool:AddLine(Loc[key], "") Cool:ShowCooltip() end)
    frame:SetScript("OnLeave", function() Cool:Hide() end)
    widget.tipFrame = frame
end

function S.OpenOptions()
    if S.opt then S.opt.frame:Show() return S.opt end
    local f = CreateFrame("Frame", "DetailsOptionsWindow", UIParent)
    f:SetSize(420, 320)
    f:SetPoint("LEFT")
    local o = { frame = f, pages = {}, buttons = {} }
    S.opt = o
    o.title = FS(f, MAIN, 12, Loc.title, nil, -8)
    for i = 1, 3 do
        local b = CreateFrame("Button", "DetailsOptionsWindowSection" .. i, f)
        b:SetSize(100, 18)
        b:SetPoint("TOPLEFT", f, "TOPLEFT", 10 + (i - 1) * 100, -30)
        b.fs = FS(b, MAIN, 12, Loc["sec" .. i], nil, 0)
        b:SetScript("OnClick", function() S.Select(i) end)
        o.buttons[i] = b
        local p = CreateFrame("Frame", "DetailsOptionsWindowTab" .. i, f)
        p:SetSize(400, 240)
        p:SetPoint("TOPLEFT", f, "TOPLEFT", 10, -60)
        o.pages[i] = p
    end
    local p1, p2, p3 = o.pages[1], o.pages[2], o.pages[3]
    o.toggle = DF.NewLabel(p1, "toggle", -4)
    local hit = CreateFrame("Frame", "DetailsOptionsWindowToggleHit", p1)
    hit:SetSize(100, 16) hit:SetPoint("TOPLEFT", p1, "TOPLEFT", 0, -4)
    DF.Tip(o.toggle, hit, "desc")
    o.drop = DF.NewDropDown(p2, "dropdown", function() return { { label = Loc.modeA }, { label = Loc.modeB } } end, -4)
    o.drop:Select(1)
    o.slider = DF.NewSlider(p3, "slider", -4)
    o.text3 = FS(p3, MAIN, 12, S.NAME .. "'s profile", nil, -40)       -- a player's own text
    p2:Hide() p3:Hide()
    o.shown = 1
    f:Show()
    return o
end
function S.Select(i)
    local o = S.opt
    for n, p in ipairs(o.pages) do if n == i then p:Show() else p:Hide() end end
    o.shown = i
end
function S.CloseOptions() if S.opt then S.opt.frame:Hide() end end

-- ── Report ────────────────────────────────────────────────────────────────────────────────────

function S.OpenReport()
    if S.rep then S.rep.frame:Show() return S.rep end
    local f = CreateFrame("Frame", "DetailsReportWindow", UIParent)
    f:SetSize(220, 100)
    f:SetPoint("RIGHT")
    S.rep = { frame = f, title = FS(f, MAIN, 12, Loc.report, nil, -8),
        send = FS(f, MAIN, 12, Loc.send, nil, -40) }
    f:Show()
    return S.rep
end
-- Lines are built from Loc and from the row data, never from a frame's text; sent by the global, read now.
function S.BuildReport()
    local lines = { Loc.report }
    for i = 1, 4 do                                  -- read back from the bars, as the real report does
        local row = S.rows[i]
        lines[#lines + 1] = row.name:GetText() .. " " .. row.value:GetText()
    end
    return lines
end
function S.SendReport()
    for _, line in ipairs(S.BuildReport()) do SendChatMessage(line, "SAY") end
end

-- ── Chat ──────────────────────────────────────────────────────────────────────────────────────

function S.Say(text) Details:Msg(text) end   -- the addon's own Msg (read at call time: our wrap, when on)

-- GameTooltip lines written from its files (the stack shows its path in the real client; in the harness the module
-- reads the file name of the caller).
function S.Tip()
    GameTooltip:SetOwner(UIParent)
    GameTooltip:AddLine(Loc.tip)
    GameTooltip:Show()
end

-- A bar whose text is a secret value (combat): set at once, no string operation of ours on it.
-- Another addon's tooltip on the shared cooltip (a host that is not Details'): the same English stays.
function S.OtherTip(text)
    local f = S.other or CreateFrame("Frame", "OtherAddonFrame", UIParent)
    S.other = f
    Cool:Reset() Cool:SetHost(f) Cool:AddLine(text, "") Cool:ShowCooltip()
end

function S.SecretRow(text)
    S.rows[1].name:SetText(text)
end

local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_LOGIN")
ev:SetScript("OnEvent", function() S.Build() end)
