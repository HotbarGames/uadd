-- Lua helpers for flow_tomtom_place.py: the arrow's title and a pin's tooltip title named after a map. Reached
-- from Python as HARNESS.ttp. Run before the game starts, after flow_tomtom.lua.
local H = HARNESS
local M = {}
H.ttp = M

-- The proof that a step has teeth: with M.cut set, UADD_TomTom's Title.lua, ChatTitles.lua or Module.lua runs without
-- one fix (in memory only).
-- hook: the title's SetText hook; map: the arrow's waypoint map; cache: the last answer kept (lesson 12);
-- guard: the title's SetText hook under U.Safe, dead after an off for errors (lesson 19);
-- wait: a "not known yet" answer kept as if final; back: the English back on the hold key; tip: the pin tooltip;
-- bare: that tooltip on no pin.
local CUTS = {
    hook = { "        hooksecurefunc(fs, \"SetText\", Guard(Title.OnText))", "\n", "\n" },
    guard = { "        hooksecurefunc(fs, \"SetText\", Guard(Title.OnText))", "\n",
              "        hooksecurefunc(fs, \"SetText\", U.Safe(\"tomtom\", Title.OnText))\n" },
    map = { "    Title.map = type(uid) == \"table\"", "\n", "\n" },
    cache = { "    if en ~= Title.ken or Title.map ~= Title.kmap or", "\n", "    if true then\n" },
    wait = { "        if wait and CanWait() then", "\n", "        if false then\n" },
    back = { "            U.SafeCall(Title.Restore)\n            U.SafeCall(ns.SwapOut)", "\n", "\n" },
    tip = { "return true, ns.TitleWord(s, way) or ns.TipPlace(s) end", "\n", "return true, nil end\n" },
    bare = { " or Coords(s) or ns.TipPlace(s)", "\n", " or Coords(s)\n" },
    -- a title another addon gave (step 8). given: never asked; source: any title counts as an addon's (typed too);
    -- mirror: a typed title an addon repeats; soon: the names' "not now" dropped; tries: one count of tries for good
    given = { "    if not own then return U.PinTitle(en, way) end", "\n", "    if not own then return nil end\n" },
    source = { "    if not from or NOT_ADDON[from] or way.corpse then return false end", "\n", "    do return true end\n" },
    mirror = { "return ByAddon(way) and not (MIRROR[way.from] and Typed(en)) end)", "\n", "return ByAddon(way) end)\n" },
    soon = { "            uk, wait = place, not place and (wait or w)", "\n", "            uk, wait = place, w\n" },
    tries = { "        if way ~= Title.tway then", "\n", "\n" },
}
local FILES = { ["Module.lua"] = "UADD_TomTom", ["Title.lua"] = "UADD_TomTom", ["ChatTitles.lua"] = "UADD_TomTom",
    ["Place.lua"] = "UADD" }
