-- UADD core: a waypoint named after its map.
--
-- A waypoint with no name of the player's is often named with its map's name, which the game gives in English
-- (C_Map.GetMapInfo(mapID).name): Waypoint UI's own pins, and OpenMap's pins with no note through TomTom (OpenMap
-- gives TomTom the map's name as the title). It is a game name, so it is ours only from ClassicUA or UALL Forever
-- (lessons 9, 20, 25); English when neither has it. It counts only when it is the name of one of the given maps
-- (the waypoint's own, ...) or of the player's map, or of a map up to 5 levels above one of them: told apart by
-- where it comes from, not by what it says (lesson 13). So a title the player typed stays as typed, unless it is
-- exactly such a map's name (then it is that name anyway).
local U = UADD

local function Names(...)
    local names = {}
    if type(C_Map) ~= "table" or type(C_Map.GetMapInfo) ~= "function" then return names end
    local function Add(id)
        for _ = 1, 5 do
            if type(id) ~= "number" or id <= 0 then return end
            local info = C_Map.GetMapInfo(id)
            if type(info) ~= "table" then return end
            if type(info.name) == "string" then names[info.name] = true end
            id = info.parentMapID
        end
    end
    for i = 1, select("#", ...) do Add((select(i, ...))) end
    if type(C_Map.GetBestMapForUnit) == "function" then Add(C_Map.GetBestMapForUnit("player")) end
    return names
end

-- The Ukrainian of a map's name, or nil; nil, true: not known yet (ask again later, do not keep the answer).
-- zone: the route to ask, UADD.UALL.Zone, passed on each call by the module (so its own file names the route
-- it needs: tools/test_uall_routes.py). ...: map IDs the text may be named after (nil ones are skipped).
-- Only a plain one-line text with Latin letters, at most 120 bytes, is looked at.
function U.Place(en, zone, ...)
    en = U.Plain(en)
    if not en or en == "" or #en > 120 or not U.HasLatin(en) or en:find("[\n|]") then return nil end
    if type(zone) ~= "function" then return nil end
    local ok, names = pcall(Names, ...)
    if not ok or not names[en] then return nil end
    local ok2, uk, wait = pcall(zone, en)
    if not ok2 then return nil end
    if type(uk) ~= "string" or uk == "" or uk == en or U.HasLatin(uk) or not uk:find("[\208\209]") then
        return nil, wait and true or nil
    end
    return uk
end

-- A waypoint's title given by an ADDON (Questie, a quest-pin addon, a node or rare finder: a quest's title, an object's,
-- a creature's or an item's name), as TomTom keeps it: { title =, from = }, `from` the addon's own word for itself, "?"
-- when it gave none. Told by that source, never by the words (lesson 13): a title typed with /way, sent in chat or made
-- by TomTom's own menus has "TomTom/..." there (but "TomTom/poi": the game's quest), OpenMap's is the player's note,
-- "Anon" is not known. An addon that follows the player's own waypoints (MIRROR) may repeat a typed title, so such a
-- title stays while TomTom holds a waypoint of the player's with the very same one.
local NOT_ADDON = { OpenMap = true, Anon = true, [""] = true }
local MIRROR = { ShortestPathForever = true, Polestar = true }
local NAMES, WHOLE = { "quest", "npc", "item", "zone" }, { whole = true }

local function ByAddon(way)
    local from = U.Plain(way.from)
    if not from or NOT_ADDON[from] or way.corpse then return false end
    return from == "TomTom/poi" or from:sub(1, 7) ~= "TomTom/"
end
local function Typed(en)
    local T = rawget(_G, "TomTom")
    local all = type(T) == "table" and rawget(T, "waypoints")
    for _, ways in pairs(type(all) == "table" and all or {}) do
        for _, way in pairs(type(ways) == "table" and ways or {}) do
            if type(way) == "table" and way.title == en and not ByAddon(way) then return true end
        end
    end
    return false
end

-- The Ukrainian of such a title, only when the whole of it is one name of the sources (the names core: ClassicUA, then
-- UALL Forever); nil: it stays; nil, true: not known yet (ask again later, do not keep the answer).
function U.PinTitle(en, way)
    en = U.Plain(en)
    if not en or type(way) ~= "table" or way.title ~= en or #en > 120 or en:find("[\n|]") then return nil end
    local ok, by = pcall(function() return ByAddon(way) and not (MIRROR[way.from] and Typed(en)) end)
    if not ok or not by then return nil end
    return U.NameText(en, NAMES, WHOLE)
end

-- The waypoint TomTom's arrow points to (set before TomTom writes its title); a TomTom that does not tell: nil.
function U.ArrowWay()
    local T = rawget(_G, "TomTom")
    local private = type(T) == "table" and rawget(T, "private")
    local get = type(private) == "table" and private.GetCrazyArrowTarget
    if type(get) ~= "function" then return nil end
    local ok, way = pcall(get)
    return ok and way or nil
end
