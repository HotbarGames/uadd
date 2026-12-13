-- Harness stand-in for Plater (not the addon): the shapes that matter, made-up English.
--   options     PlaterOptionsPanelFrame: built at the first open; a tab container of 4 tab buttons (Friz, no Cyrillic) and 4
--               pages. Page 1 is filled at once, page 2 by a timer while hidden, page 3 on its first OnShow, page 4 (the
--               Search page, one that stays hidden until a click) on its first OnShow: it reads the tab buttons' text
--               with GetText and draws it as header labels in Friz (as options/Plater_O_Search.lua does).
--   DF widgets  a label, a button and a dropdown; DF.SetTemplate forces the Friz font (as DF:SetFontFace does), also
--               at each RefreshOptions (a tab click), after our text was swapped
--   Cooltip     GameCooltip2 (shared with a Details-like host): lines filled at hover, its font set to Friz after
--   prompt      DetailsFrameworkPromptSimple (shared with other DF addons): shown by Plater and by "Details"
--   chat        Plater:Msg: print("|cFFFFFFAA" .. name .. "|r ", msg, ...)
--   plate       NamePlate1 with a unit name and a cast text in a Plater font that the module must never touch
-- S.T        the made-up texts by role (the flow reads them; real English is fed at run time by flow_pl.py)
-- S.Orig     each font string's face as the addon set it last (the flow compares after off)
local S = {}
PlaterStandIn = S

S.PREFIX = "|cFFFFFFAAPlater|r "
S.T = { title = "Wobbly gizmo panel", tab1 = "Plonk front", tab2 = "Timer plonk", tab3 = "Demand plonk", tab4 = "Gizmo search",
    label = "Plonk the wibbles", button = "Plonk the gizmo", dropdown = "Gizmo mode", modeA = "Fast plonk", modeB = "Slow plonk",
    timerText = "Slow plonk page", demandText = "Plonk on demand", late = "Wobbly late gizmo",
    say = "Gizmo plonked", tip = "Click to plonk a gizmo", tipHead = "Gizmo breakdown", tipLine = "Plonk hits",
    promptPlater = "Plonk the gizmo now", promptOther = "Other gizmo question", yes = "Plonk yes", no = "No", switchOn = "ON", promptTitle = "Plonk prompt",
    plateCast = "Plonk bolt", plateName = "Quix" }
S.NAME = "Quix"                                   -- a unit's name: never ours

local FRIZ, PLATE = "Fonts\\FRIZQT__.TTF", "Fonts\\SKURRI.TTF"
S.FRIZ, S.PLATE = FRIZ, PLATE
S.Orig = setmetatable({}, { __mode = "k" })
local T = S.T

local function FS(parent, face, size, text, point, y, name)
    local fs = parent:CreateFontString(name, "OVERLAY", "GameFontNormal")
    fs:SetPoint(point or "TOPLEFT", parent, point or "TOPLEFT", 10, y or 0)
    fs:SetFont(face, size or 12, "")
    S.Orig[fs] = face                       -- the face Plater itself set (GetFont may show ours)
    if text then fs:SetText(text) end
    return fs
end
S.FS = FS

-- The framework's template: it forces its own font on a text (DF:SetFontFace), after whatever text was set.
local DF = {}
S.DF = DF
function DF.SetTemplate(fs, size)
    fs:SetFont(FRIZ, size or 12, "")
    S.Orig[fs] = FRIZ
end
function DF.NewLabel(parent, text, y, point)
    local w = { }
    w.widget = FS(parent, FRIZ, 12, text, point, y)
    function w:SetText(t) self.widget:SetText(t) end
    function w:SetTemplate() DF.SetTemplate(self.widget) end
    w:SetTemplate()
    return w
end
function DF.NewButton(parent, text, y)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(120, 20)
    b:SetPoint("TOPLEFT", parent, "TOPLEFT", 10, y)
    b.text = FS(b, FRIZ, 12, text, nil, -2)
    DF.SetTemplate(b.text)
    return b
end

-- ── Plater and its print ──────────────────────────────────────────────────────────────────────

Plater = { __name = "Plater" }
-- As DF's Msg: its prefix as one value, the text, then any more values.
function Plater:Msg(msg, ...)
    print("|cFFFFFFAA" .. self.__name .. "|r ", msg, ...)
end
function S.Say(text) Plater:Msg(text) end

-- ── Cooltip: GameCooltip2, shared with every addon built on the framework ────────────────────

