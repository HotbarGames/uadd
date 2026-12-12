-- UADD - AtlasLoot Forever: our Ukrainian for one whole English text of AtlasLoot Forever. data/text*.lua knows ours by the hash of
-- each text (T, in ns.ALF) and what each slot of a template holds (S, in ns.SORT: v value, f free name, n game name,
-- t our text). No English of AtlasLoot Forever is stored here.
-- A text is tried, in order:
--   1. whole (U.Shapes' Exact);
--   2. as a template with its slots filled (U.Shapes: values, dates, links, names through UALL Forever or ClassicUA),
--      then the plural marks {one|few|many} after its last number (U.Plural);
--   3. a text of several lines: each line as above; one line with English words left: the whole text stays English;
--   4. a loot page title glued from its parts (Page, tried before 3.);
--   5. a line that starts with an icon (Icon); 6. a line of colour runs and plain parts, each part ours (Colour).
-- A game name of its own data (a boss, an NPC, an instance, a faction, an item, a class: ns.GAME by the hash of the
-- text, its kinds for U.NameText) is never ours: only UALL Forever or ClassicUA give it (lessons 9, 20, 25, 40); no
-- source, English. Templates of the data: each slot filled, or the whole line stays English (lessons 6, 7, 27); a game
-- name in a slot (`n`) goes to the same routes. The page title, glued with no words ("<name> (<difficulty>) [1/3]"),
-- has no row: 4. below reads its parts.
-- Anything else: nil, the English stays (no half lines, lesson 27).

local _, ns = ...
local U = UADD
local find, sub, match = string.find, string.sub, string.match

ns.ALF = ns.ALF or {}
ns.SORT = ns.SORT or {}
-- Made by tools/make_alf_text.py beside the text (agent G's contract): "Code.<hash>" -> U.NameText kinds ("npc",
-- "zone", "item", "text" or a list of them, tried in order). No English in it. Missing: no game names, all English.
ns.GAME = ns.GAME or {}
local NAMES = { "zone", "npc", "text" }      -- a template's `n` slot: an instance, a boss, else any game word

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

P = U.Shapes(ns.ALF, ns.SORT, { key = "alf", Line = Ours, names = NAMES })
W.P = P

local cache, ncache = {}, 0
local MISS = false

local function Key(s) return "Code." .. U.Hash(s) end

-- A game name of its data: the routes only, all of it or nothing; "not now" is never kept (P.asked).
local function Game(s)
    local kinds = ns.GAME[Key(s)]
    if kinds == nil or not U.NameText then return nil end
    local uk, wait = U.NameText(s, kinds, { whole = true })
    if wait then P.asked = true end
    return uk
end

local function Whole(s)
    if s == "" then return nil end
    local uk = P.Exact(s) or Game(s)
    if uk then return uk end
    uk = P.Shapes(s)
    if type(uk) == "string" and uk ~= "" then return U.Plural(uk, true) end
    return nil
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

-- 4. The loot page's title, glued in code with no words of its own: "<page> (<difficulty>) [1/5]", "<page> [1/5]" or
-- "<page> (<difficulty>)". The page (a boss, an instance or ours) and the difficulty each ours or a game name from the
-- routes; one of them unknown: nil, the whole title stays English (lessons 6, 27). Plain finds only (lesson 22).
local function Last(s, mark)                      -- where `mark` last starts in s, or nil
    local at, i = nil, 1
    while true do
        local p = find(s, mark, i, true)
        if not p then return at end
        at, i = p, p + 1
    end
end
local function Part(x)
    if x == "" or find(x, CYR) then return nil end
    return P.Exact(x) or Game(x)
end
local function Page(s)
    local head, tail = s, ""
    if sub(s, -1) == "]" then
        local b = Last(s, " [")
        if not b or not find(sub(s, b), "^ %[%d+/%d+%]$") then return nil end
        head, tail = sub(s, 1, b - 1), sub(s, b)
    end
    local diff
    if sub(head, -1) == ")" then
        local o = Last(head, " (")
        if o and o > 1 then head, diff = sub(head, 1, o - 1), sub(head, o + 2, -2) end
    end
    if not diff and tail == "" then return nil end
    local name = Part(head)
    if not name then return nil end
    if diff then
        local d = Part(diff)
        if not d then return nil end
        name = name .. " (" .. d .. ")"
    end
    return name .. tail
end

-- 5. A line that starts with an icon (AtlasBIStooltips' spec line: icon, spec, its note, glued with spaces): the
-- icon kept, the rest ours whole with its edge spaces, or nil.
local function Icon(s)
    local _, b = find(s, "^|T[^|]*|t")
    if not b or b >= #s then return nil end
    local rest = sub(s, b + 1)
    local l, r = find(rest, "^ *"), select(2, find(rest, "^ *"))
    local e = find(rest, " *$")
    local core = sub(rest, r + 1, e - 1)
    if core == "" or not find(core, "%a") then return nil end
    local uk = Whole(core)
    if not uk then return nil end
    return sub(s, 1, b) .. sub(rest, l, r) .. uk .. sub(rest, e)
end

-- 6. A line glued from colour runs and plain text (its minimap tip: "|cff00FF00<name>|r", "|cFFCFCFCF<click>:|r <what>"):
-- each run and each plain part ours whole, its edge spaces and an end colon kept; one unknown part: nil, the whole line
-- English (lessons 6, 27). Spans: a list of {from, to} of the texts between the codes; nil when the line holds any
-- other escape (a link, an icon). Plain finds only (lesson 22).
local function Spans(s)
    local out, pos, n = {}, 1, #s
    while pos <= n do
        local a = find(s, "|", pos, true)
        if not a then out[#out + 1] = { pos, n } break end
        if a > pos then out[#out + 1] = { pos, a - 1 } end
        local c = sub(s, a + 1, a + 1)
        if c == "c" and find(sub(s, a + 2, a + 9), "^%x%x%x%x%x%x%x%x$") then pos = a + 10
        elseif c == "r" then pos = a + 2
        else return nil end
    end
    return out
end
local function Edges(t)                           -- t's start and end past edge spaces and one end colon
    local i, j = 1, #t
    while i <= j and sub(t, i, i) == " " do i = i + 1 end
    while j >= i and sub(t, j, j) == " " do j = j - 1 end
    local colon = j > i and sub(t, j, j) == ":"
    return i, j, colon
end
local function PartOf(t, ask)                     -- ask(core) for t's core, the colon in it, else without it
    local i, j, colon = Edges(t)
    if i > j then return t end
    local uk = ask(sub(t, i, j))
    if not uk and colon then
        uk = ask(sub(t, i, j - 1))
        if uk then uk = uk .. ":" end
    end
    if not uk then return nil end
    return sub(t, 1, i - 1) .. uk .. sub(t, j + 1)
end
local function Colour(s)
    local spans = Spans(s)
    if not spans or #spans < 1 then return nil end
    local out, at, any = {}, 1, false
    for _, sp in ipairs(spans) do
        local t = sub(s, sp[1], sp[2])
        out[#out + 1] = sub(s, at, sp[1] - 1)
        if find(t, "%a") then
            local uk = PartOf(t, function(x) if find(x, CYR) then return nil end return Whole(x) end)
            if not uk then return nil end
            t, any = uk, true
        end
        out[#out + 1] = t
        at = sp[2] + 1
    end
    out[#out + 1] = sub(s, at)
    return any and table.concat(out) or nil
end

local function Look(s)
    local uk = Whole(s)
    local last = sub(s, -1)
    if uk == nil and (last == "]" or last == ")") then uk = Page(s) end
    if uk == nil and sub(s, 1, 2) == "|T" then uk = Icon(s) end
    if uk == nil and find(s, "|c", 1, true) and not find(s, "\n", 1, true) then uk = Colour(s) end
    if uk == nil and find(s, "\n", 1, true) then uk = Lines(s) end
    return uk
end

-- Our Ukrainian for one whole English text, or nil.
function W.Translate(en)
    P.asked = false                               -- W.Waited answers for this call only
    local s = U.Plain(en)
    if not s or s == "" or #s > MAXLEN or find(s, CYR) or not find(s, "%a") then return nil end
    local hit = cache[s]
    if hit ~= nil then return hit or nil end
    local ok, uk = pcall(Look, s)
    if not ok then
        pcall(U.ReportError, tostring(uk))
        if U.Fault then pcall(U.Fault, "alf", tostring(uk)) end
        return nil
    end
    if type(uk) ~= "string" or uk == "" or uk == s then uk = nil end
    if uk or not P.asked then                     -- a game name not known yet: asked again later, never kept
        if ncache >= MAXCACHE then cache, ncache = {}, 0 end
        cache[s], ncache = uk or MISS, ncache + 1
    end
    return uk
end

-- Cheap (lesson 12): may this tooltip line of the game be ours? Hashes only, no fill, no cache growth: the whole text;
-- after a leading icon, the rest without its edge spaces (the BiS spec line); the text with its first colour run as
-- one %s (the BiS header with its phase word; lesson 56: the gate lets this shape in).
local function Has(k) return ns.ALF[k] ~= nil or ns.GAME[k] ~= nil end
function W.Maybe(en)
    local s = U.Plain(en)
    if not s or s == "" or #s > MAXLEN or find(s, CYR) then return false end
    if Has(Key(s)) then return true end
    local _, b = find(s, "^|T[^|]*|t")
    if b then
        local core = match(sub(s, b + 1), "^ *(.-) *$")
        return core ~= "" and Has(Key(core))
    end
    local a = find(s, "|c", 1, true)
    local r = a and find(s, "|r", a + 2, true)
    if r == nil then return false end
    if Has(Key(sub(s, 1, a - 1) .. "%s" .. sub(s, r + 2))) then return true end
    -- 6.: each part with letters between its colour codes a row (the minimap tip); at most a few hashes
    local spans = Spans(s)
    if not spans or #spans > 6 then return false end
    local any = false
    for _, sp in ipairs(spans) do
        local t = sub(s, sp[1], sp[2])
        if find(t, "%a") then
            if not PartOf(t, function(x) return Has(Key(x)) and x or nil end) then return false end
            any = true
        end
    end
    return any
end

-- A field the game formats itself (a popup's text with its %s): our template as it is, only when each slot is a
-- value or a free name and it has no plural mark.
function W.Field(en)
    local s = U.Plain(en)
    if not s or s == "" or #s > MAXLEN or find(s, CYR) then return nil end
    local k = Key(s)
    local uk, sorts = ns.ALF[k], ns.SORT[k]
    if type(uk) ~= "string" then return nil end
    if sorts == nil then return W.Translate(s) end
    if type(sorts) ~= "string" or find(sorts, "[^vf]") or find(uk, "{", 1, true) then return nil end
    return uk
end

-- The last W.Translate gave nil because a game name was "not now" (U.TipWait asks that line again later).
function W.Waited() return P.asked == true end

function W.Forget()
    cache, ncache = {}, 0
    pcall(P.Forget)
end
function W.CacheSize() return ncache end
