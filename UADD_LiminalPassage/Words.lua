-- UADD - Liminal Passage: our Ukrainian for one whole English text of Liminal Passage. data/text*.lua knows ours by the hash of
-- each text (T, in ns.LIM) and what each slot of a template holds (S, in ns.SORT: v value, f free name, n game name,
-- t our text). No English of Liminal Passage is stored here.
-- A text is tried, in order:
--   1. whole (U.Shapes' Exact);
--   2. as a template with its slots filled (U.Shapes: values, dates, links, names through UALL Forever or ClassicUA),
--      then the plural marks {one|few|many} after its last number (U.Plural);
--   3. a text of several lines: each line as above, a link (a web address) kept, a faction or a zone alone through
--      the name routes; one line with English words left: the whole text stays English.
-- Lines the addon glues from pieces are whole rows of ours (tools/lim_source.py GLUED), found by their slots' shape:
--   * the /who search (`z-"Name" 1-60`) kept as it was sent (f), the count before it, the zone in [ ] (n);
--   * a name inside a sentence (a player's: f; a zone, a recorded spot, a stop: n), from a capital letter after a
--     space up to a full stop;
--   * the faction chip: the player's faction (a route) or our "Unknown", before " + ".
-- Game names come only from the routes (U.NameText: ClassicUA first, then UALL Forever, lessons 9, 20); one name no
-- source knows keeps the whole line English (lessons 6, 7).
-- Anything else: nil, the English stays (no half lines, lesson 27).

local _, ns = ...
local U = UADD
local find, sub = string.find, string.sub

ns.LIM = ns.LIM or {}
ns.SORT = ns.SORT or {}

local W = {}
ns.Words = W

local CYR = "[\208-\210]"
local MAXLEN, MAXLINES, MAXCACHE = 400, 12, 400
local P

-- A `t` slot: a whole text of ours.
local function Ours(x)
    if type(x) ~= "string" or x == "" or #x > 60 then return nil end
    return P.Exact(x)
end

-- Game-name kinds (Names.lua): a zone, a subzone or a stop (an NPC, a city); a faction (the game's word).
local PLACES, FACTION = { "zone", "npc" }, { "text" }
W.PLACES, W.FACTION = PLACES, FACTION

P = U.Shapes(ns.LIM, ns.SORT, { key = "lim", Line = Ours, names = PLACES })
W.P = P

local cache, ncache = {}, 0
local MISS = false

local function Key(s) return "Code." .. U.Hash(s) end

-- A game name from the routes, or nil; "not now" marks the line as asked (never cached, lesson 34).
local function Name(x, kinds)
    if type(U.NameText) ~= "function" then return nil end
    local uk, wait = U.NameText(x, kinds)
    if wait then P.asked = true end
    return type(uk) == "string" and uk ~= "" and uk or nil
end
local function Place(x) return Name(x, PLACES) end
-- A faction: one capital word (the game's token), never our word for something else.
local function Faction(x)
    if not find(x, "^%u%l+$") then return nil end
    return Name(x, FACTION)
end

local function Filled(uk)
    if type(uk) == "string" and uk ~= "" then return U.Plural(uk, true) end
    return nil
end

-- The /who search as sent: an optional z-, a quoted term, an optional level range. Kept as it is (f); the count
-- before it is a value, the zone in [ ] after it a game name (lesson 7: one slot, one name).
local function Query(s)
    local q1 = find(s, '"', 1, true)
    local q2 = q1 and find(s, '"', q1 + 1, true)
    if not q2 then return nil end
    local a = (q1 > 2 and sub(s, q1 - 2, q1 - 1) == "z-") and q1 - 2 or q1
    local _, e = find(s, "^ %d+%-%d+", q2 + 1)
    local b = e or q2
    local slots = { { a = a, b = b, en = sub(s, a, b), kind = "piece", uk = sub(s, a, b) } }
    local _, ne = find(s, "^%d+")
    if ne and ne < a - 1 then slots[#slots + 1] = { a = 1, b = ne, en = sub(s, 1, ne) } end
    local o = find(s, " [", b + 1, true)
    local c = o and find(s, "]", o + 2, true)
    if c and c > o + 2 then
        slots[#slots + 1] = { a = o + 2, b = c - 1, en = sub(s, o + 2, c - 1), kind = "piece", get = Place }
    end
    return Filled(P.Fill(s, slots))
end

-- A name inside a sentence: from a capital letter after a space to the character before a full stop. Its letter
-- (f or n) says how it is read; a few starts and ends only (lesson 22: no pattern run over the whole line twice).
local MAXSTARTS, MAXENDS = 12, 4
local function Inside(s)
    local starts, ends, i = {}, {}, 1
    while #starts < MAXSTARTS do
        local p = find(s, " %u", i)
        if not p then break end
        starts[#starts + 1], i = p + 1, p + 1
    end
    i = 1
    while #ends < MAXENDS do
        local p = find(s, ".", i, true)
        if not p then break end
        ends[#ends + 1], i = p - 1, p + 1
    end
    for _, b in ipairs(ends) do
        for _, a in ipairs(starts) do
            if a <= b then
                local uk = P.Fill(s, { { a = a, b = b, en = sub(s, a, b) } })
                if uk then return Filled(uk) end
            end
        end
    end
    return nil
end

-- The faction chip: the faction (a route) or our word for none, then " + " and our word.
local function Chip(s)
    local p = find(s, " + ", 1, true)
    if not p or p < 2 then return nil end
    local get = function(x) return Faction(x) or P.Exact(x) end
    return Filled(P.Fill(s, { { a = 1, b = p - 1, en = sub(s, 1, p - 1), kind = "piece", get = get } }))
end

local function Whole(s)
    if s == "" then return nil end
    local uk = P.Exact(s)
    if uk then return uk end
    uk = Filled(P.Shapes(s))
    if uk then return uk end
    if find(s, '"', 1, true) then
        uk = Query(s)
        if uk then return uk end
    end
    if find(s, " + ", 1, true) then
        uk = Chip(s)
        if uk then return uk end
    end
    if find(s, ".", 1, true) and find(s, " %u") then return Inside(s) end
    return nil
end

-- One line of several: ours, a web address (kept), or a faction or a zone alone (a route).
local function OneLine(one)
    if find(one, "^https?://%S+$") then return one end
    return Whole(one) or Faction(one) or Place(one)
end

-- 3. Several lines: each one ours, or one with no words at all.
local function Lines(s)
    local out, n, any, pos = {}, 0, false, 1
    while pos <= #s + 1 do
        local e = find(s, "\n", pos, true) or (#s + 1)
        local one = sub(s, pos, e - 1)
        n = n + 1
        if n > MAXLINES then return nil end
        if not find(one, "%a") then
            out[n] = one
        else
            local uk = OneLine(one)
            if not uk then return nil end
            out[n], any = uk, true
        end
        pos = e + 1
    end
    return any and table.concat(out, "\n") or nil
end

local function Look(s)
    local uk = Whole(s)
    if uk == nil and find(s, "\n", 1, true) then uk = Lines(s) end
    return uk
end

-- Our Ukrainian for one whole English text, or nil. W.Waited() after it: true when a name route said "not now" (no
-- answer yet: the caller must not keep this nil, lesson 34).
local waited = false
function W.Translate(en)
    waited = false
    local s = U.Plain(en)
    if not s or s == "" or #s > MAXLEN or find(s, CYR) or not find(s, "%a") then return nil end
    local hit = cache[s]
    if hit ~= nil then return hit or nil end
    P.asked = false
    local ok, uk = pcall(Look, s)
    if not ok then
        pcall(U.ReportError, tostring(uk))
        if U.Fault then pcall(U.Fault, "lim", tostring(uk)) end
        return nil
    end
    if type(uk) ~= "string" or uk == "" or uk == s then uk = nil end
    if uk or not P.asked then                     -- a game name not known yet: asked again later, never kept
        if ncache >= MAXCACHE then cache, ncache = {}, 0 end
        cache[s], ncache = uk or MISS, ncache + 1
    end
    waited = uk == nil and P.asked == true
    return uk
end

-- A game name alone (a zone, a town, an inn, a stop) through the routes only (ClassicUA, then UALL Forever: lessons
-- 9, 34), or nil (English); W.Waited() after it: "not now" (not kept). The routes keep their answers (U.NameText).
function W.Named(en)
    waited = false
    if type(U.NameText) ~= "function" then return nil end
    local uk, wait = U.NameText(en, PLACES, { whole = true })
    if wait then waited = true return nil end
    return type(uk) == "string" and uk ~= "" and uk ~= en and uk or nil
end
-- The last Translate or Named waited for a name (U.TipLines asks it again later).
function W.Waited() return waited end

-- Cheap (lesson 12): may this tooltip line of the game be ours? A whole-text hash only: no fill, no cache growth.
function W.Maybe(en)
    local s = U.Plain(en)
    if not s or s == "" or #s > MAXLEN or find(s, CYR) then return false end
    return ns.LIM[Key(s)] ~= nil
end

-- A field the game formats itself (a popup's text with its %s): our template as it is, only when each slot is a
-- value or a free name and it has no plural mark.
function W.Field(en)
    local s = U.Plain(en)
    if not s or s == "" or #s > MAXLEN or find(s, CYR) then return nil end
    local k = Key(s)
    local uk, sorts = ns.LIM[k], ns.SORT[k]
    if type(uk) ~= "string" then return nil end
    if sorts == nil then return W.Translate(s) end
    if type(sorts) ~= "string" or find(sorts, "[^vf]") or find(uk, "{", 1, true) then return nil end
    return uk
end

function W.Forget()
    cache, ncache = {}, 0
    pcall(P.Forget)
end
function W.CacheSize() return ncache end