M.cut, M.wasCut = nil, false
local runFile = H.runFile
function H.runFile(addon, path, code)
    if M.cut and FILES[path] == addon then
        local c = CUTS[M.cut]
        local a = code:find(c[1], 1, true)
        local b = a and select(2, code:find(c[2], a + #c[1], true))   -- the rest of c[1]'s line goes too
        if a and b then code, M.wasCut = code:sub(1, a - 1) .. c[3] .. code:sub(b + 1), true end
    end
    local r = { runFile(addon, path, code) }
    if addon == "TomTom" and path == "TomTom.lua" then M.standIn() end
    return unpack(r)
end

-- The real TomTom sets the arrow's title in SetCrazyArrow(uid, dist, title); uid = { mapID, x, y, title = ... }.
function M.standIn()
    local A = rawget(_G, "TomTom")
    if type(A) ~= "table" then return end
    function A:SetCrazyArrow(uid, dist, title) TomTomCrazyArrow.title:SetText(title) end
end

-- A made-up map tree: 7001 Zorpwood Vale under 7000 Blatter Reach; 7002 Fizzle Marsh (no source knows it) under
-- 7000; 7003 Glorp Hollow. UADD.UALL.Zone is a stub (lesson 20: UADD.UALL, never the root) that counts its asks.
M.zones, M.waiting, M.asks, M.player = {}, false, 0, nil
local TREE = { [7000] = { "Blatter Reach", 0 }, [7001] = { "Zorpwood Vale", 7000 },
               [7002] = { "Fizzle Marsh", 7000 }, [7003] = { "Glorp Hollow", 0 } }
function M.maps()
    C_Map = C_Map or {}
    local info, best = C_Map.GetMapInfo, C_Map.GetBestMapForUnit
    C_Map.GetMapInfo = function(id)
        local t = TREE[id]
        if t then return { mapID = id, name = t[1], mapType = 3, parentMapID = t[2] } end
        return info and info(id)
    end
    C_Map.GetBestMapForUnit = function(unit) if unit == "player" and M.player then return M.player end
        return best and best(unit) end
    C_Map.GetUserWaypoint = function() return nil end
    UADD.UALL.Zone = function(en)
        M.asks = M.asks + 1
        if M.waiting then return nil, true end
        return M.zones[en]
    end
end
function M.zone(en, uk) M.zones[en] = uk end
function M.wait4(on) M.waiting = on and true or false end
function M.at(id) M.player = id end

local function T() return TomTomCrazyArrow.title end
function M.arrow(map, title)
    TomTom:SetCrazyArrow({ map, 0.5, 0.5, title = title }, 10, title)
    return T():GetText()
end
function M.again(title, n)                      -- a hijacking addon sets the same title on every frame
    local before = M.asks
    for _ = 1, n do T():SetText(title) H.step(0.02) end
    return M.asks - before, T():GetText()
end
-- Our look-up throws, as when its data is odd; back on false.
local place
function M.throw(on)
    local ns = H.ns["UADD_TomTom"]
    if on then
        place = place or ns.Place
        ns.Place = function() error("harness: a title look-up fails") end
    elseif place then
        ns.Place, place = place, nil
    end
end
-- Step 8: titles as the addons give them. The names come from stub routes (made-up quest, creature, item); the arrow's
-- waypoint is told as TomTom tells it (private.GetCrazyArrowTarget), and TomTom holds the ones in M.held.
M.names = { Quest = {}, Npc = {}, Item = {} }
function M.sources()
    local ua = UADD.UALL
    ua.IsAvailable = function() return true end
    local function Has(kind, en)
        if M.waiting then return nil, true end
        return M.names[kind][en]
    end
    ua.Quest = function(_, en) return Has("Quest", en) end
    ua.Npc = function(en) return Has("Npc", en) end
    ua.Item = function(en) return Has("Item", en) end
    UADD.NameForget()
end
function M.name(kind, en, uk) M.names[kind][en] = uk end
local function Way(title, from) return { 7001, 0.5, 0.5, title = title, from = from } end
function M.given(title, from, corpse)            -- the arrow to a waypoint of `from`; its title then
    local way = Way(title, from)
    way.corpse = corpse
    TomTom.private = TomTom.private or {}
    TomTom.private.GetCrazyArrowTarget = function() return way, title end
    TomTom:SetCrazyArrow(way, 10, title)
    return T():GetText()
end
function M.hold(title, from) TomTom.waypoints = { [7001] = { key = title and Way(title, from) or nil } } end
function M.untold() if TomTom.private then TomTom.private.GetCrazyArrowTarget = nil end end
function M.title() return T():GetText() end
local pin
function M.tip(title, bare, from)               -- TomTom's code shows a pin's tooltip, its title first; bare: on no pin
    pin = pin or CreateFrame("Frame", nil, UIParent)
    pin.uid = Way(title, from or "OpenMap")
    TomTomTooltip:SetOwner(bare and UIParent or pin, "ANCHOR_NONE")
    TomTomTooltip:SetText(title)
    TomTomTooltip:Show()
    return TomTomTooltipTextLeft1:GetText()
end
