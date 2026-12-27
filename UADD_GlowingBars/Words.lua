-- UADD - Glowing Bars: our Ukrainian for one whole English text of Glowing Bars. data/text*.lua knows ours by the hash of
-- each text (T, in ns.GB) and what each slot of a template holds (S, in ns.SORT: v value, f free name, n game name,
-- t our text). No English of Glowing Bars is stored here.
-- A text is tried, in order:
--   1. whole (U.Shapes' Exact);
--   2. as a template with its slots filled (U.Shapes: values, dates, links, names through UALL Forever or ClassicUA),
--      then the plural marks {one|few|many} after its last number (U.Plural);
--   3. a text of several lines: each line as above; one line with English words left: the whole text stays English.
--   4. a line it glues from its own texts (a hint of two texts, a Help line): Glued.lua, part by part.
-- Anything else: nil, the English stays (no half lines, lesson 27).
-- Its on-screen messages (a type word, ": " and a game name) are read in NoticeRead.lua, which asks this file for each
-- piece.

local _, ns = ...
local U = UADD
local find, sub = string.find, string.sub

ns.GB = ns.GB or {}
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

-- An `n` slot (its notices' NOTICE_NOT_ON_BAR / NOTICE_PARTY / NOTICE_PARTY_COUNT: a buff, a spell or an item) is
-- asked through the name routes: ClassicUA first, then UALL Forever (lessons 9, 20, 25); none: the line stays English.
-- "span" (below) runs before core's last try.
local ORDER = { "base", "runs", "cuts", "quotes", "parens", "prefix", "tail", "span", "loose" }
P = U.Shapes(ns.GB, ns.SORT, { key = "gb", Line = Ours, names = { "spell", "item" }, order = ORDER })
W.P = P

-- "span": a slot of a few words at the start or in the middle, the numbers outside it as slots ("<condition> below
-- 30%", "Reset the <tab> tab ...", "<spell> missing on 7 members"); or a slot at the start and one at the end
-- after a colon ("<spell> missing on: <players>"). Core's tries take one text slot at an end only, beside numbers
-- before it. Misses are kept by core (P.Shapes), so a line is tried once.
-- An end slot may be the addon's list of players joined ", " (UnitName: one word each, no realm): each one a free
-- name with no space, else the line stays English.
local MAXSPAN, MAXTOKENS, MAXLIST = 5, 16, 8
local InCode, Base, With, FillWith, OneName = P.InCode, P.Base, P.With, P.FillWith, P.OneName
local unpack = unpack or table.unpack

local function Resolve(d)
    local r = P.Resolver(d)
    return function(letter, sl)
        if sl.list and letter == "f" then
            local n, bad = 0, false
            for one in string.gmatch(sl.en .. ", ", "(.-), ") do
                n = n + 1
                if n > MAXLIST or find(one, " ", 1, true) or not OneName(one) then bad = true break end
            end
            return not bad and sl.en or nil
        end
        return r(letter, sl)
    end
end

local function Span(s, d, c)
    local codes, toks, i = c.codes, {}, 1
    while true do
        local a, b = find(s, "%S+", i)
        if not a then break end
        if #toks >= MAXTOKENS then return nil end
        local e = b
        while e >= a and find(sub(s, e, e), "[%.,:;!?%%]") do e = e - 1 end
        toks[#toks + 1] = { a, e, sub(s, b, b) == ":" }
        i = b + 1
    end
    local R = Resolve(d)
    local function Try(slots, skip) return FillWith(s, With(Base(s, codes, skip), unpack(slots)), R) end
    local function Slot(a, b, list)
        if b < a or InCode(codes, a, b) or not find(sub(s, a, b), "%a") then return nil end
        return { a = a, b = b, en = sub(s, a, b), list = list }
    end
    for x = 1, #toks do
        for y = x, math.min(x + MAXSPAN - 1, #toks) do
            local one = Slot(toks[x][1], toks[y][2])
            local uk = one and Try({ one }, { { one.a, one.b } })
            if uk then return uk end
            if x == 1 and one then
                for z = y + 1, #toks do                  -- the end slot after a colon ("... on: <players>")
                    local two = toks[z - 1][3] and Slot(toks[z][1], #s, true)
                    uk = two and Try({ one, two }, { { one.a, one.b }, { two.a, two.b } })
                    if uk then return uk end
                end
            end
        end
    end
end
P.TRIES.span = Span

local cache, ncache = {}, 0
local MISS = false
local waited = false                              -- the last Translate's own answer: a game name said "not now"

local function Key(s) return "Code." .. U.Hash(s) end

local function Whole(s)
    if s == "" then return nil end
    local uk = P.Exact(s)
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

local function Asked() P.asked = true end
local function Look(s)
    local uk = Whole(s)
    if uk == nil and find(s, "\n", 1, true) then uk = Lines(s) end
    if uk == nil then uk = ns.Glued.Read(s, P.Exact, Whole, Asked) end
    return uk
end

-- Our Ukrainian for one whole English text, or nil. W.Waited(): this call's nil was a game name's "not now".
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
        if U.Fault then pcall(U.Fault, "gb", tostring(uk)) end
        return nil
    end
    if type(uk) ~= "string" or uk == "" or uk == s then uk = nil end
    waited = uk == nil and P.asked == true
    if uk or not P.asked then                     -- a game name not known yet: asked again later, never kept
        if ncache >= MAXCACHE then cache, ncache = {}, 0 end
        cache[s], ncache = uk or MISS, ncache + 1
    end
    return uk
end
function W.Waited() return waited end

-- Cheap (lesson 12): may this tooltip line of the game be ours? A whole-text hash only: no fill, no cache growth.
function W.Maybe(en)
    local s = U.Plain(en)
    if not s or s == "" or #s > MAXLEN or find(s, CYR) then return false end
    return ns.GB[Key(s)] ~= nil
end

-- A field the game formats itself (a popup's text with its %s): our template as it is, only when each slot is a
-- value or a free name and it has no plural mark.
function W.Field(en)
    local s = U.Plain(en)
    if not s or s == "" or #s > MAXLEN or find(s, CYR) then return nil end
    local k = Key(s)
    local uk, sorts = ns.GB[k], ns.SORT[k]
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
