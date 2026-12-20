-- UADD - BigWigs: our Ukrainian for one whole English text of BigWigs. data/text*.lua knows ours by the hash of
-- each text as it is drawn (T, in ns.BW) and what each slot of a template holds (S, in ns.SORT: v value, f free name,
-- n game name, t our text). No English of BigWigs is stored here.
-- A text is tried, in order:
--   1. whole (U.Shapes' Exact);
--   2. as a template with its slots filled (U.Shapes: values, links, names through ClassicUA, then UALL Forever),
--      then the plural marks {one|few|many} after its last number (U.Plural);
--   3. a text of several lines: each line as above; one line with English words left: the whole text stays English.
-- W.Text(en) also knows how the addon wraps a text of its own (lessons 6 and 7): icons (|T...|t) before and after,
-- and one colour around it all (its chat copy of a message, its prints): the wrap stays, the text inside is asked.
-- Anything else: nil, the English stays (no half lines, lesson 27).

local _, ns = ...
local U = UADD
local find, sub, byte = string.find, string.sub, string.byte

-- Not U.Safe (lesson 19): hooks that also put the English back must run after an off for errors. An error is
-- reported and counted as U.Safe does (5 turn the module off); it never throws. Here, in the first file, because
-- Swap.lua uses it while it loads.
function ns.Guard(fn)
    return function(...)
        local ok, err = pcall(fn, ...)
        if ok then return end
        err = tostring(err)
        pcall(U.ReportError, err)
        if type(U.Fault) == "function" then pcall(U.Fault, "bw", err) end
    end
end

ns.BW = ns.BW or {}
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

P = U.Shapes(ns.BW, ns.SORT, { key = "bw", Line = Ours, names = { "spell", "npc", "item", "zone" } })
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
        if U.Fault then pcall(U.Fault, "bw", tostring(uk)) end
        return nil
    end
    if type(uk) ~= "string" or uk == "" or uk == s then uk = nil end
    if uk or not P.asked then                     -- a game name not known yet: asked again later, never kept
        if ncache >= MAXCACHE then cache, ncache = {}, 0 end
        cache[s], ncache = uk or MISS, ncache + 1
    end
    return uk
end

-- ── Wrapped texts ─────────────────────────────────────────────────────────────────────────────

-- Spaces, icons (|T...|t) and atlas icons (|A...|a) at both ends, and one colour around the rest: (head, text, tail).
-- Its options glue spaces before a word ("  " .. a slash command's line) and an atlas before a dropdown's word.
-- Each step is anchored and bounded.
local function Peel(s)
    local head, tail = "", ""
    for _ = 1, 4 do
        local _, b = find(s, "^ *|T[^|]*|t *")
        if not b then _, b = find(s, "^ *|A[^|]*|a *") end
        if not b then _, b = find(s, "^ +") end
        if not b then break end
        head, s = head .. sub(s, 1, b), sub(s, b + 1)
    end
    for _ = 1, 4 do
        local a = find(s, " *|T[^|]*|t *$") or find(s, " *|A[^|]*|a *$")
        if not a and byte(s, -1) == 32 then      -- end spaces: counted from the end (no unanchored " +$" scan)
            a = #s
            while a > 1 and byte(s, a - 1) == 32 do a = a - 1 end
        end
        if not a then break end
        tail, s = sub(s, a) .. tail, sub(s, 1, a - 1)
    end
    if #s > 12 and find(s, "^|c%x%x%x%x%x%x%x%x") and sub(s, -2) == "|r" then
        head, tail, s = head .. sub(s, 1, 10), "|r" .. tail, sub(s, 11, -3)
    end
    return head, s, tail
end
W.Peel = Peel                                     -- for the checks

local waited = false                              -- this W.Text asked a game name not known yet: keep no answer

-- Our Ukrainian for a text as the addon shows it (wrapped or not), or nil. W.Waited(): a game name it asked is not
-- known yet (the caller keeps no answer, asks again later).
function W.Text(en)
    local s = U.Plain(en)
    waited = false
    if not s or s == "" or #s > MAXLEN then return nil end
    P.asked = false
    local uk = W.Translate(s)
    if P.asked then waited = true end
    if uk then return uk end
    if not find(s, "|", 1, true) and byte(s, 1) ~= 32 and byte(s, -1) ~= 32 then return nil end
    local head, core, tail = Peel(s)
    if core == s or core == "" then return nil end
    P.asked = false
    uk = W.Translate(core)
    if P.asked then waited = true end
    return uk and (head .. uk .. tail) or nil
end
function W.Waited() return waited end

-- Cheap (lesson 12): may this tooltip or chat line be ours? A whole-text hash only (one leading icon peeled, an
-- anchored test): no fill, no cache growth.
function W.Maybe(en)
    local s = U.Plain(en)
    if not s or s == "" or #s > MAXLEN or find(s, CYR) then return false end
    if ns.BW[Key(s)] ~= nil then return true end
    local _, b = find(s, "^|T[^|]*|t *")             -- an options tree label: its icon, a space, the word
    return b ~= nil and b < #s and ns.BW[Key(sub(s, b + 1))] ~= nil
end

-- A field the game formats itself (a popup's text with its %s): our template as it is, only when each slot is a
-- value or a free name and it has no plural mark.
function W.Field(en)
    local s = U.Plain(en)
    if not s or s == "" or #s > MAXLEN or find(s, CYR) then return nil end
    local k = Key(s)
    local uk, sorts = ns.BW[k], ns.SORT[k]
    if type(uk) ~= "string" then return nil end
    if sorts == nil then return W.Translate(s) end
    if type(sorts) ~= "string" or find(sorts, "[^vf]") or find(uk, "{", 1, true) then return nil end
    return uk
end

-- The texts its plugins' frames drew ours lately (Swap.lua): English -> ours as drawn (the last 8). BigWigs draws a
-- message, then writes its chat copy (the same text, an icon maybe before it), so the copy of a template whose slots
-- were all known gets the very words drawn (Chat.lua); a line drawn English (a name unknown, not known yet) has none.
local drawn, ndrawn = {}, 0
function W.Note(en, uk)
    if type(en) ~= "string" or type(uk) ~= "string" then return end
    if drawn[en] == nil then
        if ndrawn >= 8 then drawn, ndrawn = {}, 0 end
        ndrawn = ndrawn + 1
    end
    drawn[en] = uk
end
-- Ours as drawn for a chat line that is one of those texts, or one with a leading icon (kept), or nil. Cheap: a table
-- look-up, one anchored find.
function W.Copy(s)
    if type(s) ~= "string" or ndrawn == 0 then return nil end
    local uk = drawn[s]
    if uk then return uk end
    local _, b = find(s, "^|T[^|]*|t")
    uk = b and drawn[sub(s, b + 1)]
    return uk and (sub(s, 1, b) .. uk) or nil
end

W.Gen = 0                                        -- one more on each Forget of new data (Gui.lua's kept answers go)
function W.Forget(same)
    if not same then W.Gen = W.Gen + 1 end
    cache, ncache = {}, 0
    drawn, ndrawn = {}, 0
    pcall(P.Forget)
end
function W.CacheSize() return ncache end
