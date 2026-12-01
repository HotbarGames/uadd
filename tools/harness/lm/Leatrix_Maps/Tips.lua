-- Harness stand-in for Leatrix Maps (not the addon), its second file: the three private tooltips with fixed global names
-- (LeaMapsDungeonTooltip, LeaMapsPOITooltip, LeaMapsDiscoveryTooltip) and their <name>TextLeftN / <name>TextRightN
-- lines, filled new on each hover with glued lines (a name + a coloured level tail, "<prefix> <place>, <zone>", names
-- joined ", |n", two sentences joined by two spaces); a zone menu row and the zone label on the World Map frame; the
-- discovery hover label. Made-up English; the pins' short real labels come in through S.F (Stand.lua).
-- S.BuildTips() (from S.Build at login); S.Lines(tip); S.TipDungeon, TipBoat, TipFlight, TipDunraid, TipSpirit,
-- TipLevel, TipBoss, TipDiscovery fill their tooltip new; S.HideTips; S.HoverLabel, S.ZoneRow, S.ZoneLabel
local _, LM = ...
local L, S = LM.L, Leatrix_MapsStandIn
local F = S.F

local function MakeTip(name)
    local tip = CreateFrame("GameTooltip", name, UIParent)
    local n = 0
    for i = 1, 8 do
        local l = tip:CreateFontString(name .. "TextLeft" .. i, nil, i == 1 and "GameTooltipHeaderText" or "GameTooltipText")
        local r = tip:CreateFontString(name .. "TextRight" .. i, nil, "GameTooltipText")
        _G[name .. "TextLeft" .. i], _G[name .. "TextRight" .. i] = l, r
    end
    local function Clear(self)
        for i = 1, 8 do _G[name .. "TextLeft" .. i]:SetText(nil) _G[name .. "TextRight" .. i]:SetText(nil) end
        n = 0
        local f = self:GetScript("OnTooltipCleared") if f then f(self) end
    end
    tip.SetOwner = function(self, o) self.__owner = o Clear(self) end
    tip.ClearLines = Clear
    tip.NumLines = function() return n end
    tip.SetText = function(self, t) Clear(self) n = 1 _G[name .. "TextLeft1"]:SetText(t) end
    tip.AddLine = function(_, t) if n < 8 then n = n + 1 _G[name .. "TextLeft" .. n]:SetText(t) end end
    tip.AddDoubleLine = function(_, a, b)
        if n < 8 then n = n + 1 _G[name .. "TextLeft" .. n]:SetText(a) _G[name .. "TextRight" .. n]:SetText(b) end
    end
    tip:Hide()
    return tip
end
function S.Lines(tip)
    local out = {}
    for i = 1, tip:NumLines() do out[i] = _G[tip:GetName() .. "TextLeft" .. i]:GetText() end
    return out
end

local YEL = "|cffffd100"
local function Level(name, lo, hi)          -- "<name>|cffRRGGBB (N-M)|r" as the addon glues it
    return name .. YEL .. " (" .. lo .. "-" .. hi .. ")|r"
end

local function Pin()                       -- the world map pin frame a tooltip is owned by
    if not S.pin then S.pin = CreateFrame("Frame", nil, WorldMapFrame) end
    return S.pin
end

function S.BuildTips()
    S.dtip, S.ptip, S.distip = MakeTip("LeaMapsDungeonTooltip"), MakeTip("LeaMapsPOITooltip"), MakeTip("LeaMapsDiscoveryTooltip")
    -- the zone label of the World Map (the addon sets it every frame; others hook it): "<zone>|c.. (1-10)|r"
    S.label = WorldMapFrame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    S.label:SetPoint("TOP", WorldMapFrame, "TOP", 0, -10)
end

-- ── what a hover shows ─────────────────────────────────────────────────────────────────────────

local function Fill(tip, header, ...)
    tip:SetOwner(Pin(), "ANCHOR_RIGHT")
    tip:SetText(header, 1, .82, 0, 1)
    for i = 1, select("#", ...) do
        local line = select(i, ...)
        if line then tip:AddLine(line, 1, 1, 1, true) end
    end
    tip:Show()
end

function S.TipDungeon(name, lo, hi, raid)      -- "<name>|c.. (lo-hi)|r", "Dungeon"/"Raid", "Click to view this map."
    Fill(S.ptip, Level(name, lo, hi), L[raid and F.raid or F.dungeon], L[F.view])
end
function S.TipBoat(place, zone, prefix)         -- "<Boat to> <place>, <zone>"
    Fill(S.ptip, L[prefix or F.boat] .. " " .. place .. (zone and (", " .. zone) or ""), nil, L[F.view])
end
function S.TipFlight(place, zone) Fill(S.ptip, place .. ", " .. zone) end
function S.TipDunraid(name, a, b, c, d, e)      -- five names joined ", " and ", |n"
    Fill(S.ptip, name, a .. ", " .. b .. ", " .. c .. ", |n" .. d .. ", " .. e, L[F.view])
end
function S.TipSpirit() Fill(S.ptip, L[F.spirit]) end
function S.TipLevel(name) Fill(S.dtip, name, L[F.level]) end
function S.TipBoss(name, rare) Fill(S.dtip, name, L[rare and F.rare or F.boss], "Level 12") end
function S.TipDiscovery(area1, area2)           -- header, two sentences joined by two spaces, a numbered list
    local tip = S.distip
    tip:SetOwner(Pin(), "ANCHOR_RIGHT")
    tip:SetText(L[F.discTitle])
    tip:AddLine(L[F.disc1] .. "  " .. L[F.disc2], 1, 1, 1, true)
    tip:AddDoubleLine("1.", area1)
    if area2 then tip:AddDoubleLine("2.", area2) end
    tip:Show()
end
function S.HideTips() S.ptip:Hide() S.dtip:Hide() S.distip:Hide() end

function S.HoverLabel(area, explored)           -- the label by the pointer: "<area> |cff999999(explored)|r"
    if not S.hl then
        local h = CreateFrame("Frame", nil, WorldMapFrame.ScrollContainer)
        h:SetSize(200, 20)
        h:SetPoint("CENTER")
        S.hl = h:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        S.hl:SetPoint("CENTER")
        h.text = S.hl
        h.bg = h:CreateTexture(nil, "BACKGROUND")
        h:EnableMouse(false)
        h:Show()
    end
    S.hl:SetText(explored and (area .. " |cff999999(" .. L[F.explored] .. ")|r") or ("7. " .. area))
    return S.hl
end

function S.ZoneRow(name)                         -- a pop-up list row of the zone menu: a game name, nameless
    if not S.popup then
        S.popup = CreateFrame("Frame", nil, WorldMapFrame)
        S.popup:SetSize(200, 100)
        S.popup:SetPoint("TOPLEFT", WorldMapFrame, "TOPLEFT", 20, -40)
        S.popup:Show()
    end
    local row = CreateFrame("Button", nil, S.popup)
    row:SetSize(180, 18)
    row.text = row:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    row.text:SetPoint("LEFT")
    row.text:SetText(name)
    row:Show()
    return row.text
end

function S.ZoneLabel(zone, lo, hi)                -- the zone label "<zone>|c.. (1-10)|r" the addon writes each frame
    S.label:SetText(Level(zone, lo, hi))
    return S.label
end
