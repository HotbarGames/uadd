-- UADD - Deadly Boss Mods: our Ukrainian for one whole English text of Deadly Boss Mods. data/text*.lua knows ours by the hash of
-- each text (T, in ns.DBM) and what each slot of a template holds (S, in ns.SORT: v value, f free name, n game name,
-- t our text). No English of Deadly Boss Mods is stored here.
-- A text is tried, in order:
--   1. whole (U.Shapes' Exact);
--   2. as a template with its slots filled (U.Shapes: values, dates, links, names through UALL Forever or ClassicUA),
--      else a game name anywhere with recoloured players and numbers around it (Lead.lua),
--      then the plural marks {one|few|many} after its last number (U.Plural);
--   3. a text of several lines: each line as above; one line with English words left: the whole text stays English.
-- Anything else: nil, the English stays (no half lines, lesson 27).
-- W.Text(en) also knows the two ways the addon wraps a text of its own (lessons 6 and 7):
--   * icons (|T...|t) before and after, and one colour around it all (its warnings, its bars): the wrap stays, the
--     text inside is asked;
--   * a boss mod's name glued after a line break and white (its boss pages): the line is ours and the name comes
--     from UALL Forever or ClassicUA (U.UALL.Npc), or the whole text stays English.

local _, ns = ...
local U = UADD
local find, sub, gsub = string.find, string.sub, string.gsub

-- Not U.Safe (lesson 19): hooks that also put the English back must run after an off for errors. An error is
-- reported and counted as U.Safe does (5 turn the module off); it never throws. Here, in the first file, because
-- Swap.lua and Gui.lua call it while they load.
function ns.Guard(fn)
    return function(...)
        local ok, err = pcall(fn, ...)
        if ok then return end
        err = tostring(err)
        pcall(U.ReportError, err)
        if type(U.Fault) == "function" then pcall(U.Fault, "dbm", err) end
    end
end

ns.DBM = ns.DBM or {}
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

P = U.Shapes(ns.DBM, ns.SORT, { key = "dbm", Line = Ours, names = { "spell", "npc", "item", "zone" } })
W.P = P

local cache, ncache = {}, 0
local MISS = false

local function Key(s) return "Code." .. U.Hash(s) end

local function Whole(s)
    if s == "" then return nil end
    local uk = P.Exact(s)
    if uk then return uk end
    -- The addon's spell link has no brackets (|Hspell:ID|hName|h); the core reads a link's name between them. Put
    -- them in for the read, take the ones we put back out of our answer.
    local linked = find(s, "|Hspell:", 1, true)
    local read = s
    if linked then read = gsub(s, "(|Hspell:%d+|h)([^%[|][^|]*)(|h)", "%1[%2]%3") end
    uk = P.Shapes(read) or (ns.Lead and ns.Lead(s))          -- Lead.lua: a game name anywhere
    if type(uk) == "string" and uk ~= "" then
        if linked and read ~= s then uk = gsub(uk, "(|Hspell:%d+|h)%[([^|]*)%](|h)", "%1%2%3") end
        return U.Plural(uk, true)
    end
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

local function Look(s)
    local uk = Whole(s)
    if uk == nil and find(s, "\n", 1, true) then uk = Lines(s) end
    return uk
end

-- Our Ukrainian for one whole English text, or nil.
function W.Translate(en)
    local s = U.Plain(en)
    if not s or s == "" or #s > MAXLEN or find(s, CYR) or not find(s, "%a") then return nil end
    local hit = cache[s]
    if hit ~= nil then return hit or nil end
    P.asked = false
    local ok, uk = pcall(Look, s)
    if not ok then
        pcall(U.ReportError, tostring(uk))
        if U.Fault then pcall(U.Fault, "dbm", tostring(uk)) end
        return nil
    end
    if type(uk) ~= "string" or uk == "" or uk == s then uk = nil end
    if uk or not P.asked then                     -- a game name not known yet: asked again later, never kept
        if ncache >= MAXCACHE then cache, ncache = {}, 0 end
        cache[s], ncache = uk or MISS, ncache + 1
    end
    return uk
end

-- Cheap (lesson 12): may this tooltip line of the game be ours? A whole-text hash only: no fill, no cache growth.
function W.Maybe(en)
    local s = U.Plain(en)
    if not s or s == "" or #s > MAXLEN or find(s, CYR) then return false end
    return ns.DBM[Key(s)] ~= nil
end

-- A field the game formats itself (a popup's text with its %s): our template as it is, only when each slot is a
-- value or a free name and it has no plural mark.
function W.Field(en)
    local s = U.Plain(en)
    if not s or s == "" or #s > MAXLEN or find(s, CYR) then return nil end
    local k = Key(s)
    local uk, sorts = ns.DBM[k], ns.SORT[k]
    if type(uk) ~= "string" then return nil end
    if sorts == nil then return W.Translate(s) end
    if type(sorts) ~= "string" or find(sorts, "[^vf]") or find(uk, "{", 1, true) then return nil end
    return uk
end

-- ── Wrapped texts ─────────────────────────────────────────────────────────────────────────────

local waited = false                              -- this W.Text asked a game name not known yet: keep no answer

local function Asked() if P.asked then waited = true end end

-- Icons at both ends and one colour around the rest: (head, text, tail). Each step is anchored and bounded.
local function Peel(s)
    local head, tail = "", ""
    for _ = 1, 4 do
        local _, b = find(s, "^ *|T[^|]*|t *")
        if not b then break end
        head, s = head .. sub(s, 1, b), sub(s, b + 1)
    end
    for _ = 1, 4 do
        local a = find(s, " *|T[^|]*|t *$")
        if not a then break end
        tail, s = sub(s, a) .. tail, sub(s, 1, a - 1)
    end
    if #s > 12 and find(s, "^|c%x%x%x%x%x%x%x%x") and sub(s, -2) == "|r" then
        head, tail, s = head .. sub(s, 1, 10), "|r" .. tail, sub(s, 11, -3)
    end
    return head, s, tail
end

local GLUE = "|n|cFFFFFFFF"
-- "<our line>|n|cFFFFFFFF<boss mod's name>": both ours, or nil.
local function Glued(s)
    local a, b = find(s, GLUE, 1, true)
    if not a or a == 1 then return nil end
    local name, close = sub(s, b + 1), ""
    if sub(name, -2) == "|r" then name, close = sub(name, 1, -3), "|r" end
    if find(name, "|", 1, true) then return nil end
    local uk = W.Translate(sub(s, 1, a - 1))
    Asked()
    if not uk then return nil end
    if find(name, "%a") then
        local ok, ua, wait = pcall(U.UALL and U.UALL.Npc, name)     -- the route, never UADD's root (lesson 20)
        if ok and wait then waited = true end
        if not ok or type(ua) ~= "string" or ua == "" or not find(ua, CYR) then return nil end
        name = ua
    end
    return uk .. GLUE .. name .. close
end

-- Our Ukrainian for a text as the addon shows it (wrapped or not), or nil. W.Waited(): a game name it asked is not
-- known yet (the caller keeps no answer, asks again later).
function W.Text(en)
    local s = U.Plain(en)
    waited = false
    if not s or s == "" or #s > MAXLEN then return nil end
    P.asked = false
    local uk = W.Translate(s)
    Asked()
    if uk then return uk end
    if find(s, GLUE, 1, true) then return Glued(s) end
    if not find(s, "|", 1, true) then return nil end
    local head, core, tail = Peel(s)
    if core == s or core == "" then return nil end
    P.asked = false
    uk = W.Translate(core)
    Asked()
    return uk and (head .. uk .. tail) or nil
end
function W.Waited() return waited end
W.Peel = Peel                                     -- for the checks

function W.Forget()
    cache, ncache = {}, 0
    pcall(P.Forget)
end
function W.CacheSize() return ncache end
