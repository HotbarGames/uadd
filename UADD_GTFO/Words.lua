-- UADD - GTFO: our Ukrainian for one whole English text of GTFO. data/text*.lua knows ours by the hash of
-- each text (T, in ns.GTFO) and what each slot of a template holds (S, in ns.SORT: v value, f free name, n game name,
-- t our text). No English of GTFO is stored here.
-- A text is tried, in order:
--   1. whole (U.Shapes' Exact);
--   2. as a template with its slots filled (U.Shapes: values, dates, links, names through UALL Forever or ClassicUA),
--      then the plural marks {one|few|many} after its last number (U.Plural);
--   3. a text of several lines: each line as above; one line with English words left: the whole text stays English.
--   4. a text GTFO glues from pieces (lessons 6, 31), each piece read alone; one unknown piece: all English:
--      its page header "GTFO <version> - <ours>"; the delay "<number> <ours>"; one whole text of ours in one colour
--      code ("|cFFFFFFFF...|r", its minimap menu's tooltip); a line "(<ours>)" (a tooltip's second part).
-- Anything else: nil, the English stays (no half lines, lesson 27).
-- No free name sits inside its lines but the version, which its templates hold as an f slot.

local _, ns = ...
local U = UADD
local find, sub = string.find, string.sub

ns.GTFO = ns.GTFO or {}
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

P = U.Shapes(ns.GTFO, ns.SORT, { key = "gtfo", Line = Ours })
W.P = P

local cache, ncache = {}, 0
local MISS = false

local function Key(s) return "Code." .. U.Hash(s) end

local function Plain(s)
    if s == "" then return nil end
    local uk = P.Exact(s)
    if uk then return uk end
    uk = P.Shapes(s)
    if type(uk) == "string" and uk ~= "" then return U.Plural(uk, true) end
    return nil
end

-- 4. Glued pieces: each is a whole text of ours, else nil (the line stays English). One anchored find each, no
-- two open-ended captures over one line (lesson 22).
local HEAD = "GTFO "
local function Glued(s)
    if sub(s, 1, #HEAD) == HEAD then                              -- "GTFO <version> - <ours>"
        local at = find(s, " - ", #HEAD + 1, true)
        local ver = at and sub(s, #HEAD + 1, at - 1)
        if ver and find(ver, "^[%w%.%-]+$") and find(ver, "%d") then
            local uk = P.Exact(sub(s, at + 3))
            return uk and (HEAD .. ver .. " - " .. uk) or nil
        end
        return nil
    end
    local num, word = s:match("^(%d+%.?%d*) (%a+)$")              -- the delay: "<number> <ours>"
    if num then
        local uk = P.Exact(word)
        return uk and (num .. " " .. uk) or nil
    end
    local open, inner = s:match("^(|c%x%x%x%x%x%x%x%x)([^|]+)|r$")  -- one colour code around a whole text
    if open then
        local uk = Plain(inner)
        return uk and (open .. uk .. "|r") or nil
    end
    inner = s:match("^%(([^()|]+)%)$")                            -- "(<ours>)"
    if inner then
        local uk = Plain(inner)
        return uk and ("(" .. uk .. ")") or nil
    end
    -- a template whose slot sits inside its one colour code ("... |cFFFFFFFF%s|r ..."): the run's inside is the
    -- slot, filled by its SORT letter (t: a whole text of ours); plain finds only (lesson 22)
    local a = find(s, "|c", 1, true)
    local r = a and find(s, "|r", a + 10, true)
    if r and r > a + 10 and not find(s, "|c", a + 2, true) then
        return P.Fill(s, { { a = a + 10, b = r - 1, en = sub(s, a + 10, r - 1) } })
    end
    return nil
end

local function Whole(s)
    if s == "" then return nil end
    return Plain(s) or Glued(s)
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
        if U.Fault then pcall(U.Fault, "gtfo", tostring(uk)) end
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
    if ns.GTFO[Key(s)] ~= nil then return true end
    local inner = s:match("^|c%x%x%x%x%x%x%x%x([^|]+)|r$")       -- its minimap menu's coloured line
    return inner ~= nil and ns.GTFO[Key(inner)] ~= nil
end

-- A field the game formats itself (a popup's text with its %s): our template as it is, only when each slot is a
-- value or a free name and it has no plural mark.
function W.Field(en)
    local s = U.Plain(en)
    if not s or s == "" or #s > MAXLEN or find(s, CYR) then return nil end
    local k = Key(s)
    local uk, sorts = ns.GTFO[k], ns.SORT[k]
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
