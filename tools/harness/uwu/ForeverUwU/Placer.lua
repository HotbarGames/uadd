-- Harness stand-in for Forever UwU's placing screen (Placer.lua since 1.21), made-up English: on the first
-- S.StartPlacing() a named bar (ForeverUwUPlacer: a hint and a button with the game's DONE word or its fallback), then
-- four nameless spots on UIParent, each a label under it (a game font object) and a sample in the Mochiy file. Reused on
-- the next placing; S.StopPlacing() hides them all. S.placer = { bar, hint, done, spots = { crit, hurt, tank, kill } }.
local S = ForeverUwUStandIn
local T = S.T
T.hint, T.done = "Wiggle the gizmos into place.", "Plonked"
T.spotCrit, T.spotHurt, T.spotTank, T.spotKill = "Gizmo crit", "Gizmo bonk", "Gizmo wobble", "Gizmo plonk"
local LABELS = { crit = T.spotCrit, hurt = T.spotHurt, tank = T.spotTank, kill = T.spotKill }
local ORDER = { "crit", "hurt", "tank", "kill" }

local P

local function Holder(spot, i)
    local f = CreateFrame("Frame", nil, UIParent)
    f.spot = spot
    f:SetSize(80, 40)
    f:SetPoint("CENTER", UIParent, "CENTER", -150 + 100 * i, 0)
    f.text = f:CreateFontString(nil, "OVERLAY")
    f.text:SetPoint("CENTER")
    f.label = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    f.label:SetPoint("TOP", f, "BOTTOM", 0, -2)
    f.label:SetText(LABELS[spot])
    local m = S.mochiy()
    m[#m + 1] = f.text
    return f
end

local function Bar()
    local f = CreateFrame("Frame", "ForeverUwUPlacer", UIParent)
    f:SetSize(420, 40)
    f:SetPoint("TOP", 0, -80)
    f:Hide()
    local hint = f:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    hint:SetPoint("LEFT", 14, 0)
    hint:SetText(T.hint)
    local done = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
    done:SetSize(80, 22)
    done:SetPoint("RIGHT", -10, 0)
    done:SetText(T.done)
    done:SetScript("OnClick", function() f:Hide() end)
    f:SetScript("OnHide", function() for _, h in pairs(P.spots) do h:Hide() end end)
    return { bar = f, hint = hint, done = done, spots = {} }
end

function S.StartPlacing()
    if P and P.bar:IsShown() then return end
    P = P or Bar()
    S.placer = P
    for i, spot in ipairs(ORDER) do
        P.spots[spot] = P.spots[spot] or Holder(spot, i)
        local h = P.spots[spot]
        h.text:SetFont(S.MOCHIY, 30, "THICKOUTLINE")
        h.text:SetText(T.sample)
        h:Show()
    end
    P.bar:Show()
end
function S.StopPlacing() if P then P.bar:Hide() end end
