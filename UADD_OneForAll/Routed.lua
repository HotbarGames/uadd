-- UADD - OneForAll: W.Routed, lines whose one game name needs its own route (a spell, a vendor, a class, a recipe
-- item), and W.Headed, Words.lua's cheap gate for tooltip lines (W.Maybe). Loaded after Joined.lua, whose pieces
-- (W.Pieces: Class, Npc, Spell, Slot, TAG) it uses.

local _, ns = ...
local U = UADD
local find, sub = string.find, string.sub
local W = ns.Words
local P = W.P
local J = W.Pieces
local Class, Npc, Spell, Slot, TAG = J.Class, J.Npc, J.Spell, J.Slot, J.TAG

-- Lines whose one game-name slot needs a route other than the Item route Shapes asks (lesson 20), tried before
-- Shapes (after a whole text of ours): each by its head; a name no source knows keeps the whole line English.
local CAST, USE, SOLD, LEVEL = "Click: cast ", "Click: use ", "Sold by ", "Level "
local QM = "Code.1dfdac9d"                        -- its "profession quartermaster", put in when no vendor is known
-- FLT.RECIPE_PREFIX: a recipe's item name is the prefix and the recipe ("Pattern: <recipe>"), a whole item name.
local RECIPE = { "Pattern: ", "Plans: ", "Formula: ", "Schematic: ", "Recipe: " }

-- One of these templates at a..b of s: its line filled with get(name), or false (the name unknown: the whole line
-- stays English, never a name asked through another route); nil when s is not that template.
local function Decide(s, a, b, get)
    local k = "Code." .. U.Hash(sub(s, 1, a - 1) .. "%s" .. sub(s, b + 1))
    if type(ns.OFA[k]) ~= "string" or ns.SORT[k] ~= "n" then return nil end
    local x = sub(s, a, b)
    return Slot(s, a, b, "n", find(x, "^%d+$") and x or get(x)) or false   -- digits kept, as Shapes keeps them
end

local function Quartermaster(x)                   -- a vendor, or its own word when it knows none
    local uk = Npc(x)
    if not uk and "Code." .. U.Hash(x) == QM and type(ns.OFA[QM]) == "string" then uk = ns.OFA[QM] end
    return uk
end

