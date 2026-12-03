-- UADD - Shortest Path Forever: our Ukrainian for one whole English text of Shortest Path Forever. data/text*.lua knows ours by the hash of
-- each text (T, in ns.SPF) and what each slot of a template holds (S, in ns.SORT: v value, f free name, n game name,
-- t our text). No English of Shortest Path Forever is stored here.
-- A text is tried, in order:
--   1. whole (U.Shapes' Exact);
--   2. as a template with its slots filled (U.Shapes: values, dates, links, names through UALL Forever or ClassicUA),
--      then the plural marks {one|few|many} after its last number (U.Plural);
--   3. a text of several lines: each line as above; one line with English words left: the whole text stays English.
-- Anything else: nil, the English stays (no half lines, lesson 27).
--   4. a line it glues with a middle dot: each part as above, ours joined with " — " (lesson 51); one part left: English.
-- W.Mixed: its detail line whose NPC name is Cyrillic already and its title English (5b below), for Screen.lua.
-- Its free names (a modifier key, a player it follows, what the player typed) are f slots of a template.

local _, ns = ...
local U = UADD
local find, sub = string.find, string.sub

ns.SPF = ns.SPF or {}
ns.SORT = ns.SORT or {}

local W = {}
ns.Words = W

local CYR = "[\208-\210]"
local MAXLEN, MAXLINES, MAXCACHE = 400, 12, 400
local P

-- A `t` slot: a whole text of ours.
local function Ours(x)
    if type(x) ~= "string" or x == "" or #x > 60 then return nil end
    return P.Exact(x) or P.Shapes(x)          -- a distance ("120 yd") is a template of ours; each nest is shorter
end

P = U.Shapes(ns.SPF, ns.SORT, { key = "spf", Line = Ours })
W.P = P

local cache, ncache = {}, 0
local MISS = false

local function Key(s) return "Code." .. U.Hash(s) end

-- 2b. A line that starts with a key name and a hyphen ("Shift-click to plan a journey here"): the template is
-- "%s-click ..." with one f slot at its start, which the shape tries never cut out (no space, no number). The key is one
-- word, kept as it is; the template must be ours, with its one slot marked f.
local KEYS = { Shift = true, Ctrl = true, Alt = true }
local function Keyed(s)
    local key, rest = string.match(s, "^(%a+)(%-.+)$")
    if not key or not KEYS[key] then return nil end
    local k = Key("%s" .. rest)
    local uk = ns.SPF[k]
    if type(uk) ~= "string" or ns.SORT[k] ~= "f" or find(uk, "{", 1, true) or not P.OneName(key) then return nil end
    local a, b = find(uk, "%s", 1, true)
    if not a or find(uk, "%s", b + 1, true) then return nil end
    return sub(uk, 1, a - 1) .. key .. sub(uk, b + 1)
end

local function Whole(s)
    if s == "" then return nil end
    local uk = P.Exact(s)
    if uk then return uk end
    uk = P.Shapes(s)
    if type(uk) == "string" and uk ~= "" then return U.Plural(uk, true) end
    return Keyed(s)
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
            local uk = Whole(one)
            if not uk then return nil end
            out[n], any = uk, true
        end
        pos = e + 1
    end
    return any and table.concat(out, "\n") or nil
end

-- 4. A line it glues with a middle dot (its "%s, middle dot, %s" template: a timetable state and its countdown, a route's time and distance):
-- each part ours, or one with no letters (a clock); then ours joined with " — " (lesson 51: our file has no middle dot).
-- One part with English left: the whole line stays English (lesson 6).
local DOT, DASH, MAXPARTS = " \194\183 ", " \226\128\148 ", 4
local function Glued(s)
    local out, n, any, pos = {}, 0, false, 1
    while pos <= #s + 1 do
        local a, b = find(s, DOT, pos, true)
        local one = sub(s, pos, (a or (#s + 1)) - 1)
        n = n + 1
        if n > MAXPARTS or one == "" then return nil end
        if not find(one, "%a") then
            out[n] = one
        else
            local uk = Whole(one)
            if not uk then return nil end
            out[n], any = uk, true
        end
        if not a then break end
        pos = b + 1
    end
    return (any and n > 1) and table.concat(out, DASH) or nil
end

-- 5. "<NPC name>, middle dot, <title>" (a Nearby services row's detail, sort "nt"): the name only through the NPC
-- route (ClassicUA first, then UALL Forever; lessons 9, 20, 25), the title only a whole text of ours (its service
-- words are the glossary's npc.* words, UALL Forever's: lesson 17; no route is asked for a title, lesson 49 again:
-- the UI-text route gives words in other senses). Both, joined with " — " (lesson 51), or the whole line English
-- (lesson 6). A name answer with Latin left is no answer; every ask may be a "wait", so it is never kept (lesson 34).
local MAXNAME = 60
local function Named(s)
    local a, b = find(s, DOT, 1, true)
    if not a or find(s, DOT, b + 1, true) then return nil end
    local name, title = sub(s, 1, a - 1), sub(s, b + 1)
    if name == "" or title == "" or #name > MAXNAME or find(name, "[|%[%(\n]") or find(name, "^%s")
        or find(name, "%s$") then
        return nil
    end
    local t = Whole(title)
    local route = t and U.UALL and U.UALL.Npc
    if type(route) ~= "function" then return nil end
    P.asked = true
    local ok, n = pcall(route, name)
    if not ok or type(n) ~= "string" or not find(n, CYR) or find(n, "%a") then return nil end
    return n .. DASH .. t
end

-- 5b. The same line with its name in Cyrillic already: UADD_Questie writes Ukrainian NPC names into the Questie
-- database the addon reads, so a row can hold «<Ukrainian name>, middle dot, <English title>», a half line the walker
-- leaves alone (it never touches Cyrillic). The name is kept as it is (a name with Latin or marks in it: no), the title
-- only a whole text of ours; then name — title. Title not ours: nil, the line stays as the addon drew it (its English
-- name is UADD_Questie's to give back, on its hold key and off).
local function Half(s)
    local a, b = find(s, DOT, 1, true)
    if not a or find(s, DOT, b + 1, true) then return nil end
    local name, title = sub(s, 1, a - 1), sub(s, b + 1)
    if name == "" or #name > MAXNAME or not find(name, CYR) or find(name, "[%a|%[%(\n]") or find(name, "^%s")
        or find(name, "%s$") then
        return nil
    end
    if title == "" or find(title, CYR) or not find(title, "%a") then return nil end
    local t = Whole(title)
    return t and (name .. DASH .. t) or nil
end

-- 6. A text that is one game name as a whole (lessons 9, 20, 34): never ours in data (its review UA is empty), only
-- the route's answer: ClassicUA first, then UALL Forever (UADD.UALL). Key -> route: the tram's header (zone), the
-- hearth pin's title (item 6948), the six capitals of its mage-portal checkboxes (zone), the two continents of
-- its flight sync (zone; shown only, FlightSync keys them by map number, lesson 14). An answer with Latin left is
-- no answer; a miss may be an answer later (ClassicUA loads late), so it is never kept.
local NAMES = {
    ["Code.ec30decc"] = "Zone", ["Code.3a7e2f4a"] = "Item",
    ["Code.36ad908c"] = "Zone", ["Code.c775f110"] = "Zone", ["Code.b73f0c79"] = "Zone",
    ["Code.29574c9c"] = "Zone", ["Code.5882626e"] = "Zone", ["Code.24186e55"] = "Zone",
    ["Code.4c82ddd3"] = "Zone", ["Code.e1645b58"] = "Zone",
}
local function Name(s)
    local kind = NAMES[Key(s)]
    if not kind then return nil end
    P.asked = true
    local UALL = U.UALL
    local route = UALL and (kind == "Item" and UALL.Item or UALL.Zone)
    if type(route) ~= "function" then return nil end
    local ok, uk = pcall(route, s)
    if not ok or type(uk) ~= "string" or not find(uk, CYR) or find(uk, "%a") then return nil end
    return uk
end

local function Look(s)
    local uk = Name(s)
    if uk ~= nil then return uk end
    uk = Whole(s)
    if uk == nil and find(s, "\n", 1, true) then uk = Lines(s) end
    if uk == nil and find(s, DOT, 1, true) then uk = Glued(s) or Named(s) end
    return uk
end

-- fn(s) through the cache: an answer or a miss with no route asked is kept; a route's miss or wait is asked again.
local function Run(s, fn)
    local hit = cache[s]
    if hit ~= nil then return hit or nil end
    P.asked = false
    local ok, uk = pcall(fn, s)
    if not ok then
        pcall(U.ReportError, tostring(uk))
        if U.Fault then pcall(U.Fault, "spf", tostring(uk)) end
        return nil
    end
    if type(uk) ~= "string" or uk == "" or uk == s then uk = nil end
    if uk or not P.asked then                     -- a game name not known yet: asked again later, never kept
        if ncache >= MAXCACHE then cache, ncache = {}, 0 end
        cache[s], ncache = uk or MISS, ncache + 1
    end
    if uk == nil and P.asked then return nil, false end   -- a "wait" or a miss of a route: the walker asks again
    return uk
end

-- Our Ukrainian for one whole English text, or nil.
function W.Translate(en)
    local s = U.Plain(en)
    if not s or s == "" or #s > MAXLEN or find(s, CYR) or not find(s, "%a") then return nil end
    return Run(s, Look)
end

-- Its detail line with a Cyrillic name and an English title (5b): whole Ukrainian, or nil (left as it is).
function W.Mixed(en)
    local s = U.Plain(en)
    if not s or s == "" or #s > MAXLEN or not find(s, DOT, 1, true) or not find(s, CYR) then return nil end
    return (Run(s, Half))
end

-- Cheap (lesson 12): may this tooltip line of the game be ours? A whole-text hash only: no fill, no cache growth.
function W.Maybe(en)
    local s = U.Plain(en)
    if not s or s == "" or #s > MAXLEN or find(s, CYR) then return false end
    if ns.SPF[Key(s)] ~= nil then return true end
    -- A key-name line the addon fills ("<key>-click to plan ..."): the text is the template with a key in its slot, so no
    -- hash of the whole (Keyed, 2b above).
    return Keyed(s) ~= nil     -- one hash, no cache, no Shapes (lesson 12: other code's lines leave the cache alone)
end

-- A field the game formats itself (a popup's text with its %s): our template as it is, only when each slot is a
-- value or a free name and it has no plural mark.
function W.Field(en)
    local s = U.Plain(en)
    if not s or s == "" or #s > MAXLEN or find(s, CYR) then return nil end
    local k = Key(s)
    local uk, sorts = ns.SPF[k], ns.SORT[k]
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
