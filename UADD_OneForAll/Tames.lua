-- UADD - OneForAll: its Hunter Pets rows (Rare Tames) and its trainer tooltips, lines whose game names need their own
-- routes. Loaded after Routed.lua: each reader goes at the end of its list (W.ROUTED), in this order, so W.Routed
-- tries them after Routed.lua's own. Ours, false (a name no source knows: the whole line English), or nil.

local _, ns = ...
local U = UADD
local find, sub = string.find, string.sub
local W = ns.Words
local P = W.P
local J = W.Pieces
local Npc = J.Npc
local ROUTED = W.ROUTED

-- Hunter Pets > Rare Tames (UI/HunterPets.lua), a glued line (lesson 6): "<name>  |cffbbbbbb<family>, level <n>|r"
-- with maybe ", speed <x>" before the |r. The name an NPC, the family a UI word of the game ("Cat": the Text route),
-- "level %s" and "speed %s" our templates of values. One name no source knows: the whole line English.
local TAMEGREY, TAMES = "  |cffbbbbbb", nil
local function Value(en, v)                       -- one of our templates whose one slot is a value, filled
    local k = "Code." .. U.Hash(en)
    local t = ns.OFA[k]
    if type(t) ~= "string" or ns.SORT[k] ~= "v" then return nil end
    local ok, out = pcall(string.format, t, v)
    return ok and out or nil
end
-- a rank its data puts after a level ("43 (elite)", Data/HunterPets.lua): the glossary's word in brackets
local TAMETAG = { elite = "npc.rank_tag_elite" }
local function TagWord(tag)
    local G, id = U.Glossary, TAMETAG[tag]
    if not (id and G and G.Text) then return nil end
    local ok, uk = pcall(G.Text, id)
    return ok and type(uk) == "string" and uk or nil
end
local function Tame(s)
    local g = find(s, TAMEGREY, 1, true)
    if not g or g > 61 or #s > 200 or sub(s, -2) ~= "|r" then return nil end
    local fam, lvl, rest = sub(s, g + #TAMEGREY, -3):match("^(%u[%a' ]-), level ([%d%-%?]+)(.*)$")
    if not fam then return nil end
    local tag = rest:match("^ %((%l[%l ]*)%)")
    local word = tag and TagWord(tag)
    if tag then rest = sub(rest, #tag + 4) end
    local speed = rest ~= "" and rest:match("^, speed ([%d%.]+)$")
    local lv = Value("level %s", word and (lvl .. " (" .. word .. ")") or lvl)
    if not lv or (rest ~= "" and not speed) then return nil end
    if tag and not word then return false end      -- a rank we have no word for: the whole line English
    local sp = speed and Value("speed %s", speed)
    if speed and not sp then return false end
    P.asked = true                                 -- game names, as in Zone
    local name, family = Npc(sub(s, 1, g - 1)), J.Text(fam)
    if not name or not family then return false end
    return name .. TAMEGREY .. family .. ", " .. lv .. (sp and (", " .. sp) or "") .. "|r"
end
-- Its zone label beside each rare tame: a bare zone name, only one of its own list (FLT.PET_RARES), the Zone route.
local function TameZone(s)
    if not TAMES then
        local F = rawget(_G, "OneForAll")
        local list = type(F) == "table" and rawget(F, "PET_RARES")
        if type(list) ~= "table" then return nil end
        TAMES = {}
        for _, r in pairs(list) do
            if type(r) == "table" and type(r.zone) == "string" then TAMES[r.zone] = true end
        end
    end
    if not TAMES[s] then return nil end
    return J.Zone(s) or false
end

-- Its trainer tooltip (UI/Professions.lua): "<trainer>  |cff9d9d9d<title>|r". Both are game names: the trainer the
-- NPC route, the title ("Expert Enchanter") the NPC route, else the Text route (UALLF keeps NPC titles there too).
local TITLE = W.TITLE
local function Trainer(s)
    local g = find(s, TITLE, 1, true)
    if not g or g > 61 or #s > 160 or sub(s, -3) ~= ">|r" then return nil end
    local title = sub(s, g + #TITLE, -4)
    if title == "" or find(title, "[<>|]") then return nil end
    P.asked = true                                 -- game names, as in Zone
    local name, t = Npc(sub(s, 1, g - 1)), Npc(title) or J.Text(title)
    if not name or not t then return false end
    return name .. TITLE .. t .. ">|r"
end
-- Its trainer and gather tooltips (UI/Professions.lua, UI/GatherUI.lua): "%s (%.1f, %.1f)", a zone and its
-- coordinates. The zone through the Zone route; unknown: the whole line English.
local function ZoneXY(s)
    if sub(s, -1) ~= ")" or #s > 80 then return nil end
    local zone, xy = s:match("^(%u[%a' :%-]-) (%(%d+%.%d, %d+%.%d%))$")
    if not zone then return nil end
    local uk = J.Zone(zone)
    return uk and (uk .. " " .. xy) or false
end

ROUTED[#ROUTED + 1] = Tame
ROUTED[#ROUTED + 1] = TameZone
ROUTED[#ROUTED + 1] = Trainer
ROUTED[#ROUTED + 1] = ZoneXY
