-- UADD - Forever UwU: our Ukrainian for one whole English text of Forever UwU. data/text*.lua knows ours by the hash of
-- each text (T, in ns.UWU) and what each slot of a template holds (S, in ns.SORT: v value, f free name, n game name,
-- t our text). No English of Forever UwU is stored here.
-- A text is tried, in order:
--   1. whole (U.Shapes' Exact);
--   2. as a template with its slots filled (U.Shapes: values, dates, links, names through UALL Forever or ClassicUA),
--      then the plural marks {one|few|many} after its last number (U.Plural);
--   3. a count with its English plural ending in a slot ("%d new sound%s, ..."; letter p in tools/uwu_rules.py): the
--      number found, the ending read off ("" for 1, "s" else), our {one|few|many} after the number (Ending);
--   4. one free slot that holds a name in small letters or the player's command words (a clip's name before its
--      "new" tag, "/roar, /rawr", the command word in a print): Shapes keeps no small-letter word in an f slot
--      (lesson 7), so a run of 1 to 6 whole words is tried as the slot, the rest must be a key of ours marked f
--      (Free). The slot is kept as it is: 60 bytes at most, one line, no colour code, no Cyrillic.
--   5. a text of several lines: each line as above; one line with English words left: the whole text stays English.
-- Anything else: nil, the English stays (no half lines, lesson 27).
-- Lines it glues from pieces (the counter's "N total, best N", the count line with its best fight, the prints with
-- the command word) are keyed whole, as they show (tools/uwu_rules.py SYNTH): one key, no piece of them alone.

local _, ns = ...
local U = UADD
local find, sub, gsub, tonumber, tostring = string.find, string.sub, string.gsub, tonumber, tostring

ns.UWU = ns.UWU or {}
ns.SORT = ns.SORT or {}

local W = {}
ns.Words = W

local CYR = "[\208-\210]"
local MAXLEN, MAXLINES, MAXCACHE = 400, 12, 1024   -- about 550 clip names and their "new" lines fit
local P

-- A `t` slot: a whole text of ours.
local function Ours(x)
    if type(x) ~= "string" or x == "" or #x > 60 then return nil end
    return P.Exact(x)
end

P = U.Shapes(ns.UWU, ns.SORT, { key = "uwu", Line = Ours })
W.P = P

local cache, ncache = {}, 0
local MISS = false

local function Key(s) return "Code." .. U.Hash(s) end

-- 3. "%d ...%s, ...": the first number, the ending just before the first comma after it.
local function Ending(s)
    local a, b = find(s, "%d+")
    if not a or b - a > 6 then return nil end
    local c = find(s, ",", b + 1, true)
    if not c then return nil end
    local n = tonumber(sub(s, a, b))
    local cut = c
    if n ~= 1 then
        if sub(s, c - 1, c - 1) ~= "s" then return nil end
        cut = c - 1
    end
    local k = Key(sub(s, 1, a - 1) .. "%d" .. sub(s, b + 1, cut - 1) .. "%s" .. sub(s, c))
    local uk = ns.UWU[k]
    if ns.SORT[k] ~= "vp" or type(uk) ~= "string" then return nil end
    local filled, hits = gsub(uk, "%%d", tostring(n), 1)
    if hits ~= 1 or find(filled, "%", 1, true) then return nil end
    return U.Plural(filled, true)
end

-- 4. One free slot: (key, slot text) of the first run of whole words that leaves a key of ours marked f.
local MAXSLOT, MAXRUN, MAXTOKENS = 60, 6, 24
local function SlotOk(x)
    return x ~= "" and #x <= MAXSLOT and not find(x, "\n", 1, true) and not find(x, "|", 1, true)
        and not find(x, CYR)
end
local starts, ends = {}, {}
local function FreeKey(s)
    if #s > MAXLEN then return nil end
    local n = 0
    for a, b in string.gmatch(s, "()%S+()") do
        n = n + 1
        if n > MAXTOKENS then return nil end
        starts[n], ends[n] = a, b
    end
    for i = 1, n do
        for j = i, math.min(n, i + MAXRUN - 1) do
            local e = ends[j]
            for cut = 0, 1 do                      -- the slot's last word with or without its stop mark
                local stop = e - cut
                if cut == 0 or find(sub(s, stop, stop), "^[%.,:;!?]$") then
                    local x = sub(s, starts[i], stop - 1)
                    local k = Key(sub(s, 1, starts[i] - 1) .. "%s" .. sub(s, stop))
                    if ns.SORT[k] == "f" and type(ns.UWU[k]) == "string" and SlotOk(x) then return k, x end
                end
            end
        end
    end
    return nil
end
local function Free(s)
    local k, x = FreeKey(s)
    if not k then return nil end
    local uk = ns.UWU[k]
    local a, b = find(uk, "%s", 1, true)
    if not a or find(uk, "%s", b + 1, true) or find(uk, "{", 1, true) then return nil end
    return sub(uk, 1, a - 1) .. x .. sub(uk, b + 1)
end

local function Whole(s)
    if s == "" then return nil end
    local uk = P.Exact(s)
    if uk then return uk end
    uk = P.Shapes(s)
    if type(uk) == "string" and uk ~= "" then return U.Plural(uk, true) end
    return Ending(s) or Free(s)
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
        if U.Fault then pcall(U.Fault, "uwu", tostring(uk)) end
        return nil
    end
    if type(uk) ~= "string" or uk == "" or uk == s then uk = nil end
    if uk or not P.asked then                     -- a game name not known yet: asked again later, never kept
        if ncache >= MAXCACHE then cache, ncache = {}, 0 end
        cache[s], ncache = uk or MISS, ncache + 1
    end
    return uk
end

-- Cheap (lesson 12): may this tooltip line of the game be ours? A whole-text hash, then (a line of a few words with
-- a "/": its emote tooltip's commands) the free-slot keys; no fill, no cache growth. Chat.lua keeps its answers by
-- text (U.TipLines memo, lesson 53).
function W.Maybe(en)
    local s = U.Plain(en)
    if not s or s == "" or #s > MAXLEN or find(s, CYR) then return false end
    if ns.UWU[Key(s)] ~= nil then return true end
    return find(s, "/", 1, true) ~= nil and #s <= 160 and FreeKey(s) ~= nil
end
W.FreeKey, W.Ending, W.Free = FreeKey, Ending, Free     -- for the checks

-- A field the game formats itself (a popup's text with its %s): our template as it is, only when each slot is a
-- value or a free name and it has no plural mark.
function W.Field(en)
    local s = U.Plain(en)
    if not s or s == "" or #s > MAXLEN or find(s, CYR) then return nil end
    local k = Key(s)
    local uk, sorts = ns.UWU[k], ns.SORT[k]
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
