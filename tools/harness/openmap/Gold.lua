-- OpenMap's gold keys on its map tooltips (a flight master's in Map/Flights.lua NodeEnter, and the other map
-- pins'): each key line goes through ns.GoldKeys, read when the line is drawn. Here GoldKeys is the pinned
-- addon's own function (Map/Panel.lua), loaded by the flow as OpenMapPinGoldKeys (flow_openmap_hold.py);
-- without it there is none, and a line is drawn as it is (as OpenMap's own Gold() does then).
local S, L = OpenMapStandIn, OpenMap.L
OpenMap.GoldKeys = rawget(_G, "OpenMapPinGoldKeys")

local function Gold(line) return OpenMap.GoldKeys and OpenMap.GoldKeys(line) or line end

-- A pin's tooltip on the World Map with one key line, L[key] through Gold(), as OpenMap adds it.
-- Its line while shown.
function S.GoldTip(key)
    S.goldOwner = S.goldOwner or CreateFrame("Button", nil, WorldMapFrame)
    GameTooltip:SetOwner(S.goldOwner, "ANCHOR_RIGHT")
    local t = Gold(L[key])
    GameTooltip:AddLine(t, 0.6, 0.6, 0.6)
    local fs = _G.GameTooltipTextLeft1   -- OpenMap never sets a tooltip line's font: the game's object
    fs:SetText(t)
    fs:Show()
    GameTooltip:Show()
    return fs
end
