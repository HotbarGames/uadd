-- UADD - WoW Forever Fitness: our Ukrainian for one whole English text of WoW Forever Fitness. data/text*.lua knows ours by the hash of
-- each text (T, in ns.WFF) and what each slot of a template holds (S, in ns.SORT: v value, f free name, n game name,
-- t our text). No English of WoW Forever Fitness is stored here.
-- The generator folds each `..` chain into one template per drawn line (colour codes inside it, every other part a
-- %s slot; tools/wff_chains.py). So a text is tried, in order:
--   1. whole (U.Shapes' Exact), or a whole text of ours dressed by its code: a colon after it, or one colour around it;
--   2. as a template with its slots filled (U.Shapes: values, dates, links, names through UALL Forever or ClassicUA),
--      then the plural marks {one|few|many} after its last number (U.Plural);
--   3. a workout text, read by its shape (Workout.lua: counts as values, each exercise through its own row);
--   4. a text of several lines: each line alone, by 1-3, then by 5; every line with letters ours, else 5 on the whole;
--   5. pieces, the last resort (lessons 6, 15): cut at colour codes and line breaks, and a piece with a value or
--      another piece glued on is cut at a space (the longest known head first, then the longest known tail). A piece's
--      line breaks may belong to its literal ("text.\n\n"): that twin is asked too. Every piece with letters must be
--      ours, else the whole text stays English (no half lines, lesson 27); pieces with no letters stay as they are.
-- The F.A.Q. search marks each match in its own colour inside the body (FAQ.lua HighlightText): a text with no answer
-- as it is is asked again with that colour out (the search itself stays on the English: lead's decision).
-- Saved English (a debt's type, a workout, a difficulty) is never changed where it is kept: only where it is drawn.

local _, ns = ...
local U = UADD
local find, sub, byte, match = string.find, string.sub, string.byte, string.match

ns.WFF = ns.WFF or {}
ns.SORT = ns.SORT or {}

local W = {}
ns.Words = W

local CYR = "[\208-\210]"
local MAXLEN, MAXLINE, MAXPARTS, MAXCACHE, MAXCUTS, MAXLINES = 8000, 400, 400, 400, 24, 80
local P

local function Key(s) return "Code." .. U.Hash(s) end
local function Workout(x) return ns.Workout(x, P.Exact, ns.WFF, Key) end

-- A `t` slot: a whole text of ours, or a workout text ("[T3] <workout>" in the bankruptcy list).
local function Ours(x)
    if type(x) ~= "string" or x == "" then return nil end
    return (#x <= 60 and P.Exact(x)) or Workout(x) or (ns.Filled and ns.Filled(x)) or nil   -- Index.lua
end

P = U.Shapes(ns.WFF, ns.SORT, { key = "wff", Line = Ours })
W.P = P

local cache, ncache = {}, 0
local MISS, waited = false, false

local function Whole(s)
    if s == "" then return nil end
    local uk = P.Exact(s)                         -- a long whole text (a popup's) too: one hash
    if uk or #s > MAXLINE then return uk end
    uk = P.Shapes(s)
    if type(uk) == "string" and uk ~= "" then return U.Plural(uk, true) end
    return ns.Mid and ns.Mid(s) or nil            -- a word slot inside the line (Index.lua)
end

-- 1b. A whole text of ours with a colon after it ("<ours>:"), or in one colour ("|cffffc15a<ours>|r").
local function Dressed(s)
    if #s > 120 then return nil end
    if byte(s, #s) == 58 and #s > 2 then
        local uk = P.Exact(sub(s, 1, -2))
        return uk and (uk .. ":") or nil
    end
    local inner = match(s, "^|c%x%x%x%x%x%x%x%x([^|]+)|r$")
    local uk = inner and Whole(inner)
    return uk and (sub(s, 1, 10) .. uk .. "|r") or nil
end

-- A word, as the generator counts one: two Latin letters side by side outside colour and texture codes. A piece
-- with none (a number, money, a mark, a tier tag "[T3]") is no row: it stays as it is. A count in English units
-- ("3d 5h", "45s") is English, never a value: a piece with one needs a row, else the whole line stays English (lesson 7).
local function Wordy(x)
    if find(x, "%d[dhms]%f[%A]") then return true end
    if not find(x, "%a%a") then return false end
    if not find(x, "|", 1, true) then return true end
    x = x:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|T[^|]*|t", "")
    return find(x, "%a%a") ~= nil
end
local function Value(x)
    if x ~= "" and not Wordy(x) then return x end
    return nil
end
local function Rest(x) return Value(x) or Whole(x) end

-- 3a. A piece with a value or another piece glued on: the longest known head first, then the longest known tail.
local function Glued(s)
    if #s > MAXLINE then return nil end
    local cuts, i = 0, #s - 1
    while i > 1 and cuts < MAXCUTS do
        if byte(s, i) == 32 then
            cuts = cuts + 1
            local head = P.Exact(sub(s, 1, i))
            if head then
                local rest = Rest(sub(s, i + 1))
                if rest then return U.Plural(head .. rest, true) end
            end
        end
        i = i - 1
    end
    cuts = 0
    for j = 2, #s do
        if cuts >= MAXCUTS then break end
        local c = byte(s, j)
        if c == 32 or c == 44 then
            cuts = cuts + 1
            local tail = P.Exact(sub(s, j))
            if tail then
                local lead = Rest(sub(s, 1, j - 1))
                if lead then return U.Plural(lead .. tail, true) end
            end
        end
    end
    return nil
end

-- One piece (no colour code, no line break in it): whole, dressed (Atom), its edge marks off (": ", " - "), glued.
local EDGE_L, EDGE_R = "^[%s:;,%-]+", "[%s:;,]+$"
local function Edged(s)
    local uk
    local a = match(s, EDGE_L) or ""
    local z = match(s, EDGE_R) or ""
    if #a + #z > 0 and #a + #z < #s then
        local core = sub(s, #a + 1, #s - #z)
        uk = Whole(core) or Dressed(core)
        if uk then return a .. uk .. z end
    end
    return Workout(s) or Glued(s)
end
local function Atom(s) return Whole(s) or Dressed(s) or Edged(s) end

-- A piece whose literal also held the line breaks next to it ("text.\n\n" or "\ntext"): ours without them, since
-- they stay in the line as they are.
local function Trim(uk, lead)
    if lead then return (uk:gsub("^\n+", "")) end
    return (uk:gsub("\n+$", ""))
end
local function Piece(t, before, after)
    local uk = Atom(t)
    if uk then return uk end
    if after ~= "" then
        uk = P.Exact(t .. after) or (#after > 1 and P.Exact(t .. "\n")) or nil
        if uk then return Trim(uk, false) end
    end
    if before ~= "" then
        uk = P.Exact(before .. t) or (#before > 1 and P.Exact("\n" .. t)) or nil
        if uk then return Trim(uk, true) end
    end
    return nil
end

-- 3. The whole text cut at its colour codes and line breaks; each piece with letters ours, or nil.
local function Parts(s)
    local out, n, any, pos, len = {}, 0, false, 1, #s
    local function Add(x) n = n + 1 out[n] = x return n <= MAXPARTS end
    -- one run between colour codes: cut at its line breaks
    local function Run(r)
        local p, rl = 1, #r
        while p <= rl do
            local a, b = find(r, "\n+", p)
            local text = sub(r, p, (a or rl + 1) - 1)
            if text ~= "" then
                if not Wordy(text) then
                    if not Add(text) then return false end
                else
                    local before = (p > 1) and match(sub(r, 1, p - 1), "\n+$") or ""
                    local after = a and sub(r, a, b) or ""
                    local uk = Piece(text, before, after)
                    if not uk then return false end
                    any = true
                    if not Add(uk) then return false end
                end
            end
            if not a then break end
            if not Add(sub(r, a, b)) then return false end
            p = b + 1
        end
        return true
    end
    while pos <= len do
        local a, b = find(s, "|c%x%x%x%x%x%x%x%x", pos)
        local r1, r2 = find(s, "|r", pos, true)
        if r1 and (not a or r1 < a) then a, b = r1, r2 end
        local run = sub(s, pos, (a or len + 1) - 1)
        if run ~= "" and not Run(run) then return nil end
        if not a then break end
        if not Add(sub(s, a, b)) then return nil end
        pos = b + 1
    end
    return any and table.concat(out) or nil
end

local Unlight = ns.Unlight     -- the F.A.Q. search's own marks out (Workout.lua)

-- One line that is not ours whole (1, 2 tried): a workout, then pieces (5).
local function Rest1(l)
    local uk = Workout(l)
    if uk then return uk end
    if find(l, "|", 1, true) then return Parts(l) end
    return Edged(l)
end

-- 4. Each line alone: whole, dressed, template, workout, then its pieces. Every line with letters ours, or nil.
local function Lines(s)
    local out, n, pos, len = {}, 0, 1, #s
    while pos <= len + 1 do
        local a = find(s, "\n", pos, true)
        local l = sub(s, pos, (a or len + 1) - 1)
        local uk = l
        if Wordy(l) then
            uk = Whole(l) or Dressed(l) or Rest1(l)
            if not uk then return nil end
        end
        n = n + 1
        if n > MAXLINES then return nil end
        out[n] = uk
        if not a then break end
        pos = a + 1
    end
    return table.concat(out, "\n")
end

local function Look1(s)
    local uk = Whole(s) or Dressed(s)
    if uk then return uk end
    if find(s, "\n", 1, true) then
        return Workout(s) or Lines(s) or Parts(s)
    end
    return Rest1(s)
end
local function Look2(s)       -- as it is first (its own texts in that orange are keyed with it), then the F.A.Q. marks out
    local uk = Look1(s)
    if uk then return uk end
    local plain = Unlight(s)
    return plain ~= s and Look1(plain) or nil
end
local function Feed(s) local F = ns.Feed return F and F(s) or nil end      -- Feed.lua: the Live Feed's lines, asked last
local function Look(s) local C = ns.Cells if C then return C.Look(s) or Feed(s) end return Look2(s) or Feed(s) end    -- Cells.lua: cells, then 1-5

-- True when the last Translate's answer waited for a game name (asked again later, never kept).
function W.Waited() return waited end

-- Our Ukrainian for one whole English text, or nil.
function W.Translate(en)
    waited = false
    local s = U.Plain(en)
    if not s or s == "" or find(s, CYR) or not find(s, "%a") then return nil end
    if #s > MAXLEN then local ok, uk = pcall(Feed, s) return ok and uk or nil end   -- past the cap: only a long Live Feed (Feed.lua), never kept
    local hit = cache[s]
    if hit ~= nil then return hit or nil end
    P.asked = false
    local ok, uk = pcall(Look, s)
    if not ok then
        pcall(U.ReportError, tostring(uk))
        if U.Fault then pcall(U.Fault, "wff", tostring(uk)) end
        return nil
    end
    if type(uk) ~= "string" or uk == "" or uk == s then uk = nil end
    waited = uk == nil and P.asked and true or false
    if uk or not P.asked then                     -- a game name not known yet: asked again later, never kept
        if ncache >= MAXCACHE then cache, ncache = {}, 0 end
        cache[s], ncache = uk or MISS, ncache + 1
    end
    return uk
end

-- Cheap (lesson 12): may this tooltip line of the game be ours? Hashes only: the whole text, the text before a
-- trailing colon, the first coloured piece ("|cffffc15a<ours>|r: ..."), or a workout's names and forms. No fill, no cache growth.
function W.Maybe(en)
    local s = U.Plain(en)
    if not s or s == "" or #s > MAXLINE or find(s, CYR) then return false end
    local T = ns.WFF
    if T[Key(s)] ~= nil then return true end
    if byte(s, #s) == 58 and #s > 2 and T[Key(sub(s, 1, -2))] ~= nil then return true end
    local inner = match(s, "^|c%x%x%x%x%x%x%x%x([^|]+)|r")
    if inner and T[Key(inner)] ~= nil then return true end
    local head = match(s, "^([^|:]+): ")
    if head ~= nil and T[Key(head .. ": ")] ~= nil then return true end
    return byte(s, 1) >= 48 and byte(s, 1) <= 57 and Workout(s) ~= nil     -- a workout line: hashes only
end

-- A field the game formats itself (a popup's text with its %s): our template as it is, only when each slot is a
-- value or a free name and it has no plural mark.
function W.Field(en)
    local s = U.Plain(en)
    if not s or s == "" or #s > MAXLINE or find(s, CYR) then return nil end
    local k = Key(s)
    local uk, sorts = ns.WFF[k], ns.SORT[k]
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
W.Parts, W.Unlight, W.Atom, W.Lines, W.Workout = Parts, Unlight, Atom, Lines, Workout     -- for the checks
W.Wordy, W.Look1, W.Look2 = Wordy, Look1, Look2                                          -- for Cells.lua
