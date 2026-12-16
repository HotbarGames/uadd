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
--   5. pieces, the last resort (Pieces.lua, loaded right after this file).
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
local MAXLEN, MAXLINE, MAXCACHE, MAXLINES = 8000, 400, 400, 80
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

local Unlight = ns.Unlight     -- the F.A.Q. search's own marks out (Workout.lua)

-- One line that is not ours whole (1, 2 tried): a workout, then pieces (5).
local function Rest1(l)
    local uk = Workout(l)
    if uk then return uk end
    if find(l, "|", 1, true) then return W.Parts(l) end
    return W.Edged(l)
end

-- A leaderboard line: ours, false (English) or nil (no such line). Its name is kept by its place (Names.lua, lesson 13).
local function OneBoard(l) local N = ns.Names if N then return N.Board(l) end return nil end

-- 4. Each line alone: a board line by its shape, else whole, dressed, template, workout, then its pieces. Every line
-- with letters ours, or nil.
local function Lines(s)
    local out, n, pos, len = {}, 0, 1, #s
    while pos <= len + 1 do
        local a = find(s, "\n", pos, true)
        local l = sub(s, pos, (a or len + 1) - 1)
        local uk = l
        if Wordy(l) then
            local b = OneBoard(l)
            if b == nil then uk = Whole(l) or Dressed(l) or Rest1(l) else uk = b end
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

-- A text that is, or holds, a board line: read only by Lines (each board line by its shape), never whole or in pieces.
local function Board(s, multi)
    if not multi then return OneBoard(s) end
    local N = ns.Names
    if not (N and N.Has(s)) then return nil end
    return Lines(s) or false
end

local function Look1(s)
    local multi = find(s, "\n", 1, true)
    local b = Board(s, multi)
    if b ~= nil then return b or nil end
    local uk = Whole(s) or Dressed(s)
    if uk then return uk end
    if multi then
        return Workout(s) or Lines(s) or W.Parts(s)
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
local function Named(s) local F = ns.FeedNamed return F and F(s) or false end    -- a feed line's name: Feed.lua's place
local function Look(s)
    if Named(s) then return Feed(s) end           -- its name kept by its place, never looked up as a word (lesson 13)
    local C = ns.Cells if C then return C.Look(s) or Feed(s) end return Look2(s) or Feed(s)    -- Cells.lua: cells, then 1-5
end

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
W.Unlight, W.Lines, W.Workout = Unlight, Lines, Workout                                   -- for the checks
W.Wordy, W.Look1, W.Look2 = Wordy, Look1, Look2                                          -- for Cells.lua
W.Whole, W.Dressed, W.Value = Whole, Dressed, Value                                      -- for Pieces.lua
