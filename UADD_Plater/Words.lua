-- UADD - Plater: our Ukrainian for one whole English text of Plater. data/text*.lua knows ours by the hash of
-- each text (T, in ns.PL) and what each slot of a template holds (S, in ns.SORT: v value, f free name, n game name,
-- t our text). No English of Plater is stored here.
-- A text is tried, in order:
--   1. whole (U.Shapes' Exact);
--   2. as a template with its slots filled (U.Shapes: values, dates, links, names through UALL Forever or ClassicUA),
--      then the plural marks {one|few|many} after its last number (U.Plural);
--   3. dressed by its code (lesson 48): a whole text of ours with a colon after it, inside one colour code, after
--      an icon escape (|T...|t), or with a mark of no letters in one colour after it (its "changed in a CVar" star):
--      the dress is kept as it is, the text inside is ours; anything else in the dress: whole English;
--   4. a text of several lines: each line as above; one line with English words left: the whole text stays English.
-- Anything else: nil, the English stays (no half lines, lesson 27).
-- Answers are kept by text (hits and misses in two bounded tables, so misses never push hits out: lesson 12);
-- a game name not known yet ("wait") is never kept.

local _, ns = ...
local U = UADD
local find, sub = string.find, string.sub

ns.PL = ns.PL or {}
ns.SORT = ns.SORT or {}

local W = {}
ns.Words = W

local CYR = "[\208-\210]"
local MAXLEN, MAXLINES, MAXCACHE, MAXMISS = 1200, 24, 600, 600       -- its option notes and one popup run long
local SWITCH = { ON = true, OFF = true }       -- its framework's switch labels: one shares a hash with a prompt button
local P

-- A `t` slot: a whole text of ours.
local function Ours(x)
    if type(x) ~= "string" or x == "" or #x > 60 then return nil end
    return P.Exact(x)
end

P = U.Shapes(ns.PL, ns.SORT, { key = "pl", Line = Ours })
W.P = P

local cache, ncache = {}, 0
local miss, nmiss = {}, 0

local function Key(s) return "Code." .. U.Hash(s) end

local function Whole(s)
    if s == "" then return nil end
    local uk = P.Exact(s)
    if uk then return uk end
    uk = P.Shapes(s)
    if type(uk) == "string" and uk ~= "" then return U.Plural(uk, true) end
    return nil
end

-- 3. A text dressed by its code. Each test is a plain find or a fixed-place compare: no pattern runs over the line
-- twice (lesson 22).
local function Dressed(s)
    local n = #s
    -- "<text>:" (its label rows glue a colon on)
    if n > 1 and sub(s, n) == ":" then
        local uk = Whole(sub(s, 1, n - 1))
        if uk then return uk .. ":" end
    end
    -- "|T...|t<text>" (an icon before a name), the text maybe after one blank
    if sub(s, 1, 2) == "|T" then
        local e = find(s, "|t", 3, true)
        local body = e and sub(s, 3, e - 1):match("^([^:]*)")
        -- an icon is a file id or a path (a slash, no blank): English words there are no icon
        if e and e < n and body and (find(body, "^%d+$") or (find(body, "[\\/]") and not find(body, "%s"))) then
            local head, rest = sub(s, 1, e + 1), sub(s, e + 2)
            local lead = ""
            if sub(rest, 1, 1) == " " then lead, rest = " ", sub(rest, 2) end
            if rest ~= "" and not find(rest, "|T", 1, true) then
                local uk = Whole(rest)
                if uk then return head .. lead .. uk end
            end
        end
    end
    -- "|cAARRGGBB<text>|r" (one colour round the whole text)
    if n > 12 and sub(s, 1, 2) == "|c" and sub(s, n - 1) == "|r" and not find(s, "|c", 3, true)
        and not find(sub(s, 11, n - 2), "|", 1, true) then
        local uk = Whole(sub(s, 11, n - 2))
        if uk then return sub(s, 1, 10) .. uk .. "|r" end
    end
    -- "<text>|cAARRGGBB<marks>|r" (a coloured mark with no letters after the text, e.g. its star)
    if n > 12 and sub(s, n - 1) == "|r" then
        local c = find(s, "|c", 1, true)
        if c and c > 1 and not find(s, "|c", c + 2, true) then
            local tail = sub(s, c)
            if not find(sub(tail, 11, -3), "%a") then
                local headTxt = sub(s, 1, c - 1)
                local trimmed, blank = headTxt, ""
                if sub(trimmed, -1) == " " then trimmed, blank = sub(trimmed, 1, -2), " " end
                local uk = Whole(trimmed)
                if uk then return uk .. blank .. tail end
            end
        end
    end
    -- "|cAARRGGBB<marks>|r <text>" (a coloured mark with no letters before the text: its "[*]" before a CVar note)
    if n > 14 and sub(s, 1, 2) == "|c" then
        local e = find(s, "|r", 11, true)
        if e and e < n - 1 and not find(sub(s, 11, e - 1), "%a") then
            local head, rest = sub(s, 1, e + 1), sub(s, e + 2)
            local lead = ""
            if sub(rest, 1, 1) == " " then lead, rest = " ", sub(rest, 2) end
            if rest ~= "" then
                local uk = Whole(rest) or Dressed(rest)
                if uk then return head .. lead .. uk end
            end
        end
    end
    return nil
end

local function One(s)
    return Whole(s) or Dressed(s)
end

-- 4. Several lines: each one ours, or one with no words at all.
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
            local uk = One(one)
            if not uk then return nil end
            out[n], any = uk, true
        end
        pos = e + 1
    end
    return any and table.concat(out, "\n") or nil
end

local function Look(s)
    local uk = One(s)
    if uk == nil and find(s, "\n", 1, true) then uk = Lines(s) end
    return uk
end

-- Our Ukrainian for one whole English text, or nil.
function W.Translate(en)
    local s = U.Plain(en)
    if not s or s == "" or #s > MAXLEN or find(s, CYR) or not find(s, "%a") then return nil end
    if SWITCH[s] then return nil end             -- its framework's on/off switch labels: never ours (hash shared)
    local hit = cache[s]
    if hit ~= nil then return hit end
    if miss[s] then return nil end
    P.asked = false
    local ok, uk = pcall(Look, s)
    if not ok then
        pcall(U.ReportError, tostring(uk))
        if U.Fault then pcall(U.Fault, "pl", tostring(uk)) end
        return nil
    end
    if type(uk) ~= "string" or uk == "" or uk == s then uk = nil end
    if uk then
        if ncache >= MAXCACHE then cache, ncache = {}, 0 end
        cache[s], ncache = uk, ncache + 1
    elseif not P.asked then                       -- a game name not known yet: asked again later, never kept
        if nmiss >= MAXMISS then miss, nmiss = {}, 0 end
        miss[s], nmiss = true, nmiss + 1
    end
    return uk
end

-- Cheap (lesson 12): may this tooltip line of the game be ours? A whole-text hash only: no fill, no cache growth.
function W.Maybe(en)
    local s = U.Plain(en)
    if not s or s == "" or #s > MAXLEN or find(s, CYR) then return false end
    return ns.PL[Key(s)] ~= nil
end

-- A field the game formats itself (a popup's text with its %s): our template as it is, only when each slot is a
-- value or a free name and it has no plural mark.
function W.Field(en)
    local s = U.Plain(en)
    if not s or s == "" or #s > MAXLEN or find(s, CYR) or SWITCH[s] then return nil end
    local k = Key(s)
    local uk, sorts = ns.PL[k], ns.SORT[k]
    if type(uk) ~= "string" then return nil end
    if sorts == nil then return W.Translate(s) end
    if type(sorts) ~= "string" or find(sorts, "[^vf]") or find(uk, "{", 1, true) then return nil end
    return uk
end

function W.Forget()
    cache, ncache, miss, nmiss = {}, 0, {}, 0
    pcall(P.Forget)
end
function W.CacheSize() return ncache + nmiss end
