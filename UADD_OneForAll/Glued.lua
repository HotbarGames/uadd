-- UADD - OneForAll: lines its recipe page glues in code (UI/ProfessionRecipes.lua; all English in the owner's check
-- of 2026-11-30, "Lesson 6 again" in LESSONS6.md). Each part is ours, a value, a class from the glossary or a zone from the name sources;
-- one unknown part keeps the whole line English (lessons 6, 7, 50).
--   "Alchemy - All recipes"                              its title: a profession, " - ", a filter's label
--   "<grey>Not learned on this character|r   |   12 recipes, 3 known"   its meta line: two parts and a bar
--   "<grey>5 learn levels unknown (?) - read at the trainer|r"          a template inside one colour
--   "<col>Zorp|r<grey>, lvl 23 Priest|r<grey> - |r<col>Stormwind City|r  <orange>(in a dungeon)|r"  a guild member
-- and its quest share popup (UI/QuestShare.lua):
--   "Deadmines: quests your group members can still accept."         a dungeon (the name sources) and a text of ours
--   "Missing for: Zorp, Quix (busy)   <grey>Plonk: accepted|r"        names kept, each reply ours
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

-- Its quest share popup (UI/QuestShare.lua render, the owner's check of 2026-12-04): the subtitle "<dungeon>: <text>"
-- (its dungeon's name, then "quests your group members can still accept." or "test mode - nothing is shared."). The
-- name only through the name sources (W.Dungeon: one of its own dungeons, ClassicUA first; lesson 9), "?" as it is
-- (test mode with no dungeon); the text a whole text of ours. A dungeon name may hold ": " itself, so the last one cuts.
local function Subtitled(s)
    if #s > 200 then return nil end
    local a, at, n = 1, nil, 0
    while n < 8 do
        local i = find(s, ": ", a, true)
        if not i then break end
        at, a, n = i, i + 2, n + 1
    end
    if not at or at < 2 then return nil end
    local l, r = sub(s, 1, at - 1), sub(s, at + 2)
    local rk = r ~= "" and P.Exact(r)
    local lk = rk and (l == "?" and l or W.Dungeon(l))
    return lk and (lk .. ": " .. rk) or nil
end

-- A group member's name (lesson 13: kept as typed; the game's player names are one word).
local function Mate(x)
    return #x <= 40 and P.OneName(x) and not find(x, "[%s%(%)%[%]:;,%d%+|]") and x or nil
end

-- Up to 40 pieces of a list joined with ", ", each through `each`; one unknown piece: nil.
local function List(x, each)
    local out, a = {}, 1
    while #out < 40 do
        local e = find(x, ", ", a, true)
        local one = each(sub(x, a, (e or #x + 1) - 1))
        if not one then return nil end
        out[#out + 1] = one
        if not e then return table.concat(out, ", ") end
        a = e + 2
    end
    return nil
end

-- Each row's second line (describe): "Missing for: <name>, <name> (<reply>)" with the members who replied after it in
-- grey ("   |cff9d9d9d<name>: <reply>, ...|r"), or "Shared. <name>: <reply>, ...". Names kept; each reply and the
-- head ours whole; one unknown piece keeps the whole line English (lesson 6).
local SHARE_GREY = "   " .. GREY
local function Asked(p)
    local name, reply = p:match("^([^ ]+) %((.+)%)$")
    if not name then return Mate(p) end
    local uk = Mate(name) and P.Exact(reply)
    return uk and (name .. " (" .. uk .. ")") or nil
end
local function Replied(p)
    local name, reply = p:match("^([^ ]+): (.+)$")
    local uk = name and Mate(name) and P.Exact(reply)
    return uk and (name .. ": " .. uk) or nil
end
local function Missing(s)
    if #s > 600 then return nil end
    if sub(s, 1, 8) == "Shared. " then
        local shared = P.Exact("Shared.")
        local rest = sub(s, 9)
        local done = rest == "" and "" or List(rest, Replied)
        return shared and done and (shared .. " " .. done) or nil
    end
    if sub(s, 1, 13) ~= "Missing for: " then return nil end
    local head = P.Exact("Missing for:")
    local body, grey = sub(s, 14), ""
    local g = find(body, SHARE_GREY, 1, true)
    if g then
        local tl = sub(body, g + #SHARE_GREY)
        if sub(tl, -2) ~= "|r" then return nil end
        tl = sub(tl, 1, -3)
        local done = tl ~= "" and not find(tl, "|", 1, true) and List(tl, Replied)
        if not done then return nil end
        grey, body = SHARE_GREY .. done .. "|r", sub(body, 1, g - 1)
    end
    local parts = head and body ~= "" and List(body, Asked)
    return parts and (head .. " " .. parts .. grey) or nil
end

-- Small joins found by the sweep of 2026-12-04 (each `L[...] ..` in its code glued to a number or another text):
-- a text of ours and a number ("Quest 123", "Bags 3", "Version 6.8.0", "Alchemy 150"); parts joined by " | "
-- ("Bosses | 5", "Buffs | 3 items"), each ours whole or a number; a text of ours and one more in a colour after it
-- ("Rewards <col>(choose one)|r", "Guild Games <col>(3)|r"). One unknown part keeps the whole line English.
local function Numbered(s)
    if #s > 60 then return nil end
    local h, n = s:match("^([^|\n]+) (%d[%d%.]*)$")
    local hk = h and P.Exact(h)
    return hk and (hk .. " " .. n) or nil
end
local function Piped(s)
    if #s > 200 or not find(s, " | ", 1, true) then return nil end
    local out, a, any = {}, 1, false
    while #out < 4 do
        local e = find(s, " | ", a, true)
        local p = sub(s, a, (e or #s + 1) - 1)
        local uk = find(p, "^%d+$") and p or (p ~= "" and not find(p, "|", 1, true) and Atom(p))
        if not uk then return nil end
        any = any or uk ~= p
        out[#out + 1] = uk
        if not e then return #out > 1 and any and table.concat(out, " | ") or nil end
        a = e + 3
    end
    return nil
end
local function Tagged(s)
    if #s > 200 then return nil end
    local h, c, inner = s:match("^([^|]+) (|c%x%x%x%x%x%x%x%x)([^|]+)|r$")
    local hk = h and (Atom(h) or Numbered(h))
    if not hk then return nil end
    local ik = Atom(inner)
    if not ik then
        local x = inner:match("^%((.+)%)$")
        ik = x and (find(x, "^%d+$") and x or Atom(x))
        ik = ik and ("(" .. ik .. ")")
    end
    return ik and (hk .. " " .. c .. ik .. "|r") or nil
end

local Joined = W.Joined
function W.Joined(s)
    return Joined(s) or Member(s) or Barred(s) or Greyed(s) or Titled(s) or Missing(s) or Subtitled(s)
        or Numbered(s) or Piped(s) or Tagged(s) or (find(s, "^|c") and Part(s)) or nil
end
W.Glued = { Part = Part, Titled = Titled, Barred = Barred, Member = Member, Greyed = Greyed, Missing = Missing,
    Subtitled = Subtitled, Numbered = Numbered, Piped = Piped, Tagged = Tagged }
