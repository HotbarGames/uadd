-- UADD - OneForAll: its BiS lines in item tooltips (QoL.lua QoL.BisLines, 6.7.1), each whole or English (lessons 6,
-- 9, 52; all English in the owner's /uadd missed log of 2026-12-02):
--   the head  "BiS  <dot>  <list>"    W.Joined reads it (two texts of ours, the dot drawn as "  -  "); here only the
--                                     cheap gate: its first part is a whole text of ours
--   a row     "<class> - all specs"   its template (Code.f0ecbcc1), the class from the glossary (class.*)
--             "<spec> <class>"        a spec of its own set (FLT.BIS_LISTS, known by its source: lesson 52): the
--                                     sources' word (W.SpecWord, Gear.lua: NO_WORD, SENSE), the class from the
--                                     glossary; drawn «<class> (<spec>)», as the glossary's «<set> (<spec>)» labels
--   its right side ("BiS", "2nd BiS") is a whole text of ours (Words.lua's exact step).
-- Ours, false (its form, a part unknown: the whole line English), or nil (not one of these lines).
-- Loaded after Gear.lua: each reader at the end of W.ROUTED, its shapes added to W.Headed (the cheap tooltip gate).

local _, ns = ...
local U = UADD
local find, sub = string.find, string.sub
local W = ns.Words
local ROUTED = W.ROUTED
local Class, Slot = W.Pieces.Class, W.Pieces.Slot
local DOT = "  \194\183  "                        -- its dot between wide gaps (bytes: never drawn by us)
local ALL = "Code.f0ecbcc1"                       -- its "<class> - all specs" template
local MAX = 60

-- Does its BiS data hold this spec for the class it names so (LOCALIZED_CLASS_NAMES_MALE, else the token, as
-- QoL.BisLines names it)? By source, never by the words alone (lesson 52).
local function Listed(spec, cls)
    local F = rawget(_G, "OneForAll")
    local all = type(F) == "table" and rawget(F, "BIS_LISTS")
    if type(all) ~= "table" then return false end
    local names = rawget(_G, "LOCALIZED_CLASS_NAMES_MALE")
    for token, specs in pairs(all) do
        local name = type(names) == "table" and rawget(names, token) or token
        if name == cls then return type(specs) == "table" and rawget(specs, spec) ~= nil end
    end
    return false
end

local function All(s)                             -- "Mage - all specs"
    if #s > MAX then return nil end
    local a = find(s, " - ", 1, true)
    if not a or a == 1 or "Code." .. U.Hash("%s" .. sub(s, a)) ~= ALL then return nil end
    local cls = sub(s, 1, a - 1)
    if find(cls, "[^%a ]") then return false end
    return Slot(s, 1, a - 1, "n", Class(cls)) or false
end

local function Spec(s)                            -- "Affliction Warlock", "Beast Mastery Hunter"
    if #s > MAX or find(s, "[^%a ]") then return nil end
    local a = s:match("^%a[%a ]-() %a+$")
    if not a then return nil end
    local spec, cls = sub(s, 1, a - 1), sub(s, a + 1)
    if not Listed(spec, cls) then return nil end
    local c, w = Class(cls), W.SpecWord and W.SpecWord(spec)
    return c and w and (c .. " (" .. w .. ")") or false
end

ROUTED[#ROUTED + 1] = All
ROUTED[#ROUTED + 1] = Spec

-- Cheap (lesson 12): a plain find, a hash, a glossary look; nothing else for a line of the game.
local function IsClass(word)
    local G = U.Glossary
    return type(G) == "table" and type(G.entries) == "table"
        and G.entries["class." .. string.lower(word)] ~= nil
end

local function Gated(s)
    if #s > 120 then return false end
    local d = find(s, DOT, 1, true)
    if d then return d > 1 and ns.OFA["Code." .. U.Hash(sub(s, 1, d - 1))] ~= nil end
    if #s > MAX then return false end
    local a = find(s, " - ", 1, true)
    if a then return a > 1 and "Code." .. U.Hash("%s" .. sub(s, a)) == ALL end
    if find(s, "[^%a ]") then return false end
    local word = s:match(" (%a+)$")
    return word ~= nil and IsClass(word)
end
local headed = W.Headed
function W.Headed(s) return (headed ~= nil and headed(s)) or Gated(s) end
