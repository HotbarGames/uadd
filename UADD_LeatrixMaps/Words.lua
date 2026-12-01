-- UADD - Leatrix Maps: our Ukrainian for one whole English text of Leatrix Maps. data/text*.lua knows ours by the hash
-- of each text (T, in ns.LM) and what each slot of a template holds (S, in ns.SORT: v value, f free name, n game name,
-- t our text). No English of Leatrix Maps is stored here.
--
-- For Pins.lua (and any other part of this module):
--   ns.Words.Translate(en) -> our Ukrainian for one whole English text (all the steps below), or nil. nil also while
--     the module is off or the hold key is held (ns.WordsWanted), so a caller never puts ours in then.
--   ns.Words.Piece(en)     -> our Ukrainian for one piece the addon glues into a line (one L word: "Dungeon", a
--     "Boat to" before a zone), whole or as a template, with no dressing taken off; nil the same way. The caller glues
--     the line itself and keeps the whole line English when one piece is nil (lessons 6, 27).
--   ns.Words.Raw(en)       -> what Translate gives, but also while off or held: for the walker (U.Walk keeps the hold
--     key itself), the chat hook and the missed list.
--
-- A text is tried, in order:
--   1. whole (U.Shapes' Exact);
--   2. as a template with its slots filled (U.Shapes: values, links, names through UALL Forever or ClassicUA), then the
--      plural marks {one|few|many} after its last number (U.Plural);
--   3. as one piece the addon dressed in code (Piece below), each part ours or the whole text English;
--   4. a text of several parts: lines (a line break, or the "|n" its tooltips glue with), or two sentences it glues
--      with two spaces: each part as above; one part with English words left: the whole text stays English (lessons
--      6, 27: no half lines).
-- Pieces Leatrix Maps glues in code (Leatrix_Maps.lua, by its helpers; lessons 6 and 15):
--   * a checkbox label with "*" after it (the option needs a reload: MakeCB), and its tooltip's last line "* " and the
--     reload note;
--   * a lock reason glued at load in its own colour, with a "." after it, or "<reason> <part> <module>." (Lock). Its
--     only part today is ElvUI's own name of one of its modules (several words): kept as ElvUI shows it, known by its
--     hash (ELVUI below); any other part of several words keeps the whole line English;
--   * a colour code before a text, and "|r" after it (or a colour code left at a line's end): its key buttons' grey
--     "none";
--   * its first-run print: our word, its slash command in green, our sentence (FIRST below).
-- Anything else: nil, the English stays.

local _, ns = ...
local U = UADD
local find, sub, byte = string.find, string.sub, string.byte

ns.LM = ns.LM or {}
ns.SORT = ns.SORT or {}

local W = {}
ns.Words = W

local CYR = "[\208-\210]"
local MAXLEN, MAXLINES, MAXCACHE = 600, 16, 400
local SLASH = " |cff00ff00/ltm|r "                -- its first-run print glues its slash command so (FIRST)
local TWO = "  "                                  -- two sentences glued with two spaces (its discovery tooltip)
-- Another addon's part a lock reason names, by the hash of its name (its length, then U.Hash): ElvUI's world map
-- skin module, Lock's only call (Leatrix_Maps.lua, its ElvUI check).
local ELVUI = { [16] = "610be04d" }
local P

-- A `t` slot: a whole text of ours.
local function Ours(x)
    if type(x) ~= "string" or x == "" or #x > 60 then return nil end
    return P.Exact(x)
end

P = U.Shapes(ns.LM, ns.SORT, { key = "lm", Line = Ours })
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

-- "<reason> <part> <module>": the lock reason with the name of another addon's part (Lock, at its load). The reason
-- and the word "module" ours; the part a single word of ours, or another addon's name known by its hash (kept as it
-- is). Else nil.
local function Reason(s)
    local a = find(s, " [^ ]+$")
    if not a then return nil end
    local tail = sub(s, a + 1)
    local head = sub(s, 1, a - 1)
    local ukT = Whole(tail)
    if not ukT then return nil end
    for len, hash in pairs(ELVUI) do
        if #head > len + 1 and byte(head, #head - len) == 32 then
            local part = sub(head, -len)
            if U.Hash(part) == hash and not find(part, CYR) then
                local ukR = Whole(sub(head, 1, #head - len - 1))
                return ukR and (ukR .. " (" .. ukT .. " " .. part .. ")") or nil
            end
        end
    end
    local b = find(head, " [^ ]+$")
    if not b then return nil end
    local part, reason = sub(head, b + 1), sub(head, 1, b - 1)
    local ukR, ukP = Whole(reason), Whole(part)
    if not (ukR and ukP) then return nil end
    return ukR .. " (" .. ukT .. " " .. ukP .. ")"
end

-- Its first-run print: "<word> |cff00ff00/ltm|r <sentence>", both ours, the command as it is.
local function First(s)
    local at = find(s, SLASH, 2, true)
    if not at then return nil end
    local a, b = Whole(sub(s, 1, at - 1)), Whole(sub(s, at + #SLASH))
    return a and b and (a .. SLASH .. b) or nil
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
        if inner then return inner .. "." end
    end
    return First(s)
end

-- A text of several parts, split at sep (a line break, the "|n" its tooltips use, or two spaces between sentences):
-- each part ours, or one with no words at all. One part left English: the whole text stays English.
local Lines
Lines = function(s, sep)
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
            if not uk and sep == "|n" and find(one, "\n", 1, true) then uk = Lines(one, "\n") end
            if not uk and sep ~= TWO and find(one, TWO, 1, true) then uk = Lines(one, TWO) end
            if not uk then return nil end
            out[n], any = uk, true
        end
        pos = e + w
    end
    return any and table.concat(out, sep) or nil
end

local function Look(s)
    local uk = Piece(s, 0)
    if uk == nil and find(s, "|n", 1, true) then uk = Lines(s, "|n") end
    if uk == nil and find(s, "\n", 1, true) then uk = Lines(s, "\n") end
    if uk == nil and find(s, TWO, 1, true) then uk = Lines(s, TWO) end
    return uk
end

local function Wanted()
    local f = ns.WordsWanted
    return type(f) == "function" and f() == true
end

-- Our Ukrainian for one whole English text, or nil; also while off or held (the walker, the chat hook, missed).
function W.Raw(en)
    local s = U.Plain(en)
    if not s or s == "" or #s > MAXLEN or find(s, CYR) or not find(s, "%a") then return nil end
    local hit = cache[s]
    if hit ~= nil then return hit or nil end
    P.asked = false
    local ok, uk = pcall(Look, s)
    if not ok then
        pcall(U.ReportError, tostring(uk))
        if U.Fault then pcall(U.Fault, "lm", tostring(uk)) end
        return nil
    end
    if type(uk) ~= "string" or uk == "" or uk == s then uk = nil end
    if uk or not P.asked then                     -- a game name not known yet: asked again later, never kept
        if ncache >= MAXCACHE then cache, ncache = {}, 0 end
        cache[s], ncache = uk or MISS, ncache + 1
    end
    return uk
end

-- The same, nil while the module is off or the hold key is held (for Pins.lua and the tooltips).
function W.Translate(en)
    if not Wanted() then return nil end
    return W.Raw(en)
end

-- One piece the addon glues (one L word or template), whole: no colour, "*" or line split taken off.
function W.Piece(en)
    if not Wanted() then return nil end
    local s = U.Plain(en)
    if not s or s == "" or #s > MAXLEN or find(s, CYR) or not find(s, "%a") then return nil end
    local ok, uk = pcall(Whole, s)
    if not ok then
        pcall(U.ReportError, tostring(uk))
        if U.Fault then pcall(U.Fault, "lm", tostring(uk)) end
        return nil
    end
    if type(uk) ~= "string" or uk == "" or uk == s then return nil end
    return uk
end

-- The first part of a text, bare: up to its first "|n" or line break, its colour code, "* ", a "*" or "." at its end,
-- or the word before its slash command. Plain finds only (lesson 22).
local function Head(s)
    local e = find(s, "|n", 1, true)
    local e2 = find(s, "\n", 1, true)
    if e2 and (not e or e2 < e) then e = e2 end
    if e then s = sub(s, 1, e - 1) end
    if ColourAt(s, 1) then s = sub(s, 11) end
    if sub(s, 1, 2) == "* " then s = sub(s, 3) end
    local at = find(s, SLASH, 2, true) or find(s, TWO, 2, true)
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
    if ns.LM[Key(s)] ~= nil then return true end
    local h = Head(s)
    return h ~= s and h ~= "" and ns.LM[Key(h)] ~= nil
end

-- The same for a chat line, cheaper still (every chat line of the game passes): the whole text, and a second hash only
-- for a line with its slash command glued in (its first-run print).
function W.ChatMaybe(en)
    local s = U.Plain(en)
    if not s or s == "" or #s > MAXLEN or find(s, CYR) then return false end
    if ns.LM[Key(s)] ~= nil then return true end
    local at = find(s, SLASH, 2, true)
    return at ~= nil and ns.LM[Key(sub(s, 1, at - 1))] ~= nil
end

-- A field the game formats itself (a text with its %s): our template as it is, only when each slot is a value or a
-- free name and it has no plural mark.
function W.Field(en)
    local s = U.Plain(en)
    if not s or s == "" or #s > MAXLEN or find(s, CYR) then return nil end
    local k = Key(s)
    local uk, sorts = ns.LM[k], ns.SORT[k]
    if type(uk) ~= "string" then return nil end
    if sorts == nil then return W.Raw(s) end
    if type(sorts) ~= "string" or find(sorts, "[^vf]") or find(uk, "{", 1, true) then return nil end
    return uk
end

function W.Forget()
    cache, ncache = {}, 0
    pcall(P.Forget)
end
function W.CacheSize() return ncache end
W.Head, W.Reason, W.First = Head, Reason, First   -- for the checks
