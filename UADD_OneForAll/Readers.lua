-- UADD - OneForAll: three lines its code builds around one of our texts, each with a reader of its own (lesson 31):
-- one part unknown keeps the whole line English. Loaded after Rares.lua: each reader at the end of W.ROUTED.
--   its buff reminder's weapon line (QoL.lua `label`): "<item> (<hand>)", the item through the Item route
--     (ClassicUA first), the hand our word; a tooltip line, so W.Headed knows it by its last bytes
--   the list under its "Add a buff" box (Buff, below)
--   the Armory's faction line (UI/Armory.lua): "Your standing: <standing>[  (<n> / <max>)]", the standing the
--     game's FACTION_STANDING_LABELn (English on Forever): the glossary's rep.* word (ClassicUA's), the numbers kept
--   the Gear Planner's header (UI/GearPlanner.lua `refreshSlots`): "<player>  <grey>Level <n>[  <dot>]|r", the
--     player's name kept (lesson 13, known by its source, UnitName), its dot through U.Glue (lesson 51)
-- Ours, false (its form, a part unknown: the whole line English), or nil (not one of these lines).
-- Also W.RowItem: a Gear Planner row's item name, known by its row; W.CharGear: a Characters gear row's (below).

local _, ns = ...
local U = UADD
local find, sub = string.find, string.sub
local W = ns.Words
local P = W.P
local ROUTED = W.ROUTED
local CYR = "[\208-\210]"

local function Ours(en, sort)                      -- our template for en, while its slots hold what we think
    local k = "Code." .. U.Hash(en)
    local uk = ns.OFA[k]
    if type(uk) ~= "string" or ns.SORT[k] ~= sort then return nil end
    return uk
end

local HANDS = { " (main hand)", " (off hand)" }
local function Hand(s)
    if #s > 120 or sub(s, -1) ~= ")" then return nil end
    for i = 1, #HANDS do
        local tail = HANDS[i]
        if sub(s, -#tail) == tail then
            local item, hand = sub(s, 1, -#tail - 1), P.Exact(sub(tail, 3, -2))
            if not hand or item == "" or find(item, "[|%[%(%)\n]") or find(item, "^%s") or find(item, "%s$") then
                return false
            end
            P.asked = true                         -- a game name, as in Zone
            local uk = P.Item(item)
            if type(uk) ~= "string" or uk == item or not find(uk, CYR) then return false end
            return uk .. " (" .. hand .. ")"
        end
    end
    return nil
end

-- The rows of the list under its "Add a buff" box (UI/QoL.lua `suggest`; the owner's shot, 2026-12-28):
-- "|T<icon>:14:14|t <buff>[ (<hand>)][  |cff9d9d9d(<why it is offered>)|r]", an icon size only this list draws at a
-- line's start. The buff through the Spell route, else the Item route (a food, an oil); its grey part ours whole.
-- Only the drawn row is ours: the row's key, which goes into the box, stays the English the addon looks for.
local ICON, WHY = ":14:14|t ", "  |cff9d9d9d("
local function Buff(s)
    if sub(s, 1, 2) ~= "|T" or #s > 300 then return nil end
    local a, b = find(s, "|t ", 3, true)
    if not a or sub(s, b - #ICON + 1, b) ~= ICON then return nil end
    local name, tail = sub(s, b + 1), ""
    local c = find(name, WHY, 1, true)
    if c then
        local why = sub(name, -3) == ")|r" and P.Exact(sub(name, c + #WHY, -4))
        if not why then return false end
        name, tail = sub(name, 1, c - 1), WHY .. why .. ")|r"
    end
    local uk = Hand(name)
    if uk == nil then
        if name == "" or #name > 60 or find(name, "[|%[%(\n]") or find(name, "^%s") or find(name, "%s$") then return false end
        P.asked = true                             -- a game name, as in Hand
        uk = W.Pieces.Spell(name) or P.Item(name)
    end
    if type(uk) ~= "string" or uk == name or not find(uk, CYR) or find(uk, "|", 1, true) then return false end
    return sub(s, 1, b) .. uk .. tail
end

local STAND = "Your standing: "
local REP = { Hated = "hated", Hostile = "hostile", Unfriendly = "unfriendly", Neutral = "neutral",
    Friendly = "friendly", Honored = "honored", Revered = "revered", Exalted = "exalted" }
local function Standing(s)
    if #s > 80 or sub(s, 1, #STAND) ~= STAND then return nil end
    local word, tail = sub(s, #STAND + 1), ""
    local a = find(word, "  (", 1, true)
    if a then
        word, tail = sub(word, 1, a - 1), sub(word, a)
        if not find(tail, "^  %(%d+ / %d+%)$") then return false end
    end
    local id = REP[word]
    if not id then return a and false or nil end   -- its own words alone ("Not met yet"): Shapes, as before
    local t, G = Ours(STAND .. "%s", "t"), U.Glossary
    if not t or type(G) ~= "table" or type(G.Text) ~= "function" then return false end
    local ok, uk = pcall(G.Text, "rep." .. id)
    if not ok or type(uk) ~= "string" or not find(uk, CYR) then return false end
    local okf, out = pcall(string.format, t, uk)
    return okf and out .. tail or false
end

local GREY, DOT = "  |cffb0b0b0", "  \194\183"
local function Who(s)
    if #s > 120 or sub(s, -2) ~= "|r" then return nil end
    local ok, name = pcall(UnitName, "player")
    if not ok or type(name) ~= "string" or name == "" or sub(s, 1, #name + #GREY) ~= name .. GREY then return nil end
    local lvl, dot = sub(s, #name + #GREY + 1, -3):match("^Level (%d+)(.*)$")
    if not lvl then return nil end
    local t, G = Ours("Level %s", "v"), U.Glue
    if not t or (dot ~= "" and dot ~= DOT) or type(G) ~= "table" or type(G.Swap) ~= "function" then return false end
    local okg, glue = pcall(G.Swap, dot)
    if not okg or type(glue) ~= "string" or find(glue, "\194\183", 1, true) then return false end
    local okf, lv = pcall(string.format, t, lvl)
    return okf and name .. GREY .. lv .. glue .. "|r" or false
end

-- The Gear Planner's item rows (UI/GearPlanner.lua `row`, lesson 56): a row's name line is its entry's item name
-- alone (`r.e.name`), after it the quest mark when a quest gives it. Known by its source, the row's own entry, never
-- by its words: the item through the Item route (ClassicUA first), the mark kept. Called by Screen.lua's walker.
local QMARK = " |TInterface\\GossipFrame\\AvailableQuestIcon:0|t"
function W.RowItem(fs, s)
    local r = U.ParentOf(fs)
    local e = r and rawget(r, "name") == fs and rawget(r, "e")
    if type(e) ~= "table" or type(e.id) ~= "number" or type(e.name) ~= "string" or e.name == "" then return nil end
    local tail = sub(s, #e.name + 1)
    if sub(s, 1, #e.name) ~= e.name or (tail ~= "" and (tail ~= QMARK or not e.qid)) then return nil end
    if #e.name > 80 or find(e.name, "[|%[%(%)\n]") or find(e.name, "^%s") or find(e.name, "%s$") then return false end
    P.asked = true                                 -- a game name, as in Hand
    local ok, uk = pcall(P.Item, e.name, e.id)       -- its id: ClassicUA's word for that very item
    if not ok or type(uk) ~= "string" or uk == e.name or not find(uk, CYR) or find(uk, "|", 1, true) then return false end
    return uk .. tail
end

-- Its Characters page's gear rows (UI/Characters.lua `gearRow`, 6.7.1): a row's name line is the item name alone,
-- GetItemInfo of the row's own link (`r.link`). Known by that row and that link, never by its words (lesson 56):
-- the name the link gives (GetItemInfo, else the link's own [name]) must be the whole line; then the Item route
-- (ClassicUA first). Its "Item <id>" line, when the game has no name yet, is not a name: nil (not this reader).
local function LinkName(link)
    local ok, name = pcall(GetItemInfo, link)
    if ok and type(name) == "string" and name ~= "" then return name end
    local b = find(link, "|h[", 1, true)
    local e = b and find(link, "]|h", b + 3, true)
    return e and sub(link, b + 3, e - 1) or nil
end
function W.CharGear(fs, s)
    local r = U.ParentOf(fs)
    local link = r and rawget(r, "name") == fs and rawget(r, "link")
    if type(link) ~= "string" or #link > 300 or not find(link, "item:%d+") then return nil end
    local name = LinkName(link)
    if type(name) ~= "string" or name ~= s then return nil end
    if #s > 80 or find(s, "[|%[%(%)\n]") or find(s, "^%s") or find(s, "%s$") then return false end
    P.asked = true                                 -- a game name, as in Hand
    local ok, uk = pcall(P.Item, s, tonumber(string.match(link, "item:(%d+)")))
    if not ok or type(uk) ~= "string" or uk == s or not find(uk, CYR) or find(uk, "|", 1, true) then return false end
    return uk
end

-- Its Talent Trees' class list (TalentPlanner.lua `className`, 6.5.0): a side-list button's label (UI.NavButton's
-- `_label`) holding the game's class name from LOCALIZED_CLASS_NAMES_MALE (English on Forever; a game global we
-- never write, lessons 1, 15). Known by its button and that list: the glossary's class word (W.Pieces.Class), only
-- while the label is that English; a class the glossary lacks: false (English). Called by Screen.lua's walker, so
-- its English comes back on off and while held.
function W.NavClass(fs, s)
    if #s > 24 or find(s, "[^%a ]") then return nil end
    local b = U.ParentOf(fs)
    if not b or rawget(b, "_label") ~= fs then return nil end
    local names = rawget(_G, "LOCALIZED_CLASS_NAMES_MALE")
    if type(names) ~= "table" then return nil end
    local hit = false
    for _, v in pairs(names) do
        if v == s then hit = true break end
    end
    if not hit then return nil end
    local uk = W.Pieces.Class(s)
    return type(uk) == "string" and find(uk, CYR) and not find(uk, "[%a|]") and uk or false
end

-- Its Professions page's nearest-trainer rows (UI/Professions.lua `updateTrainers`, 6.5.0): a row's grey line is
-- "<trainer>, <zone>" of its own trainer entry (`r.trainer`, [2] the NPC, [8] the zone). Known by that row: the NPC
-- through the Npc route, the zone through the Zone route (ClassicUA first); one unknown: false (whole English).
function W.TrainerRow(fs, s)
    local r = U.ParentOf(fs)
    local t = r and rawget(r, "sub") == fs and rawget(r, "trainer")
    if type(t) ~= "table" then return nil end
    local npc, zone = rawget(t, 2), rawget(t, 8)
    if type(npc) ~= "string" or type(zone) ~= "string" or s ~= npc .. ", " .. zone then return nil end
    local J = W.Pieces
    local a, z = J.Npc(npc), J.Zone(zone)
    if not (a and z) or find(a, "|", 1, true) or find(z, "|", 1, true) then return false end
    return a .. ", " .. z
end

table.insert(ROUTED, 1, Buff)                       -- before the readers that take a grey tail as theirs
ROUTED[#ROUTED + 1] = Hand
ROUTED[#ROUTED + 1] = Standing
ROUTED[#ROUTED + 1] = Who

local Headed = W.Headed
function W.Headed(s)
    if Headed(s) then return true end
    if type(s) ~= "string" or #s > 120 or sub(s, -1) ~= ")" then return false end
    return sub(s, -#HANDS[1]) == HANDS[1] or sub(s, -#HANDS[2]) == HANDS[2]
end
