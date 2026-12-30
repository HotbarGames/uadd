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
--   5-7. an NPC and a title, a whole game name, a "<town>, <zone>" list: names only through the names core
--      (U.NameText: the routes, ClassicUA first; all or nothing; a "not now" never kept).
-- W.Mixed: its detail line whose NPC name is Cyrillic already and its title English (5b below), for Screen.lua.
-- Its free names (a modifier key, a player it follows, what the player typed) are f slots of a template.

local _, ns = ...
local U = UADD
local find, sub, byte = string.find, string.sub, string.byte

ns.SPF = ns.SPF or {}
ns.SORT = ns.SORT or {}

local W = {}
ns.Words = W

local CYR = "[\208-\210]"
local MAXLEN, MAXLINES, MAXCACHE, MAXHEAD, MAXTAIL = 400, 12, 400, 4, 8
local P

-- A `t` slot: a whole text of ours.
local function Ours(x)
    if type(x) ~= "string" or x == "" or #x > 60 then return nil end
    return P.Exact(x) or P.Shapes(x)          -- a distance ("120 yd") is a template of ours; each nest is shorter
end

-- An `n` slot (a place, a dock, an NPC, an item) goes through the names core (UADD/Names.lua: U.NameText, the routes
-- only, ClassicUA first; a "town, zone" list read part by part, all or nothing). One kept table (Names.lua's key).
local NK = { "zone", "npc", "item" }
P = U.Shapes(ns.SPF, ns.SORT, { key = "spf", Line = Ours, names = NK })
W.P = P

local cache, ncache = {}, 0
local MISS = false

local function Key(s) return "Code." .. U.Hash(s) end
W.Key, W.Ours = Key, Ours          -- for Middle.lua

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

-- 2c. A template whose slots are all countdowns ("leaves %s, then %s"): Docks.lua's W.Clocks.
local function Clocks(s)
    local f = W.Clocks
    return f and f(s) or nil
end

local function Whole(s)
    if s == "" then return nil end
    local uk = P.Exact(s)
    if uk then return uk end
    uk = P.Shapes(s)
    if type(uk) == "string" and uk ~= "" then return U.Plural(uk, true) end
    return Keyed(s) or Clocks(s)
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
-- A part the addon capitalised (its dock tooltip: gsub("^%l", string.upper) over a lower-case text of ours): the
-- text with its first letter small again, ours with its first letter capital (U.UpperUk).
local function Capital(one)
    local c = string.byte(one, 1)
    if not c or c < 65 or c > 90 then return nil end
    local uk = Whole(string.lower(sub(one, 1, 1)) .. sub(one, 2))
    if not uk then return nil end
    local n = string.byte(uk, 1)
    local w = (n and n >= 208 and n <= 210) and 2 or 1
    return U.UpperUk(sub(uk, 1, w)) .. sub(uk, w + 1)
end
W.Capital = Capital      -- a whole line it capitalised (a dock's status with no middle dot): Chat.lua, by the pin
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
            local uk = Whole(one) or Capital(one)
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
local WHOLE = { whole = true }                    -- one kept table (Names.lua)
local function Named(s)
    local a, b = find(s, DOT, 1, true)
    if not a or find(s, DOT, b + 1, true) then return nil end
    local name, title = sub(s, 1, a - 1), sub(s, b + 1)
    if name == "" or title == "" or #name > MAXNAME or find(name, "[|%[%(\n]") or find(name, "^%s")
        or find(name, "%s$") then
        return nil
    end
    local t = Whole(title)
    if not t then return nil end
    local n, wait = U.NameText(name, "npc", WHOLE)   -- the names core: the NPC route only, one whole name
    if wait then P.asked = true end               -- only a "not now" is asked again; a miss the core keeps too
    return n and (n .. DASH .. t) or nil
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
    ["Code.ec30decc"] = "zone", ["Code.3a7e2f4a"] = "item",
    ["Code.36ad908c"] = "zone", ["Code.c775f110"] = "zone", ["Code.b73f0c79"] = "zone",
    ["Code.29574c9c"] = "zone", ["Code.5882626e"] = "zone", ["Code.24186e55"] = "zone",
    ["Code.4c82ddd3"] = "zone", ["Code.e1645b58"] = "zone",
}
local function Name(s)
    local kind = NAMES[Key(s)]
    if not kind then return nil end
    local uk, wait = U.NameText(s, kind, WHOLE)   -- the names core: that route only, one whole name
    if wait then P.asked = true end
    return uk
end

-- 6b. "Use <item>", "Cast <spell>": W.Kinded, in Journey.lua (its steps); asked here at run time.

-- 7. A place list as it labels a flight master ("<town>, <zone>", its taxi data; a stop, a row): each part a place
-- name of the routes (U.NameText, the zone route only: lesson 49 again, no other sense), all or nothing. Only a text
-- with ", " and no digit, so no other line of its asks a route.
local PLACE = "zone"
local function Places(s)
    if not find(s, ", ", 1, true) or find(s, "%d") then return nil end
    local uk, wait = U.NameText(s, PLACE)
    if wait then P.asked = true end
    return uk
end

-- 8-9. A duration the game formats itself ("Last seen 10 |4Day:Days; ago") and a slot in the middle of a template: Middle.lua.

local function Look(s)
    local uk = Name(s)
    if uk ~= nil then return uk end
    local hit
    if W.Kinded then uk, hit = W.Kinded(s) end
    if hit then return uk end
    uk = Whole(s)
    if uk == nil and find(s, "\n", 1, true) then uk = Lines(s) end
    if uk == nil and find(s, DOT, 1, true) then uk = Glued(s) or Named(s) end
    if uk == nil and find(s, "|4", 1, true) then uk = W.Age(s) end
    if uk == nil then uk = W.Mid(s) end
    if uk == nil then uk = Places(s) or W.Docked(s) end      -- a step to a dock or "your corpse": Docks.lua
    return uk
end

-- fn(s) through the cache: an answer or a miss with no route asked is kept; a route's miss or wait is asked again.
local function Run(s, fn)
    P.asked = false
    local hit = cache[s]
    if hit ~= nil then return hit or nil end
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
    -- A template of ours with its one slot at the end ("<a few words> %s": a dock pin's place, a ride's title): its
    -- first 1..MAXHEAD words and "%s", a hash each, plain find (lesson 22). The dock's timetable line (a middle
    -- dot, 4 above). Then kept by text (Chat.lua: TipLines memo, lesson 53).
    local at = 1
    for _ = 1, MAXHEAD do
        local a = find(s, " ", at, true)
        if not a then break end
        if ns.SPF[Key(sub(s, 1, a) .. "%s")] ~= nil then return true end
        at = a + 1
    end
    if find(s, DOT, 1, true) then return true end
    -- A slot in the middle ("Or choose %s in the journey tracker menu.", "Last seen %s ago"): a head of 1..MAXHEAD words
    -- and a tail of up to MAXTAIL words from the end, a hash each pair (a line of up to 100 bytes; its colour code off).
    if W.Middle(s, function(k) return ns.SPF[k] ~= nil end) then return true end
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
function W.Waited() return P.asked == true end    -- the last answer was a "not now" (Chat.lua: its tooltip asks again)
