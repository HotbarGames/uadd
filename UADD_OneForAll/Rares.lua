-- UADD - OneForAll: Hunter Pets > Rare Tames (UI/HunterPets.lua) draws each rare's data (Data/HunterPets.lua PET_RARES)
-- again in other forms than its row (lesson 50). Loaded after Pets.lua: each reader at the end of W.ROUTED.
--   its tooltip's stat line "<family>, level <n>[ (elite)][, attack speed <x>]"    Tames.lua's Stats, full words
--   a sentence that names what a beast teaches: "<our text>; teaches <ability> <rank>[ and <ability> <rank>]."
--     (its row and its tooltip): the head ours, each ability the Spell route, each rank a value; one unknown: English
--   a beast's or teacher's name alone (its tooltip's first line): the NPC route, its other letter case too
-- Its tooltip lines pass core's cheap gate (W.Maybe) only by a whole-line key or W.Headed: a line with a number has no
-- whole-line key, so W.Headed knows these forms, and its numbered pet sentences by their LNum key.
-- Ours, false (a name no source knows: the whole text English), or nil (not one of these texts).

local _, ns = ...
local U = UADD
local find, sub = string.find, string.sub
local unpack = unpack or table.unpack
local W = ns.Words
local P = W.P
local J = W.Pieces
local ROUTED = W.ROUTED
local Sets = W.PetSets

local LEVEL = ", level "
local function TameTip(s)
    if #s > 120 then return nil end
    local c = find(s, LEVEL, 1, true)
    local t = c and c <= 41 and Sets()
    if not (t and t.family[sub(s, 1, c - 1)]) then return nil end
    return W.TameStats(s, "attack speed", false)
end

local TEACHES, AND = "; teaches ", " and "
local SLOTS = { "%s %s", "%s %s and %s %s", "%s %s and %s %s and %s %s" }
local function Teach(s)
    if #s > 300 or sub(s, -1) ~= "." then return nil end
    local a = find(s, TEACHES, 1, true)
    if not a or find(s, TEACHES, a + 1, true) then return nil end
    local head, tail = sub(s, 1, a - 1), sub(s, a + #TEACHES, -2)
    if head == "" or find(head, "[%d%%|]") then return nil end
    local names, ranks, n, pos = {}, {}, 0, 1
    while pos <= #tail do
        local c = find(tail, AND, pos, true) or (#tail + 1)
        local name, rank = sub(tail, pos, c - 1):match("^(%u[%a' ]-) (%d+)$")
        if not name or n >= 3 then return nil end
        n = n + 1
        names[n], ranks[n] = name, rank
        pos = c + #AND
    end
    if n == 0 then return nil end
    local k = "Code." .. U.Hash(head .. TEACHES .. SLOTS[n] .. ".")
    local uk = ns.OFA[k]
    if type(uk) ~= "string" or ns.SORT[k] ~= string.rep("nv", n) then return nil end
    P.asked = true                                 -- game names, as in Zone
    local args = {}
    for i = 1, n do
        local sp = J.Spell(names[i])
        if not sp then return false end
        args[2 * i - 1], args[2 * i] = sp, ranks[i]
    end
    local ok, out = pcall(string.format, uk, unpack(args, 1, 2 * n))
    return ok and out or false
end

local function Named(s)
    local t = #s <= 60 and Sets()
    if not (t and t.beast[s]) then return nil end
    return W.Beast(s)                              -- unknown: nil, the other readers ask as before
end

ROUTED[#ROUTED + 1] = TameTip
ROUTED[#ROUTED + 1] = Teach
ROUTED[#ROUTED + 1] = Named

-- FLT.LNum's key (Locales/Locale.lua): % doubled, each number a %s, a number's last full stop kept after it.
local function LNumKey(s)
    local k = s:gsub("%%", "%%%%"):gsub("%d[%d%.]*", function(m) return sub(m, -1) == "." and "%s." or "%s" end)
    return k
end

local Headed = W.Headed
function W.Headed(s)
    if Headed(s) then return true end
    if type(s) ~= "string" or #s > 300 then return false end
    local t = Sets()
    if not t then return false end
    if #s <= 60 and t.beast[s] then return true end
    local c = find(s, LEVEL, 1, true)
    if c and c <= 41 and t.family[sub(s, 1, c - 1)] then return true end
    if sub(s, -1) ~= "." or not find(s, "%d") then return false end
    return find(s, TEACHES, 1, true) ~= nil or ns.OFA["Code." .. U.Hash(LNumKey(s))] ~= nil
end
