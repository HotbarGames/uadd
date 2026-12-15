-- UADD - WoW Forever Fitness: a template whose word slot sits inside the line (a player's name, then words, then money;
-- the chat prefix, an achievement's name, then a reward). U.Shapes (Words.lua) finds a word slot only alone at a
-- line's end, so such a line would stay English. data/index*.lua (tools/make_wff_text.py build) keeps each template with a t or f slot as the
-- hashes of its English pieces, our Ukrainian and its slot letters; UADD.TextIndex finds the slots between the pieces.
-- Each slot is read by its letter with Words.lua's own readers (P.Resolver: v value, f free name, t our text); one
-- that says no keeps the whole line English (no half lines). Asked by Words.lua after U.Shapes, never before it.
--   * A t slot may be empty: the addon glues "" or one of its texts there (a toast's title, then nothing or a note),
--     and a line of a text it built line by line starts with the part before it (Words.lua asks each line alone).
--   * A p slot is its English plural letter ("s" or ""): dropped, ours has {one|few|many} after the number.
--   * A t slot may hold one of our templates, filled (a short line with a value, a bet's title): ns.Filled, one
--     level deep.

local _, ns = ...
local U = UADD
local sub, find, tostr = string.sub, string.find, tostring

local ix, resolve
local MAXFILLED = 200
local depth = 0

local function Slot(k, v, d)
    local letter = type(d.s) == "string" and sub(d.s, k, k) or ""
    if letter == "" or letter == "n" or letter == "u" then return false end
    if letter == "p" then return (v == "" or v == "s") and "" or false end      -- its plural letter: ours has {a|b|c}
    if v == "" then return letter == "t" and "" or false end
    local out = resolve(letter, { en = v })
    if out == nil then return false end
    return tostr(out)
end

local function Ready()
    if ix then return true end
    local P = ns.Words and ns.Words.P
    if not (P and U.TextIndex and P.Resolver) then return false end
    ix, resolve = U.TextIndex(ns.WFFI or {}), P.Resolver()
    return true
end

-- Our Ukrainian for one line of the addon, or nil.
function ns.Mid(s)
    if type(s) ~= "string" or s == "" or not Ready() then return nil end
    local uk = ix:Text(s, Slot)
    if type(uk) ~= "string" or uk == "" then return nil end
    return U.Plural and U.Plural(uk, true) or uk
end

-- A t slot that holds one of our templates, filled: ours only when it is all ours (one level, never deeper).
function ns.Filled(x)
    if depth > 0 or type(x) ~= "string" or #x > MAXFILLED or not find(x, "%d") and not find(x, " ") then return nil end
    local P = ns.Words and ns.Words.P
    if not P then return nil end
    depth = depth + 1
    local ok, uk = pcall(P.Shapes, x)
    if ok and (type(uk) ~= "string" or uk == "") then ok, uk = pcall(ns.Mid, x) end
    depth = depth - 1
    if not ok or type(uk) ~= "string" or uk == "" or uk == x then return nil end
    return U.Plural and U.Plural(uk, true) or uk
end
