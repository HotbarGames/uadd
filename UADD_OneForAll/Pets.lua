-- UADD - OneForAll: its Hunter Pets words (UI/HunterPets.lua), each known by its own data (Data/HunterPets.lua,
-- Data/HunterPetTames.lua), never by the English alone. Loaded after Tames.lua: each reader goes at the end of W.ROUTED.
--   a family ("Bat": the list, the title)          the Text route (the game's UI word), else ours (W.FamilyWord)
--   a pet ability ("Bite": its rows, tooltips)     the Spell route
--   a diet ("Fruit, Fungus")                       its own words, each ours whole, else the whole line English
--   a zone ("Eastern Plaguelands", "Blackrock Depths (Dungeon)", "Darkshore; Ashenvale"): each zone the Zone route,
--   its tag our word. Every zone of its pet data, so one zone is never ours in one row and English in the next.
--   Its zone label beside a rare tame is one line 120 wide: a Ukrainian zone that would not fit stays English (Fit.lua).
--   an ability's family list, a "Where to tame" row (beast, grey level, zone): each part as above, else whole English
-- Ours, false (a name no source knows, a word not ours yet: the whole text English), or nil (not one of its words).

local _, ns = ...
local find, sub = string.find, string.sub
local W = ns.Words
local P = W.P
local J = W.Pieces
local ROUTED = W.ROUTED

local DATA = { "PET_FAMILIES", "PET_ABILITIES", "PET_TAMES_EXTRA", "PET_TEACHERS_EXTRA", "PET_RARES" }
local MAXNODES = 40000
local sets                                         -- { family =, ability =, diet =, zone =, beast = }, read once

-- Every `zone` and `name` string anywhere in its pet tables (tames, teachers, rares), bounded.
local function Zones(t, into, names, depth, budget)
    if depth > 6 or budget[1] <= 0 then return end
    for k, v in pairs(t) do
        budget[1] = budget[1] - 1
        if budget[1] <= 0 then return end
        if k == "zone" and type(v) == "string" then into[v] = true
        elseif k == "name" and type(v) == "string" then names[v] = true
        elseif type(v) == "table" then Zones(v, into, names, depth + 1, budget) end
    end
end

local function Sets()
    if sets then return sets end
    local F = rawget(_G, "OneForAll")
    if type(F) ~= "table" then return nil end
    local fams = rawget(F, "PET_FAMILIES")
    local s = { family = {}, ability = {}, diet = {}, zone = {}, beast = {} }
    for _, f in pairs(type(fams) == "table" and fams or {}) do
        if type(f) == "table" then
            if type(f.name) == "string" then s.family[f.name] = true end
            for _, d in pairs(type(f.diet) == "table" and f.diet or {}) do
                if type(d) == "string" then s.diet[d] = true end
            end
            for _, a in pairs(type(f.abilities) == "table" and f.abilities or {}) do
                if type(a) == "string" then s.ability[a] = true end
            end
        end
    end
    local abil = rawget(F, "PET_ABILITIES")
    for _, a in pairs(type(abil) == "table" and abil or {}) do
        if type(a) == "table" and type(a.name) == "string" then s.ability[a.name] = true end
    end
    local budget, names = { MAXNODES }, {}
    for i = 1, #DATA do
        local t = rawget(F, DATA[i])
        if type(t) == "table" then Zones(t, s.zone, names, 1, budget) end
    end
    for n in pairs(names) do                       -- a beast or teacher: every name that is no family, no ability
        if not (s.family[n] or s.ability[n]) then s.beast[n] = true end
    end
    sets = s
    return s
end

local function Family(s)
    local t = #s <= 40 and Sets()
    if not (t and t.family[s]) or t.ability[s] then return nil end
    return W.FamilyWord(s) or false
end

local function Ability(s)
    local t = #s <= 40 and Sets()
    if not (t and t.ability[s]) then return nil end
    return J.Spell(s) or false
end

local function Diet(s)
    local t = #s <= 120 and Sets()
    if not t then return nil end
    local out, n, pos = {}, 0, 1
    while pos <= #s do
        local c = find(s, ", ", pos, true) or (#s + 1)
        local w = sub(s, pos, c - 1)
        if not t.diet[w] then return nil end       -- not its diet list: not this reader's
        n = n + 1
        if n > 12 then return nil end
        out[n] = P.Exact(w) or false
        pos = c + 2
    end
    for i = 1, n do if not out[i] then return false end end
    return n > 0 and table.concat(out, ", ") or nil
end

-- One zone of its data: "<zone>" or "<zone> (<tag>)" (Dungeon, Raid, Battleground: our word for it).
local TAGS = { Dungeon = true, Raid = true, Battleground = true }
local function Place(p)
    local name, tag = p:match("^(.-) %((%u%a+)%)$")
    if not name then return J.Zone(p) end
    local word = TAGS[tag] and P.Exact(tag)
    local uk = word and J.Zone(name)
    return uk and (uk .. " (" .. word .. ")") or nil
end

local function PetZone(s)
    local t = #s <= 120 and Sets()
    if not (t and t.zone[s]) then return nil end
    local out, n, pos = {}, 0, 1
    while pos <= #s do
        local c = find(s, "; ", pos, true) or (#s + 1)
        local uk = Place(sub(s, pos, c - 1))
        n = n + 1
        if not uk or n > 8 then return false end
        out[n] = uk
        pos = c + 2
    end
    return table.concat(out, "; ")
end

-- An ability's "Supported Families" (tlist(a.families): its family names joined by ", "), each through the Text route
-- as a family alone; one no source knows: the whole list English. Not a list of its families: not this reader's.
local function Families(s)
    if #s > 400 or not find(s, ", ", 1, true) then return nil end
    local t = Sets()
    if not t then return nil end
    local out, n, pos = {}, 0, 1
    while pos <= #s do
        local c = find(s, ", ", pos, true) or (#s + 1)
        local w = sub(s, pos, c - 1)
        if not t.family[w] or t.ability[w] then return nil end
        n = n + 1
        if n > 40 then return nil end
        out[n] = W.FamilyWord(w) or false
        pos = c + 2
    end
    for i = 1, n do if not out[i] then return false end end
    return table.concat(out, ", ")
end

-- A family's "Where to tame" row (beastRow): "<beast>  |cff9d9d9d(<level>)|r  -  <zone>" (lesson 6). The beast the NPC
-- route, its level digits only (a word in it, "?": English), the zone as its zone label (PetZone). One part unknown:
-- the whole row English. First in W.ROUTED: Routed.lua's Beasts takes its head and refuses the tail after the grey.
local GREY, DASH = "  |cff9d9d9d(", ")|r  -  "
local function Where(s)
    local g = #s <= 240 and find(s, GREY, 1, true)
    local d = g and g <= 61 and find(s, DASH, g, true)
    if not d then return nil end
    local lvl, zone = sub(s, g + #GREY, d - 1), sub(s, d + #DASH)
    if not find(lvl, "^%d+%-?%d*$") then return false end
    P.asked = true                                 -- game names, as in Zone
    local name, z = W.Beast(sub(s, 1, g - 1)), PetZone(zone)
    if not name or not z then return false end
    return name .. GREY .. lvl .. DASH .. z
end

table.insert(ROUTED, 1, Where)
ROUTED[#ROUTED + 1] = Ability
ROUTED[#ROUTED + 1] = Family
ROUTED[#ROUTED + 1] = Diet
ROUTED[#ROUTED + 1] = PetZone
ROUTED[#ROUTED + 1] = Families

W.PetSets = Sets                                   -- Rares.lua

-- Fit.lua: is this one of its zone labels' texts (a zone of its pet data)?
function W.IsPetZone(s)
    local t = type(s) == "string" and #s <= 120 and Sets()
    return t ~= nil and t ~= false and t.zone[s] == true
end

-- Its tooltips' lines: an ability's or a family's name alone (GameTooltip:AddLine(L[name])) passes the cheap gate.
local Headed = W.Headed
function W.Headed(s)
    if Headed(s) then return true end
    local t = #s <= 40 and Sets()
    return t ~= nil and t ~= false and (t.family[s] or t.ability[s]) == true
end

local Forget = W.Forget
function W.Forget()
    sets = nil
    return Forget()
end
