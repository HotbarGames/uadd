-- UADD - OneForAll: lines its recipe page glues in code (UI/ProfessionRecipes.lua; all English in the owner's check
-- of 2026-11-30, "Lesson 6 again" in LESSONS6.md). Each part is ours, a value, a class from the glossary or a zone from the name sources;
-- one unknown part keeps the whole line English (lessons 6, 7, 50).
--   "Alchemy - All recipes"                              its title: a profession, " - ", a filter's label
--   "<grey>Not learned on this character|r   |   12 recipes, 3 known"   its meta line: two parts and a bar
--   "<grey>5 learn levels unknown (?) - read at the trainer|r"          a template inside one colour
--   "<col>Zorp|r<grey>, lvl 23 Priest|r<grey> - |r<col>Stormwind City|r  <orange>(in a dungeon)|r"  a guild member
-- Words.lua's Line asks W.Joined last; this file wraps it, so it loads after Joined.lua and Routed.lua.

local _, ns = ...
local U = UADD
local find, sub = string.find, string.sub
local W = ns.Words
local P = W.P
local J = W.Pieces
local Atom = W.Atom
local CYR = "[\208-\210]"

-- One text of ours (a template's values kept), alone or inside one colour.
local function Part(p)
    if #p > 160 then return nil end
    local lead = p:match("^|c%x%x%x%x%x%x%x%x") or ""
    local core = sub(p, #lead + 1)
    local tail = lead ~= "" and "|r" or ""
    if tail ~= "" then
        if sub(core, -2) ~= "|r" then return nil end
        core = sub(core, 1, -3)
    end
    if core == "" or find(core, "|", 1, true) or not find(core, "%a") then return nil end
    local uk = Atom(core)
    return uk and (lead .. uk .. tail) or nil
end

-- A profession by the glossary (UALL Forever's word, lesson 17), when its data lacks it.
local function Prof(p)
    local G = U.Glossary
    if #p > 30 or not find(p, "^%u[%a ]+$") or not (G and G.Text) then return nil end
    local ok, uk = pcall(G.Text, "prof." .. string.lower(p):gsub(" ", "_"))
    return ok and type(uk) == "string" and find(uk, CYR) and uk or nil
end

local function Titled(s)
    local a = find(s, " - ", 1, true)
    if not a or a > 40 or #s > 100 or find(s, " - ", a + 3, true) then return nil end
    local l, r = sub(s, 1, a - 1), sub(s, a + 3)
    local lk = P.Exact(l) or Prof(l)
    local rk = lk and P.Exact(r)
    return rk and (lk .. " - " .. rk) or nil
end

local BAR = "   |   "
local function Barred(s)
    local a = find(s, BAR, 1, true)
    if not a or find(s, BAR, a + #BAR, true) then return nil end
    local l = Part(sub(s, 1, a - 1))
    local r = l and Part(sub(s, a + #BAR))
    return r and (l .. BAR .. r) or nil
end

-- "lvl 23 Priest", "lvl 23" or "Priest": its template for the level, the glossary for the class.
local function Who(x)
    local lvl, cls = x:match("^(lvl %d+) ?(.*)$")
    local out = {}
    if lvl then
        out[1] = Atom(lvl)
        if not out[1] then return nil end
    else
        cls = x
    end
    if cls ~= "" then
        local uk = J.Class(cls)
        if not uk or find(uk, ",", 1, true) then return nil end
        out[#out + 1] = uk
    end
    return #out > 0 and table.concat(out, " ") or nil
end

local GREY = "|cff9d9d9d"
local DASH = GREY .. " - |r"
local INST = "  |cffff9933("
local STATE = { online = true, offline = true }

-- Where a member is: a zone (the Zone route), "online" or "offline" in one colour; maybe "(in a dungeon)" after it.
local function Where(x)
    local inst = ""
    local i = find(x, INST, 1, true)
    if i then
        local tail = sub(x, i + #INST)
        if sub(tail, -3) ~= ")|r" then return nil end
        local uk = P.Exact(sub(tail, 1, -4))
        if not uk then return nil end
        inst = INST .. uk .. ")|r"
        x = sub(x, 1, i - 1)
    end
    local c, core = x:match("^(|c%x%x%x%x%x%x%x%x)([^|]+)|r$")
    if not c then return nil end
    local uk
    if STATE[core] then uk = P.Exact(core) else uk = J.Zone(core) end
    return uk and (c .. uk .. "|r" .. inst) or nil
end

-- The member's name (lesson 13: kept as it is), then who it is and where.
local function Member(s)
    if #s > 240 then return nil end
    local c, name, rest = s:match("^(|c%x%x%x%x%x%x%x%x)([^|]+)|r(.*)$")
    if not c or #name > 40 or find(name, "[%(%)%[%]:;,%d%+]") or find(name, "  ", 1, true) then return nil end
    local words = 0                                   -- a name with a surname ("Name Surname"): each word a name
    for w in string.gmatch(name, "%S+") do
        words = words + 1
        if words > 3 or not P.OneName(w) or (find(name, " ", 1, true) and not find(w, "^%u")) then return nil end
    end
    if words == 0 or find(name, "^%s") or find(name, "%s$") then return nil end
    local who = ""
    if sub(rest, 1, #GREY + 2) == GREY .. ", " then
        local e = find(rest, "|r", #GREY + 3, true)
        local w = e and Who(sub(rest, #GREY + 3, e - 1))
        if not w then return nil end
        who = GREY .. ", " .. w .. "|r"
        rest = sub(rest, e + 2)
    end
    if sub(rest, 1, #DASH) ~= DASH then return nil end
    local where = Where(sub(rest, #DASH + 1))
    return where and (c .. name .. "|r" .. who .. DASH .. where) or nil
end

-- Its professions overview (UI/Professions.lua): two texts joined by a grey bar, the grey closed at the end
-- ("182 recipes  <grey>|  0 known|r", "You have 0 Favor  <grey>|  how to earn it|r"), and the one template of that
-- shape ("Skill %s  <grey>|  %d known|r") whose skill slot holds "265/300", two numbers no template key matches.
-- Each side alone is a whole text of ours (its own key gives the same words); one unknown side: whole English.
local SEP = "  |cff9d9d9d|  "
local function Greyed(s)
    if #s > 200 or sub(s, -2) ~= "|r" then return nil end
    local a = find(s, SEP, 1, true)
    if not a or find(s, SEP, a + #SEP, true) then return nil end
    local l, r = sub(s, 1, a - 1), sub(s, a + #SEP, -3)
    if l == "" or r == "" or find(l, "|", 1, true) or find(r, "|", 1, true) then return nil end
    local lk = Atom(l)
    local rk = lk and Atom(r)
    return rk and (lk .. SEP .. rk .. "|r") or nil
end

local Joined = W.Joined
function W.Joined(s)
    return Joined(s) or Member(s) or Barred(s) or Greyed(s) or Titled(s) or (find(s, "^|c") and Part(s)) or nil
end
W.Glued = { Part = Part, Titled = Titled, Barred = Barred, Member = Member, Greyed = Greyed }
