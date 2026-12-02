-- Its map markers' hover: the gear card or a plain tooltip, as the addon builds them (GearCard.lua, Map.lua).
-- S.Marker(parent) a marker Button under its map window; m.title, m.detail, m.gear set by the flow (the texts are
--                  fed at run time: none written here). OnEnter: with gear the card, else GameTooltip with the title
--                  and the detail (its lines joined by "\n") as two AddLine calls.
-- S.card           the hover card once made: an unnamed Frame on UIParent, TOOLTIP strata, made on the first hover,
--                  with a title, a DressUpModel, a portrait frame (.name) and a note; S.card.title, S.card.note.
-- S.Other()        another unnamed plain Frame on UIParent made by its files (its other cards: no model), hidden.
local S = RTSStandIn

function S.Other()
    local f = CreateFrame("Frame", nil, UIParent)
    f:Hide()
    return f
end

local function NewCard()
    local frame = CreateFrame("Frame", nil, UIParent, "BackdropTemplate")
    frame:SetSize(220, 260)
    frame:SetFrameStrata("TOOLTIP")
    frame:Hide()
    local card = { frame = frame }
    card.title = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    card.title:SetPoint("TOP", 0, -8)
    card.model = CreateFrame("DressUpModel", nil, frame)
    card.model:SetAllPoints(frame)
    local portrait = CreateFrame("Frame", nil, frame)
    portrait:Hide()
    portrait.name = portrait:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    card.portrait = portrait
    card.note = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    card.note:SetPoint("BOTTOM", 0, 4)
    return card
end

local function ShowCard(owner, title, detail)
    S.card = S.card or NewCard()
    local f = S.card.frame
    f:ClearAllPoints()
    f:SetPoint("TOPLEFT", owner, "TOPRIGHT", 8, 0)
    S.Put(S.card.title, title, "cardTitle")
    S.Put(S.card.note, detail or "", "cardNote")
    if S.card.who then S.Put(S.card.portrait.name, S.card.who, "cardWho") end
    f:Show()
    return true
end

function S.Marker(parent)
    local m = CreateFrame("Button", nil, parent)
    m:SetSize(16, 16)
    m:SetScript("OnEnter", function(self)
        if self.gear and ShowCard(self, self.title, self.detail) then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:AddLine(self.title)
        GameTooltip:AddLine(self.detail, 1, 1, 1)
        GameTooltip:Show()
    end)
    m:SetScript("OnLeave", function()
        GameTooltip:Hide()
        if S.card then S.card.frame:Hide() end
    end)
    return m
end
