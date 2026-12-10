-- Harness stand-in for Details! Damage Meter (not the addon), made-up English: its tools window.
-- The Spell List (DetailsForgePanel) sits in the tools window; a list page with column heads is made when its button
-- is clicked; its rows are text boxes (the same English as a head: the player's box, never ours). The tools window's
-- status bar: an author line glued around a white name (S.NAME) and a label before a link box.
local S = DetailsStandIn
local FS, MAIN, SMALL, Loc = S.FS, S.MAIN, S.SMALL, S.Loc

S.T.forgeTitle, S.T.forgeHead, S.T.forgeButton = "Wobbly gizmo list", "Gizmo slot", "All gizmos"
S.T.authorBy, S.T.chanLabel = "A gizmo by ", "Wobblechat: "
Loc.forgeTitle, Loc.forgeHead, Loc.forgeButton = S.T.forgeTitle, S.T.forgeHead, S.T.forgeButton

function S.Forge()
    if S.forge then S.forge.frame:Show() return S.forge end
    local c = CreateFrame("Frame", "DetailsPluginContainerWindow", UIParent)
    c:SetSize(400, 300)
    c:SetPoint("CENTER")
    local bar = CreateFrame("Frame", nil, c)
    bar:SetSize(400, 20)
    bar:SetPoint("BOTTOM")
    local by = FS(bar, SMALL, 10, S.T.authorBy .. "|cFFFFFFFF" .. S.NAME .. "|r", "LEFT")
    local chan = FS(bar, SMALL, 10, S.T.chanLabel, "LEFT", 0)
    local f = CreateFrame("Frame", "DetailsForgePanel", c)
    f:SetAllPoints(c)
    S.forge = { container = c, frame = f, by = by, chan = chan, title = FS(f, MAIN, 12, Loc.forgeTitle, nil, -4),
        button = FS(f, MAIN, 12, Loc.forgeButton, nil, -24) }
    c:Show() f:Show()
    return S.forge
end

function S.ForgePage()                               -- its list page, made at the first click
    local fo = S.Forge()
    if fo.page then return fo.page end
    local p = CreateFrame("Frame", "DetailsForgeAllSpellsFillPanel", fo.frame)
    p:SetAllPoints(fo.frame)
    local box = CreateFrame("EditBox", nil, p)
    box:SetSize(100, 20)
    box:SetPoint("TOPLEFT", p, "TOPLEFT", 10, -80)
    box:SetFont(MAIN, 12, "")
    box:SetText(Loc.forgeHead)
    fo.page = { frame = p, head = FS(p, MAIN, 12, Loc.forgeHead, nil, -60), box = box }
    p:Show()
    return fo.page
end
