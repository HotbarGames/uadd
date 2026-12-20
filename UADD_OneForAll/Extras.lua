-- UADD - OneForAll: lines its 6.9/6.10 code builds (QoLExtras.lua, UI/InfoBar.lua, MapLandmarks.lua, UI/Plugins.lua;
-- lessons 6, 9, 12, 20, 31). Each reader: ours, false (its template, a part no source knows: the whole line English)
-- or nil (not its line). Put in W.ROUTED (Words.lua Line); Pets.lua's readers come after and take no line of these.
--   its flight reminder in chat (QoLExtras.lua taxiRemind): "You have not learned the flight path of this zone yet:
--     <flight master> (see the world map)."; the flight master (its data's NPC, FLT.Name) through the Npc route.
--   its XP rate on the info bar (UI/InfoBar.lua xph): "<n> XP/h", n from its `short` ("540", "1.2k", "12k") or "-",
--     maybe in one colour (its `grey`).
--   W.Headed (the cheap tooltip gate, lesson 12): the heads of its dock times ("leaves in <m:ss>", "arrives in",
--     MapLandmarks.lua pin tooltip), its plugin tooltip ("From the addon <name>", UI/Plugins.lua) and a herb's or vein's
--     skill ("<profession> <skill>", QoLExtras.lua nodeTip). Words.lua's Shapes and Glued read those lines themselves.
--   Its dock window ("OneForAllDockTimer", made late on UIParent) is a root in Screen.lua.
-- Its craft timer over the cast bar (QoLExtras.lua makeLabel) is a frame with no name on UIParent: no walk meets it;
-- Born.lua catches its label at birth.

local _, ns = ...
local U = UADD
local find, sub = string.find, string.sub
local W = ns.Words
local J = W.Pieces
local ROUTED = W.ROUTED

local function Template(en)                        -- our text for one of its templates, and its slot sorts
    local k = "Code." .. U.Hash(en)
    local t = ns.OFA[k]
    return type(t) == "string" and t or nil, ns.SORT[k]
end
local function Fill(t, v)
    local ok, out = pcall(string.format, t, v)
    return ok and out or nil
end

local FLY_A, FLY_B = "You have not learned the flight path of this zone yet: ", " (see the world map)."
local function Fly(s)
    if #s > 200 or sub(s, 1, #FLY_A) ~= FLY_A or sub(s, -#FLY_B) ~= FLY_B then return nil end
    local t, sort = Template(FLY_A .. "%s" .. FLY_B)
    if not t or sort ~= "n" then return nil end
    local uk = J.Npc(sub(s, #FLY_A + 1, #s - #FLY_B))
    if not uk then return false end                -- a flight master no source knows: the whole line English
    return Fill(t, uk) or false
end

local function Xp(s)
    if #s > 48 or not find(s, " XP/h", 1, true) then return nil end
    local open, inner = s:match("^(|c%x%x%x%x%x%x%x%x)(.-)|r$")
    local core = inner or s
    local v = core:match("^(%d+%.?%d*k?) XP/h$") or (core == "- XP/h" and "-") or nil
    if not v then return nil end
    local t, sort = Template("%s XP/h")
    if not t or sort ~= "v" then return nil end
    local out = Fill(t, v)
    W.P.asked, W.now = true, true                  -- a new rate each tick: never kept (Words.lua's cache)
    return out and open and (open .. out .. "|r") or out
end

ROUTED[#ROUTED + 1] = Fly
ROUTED[#ROUTED + 1] = Xp

local HEADS = { "leaves in ", "arrives in ", "From the addon " }
local SKILL = { "^Herbalism %d+$", "^Mining %d+$" } -- only "<profession> <skill>", no other line of those heads
local headed = W.Headed
function W.Headed(s)
    for i = 1, #HEADS do
        if sub(s, 1, #HEADS[i]) == HEADS[i] then return true end
    end
    if #s < 20 then
        for i = 1, #SKILL do
            if find(s, SKILL[i]) then return true end
        end
    end
    return headed ~= nil and headed(s) or false
end
