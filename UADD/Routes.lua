-- Which UALL Forever setting switches off the route each kind of name comes through (the "gate"
-- of each route in uall.lua). With its route off, UALLF shows that kind in English, and UALL
-- would say "not now" for it until the player switches it back on. So Names.lua does not wait
-- for it: that kind stays English, as it does in UALLF.
-- UALLFSettingsDB is UALLF's saved settings, a global; we only read it.
local U = UADD.UALL

local SETTING = { zones = "world.zones", Quest = "interface.storage", Npc = "gossip", Item = "interface.loot" }
local ORDER = { "zones", "Quest", "Npc", "Item" }

-- true when the player switched off the route for this kind ("zones", "Quest", "Npc" or "Item").
-- Only false counts: a missing setting is UALLF's default, which is on.
function U.RouteOff(kind)
    local s, key = _G.UALLFSettingsDB, SETTING[kind]
    return key ~= nil and type(s) == "table" and s[key] == false
end

-- The kinds switched off now, like "Npc,Item", or "" when all are on. Part of the saved-cache
-- signature (Names.lua), so a route switched back on gets its names collected again.
function U.RoutesOff()
    local off = {}
    for _, kind in ipairs(ORDER) do
        if U.RouteOff(kind) then off[#off + 1] = kind end
    end
    return table.concat(off, ",")
end

-- "<town>, <zone>" (a flight point's name) for uall_cua.lua's zone route, once ClassicUA has no word for the whole:
-- ClassicUA knows the town and the zone apart, UALL Forever has many such lines whole, in its own words, so the same zone
-- read two ways. Each part by itself: ClassicUA's word (cua), what it lacks UALL Forever's (uallf). nil when ClassicUA
-- has neither part, or a part is unknown: UALL Forever's whole line then. nil, true: ClassicUA says "not now".
local COMMA = ", "
function U.TownZone(en, cua, uallf)
    local a, b = en:find(COMMA, 1, true)
    if not a or a == 1 or b == #en or en:find(COMMA, b + 1, true) then return nil end
    local town, wait = cua("zone", en:sub(1, a - 1))
    if wait then return nil, true end
    local zone
    zone, wait = cua("zone", en:sub(b + 1))
    if wait then return nil, true end
    if not (town or zone) then return nil end
    town, zone = town or uallf(en:sub(1, a - 1)), zone or uallf(en:sub(b + 1))
    return town and zone and town .. COMMA .. zone or nil
end