local function Cast(s)                            -- the buff reminder's button: "Click: cast <spell>"
    if sub(s, 1, #CAST) ~= CAST then return nil end
    return Decide(s, #CAST + 1, #s, Spell)
end

local function Use(s)                             -- "Click: use <item> on your main hand" (or off hand)
    if sub(s, 1, #USE) ~= USE then return nil end
    local e = find(s, " on your ", #USE + 1, true)
    if not e then return nil end
    P.asked = true                                -- a game name, as in Zone
    return Decide(s, #USE + 1, e - 1, function(x) return x ~= "" and P.Item(x) or nil end)
end

local function Sold(s)                            -- "Sold by <vendor>": an NPC, or its own word for a quartermaster
    if sub(s, 1, #SOLD) ~= SOLD then return nil end
    return Decide(s, #SOLD + 1, #s, Quartermaster)
end

local function Level(s)                           -- a guild member on the map: "Level 40 Hunter" (the class: glossary)
    if sub(s, 1, #LEVEL) ~= LEVEL then return nil end
    local lvl, cls = s:match("^Level ([%d%?]+) (%u[%a ]-)$")
    local k = "Code." .. U.Hash(LEVEL .. "%s %s")
    local t = ns.OFA[k]
    if not cls or type(t) ~= "string" or ns.SORT[k] ~= "vn" then return nil end
    local uk = Class(cls)
    if not uk then return false end               -- a class the glossary lacks: never asked as an item
    local ok, out = pcall(string.format, t, lvl, uk)
    return ok and out or false
end

local function Recipe(s)                          -- a recipe's item, whole: the Item route (ClassicUA first)
    for i = 1, #RECIPE do
        if sub(s, 1, #RECIPE[i]) == RECIPE[i] then
            local uk = #s > #RECIPE[i] and P.Item(s)
            return uk and uk ~= s and uk or nil
        end
    end
    return nil
end

-- 6.3.0 Skill-Up Helper (UI/GatherUI.lua), lessons 6 and 31: a grey tail its code glues on, "  |cff9d9d9d(x)|r", x a
-- whole text of ours ("level 25-27", "about 20", a note).
local GREYTAIL, COOK, GOLDNAME = "  |cff9d9d9d(", "Cooking ", "|cffffd200"
local function Tail(s, at)                         -- ours for the tail at `at`, "" for none, nil when not ours
    if at > #s then return "" end
    if sub(s, at, at + #GREYTAIL - 1) ~= GREYTAIL or sub(s, -3) ~= ")|r" then return nil end
    local inner = sub(s, at + #GREYTAIL, -4)
    local x = W.Atom(inner)
    if not x then                                  -- "level 25-27": a range Shapes does not take as one value
        local a, b = find(inner, "%d+%-%d+")
        if a then x = Slot(inner, a, b, "v", sub(inner, a, b)) end
    end
    -- Hunter Pets > Where to tame (UI/HunterPets.lua): "<beast>  |cff9d9d9d(<level>)|r", a level alone ("38-39")
    if not x and find(inner, "^%d+%-?%d*$") then x = inner end
    return x and (GREYTAIL .. x .. ")|r") or nil
end
-- "Expert (up to 225)" (a trainer's tooltip): its rank, ours whole, and the cap.
local function Rank(s)
    local rank, cap = s:match("^(%u%a+) %(up to (%d+)%)$")
    local k = "Code." .. U.Hash("%s (up to %d)")
    local t = ns.OFA[k]
    if not rank or type(t) ~= "string" or ns.SORT[k] ~= "tv" then return nil end
    local uk = P.Exact(rank)
    if not uk then return false end
    local ok, out = pcall(string.format, t, uk, cap)
    return ok and out or false
end
-- The Skill-Up Helper's rank hints (UI/GatherUI.lua 293, 295): a rank, ours whole (L[rk[1]]), and numbers.
local HINTS = {
    { "^Learn (%u%a+) now %(needs skill (%d+)%) %- see Trainers%.$", "Learn %s now (needs skill %d) - see Trainers.", "tv" },
    { "^Next: (%u%a+) from skill (%d+) raises the cap to (%d+)%.$", "Next: %s from skill %d raises the cap to %d.", "tvv" },
}
local function Hint(s)
    local c = sub(s, 1, 1)
    if c ~= "L" and c ~= "N" then return nil end
    for i = 1, #HINTS do
        local h = HINTS[i]
        local rank, a, b = s:match(h[1])
        if rank then
            local k = "Code." .. U.Hash(h[2])
            local t = ns.OFA[k]
            if type(t) ~= "string" or ns.SORT[k] ~= h[3] then return nil end
            local uk = P.Exact(rank)
            if not uk then return false end
            local ok, out = pcall(string.format, t, uk, a, b)
            return ok and out or false
        end
    end
    return nil
end
-- Money runs and numbers in one template of values only ("120 Favor for <money>  ·  <money> per Favor"): each money
-- run is a %s, each other number a %d; every slot must be `v`, else not this line. A tail of the marks its trainer
-- footer glues there only (spaces, "+" and "?": "" or " + ?", at most 8 bytes) may be one more %s at the end.
local COINS = "[%d,%.]+|T[^|]*|t"
local function Coins(s)
    if #s > 300 or not find(s, "|T", 1, true) then return nil end
    local parts, vals, pos = {}, {}, 1
    while pos <= #s and #vals < 6 do
        local a, b = find(s, COINS, pos)
        local d, e = find(s, "%d+", pos)
        if d and (not a or d < a) and not (a and d == a) then
            parts[#parts + 1] = sub(s, pos, d - 1) .. "%d"
            vals[#vals + 1] = sub(s, d, e)
            pos = e + 1
        elseif a then
            while true do
                local _, e2 = find(s, "^ " .. COINS, b + 1)
                if not e2 then break end
                b = e2
            end
            parts[#parts + 1] = sub(s, pos, a - 1) .. "%s"
            vals[#vals + 1] = sub(s, a, b)
            pos = b + 1
        else
            break
        end
    end
    if #vals < 2 then return nil end
    local tail = sub(s, pos)
    local k = "Code." .. U.Hash(table.concat(parts) .. tail)
    local t = ns.OFA[k]
    -- its last slot a tail of marks, maybe empty (its trainer footer "...Cost: %s%s": "" or " + ?", TrainerSpells.lua)
    if type(t) ~= "string" and #tail <= 8 and find(tail, "^[ %+%?]*$") then
        k = "Code." .. U.Hash(table.concat(parts) .. "%s")
        t = ns.OFA[k]
        vals[#vals + 1] = tail
    end
    if type(t) ~= "string" or ns.SORT[k] ~= string.rep("v", #vals) then return nil end
    local ok, out = pcall(string.format, t, unpack(vals))
    return ok and U.Plural(out, true) or nil
end
-- "Cooking 1-75: |cffffd200<recipe>|r" with maybe a grey tail: the recipe through the Item route, then Spell.
local function Cook(s)
    if sub(s, 1, #COOK) ~= COOK then return nil end
    local lo, hi, e = s:match("^Cooking (%d+)%-(%d+): |cffffd200()")
    local k = "Code." .. U.Hash(COOK .. "%d-%d: %s")
    local t = ns.OFA[k]
    if not e or type(t) ~= "string" or ns.SORT[k] ~= "vvn" then return nil end
    local r = find(s, "|r", e, true)
    if not r then return false end
    local name = sub(s, e, r - 1)
    P.asked = true                                 -- a game name, as in Zone
    local uk = name ~= "" and (P.Item(name) or Spell(name))
    local tail = Tail(s, r + 2)
    if not uk or uk == name or not tail then return false end
    local ok, out = pcall(string.format, t, lo, hi, GOLDNAME .. uk .. "|r")
    return ok and (out .. tail) or false
end
-- "Mottled Scytheclaw, Mottled Razormaw  |cff9d9d9d(level 25-27)|r": its beasts (or lockboxes), each asked as an
-- NPC; one unknown name, or a tail not ours: the whole line English.
local function Beasts(s)
    local g = find(s, GREYTAIL, 1, true)
    local head = g and g < 400 and sub(s, 1, g - 1)
    if not head or not find(head, "^%u[%a' ,%-]*%a$") then return nil end
    local out, n, pos = {}, 0, 1
    while pos <= #head do
        local c = find(head, ", ", pos, true) or (#head + 1)
        local uk = Npc(sub(head, pos, c - 1))
        n = n + 1
        if not uk or n > 12 then return false end
        out[n] = uk
        pos = c + 2
    end
    local tail = Tail(s, g)
    return tail and (table.concat(out, ", ") .. tail) or false
end

-- Its map pins (MapLandmarks.lua), the 2026-11-29 log. A transport's "To <zone>" or "To <stop>, <zone>" (L["To %s"]:
-- its dock window, pin tooltip, search): a zone through the Zone route, a stop and zone through Place2. A book's
-- "Library Book" and "Library Book (<container>)": both objects of the game, through the Text route (ClassicUA's
-- objects first); one unknown: the whole line English.
local TO, BOOK = "To ", "Library Book"
-- "<stop>, <zone>" (its transport data, a taxi name): each part through the Zone route (the stop by J.Stop, also as
-- its area); else the whole text (UALL Forever knows some taxi names only whole); else the exact taxi name of the same
-- stop (AS_TAXI: its data "Stranglethorn Vale", the taxi "Stranglethorn"; UALL Forever has no "Grom'gol" alone: English
-- in the owner's shot, 2026-12-10). Exact names, never a guess; no source: English (lessons 9, 25, 50).
local AS_TAXI = { ["Grom'gol, Stranglethorn Vale"] = "Grom'gol, Stranglethorn" }
local function Place2(x)
    local c = find(x, ", ", 1, true)
    if not c then return nil end
    local a, b = (J.Stop or J.Zone)(sub(x, 1, c - 1)), J.Zone(sub(x, c + 2))
    if a and b then return a .. ", " .. b end
    return J.Zone(x) or (AS_TAXI[x] and J.Zone(AS_TAXI[x])) or nil
end
local function To(s)
    if sub(s, 1, #TO) ~= TO or not (find(s, "^To %u[%a' %-]*%a$") or find(s, "^To %u[%a' %-]*%a, %u[%a' %-]*%a$")) then
        return nil
    end
    return Decide(s, #TO + 1, #s, W.ToPlace)
end
function W.ToPlace(x) return find(x, ",", 1, true) and Place2(x) or J.Zone(x) end   -- also its dock rows (Cards.lua)
function W.IsTo(s) return type(s) == "string" and sub(s, 1, #TO) == TO end
local function Book(s)
    if sub(s, 1, #BOOK) ~= BOOK then return nil end
    local box = s:match("^Library Book %((%u[%a' %-]*%a)%)$")
    if s ~= BOOK and not box then return nil end
    local uk, inner = J.Text(BOOK), box and (J.Text(box) or P.Exact(box))   -- the box may be its own word ("Unknown")
    if not uk or (box and not inner) then return false end
    return box and (uk .. " (" .. inner .. ")") or uk
end
-- A flight master's node ("Camp Mojache, Feralas": its flight bar's tooltip, from the game's taxi names): a place
-- and its zone, each through the Zone route (the place also as its area, "The <place>": J.Stop, Cards.lua), else the
-- whole node (Place2); one unknown: nil (the line stays English).
local NODE = "^%u[%a' %-]+, %u[%a' %-]+$"
local function Node(s)
    if #s > 80 or not find(s, NODE) then return nil end
    return Place2(s)
end

-- Ours, false (its template, a name no source knows: the whole line English), or nil (none of these lines).
-- Tames.lua, loaded next, puts its Hunter Pets and trainer readers at the end of this list (W.ROUTED).
local ROUTED = { Cast, Use, Sold, Level, Recipe, Cook, Beasts, Rank, Hint, Coins, To, Book, Node }
W.ROUTED = ROUTED
local TITLE = "  |cff9d9d9d<"                     -- its trainer tooltip's title mark (Tames.lua Trainer, W.Headed)
W.TITLE = TITLE
function W.Routed(s)
    for i = 1, #ROUTED do
        local r = ROUTED[i](s)
        if r ~= nil then return r end
    end
    return nil
end

-- Cheap (lesson 12): does a tooltip line start with a head its code fills or glues? By its first bytes only.
local HEADS = { "Drops from: ", "Target: ", "On your wishlist: ", "Killed after ", "Quests in your log: ",
    "Instances this hour: ", "The game lets you enter ", "Sort by ", "Last scan here: ",
    "Ready again in about ", "Coordinates: ", "Object: ", "Territory: ", "Flight time: ", "Guild: ", "Twinks: ", CAST, USE, SOLD,
    TAG,
    -- 6.3.0 UI/GatherUI.lua tooltips: an item's skill and what to keep, a trainer's ranks ("Expert (up to 225)")
    "Needs skill ", "Keep about ", "Apprentice (", "Journeyman (", "Expert (", "Artisan (",
    -- its trainer tooltip (UI/Professions.lua) and its window's resize grip (UI/MainFrame.lua): the 2026-11-28 log
    "About ", "Current size: ",
    -- the 2026-11-29 log: its map pins (MapLandmarks.lua) and a dungeon's quest counts (UI/Dungeons.lua)
    TO, BOOK, "Completed: ", "Available: ",
    -- the 2026-11-29 evening log: the Gear Planner title's hover (UI/GearPlanner.lua: its sources, its slot)
    "Sources: ", "Suggested: ", "Cheap Upgrades: ", "Server completion flag: " }   -- 6.13.0: its book tooltip
for i = 1, #RECIPE do HEADS[#HEADS + 1] = RECIPE[i] end

-- "Level <n> <class>": only with a class the glossary knows (the game's "Level 12 Beast" lines are not asked).
local function LevelHead(s)
    if sub(s, 1, #LEVEL) ~= LEVEL then return false end
    local cls = s:match("^Level [%d%?]+ (%u[%a ]-)$")
    local G = U.Glossary
    if not cls or type(G) ~= "table" or type(G.entries) ~= "table" then return false end
    return G.entries["class." .. (string.lower(cls):gsub(" ", "_"))] ~= nil
end

function W.Headed(s)
    for i = 1, #HEADS do
        if sub(s, 1, #HEADS[i]) == HEADS[i] then return true end
    end
    -- by its last bytes: "<profession> trainer", "<trainer>  |cff9d9d9d<title>|r", "<zone> (x, y)"
    local z = sub(s, -1)
    if z == ")" then return find(s, " %(%d+%.%d, %d+%.%d%)$") ~= nil end
    if z == "r" and sub(s, -3) == ">|r" and find(s, TITLE, 1, true) then return true end
    if sub(s, -8) == " trainer" then return true end
    -- "3 quests completed of 3 currently ...", a flight master's node ("Camp Mojache, Feralas")
    if find(s, "^%d+ quests completed of %d") or find(s, NODE) then return true end
    -- a short line of a %d template of ours, its numbers alone ("Rank 0/5": its talent tooltip, TalentPlanner.lua;
    -- the number is in the whole-line hash, so it never passed: English in the owner's shot of 2026-11-30)
    if #s <= 40 and find(s, "%d") and not find(s, "[|%%]") and ns.OFA["Code." .. U.Hash((s:gsub("%d+", "%%d")))] then
        return true
    end
    return LevelHead(s)
end
