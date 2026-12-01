-- More of the stand-in (OpenMap.lua): flight masters on the World Map, as the pin's Map/Flights.lua shows them
-- (OpenMap is MIT). Written for flow_openmap_nodes.py. Made-up node names.
--   * OpenMap.MapFlights.nodes: id -> { name, ... }; a name is "<place>, <zone>" (or one part).
--   * A node pin: a frame on the World Map with .node = its id. NodeEnter fills GameTooltip: line 1 the node's
--     name, line 2 learned or not (L), and when another node is picked, "From %s: about %s" (L) with the picked
--     node's short name (Short: the part before the first comma) and a clock; then a key line (L, GoldKeys).
local S, L = OpenMapStandIn, OpenMap.L

OpenMap.MapFlights = OpenMap.MapFlights or { nodes = {} }
local F = OpenMap.MapFlights
F.nodes[901] = { "Wobble Rest, Wobble Vale" }
F.nodes[902] = { "Gizmo Post, Gizmo Hills" }
F.nodes[903] = { "Quiet Perch" }
F.nodes[904] = { "Slow Landing, Wobble Vale" }

local function Short(name)
    local s = name:match("^[^,]+") or name
    local i = s:find("\239\188\140", 1, true)
    return i and s:sub(1, i - 1) or s
end

local function Clock(secs) return ("%d:%02d"):format(math.floor(secs / 60), secs % 60) end
local function Gold(line) return OpenMap.GoldKeys and OpenMap.GoldKeys(line) or line end

-- The harness GameTooltip only counts AddLine: the line's text is set here, as the client draws it.
local function Add(text)
    GameTooltip:AddLine(text, 1, 0.82, 0)
    local fs = _G["GameTooltipTextLeft" .. GameTooltip:NumLines()]
    fs:SetText(text)
    fs:Show()
end

local pins = {}

-- The tooltip as the player hovers node `node` (selected: the node picked before, nil for none).
function S.NodeTip(node, selected, secs)
    GameTooltip:Hide()
    for i = 1, 8 do _G["GameTooltipTextLeft" .. i]:SetText(nil) _G["GameTooltipTextLeft" .. i]:Hide() end
    local pin = pins[node]
    if not pin then
        pin = CreateFrame("Button", nil, WorldMapFrame)
        pin.node = node
        pins[node] = pin
    end
    GameTooltip:SetOwner(pin, "ANCHOR_RIGHT")
    Add(F.nodes[node][1])
    Add(L["Learned"])
    if selected and selected ~= node then
        Add(L["From %s: about %s"]:format(Short(F.nodes[selected][1]), Clock(secs or 300)))
    end
    Add(Gold(L["Click: show the route"]))
    GameTooltip:Show()
end

-- A frame on the map that is no node pin, with a tooltip whose line 1 has a node's name (known by its source).
function S.OtherTip(text)
    GameTooltip:Hide()
    for i = 1, 8 do _G["GameTooltipTextLeft" .. i]:SetText(nil) _G["GameTooltipTextLeft" .. i]:Hide() end
    S.other = S.other or CreateFrame("Button", nil, WorldMapFrame)
    GameTooltip:SetOwner(S.other, "ANCHOR_RIGHT")
    Add(text)
    GameTooltip:Show()
end