local Cool = { n = 0, lines = {} }
S.Cool = Cool
GameCooltip2 = Cool
GameCooltip = Cool
function Cool:SetHost(f) self.Host = f end
function Cool:Build()
    if self.frame then return end
    local f = CreateFrame("Frame", "GameCooltipFrame1", UIParent)
    f:SetSize(240, 120)
    f:SetPoint("CENTER", UIParent, "CENTER", 200, 0)
    f:Hide()
    self.frame = f
    for i = 1, 6 do
        self.lines[i] = { L = FS(f, FRIZ, 11, nil, nil, -4 - i * 16), R = FS(f, FRIZ, 11, nil, "TOPRIGHT", -4 - i * 16) }
    end
end
function Cool:Reset()
    self:Build()
    self.n = 0
    for i = 1, 6 do self.lines[i].L:SetText("") self.lines[i].R:SetText("") end
end
function Cool:AddLine(l, r)
    self:Build()
    if self.n >= 6 then return end
    self.n = self.n + 1
    local row = self.lines[self.n]
    row.L:SetText(l or "") row.R:SetText(r or "")
    row.L:SetFont(FRIZ, 11, "") row.R:SetFont(FRIZ, 11, "")     -- its own font after the text, every fill
end
function Cool:ShowCooltip() self:Build() self.frame:Show() end   -- the library call the module post-hooks
function Cool:Hide() self.Host = nil if self.frame then self.frame:Hide() end end
function S.Tips() return { Cool.lines[1] and Cool.lines[1].L:GetText(), Cool.lines[2] and Cool.lines[2].L:GetText() } end

-- Another DF addon's host on the shared cooltip (Details-like): the same lib, not a Plater frame.
function S.OtherTip(text)
    local f = S.other or CreateFrame("Frame", "DetailsBaseFrame1", UIParent)
    S.other = f
    Cool:Reset() Cool:SetHost(f) Cool:AddLine(text, "") Cool:AddLine(text, "") Cool:ShowCooltip()
end

-- ── Prompt panel: DetailsFrameworkPromptSimple, shared; texts set at each show ───────────────

-- As ShowPromptPanel: made once with a title bar and two buttons holding fixed words; each show sets only the message.
function S.Prompt(message)
    local p = S.prompt
    if not p then
        p = CreateFrame("Frame", "DetailsFrameworkPromptSimple", UIParent)
        p:SetSize(400, 100)
        p:SetPoint("CENTER", UIParent, "CENTER", 0, 120)
        p.TitleBar = CreateFrame("Frame", nil, p)
        p.TitleBar.text = FS(p.TitleBar, FRIZ, 12, T.promptTitle, nil, 0)
        p.prompt = FS(p, FRIZ, 12, nil, nil, -28)
        p.msg = p.prompt
        p.button_true = DF.NewButton(p, T.yes, -60)
        p.button_false = DF.NewButton(p, T.no, -80)
        p.button_false:SetPoint("TOPLEFT", p, "TOPLEFT", 200, -60)
        p.yes, p.no = p.button_true, p.button_false
        p:Hide()
        S.prompt = p
    end
    p.prompt:SetText(message)
    p:Show()
    return p
end
function S.PromptPlater() return S.Prompt(T.promptPlater) end
function S.PromptOther() return S.Prompt(T.promptOther) end
function S.PromptClose() if S.prompt then S.prompt:Hide() end end
function S.PromptTexts()
    local p = S.prompt
    return { p.prompt:GetText(), p.button_true.text:GetText(), p.button_false.text:GetText(), p.TitleBar.text:GetText() }
end

-- ── The nameplate: unit name and cast text in Plater's own font; the module never touches it ──

function S.Plate()
    if S.plate then return S.plate end
    local pl = CreateFrame("Frame", "NamePlate1", UIParent)
    pl:SetSize(120, 30)
    pl:SetPoint("CENTER", UIParent, "CENTER", -200, -100)
    local uf = CreateFrame("Frame", "NamePlate1UnitFrame", pl)
    uf:SetSize(120, 30)
    uf:SetPoint("CENTER")
    pl.unit = uf
    uf.name = FS(uf, PLATE, 10, T.plateName, nil, -2)
    uf.cast = FS(uf, PLATE, 10, T.plateCast, nil, -14)       -- a text that is a key of ours in other places
    pl:Show()
    S.plate = pl
    return pl
end
function S.PlateRefresh()                    -- Plater sets both again every frame it updates the plate
    local uf = S.plate.unit
    uf.name:SetText(T.plateName) uf.name:SetFont(PLATE, 10, "")
    uf.cast:SetText(T.plateCast) uf.cast:SetFont(PLATE, 10, "")
end
function S.PlateState()
    local uf = S.plate.unit
    return { uf.name:GetText(), (uf.name:GetFont()), uf.cast:GetText(), (uf.cast:GetFont()) }
end


local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_LOGIN")
ev:SetScript("OnEvent", function() S.Plate() end)
