-- UADD - Syndicator: our Ukrainian for one whole English text of Syndicator. data/text*.lua knows ours by the hash of
-- each text (T, in ns.SYN) and what each slot of a template holds (S, in ns.SORT: v value, f free name, n game name,
-- t our text). No English of Syndicator is stored here: the pieces below are named by their keys (Names.lua).
-- A text is tried, in order:
--   1. whole (U.Shapes' Exact);
--   2. a tooltip count text (Counts): its link colour around parts joined by ", ", each "<word>: <white number>"
--      (one of our v templates); one unknown part: the whole text stays English (lessons 6 and 31);
--   3. a builder chip label: the auction word and an operator (Chip);
--   4. as a template with its slots filled (U.Shapes), then the plural marks {one|few|many} (U.Plural);
--   5. a text of several lines: each line as above; one line with English words left: the whole text stays English.
-- Anything else: nil, the English stays (no half lines, lesson 27).
-- Chat lines glued to the player's own text have their own readers (Replies.lua). Its warband lines (mainline only,
-- not on this client) stay English.

local _, ns = ...
local U = UADD
local find, sub, byte, concat = string.find, string.sub, string.byte, table.concat

ns.SYN = ns.SYN or {}
ns.SORT = ns.SORT or {}

local W = {}
ns.Words = W

local N = ns.Names
local Key = N.Key
local CYR = "[\208-\210]"
local MAXLEN, MAXLINES, MAXCACHE, MAXPARTS = 400, 12, 400, 8
local HEX8 = "^|c%x%x%x%x%x%x%x%x"
local P

-- A `t` slot: a whole text of ours.
local function Ours(x)
    if type(x) ~= "string" or x == "" or #x > 60 then return nil end
    return P.Exact(x)
end

P = U.Shapes(ns.SYN, ns.SORT, { key = "syn", Line = Ours })
W.P = P

-- Ours for exactly this piece when its key is `key` (nil: not that piece, or no Ukrainian for it).
function W.Piece(s, key)
    if type(s) ~= "string" or s == "" or Key(s) ~= key then return nil end
    local uk = P.Exact(s)
    return type(uk) == "string" and uk ~= "" and uk or nil
end

-- "|cXXXXXXXX<inner>|r<after>" -> colour, inner, after (inner with no "|"); else nil.
function W.Coloured(s)
    if byte(s, 1) ~= 124 or byte(s, 2) ~= 99 or not find(s, HEX8) then return nil end
    local e = find(s, "|r", 11, true)
    if not e then return nil end
    local inner = sub(s, 11, e - 1)
    if inner == "" or find(inner, "|", 1, true) then return nil end
    return sub(s, 1, 10), inner, sub(s, e + 2)
end

function W.Failed(err)
    pcall(U.ReportError, tostring(err))
    if U.Fault then pcall(U.Fault, "syn", tostring(err)) end
end

-- One of our one-slot value templates ("<word>: %s") filled with `val` (already checked as a coloured number).
local function Fill(head, val)
    local k = Key(head .. "%s")
    local t, sorts = ns.SYN[k], ns.SORT[k]
    if type(t) ~= "string" or (sorts ~= nil and sorts ~= "v") then return nil end
    local a = find(t, "%s", 1, true)
    if not a or find(t, "%s", a + 2, true) or find(t, "%", a + 2, true) or find(sub(t, 1, a - 1), "%", 1, true) then
        return nil
    end
    local out = sub(t, 1, a - 1) .. val .. sub(t, a + 2)
    if find(out, "{", 1, true) then out = U.Plural(out, true) end
    return type(out) == "string" and out ~= "" and out or nil
end

