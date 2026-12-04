-- Harness stand-in for the LoadOnDemand options of EllesmereUI (made-up English). It loads after UADD_EllesmereUI, so
-- its file-scope `local L = EllesmereUI.L` captures OURS: the capture must follow on, off and the hold key by itself.
-- Its rows are found by EnKey(shown label) == the English key, as the real pages find a widget by its shown text.
local E = EllesmereUI
local L = E.L
local O = {}
EllesmereUIOptionsStandIn = O
O.T = { a = "Plonk speed", b = "Gizmo colour", c = "Reset all gizmos", who = "Owner: %s", n = "%d plonks left" }
O.rows = {}

local function Row(parent, y, text)
    local fs = parent:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    fs:SetPoint("TOPLEFT", parent, "TOPLEFT", 10, y)
    E.Font(fs)
    fs:SetText(text)
    local w = CreateFrame("Button", nil, parent)
    w:SetSize(40, 16)
    w:SetPoint("TOPLEFT", parent, "TOPLEFT", 200, y)
    w:Show()
    O.rows[#O.rows + 1] = { label = fs, widget = w }
    return fs
end

function O.Build()
    if O.frame then return end
    local f = CreateFrame("Frame", "EllesmereUIOptionsFrame", UIParent)
    f:SetSize(300, 200)
    f:SetPoint("LEFT")
    O.frame = f
    Row(f, -8, L(O.T.a))
    Row(f, -28, L(O.T.b))
    Row(f, -48, L(O.T.c))
    O.who = Row(f, -68, E.Lf(O.T.who, "Quix"))
    O.left = Row(f, -88, E.Lf(O.T.n, 3))
    f:Show()
end

-- The widget whose shown label is the English key `en` (nil when none): a comparison of the shown text with its key.
function O.Find(en)
    for _, r in ipairs(O.rows) do
        if E.EnKey(r.label:GetText()) == en then return r.widget end
    end
end
-- A page that hides the widget it finds, as "Reset" pages hide a row.
function O.HideRow(en)
    local w = O.Find(en)
    if w then w:Hide() end
    return w ~= nil
end
function O.Redraw()
    for i, key in ipairs({ O.T.a, O.T.b, O.T.c }) do E.Restyle(O.rows[i].label) O.rows[i].label:SetText(L(key)) end
    E.Restyle(O.who) O.who:SetText(E.Lf(O.T.who, "Quix"))
    E.Restyle(O.left) O.left:SetText(E.Lf(O.T.n, 3))
end
