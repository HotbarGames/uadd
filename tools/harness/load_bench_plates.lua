-- A fight's second of EllesmereUI's enemy nameplates (its stand-in, eui/EllesmereUINameplates), for load_bench.py's
-- "plates" scenario: 20 plates shown, each writing its name 50 times (unit swaps, name updates: 1000 writes), and 20
-- plates gone and back (pooled, a new unit each). 15 mobs with a name a source gives, 5 players. UADD_EllesmereUI's
-- Plates.lua wraps the write (lesson 84). Made-up names only.
local H = HARNESS
local LB = H.loadbench
local made, units = false, {}

local function Setup()
    if made then return rawget(_G, "EllesmereNameplates_NS") ~= nil end
    made = true
    local NS = rawget(_G, "EllesmereNameplates_NS")
    if not NS then return false end
    for i = 1, 40 do units["lbplate" .. i] = { "Bench Brute " .. (i % 20), i % 4 == 0 } end
    local name, isPlayer, pc = UnitName, UnitIsPlayer, rawget(_G, "UnitPlayerControlled")
    UnitName = function(u) local x = units[u] if x then return x[1], nil end return name(u) end
    UnitIsPlayer = function(u) local x = units[u] if x then return x[2] end return isPlayer(u) end
    UnitPlayerControlled = function(u) local x = units[u] if x then return x[2] end return pc and pc(u) or false end
    local UA = UADD.UALL
    local npc = UA.Npc
    UA.Npc = function(en, ...)
        local n = type(en) == "string" and en:match("^Bench Brute (%d+)$")
        if n then return "Лавковий громило " .. n end
        if npc then return npc(en, ...) end
    end
    UA.IsAvailable = function() return true end
    for i = 1, 20 do NS.StandAdd("lbplate" .. i) end
    return true
end

function LB.platesSetup() return Setup() end

function LB.plates()
    local NS = rawget(_G, "EllesmereNameplates_NS")
    if not NS then return end
    for _ = 1, 50 do
        for i = 1, 20 do
            local p = NS.plates["lbplate" .. i]
            if p then p:UpdateName() end
        end
    end
    for i = 1, 20 do
        NS.StandRemove("lbplate" .. i)
        NS.StandAdd("lbplate" .. (i + 20))
    end
    for i = 1, 20 do
        NS.StandRemove("lbplate" .. (i + 20))
        NS.StandAdd("lbplate" .. i)
    end
end

-- How many plates show a Cyrillic name now (ours went in), and whether the module's wrap is the field.
function LB.platesShown()
    local NS = rawget(_G, "EllesmereNameplates_NS")
    local n = 0
    if NS then
        for _, p in pairs(NS.plates) do
            local t = p.name:GetText()
            if type(t) == "string" and t:find("[\208\209]") then n = n + 1 end
        end
    end
    local ns = H.ns and H.ns.UADD_EllesmereUI
    return n, ns and ns.Plates and ns.Plates.Wrapped() or false
end
