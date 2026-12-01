-- More of the stand-in (OpenMap.lua): the coordinates bar at the bottom of the World Map, as the pin's
-- Map/Extras.lua builds it (OpenMap is MIT). Written for flow_openmap_pills.py.
--   * OpenMap:GetModule("worldmap").CoordsBar(): the bar, nil until the map first shows (SetUpCoords runs
--     from OpenMap's own OnShow hook, made as OpenMap loads, so before UADD's).
--   * Two labels, each a font set by hand (ns.Look:Font: SetFont(STANDARD_TEXT_FONT, 12, "")): bar.player,
--     SetText(PLAYER) once as it is made; bar.cursor, SetText(name or "") every 0.05 s while the mouse is
--     over the map. The name is C_Map.GetMapInfo(id).name of the map under the cursor: from
--     C_Map.GetMapInfoAtPosition(shown map, cursor), or, in the stitched view, OpenMap's own chain (here the
--     id S.Pointer was given). Each tick the pills' widths come from GetStringWidth, as OpenMap's do.

local S = OpenMapStandIn
PLAYER = PLAYER or "Player"   -- the game's global (the harness has none)

OpenMap.modules = OpenMap.modules or {}
function OpenMap:GetModule(key) return self.modules[key] end
local mod = {}
OpenMap.modules.worldmap = mod

local map = WorldMapFrame
local sc = map.ScrollContainer
local bar
S.coords = { over = false, stitched = nil, ticks = 0 }

local function Pill(parent, label)
    local pill = CreateFrame("Frame", nil, parent)
    pill:SetHeight(24)
    local fs = pill:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    fs:SetPoint("LEFT", 10, 0)
    fs:SetFont(STANDARD_TEXT_FONT, 12, "")
    fs:SetText(label or "")
    fs.at = pill:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    fs.at:SetFont(STANDARD_TEXT_FONT, 12, "")
    return pill, fs
end

local function PlaceAt()
    local mapID = map:GetMapID()
    if S.coords.stitched then return S.coords.stitched end
    local info = C_Map.GetMapInfoAtPosition and C_Map.GetMapInfoAtPosition(mapID, map:GetNormalizedCursorPosition())
    if info and info.mapID ~= mapID then return info.mapID end
    return mapID
end

local function MapName(id)
    local info = id and C_Map.GetMapInfo(id)
    return info and info.name
end

local throttle = 0
local function Update(_, elapsed)
    throttle = throttle + elapsed
    if throttle < 0.05 then return end
    throttle = 0
    S.coords.ticks = S.coords.ticks + 1
    bar.player.at:SetText("32.2, 27.9")
    if S.coords.over then
        bar.cursor:SetText(MapName(PlaceAt()) or "")
        bar.cursor.at:SetText("81.7, 83.8")
        bar.cursor:GetParent():Show()
    else
        bar.cursor:GetParent():Hide()
    end
    for _, fs in ipairs({ bar.player, bar.cursor }) do fs:GetParent():SetWidth(math.floor(fs:GetStringWidth() + 104.5)) end
end

local function SetUp()
    if not bar then
        bar = CreateFrame("Frame", nil, sc)
        bar:SetSize(1, 22)
        local playerPill, cursorPill
        playerPill, bar.player = Pill(bar, PLAYER)
        playerPill:SetPoint("RIGHT")
        cursorPill, bar.cursor = Pill(bar)
        cursorPill:SetPoint("RIGHT", playerPill, "LEFT", -6, 0)
        bar:SetScript("OnUpdate", Update)
    end
    bar:Show()
end
map:HookScript("OnShow", SetUp)   -- OpenMap's ApplyExtras, on the map's show
function mod.CoordsBar() return bar end

-- The mouse over the map (true), off it (false); stitched: the id OpenMap's own chain gives (nil: the API's).
function S.Pointer(over, stitched) S.coords.over, S.coords.stitched = over, stitched end
