-- Harness stand-in for EllesmereUI (not the addon): a few of its global frame names, made-up English.
-- S.T        the made-up texts by role (the flow reads them; real English is fed at run time by flow_eui.py)
-- S.Draw()   every text set again through EllesmereUI.L / .Lf, read at call time (as ~3000 call sites do)
-- S.Late()   one of its named windows made after login; S.Say(text) one print with its prefix
-- S.captured a label set through `local L = EllesmereUI.L` taken at file scope, before UADD (stays English)
-- S.Orig     the engine's three functions as they were at load (before any module replaced them)
local S = {}
EllesmereUIStandIn = S
local E = EllesmereUI
S.Orig = { L = E.L, Lf = E.Lf, EnKey = E.EnKey }
local Lcap = E.L                                     -- a file-scope capture: the engine's own function for good
S.PREFIX = "|cff33ff99EllesmereUI|r: "
S.T = { title = "Wobbly gizmo board", tab = "Plonk tab", button = "Plonk the gizmo", late = "Wobbly late gizmo",
    capt = "Captured gizmo", blizz = "Blizzard gizmo", say = "Gizmo plonked",
    count = "%d gizmos plonked", who = "Plonked by %s", near = "Found %s nearby" }
S.NAME, S.PLACE = "Quix", "Wibbleford"               -- a player's name (free slot) and a game name (sort n)

local function Label(parent, y, kind)
    local fs = parent:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    fs:SetPoint("TOPLEFT", parent, "TOPLEFT", 10, y)
    return E.Font(fs, kind)
end
S.Label = Label

function S.Build()
    if S.main then return end
    local f = CreateFrame("Frame", "EllesmereUIFrame", UIParent)
    f:SetSize(400, 300)
    f:SetPoint("CENTER")
    S.main = f
    S.title, S.button = Label(f, -8), Label(f, -40)
    local tab = CreateFrame("Button", "EllesmereUIFrameTab1", f)
    tab:SetSize(80, 20)
    tab:SetPoint("TOPLEFT", f, "BOTTOMLEFT", 0, 0)
    tab.fs = Label(tab, -2)
    S.tab = tab
    S.captured, S.blizz = Label(f, -70), Label(f, -100, "blizz")
    S.count, S.who, S.near = Label(f, -130), Label(f, -160), Label(f, -190)
    S.Draw()
    f:Show()
end

local function Set(fs, text) E.Restyle(fs) fs:SetText(text) end

function S.Draw()
    if not S.main then return end
    local T, L, Lf = S.T, EllesmereUI.L, EllesmereUI.Lf
    Set(S.title, L(T.title))
    Set(S.tab.fs, L(T.tab))
    Set(S.button, L(T.button))
    Set(S.captured, Lcap(T.capt))
    Set(S.blizz, L(T.blizz))
    Set(S.count, Lf(T.count, S.n or 7))
    Set(S.who, Lf(T.who, S.NAME))
    Set(S.near, Lf(T.near, S.PLACE))
end
S.Redraw = S.Draw

function S.Late()
    if not S.late then
        local f = CreateFrame("Frame", "EllesmereUILate", UIParent)
        f:SetSize(200, 60)
        f:SetPoint("TOP")
        S.late = f
        S.lateText = Label(f, -8)
    end
    Set(S.lateText, EllesmereUI.L(S.T.late))
    S.late:Show()
    return S.lateText
end

-- A window it draws once and never again (as its setup wizard and popups: names start with "EUI"): made and set
-- through L on the first call only; later calls give the same label untouched. Its font is picked once, at build
-- (as the wizard's FONT = EXPRESSWAY at Show): a window drawn while the fallback was not ours keeps the Latin face.
S.once = {}
function S.Once(name, text)
    if S.once[name] then return S.once[name] end
    local f = CreateFrame("Frame", name, UIParent)
    f:SetSize(200, 60)
    f:SetPoint("BOTTOM")
    local fs = Label(f, -8)
    fs:SetText(EllesmereUI.L(text))
    f:Show()
    S.once[name] = fs
    return fs
end

-- Chat: it never goes through L itself (the real Print does not either).
function EllesmereUI.Print(text) print(S.PREFIX .. text) end
function S.Say(text) EllesmereUI.Print(text) end

local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_LOGIN")
ev:SetScript("OnEvent", function() S.Build() end)
