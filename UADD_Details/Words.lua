-- UADD - Details! Damage Meter: our Ukrainian for one whole English text of Details! Damage Meter. data/text*.lua knows ours by the hash of
-- each text (T, in ns.DT) and what each slot of a template holds (S, in ns.SORT: v value, f free name, n game name,
-- t our text). No English of Details! Damage Meter is stored here.
-- A text is tried, in order:
--   1. whole (U.Shapes' Exact);
--   2. as a template with its slots filled (U.Shapes: values, dates, links, names through UALL Forever or ClassicUA),
--      then the plural marks {one|few|many} after its last number (U.Plural);
--   3. a text of several lines: each line as above; one line with English words left: the whole text stays English;
--   4. glued around texts of ours (a clock, a window or segment number, its name, " - ", a key hint's head): each
--      part as above, one part not ours: the whole text stays English.
-- Anything else: nil, the English stays (no half lines, lesson 27).
-- Texts it glues from pieces (the window title: a display's name and a segment word; a menu row: a name and a
-- count) come as templates from the generator (tools/make_dt_text.py): each slot's mark in ns.SORT says what it may
-- hold, so a slot with other English leaves the whole line English (lessons 6, 7 and 27).

local _, ns = ...
local U = UADD
local find, sub = string.find, string.sub

ns.DT = ns.DT or {}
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

P = U.Shapes(ns.DT, ns.SORT, { key = "dt", Line = Ours })
W.P = P

local cache, ncache = {}, 0
local MISS = false

local function Key(s) return "Code." .. U.Hash(s) end

-- 2b. A slot inside a colour run: the addon's own template keeps the colour around its %s ("|cFFFFFF00%s|r"),
-- while U.Shapes takes a run whole, or skips a number glued to the colour's last hex digits. Here each run's
-- inside is a slot, and so is each number outside the runs (a %d, tried as %s too: at most 4 numbers).
local MAXRUNS, MAXNUMS = 4, 4
local function Runs(s)
    local slots, spans, i = {}, {}, 1
    while #spans < MAXRUNS do
        local p = find(s, "|c", i, true)
        if not p then break end
        local r = find(s, "|r", p + 10, true)
        if not r or not find(sub(s, p + 2, p + 9), "^%x%x%x%x%x%x%x%x$") then break end
        local a, b = p + 10, r - 1
        if b < a or find(sub(s, a, b), "|", 1, true) then return nil end
        slots[#slots + 1] = { a = a, b = b, en = sub(s, a, b) }
        spans[#spans + 1] = { p, r + 1 }
        i = r + 2
    end
    if #spans == 0 or find(s, "|c", i, true) then return nil end
    local codes, nums, j = P.Codes(s), {}, 1
    while true do
        local a, b = find(s, "%d+", j)
        if not a then break end
        if not P.InCode(spans, a, b) and not P.InCode(codes, a, b) then
            if #nums >= MAXNUMS then return nil end
            local sl = { a = a, b = b, kind = "num", d = true, en = sub(s, a, b) }
            nums[#nums + 1], slots[#slots + 1] = sl, sl
        end
        j = b + 1
    end
    for m = 0, 2 ^ #nums - 1 do                       -- every mix of %d and %s for the numbers
        for k, sl in ipairs(nums) do sl.d = math.floor(m / 2 ^ (k - 1)) % 2 == 0 end
        local uk = P.Fill(s, slots)
        if uk then return uk end
    end
    return nil
end

local function Whole(s)
    if s == "" then return nil end
    local uk = P.Exact(s)
    if uk then return uk end
    uk = P.Shapes(s) or (find(s, "|c", 1, true) and Runs(s)) or nil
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

local function Part(s)
    if s == "" or not find(s, "%a") then return nil end
    local uk = Whole(s)
    if uk == nil and find(s, "\n", 1, true) then uk = Lines(s) end
    return uk
end

-- 4. Glued by the addon around whole texts of ours (lessons 6, 7): each part ours, else the whole line English.
--   a value before or after: a clock ("12:05 ", "[12:05] ": its title in a fight), a window number ("#2 "), a
--   segment number (" [3]"); its own name with its mark before (the options title); an icon (|T...|t) before; a
--   colon after (a label it glues one to);
--   two texts of ours joined by " - " (a window's display and sub-display);
--   a key hint: a head of ours that ends with ": " (colour codes inside), then a text of ours.
local PRE = { "^%[%d+:%d%d%] ", "^%d+:%d%d ", "^#%d+ ", "^Details! ", "^|T[^|]*|t" }
local POST = { " %[%d+%]$", ":$" }
local Glued
local function Any(s, depth) return Part(s) or Glued(s, depth + 1) end
Glued = function(s, depth)
    if depth > 3 or #s < 3 then return nil end
    for _, p in ipairs(PRE) do
        local _, b = find(s, p)
        if b then
            local uk = Any(sub(s, b + 1), depth)
            return uk and sub(s, 1, b) .. uk or nil
        end
    end
    for _, p in ipairs(POST) do
        local a = find(s, p)
        if a then
            local uk = Any(sub(s, 1, a - 1), depth)
            return uk and uk .. sub(s, a) or nil
        end
    end
    local a, b = find(s, " - ", 1, true)
    if a then
        local x, y = Any(sub(s, 1, a - 1), depth), Any(sub(s, b + 1), depth)
        return x and y and x .. " - " .. y or nil
    end
    a, b = find(s, ": ", 1, true)
    if a then
        local head = P.Exact(sub(s, 1, b))
        local tail = head and Any(sub(s, b + 1), depth)
        return tail and head .. tail or nil
    end
    return nil
end

local function Look(s)
    return Part(s) or Glued(s, 1)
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
        if U.Fault then pcall(U.Fault, "dt", tostring(uk)) end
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
    return ns.DT[Key(s)] ~= nil
end

-- A field the game formats itself (a popup's text with its %s): our template as it is, only when each slot is a
-- value or a free name and it has no plural mark.
function W.Field(en)
    local s = U.Plain(en)
    if not s or s == "" or #s > MAXLEN or find(s, CYR) then return nil end
    local k = Key(s)
    local uk, sorts = ns.DT[k], ns.SORT[k]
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
