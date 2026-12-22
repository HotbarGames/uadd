-- UADD - SpellActivationOverlay 3.1.5: our Ukrainian for one whole English text of SpellActivationOverlay 3.1.5. data/text*.lua knows ours by the hash of
-- each text (T, in ns.SAO) and what each slot of a template holds (S, in ns.SORT: v value, f free name, n game name,
-- t our text). No English of SpellActivationOverlay 3.1.5 is stored here.
-- A text is tried, in order:
--   1. whole (U.Shapes' Exact);
--   2. as a template with its slots filled (U.Shapes: values, dates, links, names through UALL Forever or ClassicUA),
--      then the plural marks {one|few|many} after its last number (U.Plural);
--   3. a text of several lines: each line as above; one line with English words left: the whole text stays English.
-- Anything else: nil, the English stays (no half lines, lesson 27).
-- Texts the addon glues from pieces (its class option labels: a spell name and its words, lessons 6, 15 and 31) are
-- read in Labels.lua, which asks this file for each word of ours.

local _, ns = ...
local U = UADD
local find, sub = string.find, string.sub

ns.SAO = ns.SAO or {}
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

-- Texts the addon glues from pieces in its code (lesson 6). The data keeps one row per piece; the addon shows only the
-- joined English. Each entry: the key of that whole joined English (pieces in order, with the real joiners), then its
-- parts in order: a piece's key, or a joiner of the addon's with no letters, kept as it is. The whole becomes a row of
-- ours (its slots: the pieces' slot letters in order) only when EVERY piece has our Ukrainian; one unknown: no row, the
-- whole text stays English. Matched by the hash of the whole, never by a loose pattern.
local GLUED = {
    { "Code.d4fd79f3", "Code.77050af9", "Code.ef2f4aff" },                         -- the game-alerts popup, asked again
    { "Code.9f11cbd5", "Code.d73a7cbf", "Code.79f64a1b" },                         -- its chat line: where to change it
    { "Code.2f006046", "Code.f547a91e", " (|cFFFF8000", "Code.0b880c2f", "|r)" },  -- the X slider, its orange word
    { "Code.5e231367", "Code.e1897dff", " (|cFFFF8000", "Code.0b880c2f", "|r)" },  -- the Y slider, its orange word
}
local function Glue(T, SORT)
    local n = 0
    for _, row in ipairs(GLUED) do
        local out, sorts, ok = {}, {}, T[row[1]] == nil
        for i = 2, #row do
            local part = row[i]
            if sub(part, 1, 5) == "Code." then
                local uk, s = T[part], SORT[part]
                if type(uk) ~= "string" or uk == "" or (s ~= nil and type(s) ~= "string") then ok = false break end
                out[#out + 1], sorts[#sorts + 1] = uk, s or ""
            else
                out[#out + 1] = part
            end
        end
        if ok then
            local s = table.concat(sorts)
            T[row[1]], n = table.concat(out), n + 1
            if s ~= "" then SORT[row[1]] = s end
        end
    end
    return n
end
W.Glue, W.GLUED = Glue, GLUED                     -- for the checks
Glue(ns.SAO, ns.SORT)

-- maxcuts 16: the glued chat line's slot (the option path) starts after its 13th space.
P = U.Shapes(ns.SAO, ns.SORT, { key = "sao", Line = Ours, maxcuts = 16 })
W.P = P

local cache, ncache = {}, 0
local MISS = false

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
        if U.Fault then pcall(U.Fault, "sao", tostring(uk)) end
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
    return ns.SAO[Key(s)] ~= nil
end

-- A field the game formats itself (a popup's text with its %s): our template as it is, only when each slot is a
-- value or a free name and it has no plural mark.
function W.Field(en)
    local s = U.Plain(en)
    if not s or s == "" or #s > MAXLEN or find(s, CYR) then return nil end
    local k = Key(s)
    local uk, sorts = ns.SAO[k], ns.SORT[k]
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
