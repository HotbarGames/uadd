-- UADD - Road to Sixty: the two lines it adds to another player's tooltip (PeopleTip.lua, 1.24.0): a head, then a
-- list in one colour, "<head>|c<colour><list>|r". The list is its parts joined by ", ": one word for a single time or
-- "<n> <times word>", a duration in its English units (JournalParts.Dur), "<n> <run word>" with an English plural
-- letter for more than one. Each part
-- is known by the hash of its English (data keys, tools/rts_source.py GLUED; no English of Road to Sixty is kept
-- here); the head is a template of ours ("<head>|c<colour>%s|r", sort t) and the colour code stays as it came. One
-- part not known: the whole line stays English (lessons 7, 27, 31, 78). The player's name is the game's own line of
-- that tooltip: never touched here (lesson 13).
--   * Reached through Tips.lua's two entry points, wrapped here (Tips.lua is near its size budget): T.Read, asked
--     last by Words.lua for one line, and T.Maybe, the tooltip gate's cheap part (Gate.lua; lessons 12, 53): one
--     plain find and one hash, no fill. Both refuse a "|" for their own shapes, so this shape is asked first.
--   * Plain finds and a bounded loop only (lesson 22).

local _, ns = ...
local U = UADD
local find, sub, match = string.find, string.sub, string.match

local P = ns.JournalParts
local Key, Our, Is, Fill, Dur = P.Key, P.Our, P.Is, P.Fill, P.Dur

-- The keys (Code.<hash of its English>): the two heads as templates of ours; the list's one count word; the count
-- templates ("<n> <times word>", "<n> <run word>" for a dungeon and for a raid).
local HEADS = { ["Code.e585be8a"] = true, ["Code.dc16df9d"] = true }
local ONCE = "Code.7c9bceaa"
local COUNTS = { ["Code.88b3f8bf"] = true, ["Code.d202446d"] = true, ["Code.ee51da92"] = true }
local MAXLEN, MAXPARTS = 160, 3

-- The head's template key, when s has this shape ("|c" and 8 hex digits once, "|r" only at its end), else nil.
local function Head(s)
    if #s > MAXLEN or sub(s, -2) ~= "|r" then return nil end
    local c = find(s, "|c", 1, true)
    if not c or c + 11 > #s or not find(sub(s, c + 2, c + 9), "^%x%x%x%x%x%x%x%x$") then return nil end
    local k = Key(sub(s, 1, c + 9) .. "%s|r")
    if not HEADS[k] then return nil end
    return k, sub(s, c + 10, -3)
end

-- One part of the list as ours, or nil.
local function Part(x)
    if Is(x, ONCE) then return Our(ONCE) end
    local d = Dur(x)
    if d then return d end
    local n, tail = match(x, "^(%d+)( %a[%a ]*)$")
    if not n then return nil end
    local k = Key("%s" .. tail)
    if not COUNTS[k] and n ~= "1" and sub(tail, -1) == "s" then k = Key("%s" .. sub(tail, 1, -2)) end   -- its plural
    local uk = COUNTS[k] and Our(k)
    local out = uk and Fill(uk, n)
    return out and U.Plural(out, true) or nil
end

-- Ours for the whole line; false when it has this shape and stays English; nil when it is not this shape.
local function Read(s)
    local k, list = Head(s)
    if not k then return nil end
    local head = Our(k)
    if not head or list == "" or find(list, "[|\n\128-\255]") then return false end
    local out, n, from = {}, 0, 1
    repeat
        n = n + 1
        if n > MAXPARTS then return false end
        local e = find(list, ", ", from, true)
        local uk = Part(sub(list, from, (e or #list + 1) - 1))
        if not uk then return false end
        out[n] = uk
        from = e and e + 2
    until not from
    return Fill(head, table.concat(out, ", ")) or false
end

local T = ns.Tips
local oldRead, oldMaybe = T.Read, T.Maybe

function T.Read(s)
    if type(s) == "string" then
        local uk = Read(s)
        if uk ~= nil then return uk end
    end
    return oldRead(s)
end

function T.Maybe(s)
    local k = type(s) == "string" and Head(s)
    if k and ns.RTS[k] ~= nil then return true end
    return oldMaybe(s)
end
