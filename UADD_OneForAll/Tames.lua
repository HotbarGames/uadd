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
-- Its tooltip draws the same data again ("<family>, level <n>, attack speed <x>"): Rares.lua, with Stats below.
local TAMEGREY = "  |cffbbbbbb"
local function Value(en, v)                       -- one of our templates whose one slot is a value, filled
    local k = "Code." .. U.Hash(en)
    local t = ns.OFA[k]
    if type(t) ~= "string" or ns.SORT[k] ~= "v" then return nil end
    local ok, out = pcall(string.format, t, v)
    return ok and out or nil
end
-- a rank its data puts after a level ("43 (elite)", Data/HunterPets.lua): the glossary's word in brackets
local TAMETAG = { elite = "npc.rank_tag_elite" }
local function Gloss(id)
    local G = U.Glossary
    if not (id and G and G.Text) then return nil end
    local ok, uk = pcall(G.Text, id)
    return ok and type(uk) == "string" and uk ~= "" and uk or nil
end
local function TagWord(tag) return Gloss(TAMETAG[tag]) end
-- The row's name box is 300 wide and wraps (owner's shot 2026-11-29: «рівень», «швидкість» made a second line):
-- in the row the short words, as its recipe list's "lvl %s" («рів. %s»); the tooltip has room for the full ones.
-- A short word only where our full template is in (Value), so the row is ours exactly when it was before.
-- The short words are the glossary's (game.level_short «рів.», game.attack_speed_short «шв.»); none: the full one.
local SHORT = { ["level %s"] = "game.level_short", ["speed %s"] = "game.attack_speed_short" }
local function Fill(en, v, short)
    local full = Value(en, v)
    local w = full and short and Gloss(SHORT[en])
    if not w then return full end
    return w .. " " .. tostring(v)
end
-- A family: the game's UI word (the Text route), else ours for it (its locale key: "Carrion Bird").
local function Fam(f) return J.Text(f) or P.Exact(f) end
W.FamilyWord = Fam
-- A beast: the NPC route; its data spells some names with a capital after the apostrophe ("Rak'Shiri"), the sources
-- with a small one ("Rak'shiri"): asked that way too.
local function Beast(p)
    local uk = Npc(p)
    if uk or not find(p, "'%u") then return uk end
    return Npc((p:gsub("'%u", string.lower)))
end
W.Beast = Beast
-- "<family>, level <n>[ (<tag>)][, <speedEn> <x>]": the row's (speedEn "speed", short words) and the tooltip's
-- ("attack speed", full words) stat text. Ours, false (whole English) or nil (not this text).
local function Stats(body, speedEn, short)
    local fam, lvl, rest = body:match("^(%u[%a' ]-), level ([%d%-%?]+)(.*)$")
    if not fam then return nil end
    local tag = rest:match("^ %((%l[%l ]*)%)")
    local word = tag and TagWord(tag)
    if tag then rest = sub(rest, #tag + 4) end
    local speed = rest ~= "" and sub(rest, 1, #speedEn + 3) == ", " .. speedEn .. " " and
        sub(rest, #speedEn + 4):match("^(%d[%d%.]*)$")
    local lv = Fill("level %s", word and (lvl .. " (" .. word .. ")") or lvl, short)
    if not lv or (rest ~= "" and not speed) then return nil end
    if tag and not word then return false end      -- a rank we have no word for: the whole line English
    local sp = speed and Fill(speedEn .. " %s", speed, short)
    if speed and not sp then return false end
    P.asked = true                                 -- game names, as in Zone
    local family = Fam(fam)
    if not family then return false end
    return family .. ", " .. lv .. (sp and (", " .. sp) or "")
end
W.TameStats = Stats
local function Tame(s)
    local g = find(s, TAMEGREY, 1, true)
    if not g or g > 61 or #s > 200 or sub(s, -2) ~= "|r" then return nil end
    local stats = Stats(sub(s, g + #TAMEGREY, -3), "speed", true)
    if not stats then return stats end
    local name = Beast(sub(s, 1, g - 1))
    if not name then return false end
    return name .. TAMEGREY .. stats .. "|r"
end
-- Fit.lua: is this a rare tame's row (its name box wraps, so it is measured whole)?
function W.IsTameRow(s)
    if type(s) ~= "string" or #s > 200 or sub(s, -2) ~= "|r" then return false end
    local g = find(s, TAMEGREY, 1, true)
    return g ~= nil and g <= 61 and find(s, ", level ", g, true) ~= nil
end
-- Its zone label beside each rare tame: Pets.lua (PetZone), with every other zone of its pet data.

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
ROUTED[#ROUTED + 1] = Trainer
ROUTED[#ROUTED + 1] = ZoneXY