-- 2. A tooltip count text: the link colour around "<word>: |cffffffff<n>|r" parts joined by ", ".
local function Counts(s)
    if byte(s, 1) ~= 124 or sub(s, -2) ~= "|r" or #s < 16 or not find(s, HEX8) then return nil end
    local body = sub(s, 11, -3)
    local out, pos, n = {}, 1, 0
    while true do
        local e = find(body, ", ", pos, true)
        local part = sub(body, pos, (e or #body + 1) - 1)
        local c = find(part, "|c", 1, true)
        if not c or c == 1 then return nil end
        local head, val = sub(part, 1, c - 1), sub(part, c)
        if find(head, "|", 1, true) or not find(val, "^|c%x%x%x%x%x%x%x%x[%d%.,]+|r$") then return nil end
        local uk = Fill(head, val)
        if not uk then return nil end
        n = n + 1
        if n > MAXPARTS then return nil end
        out[n] = uk
        if not e then break end
        pos = e + 2
    end
    return sub(s, 1, 10) .. concat(out, ", ") .. "|r"
end
W.Counts = Counts

-- 3. A builder chip label: the auction word, a space, an operator, a space; or a group's operator word glued to
--    its open bracket (Search/UI/Builder.lua: label .. "( "), only the three operator keys.
local OPS = { "ANY_UPPER", "ALL_UPPER", "NOT_UPPER" }
local function Chip(s)
    local n = #s
    if n > 2 and n < 24 and sub(s, -2) == "( " then
        local head = sub(s, 1, n - 2)
        for _, k in ipairs(OPS) do
            local uk = W.Piece(head, N.Name(k))
            if uk then return uk .. "( " end
        end
        return nil
    end
    if n < 4 or byte(s, n) ~= 32 or byte(s, n - 2) ~= 32 then return nil end
    local op = byte(s, n - 1)
    if op ~= 60 and op ~= 62 and op ~= 61 then return nil end   -- < > =
    local uk = W.Piece(sub(s, 1, n - 3), N.Name("AUCTION_LOWER"))
    return uk and (uk .. sub(s, n - 2)) or nil
end

local cache, ncache = {}, 0
local MISS = false

local function Whole(s)
    if s == "" then return nil end
    local uk = P.Exact(s)
    if uk then return uk end
    if byte(s, 1) == 124 then
        uk = Counts(s)
        if uk then return uk end
    end
    uk = Chip(s)
    if uk then return uk end
    uk = P.Shapes(s)
    if type(uk) == "string" and uk ~= "" then return U.Plural(uk, true) end
    return nil
end

-- 5. Several lines: each one ours, or one with no words at all.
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
    return any and concat(out, "\n") or nil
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
    if not ok then W.Failed(uk) return nil end
    if type(uk) ~= "string" or uk == "" or uk == s then uk = nil end
    if uk or not P.asked then                     -- a game name not known yet: asked again later, never kept
        if ncache >= MAXCACHE then cache, ncache = {}, 0 end
        cache[s], ncache = uk or MISS, ncache + 1
    end
    return uk
end

-- Cheap (lesson 12, lesson 84): may this tooltip line be ours? Every line of every item tooltip passes here, so no
-- hash of each line: only the lines Syndicator adds. Its count texts by their shape (a colour code first, then
-- "<word>: |c", Counts), and the few whole texts it puts on a tooltip (TIPS: the left text of its total and
-- currency lines, its hover tips), compared to its locale table's own texts (N.Texts). No fill, no cache growth.
-- The answer depends only on the text and that set (W.Index: the U.TipLines memo goes when the set is made).
-- A new tooltip text in a Syndicator update needs its name here.
local TIPS = { "INVENTORY", "ALL_CHARACTERS_COLON", "ANY_TOOLTIP_TEXT", "ALL_TOOLTIP_TEXT", "NOT_TOOLTIP_TEXT",
    "SHOW_IN_INVENTORY_TOOLTIPS", "HIDE_IN_INVENTORY_TOOLTIPS", "SHOW_IN_GOLD_SUMMARY", "HIDE_IN_GOLD_SUMMARY",
    "DELETE_CHARACTER" }
function W.Maybe(en)
    local s = U.Plain(en)
    if not s or s == "" or #s > MAXLEN then return false end
    if byte(s, 1) == 124 and find(s, ": |c", 11, true) then return true end
    local set = N.Texts(TIPS)
    return set ~= nil and set[s] == true
end
function W.Index() return N.Gen() end

-- A field the game formats itself (a popup's text with its %s): our template as it is, only when each slot is a
-- value or a free name and it has no plural mark.
function W.Field(en)
    local s = U.Plain(en)
    if not s or s == "" or #s > MAXLEN or find(s, CYR) then return nil end
    local k = Key(s)
    local uk, sorts = ns.SYN[k], ns.SORT[k]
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
