-- UADD - Leatrix Plus: our Ukrainian for one whole English text of Leatrix Plus. data/text*.lua knows ours by the hash of
-- each text (T, in ns.LP) and what each slot of a template holds (S, in ns.SORT: v value, f free name, n game name,
-- t our text). No English of Leatrix Plus is stored here.
-- A text is tried, in order:
--   1. whole (U.Shapes' Exact);
--   2. as a template with its slots filled (U.Shapes: values, dates, links, names through UALL Forever or ClassicUA),
--      then the plural marks {one|few|many} after its last number (U.Plural);
--   3. as one piece the addon dressed in code (Piece below), each part ours or the whole text English;
--   4. a text of several lines (a line break, or the "|n" its tooltips glue with): each line as above; one line with
--      English words left: the whole text stays English (lessons 6, 27: no half lines).
-- Pieces Leatrix Plus glues in code (Leatrix_Plus.lua, by its helpers; lessons 6 and 15):
--   * a checkbox label with "*" after it (the option needs a reload: MakeCB), and its tooltip's last line "* " and
--     the reload note;
--   * a lock reason glued at load in its own colour, with a "." after it, or "<reason> <part> <module>." (Lock);
--   * a colour code before a text, and "|r" after it (or a colour code left at a line's end);
--   * "<text>: " and a value in white (its prints and status lines): ours only when the value holds no letters (a
--     number, a time); a name or an English word in it keeps the whole line English.
-- Anything else: nil, the English stays.

local _, ns = ...
local U = UADD
local find, sub, byte = string.find, string.sub, string.byte

ns.LP = ns.LP or {}
ns.SORT = ns.SORT or {}

local W = {}
ns.Words = W

local CYR = "[\208-\210]"
local MAXLEN, MAXLINES, MAXCACHE = 600, 16, 400
local WHITE = ": |cffffffff"
local P

-- A `t` slot: a whole text of ours.
local function Ours(x)
    if type(x) ~= "string" or x == "" or #x > 60 then return nil end
    return P.Exact(x)
end

P = U.Shapes(ns.LP, ns.SORT, { key = "lp", Line = Ours })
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

-- A colour code at s's start: its 10 bytes, else nil.
local function ColourAt(s, i)
    if sub(s, i, i + 1) ~= "|c" then return nil end
    local c = sub(s, i, i + 9)
    if #c == 10 and not find(c, "[^%x]", 3) then return c end
    return nil
end

-- "<reason> <part> <module>": the lock reason with the name of another addon's part (Lock, at its load). Each of
-- the three ours, or nil. The part and the word "module" are single words of the addon (L), never a free name.
local function Reason(s)
    local a = find(s, " [^ ]+$")
    if not a then return nil end
    local tail = sub(s, a + 1)
    local head = sub(s, 1, a - 1)
    local b = find(head, " [^ ]+$")
    if not b then return nil end
    local part, reason = sub(head, b + 1), sub(head, 1, b - 1)
    local ukR, ukP, ukT = Whole(reason), Whole(part), Whole(tail)
    if not (ukR and ukP and ukT) then return nil end
    return ukR .. " (" .. ukT .. " " .. ukP .. ")"
end

-- One piece of a line, as the addon dressed it (see the top). depth: a colour inside a colour is not looked into.
local Piece
Piece = function(s, depth)
    if s == "" then return nil end
    local uk = Whole(s)
    if uk then return uk end
    if depth > 3 or #s < 2 then return nil end
    -- a colour code before, "|r" or another colour code after
    local c = ColourAt(s, 1)
    if c then
        local inner = Piece(sub(s, 11), depth + 1)
        return inner and (c .. inner) or nil
    end
    if sub(s, -2) == "|r" then
        local inner = Piece(sub(s, 1, -3), depth + 1)
        return inner and (inner .. "|r") or nil
    end
    if #s > 10 and ColourAt(s, #s - 9) then
        local inner = Piece(sub(s, 1, -11), depth + 1)
        return inner and (inner .. sub(s, -10)) or nil
    end
    -- "* " and the reload note; a label with "*" after it
    if sub(s, 1, 2) == "* " then
        local inner = Whole(sub(s, 3))
        return inner and ("* " .. inner) or nil
    end
    if byte(s, -1) == 42 then                     -- "*"
        local inner = Whole(sub(s, 1, -2))
        return inner and (inner .. "*") or nil
    end
    -- a lock reason with "." after it (Lock adds it), alone or with another addon's part
    if byte(s, -1) == 46 then                     -- "."
        local core = sub(s, 1, -2)
        local inner = Whole(core) or Reason(core)
        return inner and (inner .. ".") or nil
    end
    -- "<text>: |cffffffff<value>": the value with no letters (a number, a time, a version)
    local at = find(s, WHITE, 2, true)
    if at then
        local value = sub(s, at + #WHITE)
        if not find(value, "%a") or (find(value, "|r", 1, true) and not find((value:gsub("|r", "")), "%a")) then
            local head = Whole(sub(s, 1, at - 1))
            return head and (head .. sub(s, at)) or nil
        end
    end
    return nil
end

-- A text of several lines, split at sep (a line break, or the "|n" its tooltips use): each line ours, or one with no
-- words at all. One line left English: the whole text stays English.
local function Lines(s, sep)
    local out, n, any, pos = {}, 0, false, 1
    local w = #sep
    while pos <= #s + 1 do
        local e = find(s, sep, pos, true) or (#s + 1)
        local one = sub(s, pos, e - 1)
        n = n + 1
        if n > MAXLINES then return nil end
        if not find(one, "%a") then
            out[n] = one
        else
            local uk = Piece(one, 0)
            if not uk and find(one, "\n", 1, true) and sep ~= "\n" then uk = Lines(one, "\n") end
            if not uk then return nil end
            out[n], any = uk, true
        end
        pos = e + w
    end
    return any and table.concat(out, sep) or nil
end

-- Its durability line after a death (its print: two words of L around a whole percent, a "." after it):
-- "<Code.127ff946> <n>% <Code.5312a87e>.". Ours only when both parts are those two keys and n is a bare number of 1-3
-- digits; else nil (the whole line English, lesson 6). The cheap test first (lesson 12): a "." at the end and "% "
-- after a digit, then two hashes. Since 1.60.50 worn slots may follow in a colour (Slots.lua Tail): all ours or nil.
local DUR_A, DUR_B = "Code.127ff946", "Code.5312a87e"
local function Durability(s)
    local slots
    if sub(s, -3) == ".|r" then
        local at = find(s, ". |c", 1, true)
        slots = at and ns.Slots.Tail(sub(s, at + 2), Whole)
        if not slots then return nil end
        s = sub(s, 1, at)
    end
    if byte(s, -1) ~= 46 then return nil end                       -- "."
    local e = find(s, "% ", 2, true)
    if not e then return nil end
    local before = sub(s, 1, e - 1)
    local d = e                                   -- the first digit before "% ", at most 3 back (no pattern scan)
    while d > 1 and e - d < 4 do
        local c = byte(before, d - 1)
        if not c or c < 48 or c > 57 then break end
        d = d - 1
    end
    if d == e or d < 3 or e - d > 3 or byte(before, d - 1) ~= 32 then return nil end
    local head, tail = sub(before, 1, d - 2), sub(s, e + 2, -2)
    if head == "" or tail == "" or Key(head) ~= DUR_A or Key(tail) ~= DUR_B then return nil end
    local a, b = ns.LP[DUR_A], ns.LP[DUR_B]
    if type(a) ~= "string" or type(b) ~= "string" or a == "" or b == "" then return nil end
    return a .. " " .. sub(before, d) .. "% " .. b .. "." .. (slots and " " .. slots or "")
end
W.Durability = Durability                         -- for the checks (feed it the real line)

local function Look(s)
    local uk = Durability(s)
    if uk then return uk end
    uk = Piece(s, 0)
    if uk == nil and find(s, "|n", 1, true) then uk = Lines(s, "|n") end
    if uk == nil and find(s, "\n", 1, true) then uk = Lines(s, "\n") end
    return uk or ns.Slots.One(s)                  -- last: a word of its own ("Back") is not a slot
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
        if U.Fault then pcall(U.Fault, "lp", tostring(uk)) end
        return nil
    end
    if type(uk) ~= "string" or uk == "" or uk == s then uk = nil end
    if uk or not P.asked then                     -- a game name not known yet: asked again later, never kept
        if ncache >= MAXCACHE then cache, ncache = {}, 0 end
        cache[s], ncache = uk or MISS, ncache + 1
    end
    return uk
end

-- The first part of a text, bare: up to its first "|n" or line break, its colour code, "* ", a "*" or "." at its end,
-- or the head before ": |cffffffff". Plain finds only (lesson 22).
local function Head(s)
    local e = find(s, "|n", 1, true)
    local e2 = find(s, "\n", 1, true)
    if e2 and (not e or e2 < e) then e = e2 end
    if e then s = sub(s, 1, e - 1) end
    if ColourAt(s, 1) then s = sub(s, 11) end
    if sub(s, 1, 2) == "* " then s = sub(s, 3) end
    local at = find(s, WHITE, 2, true)
    if at then return sub(s, 1, at - 1) end
    if sub(s, -2) == "|r" then s = sub(s, 1, -3) end
    local last = byte(s, -1)
    if last == 42 or last == 46 then s = sub(s, 1, -2) end
    return s
end

-- Cheap (lesson 12): may this line (a tooltip line, a chat line with no prefix) be ours? Two hashes at most: the whole
-- text, then its bare first part (Head). No fill, no cache growth.
function W.Maybe(en)
    local s = U.Plain(en)
    if not s or s == "" or #s > MAXLEN or find(s, CYR) then return false end
    if ns.Slots.One(s) or ns.LP[Key(s)] ~= nil then return true end
    local h = Head(s)
    return h ~= s and h ~= "" and ns.LP[Key(h)] ~= nil
end

-- The same for a chat line, cheaper still (every chat line of the game passes): the whole text, and a second hash
-- only for a line in the shape of its prints with a value ("<text>: " and white).
function W.ChatMaybe(en)
    local s = U.Plain(en)
    if not s or s == "" or #s > MAXLEN or find(s, CYR) then return false end
    if ns.LP[Key(s)] ~= nil then return true end
    local at = find(s, WHITE, 2, true)
    if at ~= nil then return ns.LP[Key(sub(s, 1, at - 1))] ~= nil end
    return Durability(s) ~= nil                   -- one "." byte test, one plain find, then two hashes at most
end

-- A field the game formats itself (a popup's text with its %s): our template as it is, only when each slot is a
-- value or a free name and it has no plural mark.
function W.Field(en)
    local s = U.Plain(en)
    if not s or s == "" or #s > MAXLEN or find(s, CYR) then return nil end
    local k = Key(s)
    local uk, sorts = ns.LP[k], ns.SORT[k]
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
W.Head = Head                                     -- for the checks
