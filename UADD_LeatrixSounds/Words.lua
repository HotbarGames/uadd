-- UADD - Leatrix Sounds: our Ukrainian for one whole English text of Leatrix Sounds. data/text*.lua knows ours by the hash of
-- each text (T, in ns.LS) and what each slot of a template holds (S, in ns.SORT: v value, f free name, n game name,
-- t our text). No English of Leatrix Sounds is stored here: a word the code must know is kept as its hash.
-- A text is tried, in order:
--   1. whole (U.Shapes' Exact);
--   2. as a template with its slots filled (U.Shapes: values, names through UALL Forever or ClassicUA), then the
--      plural marks {one|few|many} after its last number (U.Plural);
--   3. as one piece the addon glued in code (Piece below), each part ours or the whole text English;
--   4. a text of several lines (the "|n" its help glues with, or a line break): each line as above, a line with no
--      words kept as it is; one line left English: the whole text stays English (lessons 6, 27: no half lines).
-- Pieces Leatrix Sounds glues in code (Leatrix_Sounds.lua; lessons 6, 7 and 15):
--   * a colour code before a text, "|r" after it (its headings, its list's messages, its help's gold titles);
--   * its sound kit word and a kit number (a menu title, line 3389), and that with a count in brackets after it
--     (its chat line, 3354);
--   * the word after the number of results (header, 731): a number (with its thousands commas) and that word, the
--     plural form picked by the number (U.Plural);
--   * its help's version line (2051): its version word, the version (digits and dots) and, after it, its game title
--     (a text of its own, ours only when it is a text of ours);
--   * "<left> |cffaaaaaa(<inner>)": its kit list rows (role labels and a count) and its kit titles (the kit word and
--     number, then a template of ours in grey brackets; a mob's or a mount's name on the left is a game name: the
--     whole line English, lesson 9);
--   * labels joined by ", " (its role labels, 4278): each ours, or the whole text English.
-- Anything else: nil, the English stays. A sound path never matches (no key of ours has one; Screen refuses "#").

local _, ns = ...
local U = UADD
local find, sub, byte, match = string.find, string.sub, string.byte, string.match

ns.LS = ns.LS or {}
ns.SORT = ns.SORT or {}

local W = {}
ns.Words = W

local CYR = "[\208-\210]"
local MAXLEN, CHATMAX, MAXLINES, MAXCACHE, MAXLIST = 4000, 400, 64, 400, 16
local GREY = "|cffaaaaaa("
-- Hashes of the words the code glues (U.Hash, as tools/hashtext.py): its sound kit word, its version word, and the
-- two words after the number of results (one result, more results).
local KIT, VERSION = "Code.5d1aa896", "Code.d3b8d42b"
local COUNT = { ["Code.192fd704"] = true, ["Code.3f2ab7f7"] = true }
local P

local function Key(s) return "Code." .. U.Hash(s) end

local function Digits(x) return type(x) == "string" and x ~= "" and not find(x, "[^%d]") end

-- A `t` slot: a whole text of ours, a template of ours with numbers in it (its "all N selected" text inside a kit
-- title), or a bare number (a sound file's number in the same slot).
local function Ours(x, d)
    if type(x) ~= "string" or x == "" or #x > 60 then return nil end
    if Digits(x) then return x end
    local uk = P.Exact(x)
    if uk then return uk end
    if (d or 0) >= 1 or not find(x, "%d") then return nil end
    uk = P.Shapes(x, (d or 0) + 1)
    if type(uk) == "string" and uk ~= "" then return U.Plural(uk, true) end
    return nil
end

P = U.Shapes(ns.LS, ns.SORT, { key = "ls", Line = Ours })
W.P = P

local cache, ncache = {}, 0
local MISS = false

local function Whole(s)
    if s == "" then return nil end
    local uk = P.Exact(s)
    if uk then return uk end
    if #s > 200 then return nil end
    uk = P.Shapes(s)
    if type(uk) == "string" and uk ~= "" then return U.Plural(uk, true) end
    return nil
end

-- Our word for one hash key, or nil.
local function Word(k)
    local uk = ns.LS[k]
    return type(uk) == "string" and uk ~= "" and uk or nil
end

-- A colour code at s's byte i: its 10 bytes, else nil.
local function ColourAt(s, i)
    if sub(s, i, i + 1) ~= "|c" then return nil end
    local c = sub(s, i, i + 9)
    if #c == 10 and not find(c, "[^%x]", 3) then return c end
    return nil
end

-- Its sound kit word and a kit number.
local function Numbered(s)
    local head, num = match(s, "^(.-) (%d+)$")
    if not head or head == "" or Key(head) ~= KIT then return nil end
    local w = Word(KIT)
    return w and (w .. " " .. num) or nil
end

-- A number of results (digits and its thousands commas) and the word after it.
local function Count(s)
    local num, word = match(s, "^(%d[%d,]*) ([^%d]+)$")
    if not num or not COUNT[Key(word)] then return nil end
    local w = Word(Key(word))
    return w and U.Plural(num .. " " .. w, true) or nil
end

-- Its help's version line: the version word, a version, and its game title after it (ours, or the line English).
local function Version(s)
    local head, ver, rest = match(s, "^([^ ]+) (%d[%d%.]*)(.*)$")
    if not head or Key(head) ~= VERSION then return nil end
    local w = Word(VERSION)
    if not w then return nil end
    if rest == "" then return w .. " " .. ver end
    if byte(rest, 1) ~= 32 then return nil end
    local title = Whole(sub(rest, 2))
    return title and (w .. " " .. ver .. " " .. title) or nil
end

local Piece

-- "<left> |cffaaaaaa(<inner>)": both ours (a bare count inside is a value), the glue between them kept as it is.
local function Grey(s, depth)
    local a = find(s, GREY, 2, true)
    if not a or byte(s, -1) ~= 41 then return nil end              -- ")"
    local left, inner = sub(s, 1, a - 1), sub(s, a + #GREY, -2)
    local e = #left
    while e > 0 and byte(left, e) == 32 do e = e - 1 end
    local core, glue = sub(left, 1, e), sub(left, e + 1)
    if sub(core, -2) == "|r" then core, glue = sub(core, 1, -3), "|r" .. glue end
    if core == "" or inner == "" then return nil end
    local ukL = Piece(core, depth + 1)
    if not ukL then return nil end
    local ukI = Digits(inner) and inner or Piece(inner, depth + 1)
    return ukI and (ukL .. glue .. GREY .. ukI .. ")") or nil
end

-- "<head> (<inner>)" at the end: both ours (a bare number inside is a value).
local function Parens(s, depth)
    if byte(s, -1) ~= 41 then return nil end                       -- ")"
    local a, i = nil, 1
    while true do
        local b = find(s, " (", i, true)
        if not b then break end
        a, i = b, b + 2
    end
    if not a or a < 2 then return nil end
    local head, inner = sub(s, 1, a - 1), sub(s, a + 2, -2)
    if inner == "" then return nil end
    local ukH = Piece(head, depth + 1)
    if not ukH then return nil end
    local ukI = Digits(inner) and inner or Piece(inner, depth + 1)
    return ukI and (ukH .. " (" .. ukI .. ")") or nil
end

-- Labels joined by ", ": each ours, or nil.
local function List(s, depth)
    local out, n, pos = {}, 0, 1
    while pos <= #s + 1 do
        local e = find(s, ", ", pos, true) or (#s + 1)
        local one = sub(s, pos, e - 1)
        n = n + 1
        if n > MAXLIST or one == "" then return nil end
        local uk = Piece(one, depth + 1)
        if not uk then return nil end
        out[n] = uk
        pos = e + 2
    end
    return n > 1 and table.concat(out, ", ") or nil
end

-- One piece of a line, as the addon dressed it (see the top). depth: how far inside a piece this is.
Piece = function(s, depth)
    if s == "" then return nil end
    local uk = Whole(s)
    if uk then return uk end
    if depth > 4 or #s < 2 then return nil end
    local c = ColourAt(s, 1)
    if c then
        local inner = Piece(sub(s, 11), depth + 1)
        return inner and (c .. inner) or nil
    end
    if sub(s, -2) == "|r" then
        local inner = Piece(sub(s, 1, -3), depth + 1)
        return inner and (inner .. "|r") or nil
    end
    if find(s, GREY, 2, true) then return Grey(s, depth) end
    uk = Numbered(s) or Count(s) or Version(s) or Parens(s, depth)
    if uk then return uk end
    if find(s, ", ", 1, true) then return List(s, depth) end
    return nil
end

-- A text of several lines, split at sep (the "|n" its help glues with, or a line break): each line ours, or one with
-- no words at all. One line left English: the whole text stays English.
local function Lines(s, sep)
    local out, n, any, pos = {}, 0, false, 1
    local w = #sep
    while pos <= #s + 1 do
        local e = find(s, sep, pos, true) or (#s + 1)
        local one = sub(s, pos, e - 1)
        n = n + 1
        if n > MAXLINES then return nil end
        if not find(one, "%a") or (ColourAt(one, 1) and #one == 10) then
            out[n] = one
        else
            local uk = Piece(one, 0)
            if not uk and sep ~= "\n" and find(one, "\n", 1, true) then uk = Lines(one, "\n") end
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
        if U.Fault then pcall(U.Fault, "ls", tostring(uk)) end
        return nil
    end
    if type(uk) ~= "string" or uk == "" or uk == s then uk = nil end
    if uk or not P.asked then                     -- a game name not known yet: asked again later, never kept
        if ncache >= MAXCACHE then cache, ncache = {}, 0 end
        cache[s], ncache = uk or MISS, ncache + 1
    end
    return uk
end

-- Cheap (lesson 12): may this line be ours? A whole-text hash only: no fill, no cache growth.
function W.Maybe(en)
    local s = U.Plain(en)
    if not s or s == "" or #s > CHATMAX or find(s, CYR) then return false end
    return ns.LS[Key(s)] ~= nil
end

-- The same for a chat line (every chat line of the game passes): the whole text; then, only for a line ending in
-- ")" with " (" in it, the hash of the part before its kit number (its kit chat line, 3354).
function W.ChatMaybe(en)
    local s = U.Plain(en)
    if not s or s == "" or #s > CHATMAX or find(s, CYR) then return false end
    if ns.LS[Key(s)] ~= nil then return true end
    if byte(s, -1) ~= 41 then return false end                     -- ")"
    local a = find(s, " (", 2, true)
    if not a then return false end
    local head = match(sub(s, 1, a - 1), "^(.-) %d+$")
    return head ~= nil and head ~= "" and Key(head) == KIT
end

-- A field the game formats itself: our template as it is, only when each slot is a value or a free name and it has
-- no plural mark. (Leatrix Sounds has no popups of its own; kept for the checks' common calls.)
function W.Field(en)
    local s = U.Plain(en)
    if not s or s == "" or #s > CHATMAX or find(s, CYR) then return nil end
    local k = Key(s)
    local uk, sorts = ns.LS[k], ns.SORT[k]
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
W.Key = Key                                       -- for the checks and Menu.lua
