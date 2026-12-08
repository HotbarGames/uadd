-- The journal's quest arrow in a capital (flow_dj_district.py). Its own code draws it: FDJ.SetWaypointArrow, then
-- the arrow's OnUpdate (Systems/MapMarkers.lua, Way.GetTo and Way.District). The NPC and its district are read from
-- the journal's data at run time (Data/ArrowNpcIds.lua), never written here. The stand-in client puts the player in
-- the city (C_Map.GetBestMapForUnit) and far from the spot (UnitPosition), so the arrow shows its route line.
local H = HARNESS
local M = {}
H.djdist = M

local CITY = 1453
local function FDJ() return ForeverDungeonJournal_NS end
local function ns() return H.ns.UADD_DungeonJournal end
local function Cyrillic(t) return type(t) == "string" and t:find("[\208\209]") ~= nil and not t:find("%a") end

-- Picks the first NPC (sorted) whose district our sources answer whole, and points the arrow at it.
function M.start()
    UnitPosition = function() return 400, 300, 0, 0 end
    local list, zones = FDJ().CITY_DISTRICTS[CITY], ns().Names.Zones()
    local npcs = {}
    for npc in pairs(list) do npcs[#npcs + 1] = npc end
    table.sort(npcs)
    for _, npc in ipairs(npcs) do
        if Cyrillic(zones[list[npc]]) then M.npc, M.en, M.uk = npc, list[npc], zones[list[npc]] break end
    end
    if not M.npc then return false end
    FDJ().ARROW_MANUAL = true
    FDJ().SetWaypointArrow({ mapID = CITY, x = 0.5, y = 0.5, targetName = M.npc, label = M.npc })
    return true
end

function M.route()
    local f = rawget(_G, "ForeverDungeonJournalArrow")
    return f and f:IsShown() and f.route:GetText() or nil
end

-- Every district is asked (Names.lua's sources hold it as a "zones" name): the count of those not asked.
function M.unasked()
    local asked, n = {}, 0
    for _, e in ipairs(ns().Names.Sources().zones) do asked[e.en] = true end
    for _, list in pairs(FDJ().CITY_DISTRICTS) do
        for _, en in pairs(list) do if not asked[en] then n = n + 1 end end
    end
    return n
end

-- (tables with our metatable, a ukUA key pairs() sees, the district table's ukUA asked straight)
function M.tables()
    local ours, seen = 0, 0
    for _, t in pairs(FDJ().CITY_DISTRICT_NAMES) do
        if getmetatable(t) == ns().Districts.META then ours = ours + 1 end
        for k in pairs(t) do if k == "ukUA" then seen = seen + 1 end end
    end
    return ours, seen, FDJ().CITY_DISTRICT_NAMES[M.en].ukUA
end

-- Our answer for the district: a made-up one, nil (none yet), or the real one back (M.uk).
function M.answer(v)
    local N = ns().Names
    N.maps.zones[M.en] = v
    N.version = N.version + 1
end

-- The names lookup throws (once per call) while on.
local realZones
function M.breakNames(on)
    local N = ns().Names
    if on then
        realZones = realZones or N.Zones
        N.Zones = function() error("zorp names") end
        N.version = N.version + 1
    else
        N.Zones = realZones or N.Zones
        N.version = N.version + 1
    end
end

function M.arrowError() return FDJ().arrowError end
