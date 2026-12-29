-- UADD - OneForAll: lines its Characters page and recipe list glue in code (UI/Characters.lua, UI/ProfessionRecipes.lua;
-- English in the owner's shots of 2026-12-02). A reader per cell kind (lesson 31): each part is ours, a value, a race
-- or class from the glossary, a recipe category from the sources (lesson 52), or a realm kept as it is (lesson 13).
-- One unknown part keeps the whole line English (lessons 6, 7).
--   "Level 50  ·  Troll  ·  Hunter  ·  <realm>  ·  Horde"     its character card
--   "<blue>Rested ~37%|r  ·  3 h ago"                          a list row's second line
--   "<blue>~37%|r  <grey>(out in the world)|r"                 the card's rested value
--   "<grey>As of the last visit to the bank (3 h ago).|r"      the bank line with its age
--   "+ 4 offline"                                              the guild list's tail
--   "Wizard Oils   <green>Known in your guild|r"               a recipe's category and who knows it
-- Wraps W.Joined, so it loads after Glued.lua. Plain finds only, lengths capped (lessons 12, 22).

local _, ns = ...
local U = UADD
local find, sub, match, lower = string.find, string.sub, string.match, string.lower
local W = ns.Words
local P = W.P
local J = W.Pieces
local Atom, Value = W.Atom, W.Value
local Part = W.Glued.Part
local CYR = "[\208-\210]"
local DOT = "  \194\183  "
local OUT = "  -  "                                   -- as Joined.lua joins (lesson 51: no "·" of ours)

-- One template of ours by its English, its one "%s" filled with a slot already ours or a value.
local function Fill(english, slot)
    local uk = ns.OFA["Code." .. U.Hash(english)]
    if type(uk) ~= "string" then return nil end
    local a = find(uk, "%s", 1, true)
    if not a or find(uk, "%s", a + 2, true) then return nil end
    return sub(uk, 1, a - 1) .. slot .. sub(uk, a + 2)
end

-- A race as UnitRace gives it ("Night Elf"), by the glossary.
local function Race(p)
    local G = U.Glossary
    if #p > 20 or not find(p, "^%u[%a ]+$") or not (G and G.Text) then return nil end
    local ok, uk = pcall(G.Text, "race." .. lower(p):gsub(" ", "_"))
    return ok and type(uk) == "string" and find(uk, CYR) and uk or nil
end

-- "Rested 37%" or "Rested ~37%" (another character's guess), alone or in one colour.
local function Rested(p)
    local c, rest = match(p, "^(|c%x%x%x%x%x%x%x%x)(.*)|r$")
    rest = rest or p
    local n = match(rest, "^Rested (~?%d+%%)$")
    local uk = n and Fill("Rested %s", n)
    if not uk then return nil end
    return c and (c .. uk .. "|r") or uk
end

-- A realm: kept as it is (lesson 13). Words that start with a capital or a digit, nothing else; its own "?" too.
local function Realm(p)
    if p == "?" then return p end
    if #p > 32 or not find(p, "^%u") or find(p, "[^%w' %-]") or find(p, "  ", 1, true) then return nil end
    for w in string.gmatch(p, "%S+") do
        if not find(w, "^[%u%d]") then return nil end
    end
    return p
end

local function Bit(p)
    return P.Exact(p) or Atom(p) or Rested(p) or Race(p) or J.Class(p) or Value(p) or Part(p)
end

-- The card (UI/Characters.lua render): "Level N", [race], [class], the realm, [faction]. The realm is known by its
-- place, never by its words (lesson 13): the last part, or the one before a faction. Its own "Server %s" (a realm
-- with no name) is a text of ours; any other realm stays as it is, also one named like a text of ours.
local FACTION = { Alliance = true, Horde = true }
local function RealmAt(parts, n)
    if n < 3 or not find(parts[1], "^Level %d+$") then return nil end
    local at = (FACTION[parts[n]] and n >= 4) and n - 1 or n
    local p = parts[at]
    if Race(p) or J.Class(p) then return nil end      -- the place is not sure: whole English, never a half line
    return at
end

-- Parts joined by its dot; only the card's realm part (RealmAt) is kept as it is.
local function Dotted(s)
    if #s > 240 or not find(s, DOT, 1, true) then return nil end
    local parts, i = {}, 1
    while true do
        local a = find(s, DOT, i, true)
        parts[#parts + 1] = sub(s, i, (a or 0) - 1)
        if not a then break end
        i = a + #DOT
        if #parts > 6 then return nil end
    end
    local n = #parts
    local at = RealmAt(parts, n)
    if n >= 3 and find(parts[1], "^Level %d+$") and not at then return nil end
    local out = {}
    for k = 1, n do
        local p, uk = parts[k], nil
        if k == at then
            uk = find(p, "^Server %d+$") and Atom(p) or Realm(p)
        else
            uk = Bit(p)
        end
        if not uk or uk == "" then return nil end
        out[k] = uk
    end
    return table.concat(out, OUT)
end

-- The rested value: "<colour>[~]37%|r  <grey>(<ours>)|r".
local function RestedValue(s)
    if #s > 120 then return nil end
    local c, v, inner = match(s, "^(|c%x%x%x%x%x%x%x%x)(~?%d+%%)|r  |cff9d9d9d%(([^|%(%)]+)%)|r$")
    local uk = inner and Atom(inner)
    return uk and (c .. v .. "|r  |cff9d9d9d(" .. uk .. ")|r") or nil
end

-- The bank line: one template in grey, its slot an age of ours (or "?").
local BANK = "As of the last visit to the bank ("
local function Bank(s)
    if #s > 120 then return nil end
    local c, core = match(s, "^(|c%x%x%x%x%x%x%x%x)([^|]+)|r$")
    core = core or s
    if sub(core, 1, #BANK) ~= BANK or sub(core, -2) ~= ")." then return nil end
    local age = sub(core, #BANK + 1, -3)
    local uk = (age == "?" and age) or Atom(age)
    uk = uk and Fill(BANK .. "%s).", uk)
    if not uk then return nil end
    return c and (c .. uk .. "|r") or uk
end

-- "+ 4 offline": a plus, then a text of ours.
local function Plus(s)
    if #s > 60 or sub(s, 1, 2) ~= "+ " then return nil end
    local uk = Atom(sub(s, 3))
    return uk and ("+ " .. uk) or nil
end

-- Its own set of recipe categories (lesson 52), read once from its data; each asked by the Text route.
local cats
local function Cats()
    if cats then return cats end
    local F = _G["OneForAll"]
    local all = type(F) == "table" and F.PROFESSION_RECIPES
    if type(all) ~= "table" then return {} end       -- not loaded yet: asked again next time
    cats = {}
    for _, list in pairs(all) do
        if type(list) == "table" then
            for _, r in ipairs(list) do
                if type(r) == "table" and type(r.cat) == "string" then cats[r.cat] = true end
            end
        end
    end
    return cats
end

local function Cat(p)
    if #p > 40 or not Cats()[p] then return nil end
    P.asked = true                                    -- a source's word: a miss now may be an answer later
    local route = UADD.UALL and UADD.UALL.Text
    if type(route) ~= "function" then return nil end
    local ok, uk = W.Late(pcall(route, p))
    if ok and type(uk) == "string" and uk ~= p and find(uk, CYR) then return uk end
    return nil
end

-- "<category>   <colour>Known…|r", either side alone too.
local GAP = "   "
local function Category(s)
    if #s > 120 then return nil end
    local a = find(s, GAP, 1, true)
    if not a then return Cat(s) end
    local l, r = sub(s, 1, a - 1), sub(s, a + #GAP)
    if not find(r, "^|c") then return nil end
    local rk = Part(r)
    if not rk then return nil end
    if l == "" then return GAP .. rk end
    local lk = Cat(l)
    return lk and (lk .. GAP .. rk) or nil
end

local Joined = W.Joined
function W.Joined(s)
    return Joined(s) or Dotted(s) or Rested(s) or RestedValue(s) or Bank(s) or Plus(s) or Category(s) or nil
end
W.Chars = { Bit = Bit, Realm = Realm, Dotted = Dotted, Rested = Rested, RestedValue = RestedValue, Bank = Bank, Plus = Plus, Category = Category }
