-- UADD - Syndicator: readers for its chat lines that glue our words to the player's own text (lesson 13: kept as typed)
-- or to values, used only by Chat.lua. Each gives our whole line or nil (the English stays: no half lines, lesson 27).
--   * W.Reply: a /syn reply after its prefix: a whole text of ours, or a head and a tail of ours around the name the
--     player typed (a character, a guild, a command word), with "true"/"false" (Lua's tostring) as так/ні.
--   * W.Head: the /syns header: our word in its colour, then the term the player typed.
--   * W.Syns: a /syns result line: its indent, where the item is (our word) glued to its coloured count, then the
--     character, the guild or a link, kept; or its red "no results" line.

local _, ns = ...
local U = UADD
local find, sub, byte = string.find, string.sub, string.byte

local W, N = ns.Words, ns.Names
local CYR = "[\208-\210]"
local MAXLEN = 400

-- Code literals of its /syn replies (not in its locale table), by hash.
local K = {
    CHAR = "Code.e99bec39",           -- before a character name
    GUILD = "Code.75bafc01",          -- before a guild name
    UNKNOWN = "Code.6fed547b",        -- before an unknown command word
    REMOVED = "Code.fd403bac",        -- after the name
    HIDDEN = "Code.e0c83112",         -- after the name, before true / false
}
local WHERE = { "BAGS_LOWER", "BANK_LOWER", "MAIL_LOWER", "EQUIPPED_LOWER", "VOID_LOWER", "AUCTIONS_LOWER", "GUILD_LOWER",
    "WARBAND_LOWER" }
local FLAG = { ["true"] = "так", ["false"] = "ні" }   -- Lua's own words, not Syndicator's

local Key, Piece, Coloured = N.Key, W.Piece, W.Coloured

-- A name the player typed or owns, kept as it is: one line, no codes.
local function Name(s)
    return s ~= "" and #s <= 80 and not find(s, "[|\n]")
end

local function Reply(s)
    local whole = W.P.Exact(s)
    if whole then return whole end
    local q1 = find(s, "'", 1, true)
    if not q1 then return nil end
    local head = sub(s, 1, q1)
    local hk = Key(head)
    if hk ~= K.CHAR and hk ~= K.GUILD and hk ~= K.UNKNOWN then return nil end
    local q2, at = nil, q1 + 1
    while true do
        local q = find(s, "'", at, true)
        if not q then break end
        q2, at = q, q + 1
    end
    if not q2 or q2 == q1 then return nil end
    local name, tail = sub(s, q1 + 1, q2 - 1), sub(s, q2)
    if not Name(name) then return nil end
    local hu = Piece(head, hk)
    if not hu then return nil end
    if hk == K.UNKNOWN then
        return tail == "'" and (hu .. name .. tail) or nil
    end
    local tu = Piece(tail, K.REMOVED)
    if tu then return hu .. name .. tu end
    for flag, ua in pairs(FLAG) do
        if #tail > #flag and sub(tail, -#flag) == flag then
            tu = Piece(sub(tail, 1, -#flag - 1), K.HIDDEN)
            if tu then return hu .. name .. tu .. ua end
        end
    end
    return nil
end

local function Head(s)
    local open, inner, after = Coloured(s)
    if not open then return nil end
    local uk = Piece(inner, N.Name("SEARCHED_EVERYWHERE_COLON"))
    return uk and (open .. uk .. "|r" .. after) or nil
end

local function Syns(s)
    local i = 1
    while byte(s, i) == 32 do i = i + 1 end
    if i < 8 then return nil end
    local indent, rest = sub(s, 1, i - 1), sub(s, i)
    local word, open, after
    if byte(rest, 1) == 124 then
        local inner
        open, inner, after = Coloured(rest)
        if not open then return nil end
        if after == "" then
            local uk = Piece(inner, N.Name("NO_RESULTS_FOUND"))
            return uk and (indent .. open .. uk .. "|r") or nil
        end
        word = inner
    else
        local c = find(rest, "|c", 1, true)
        if not c or c == 1 then return nil end
        word, after = sub(rest, 1, c - 1), sub(rest, c)
        if find(word, "|", 1, true) then return nil end
    end
    local wk = Key(word)
    if not N.Set(WHERE)[wk] then return nil end
    local _, ce = find(after, "^|c%x%x%x%x%x%x%x%x x[%d%.,]+|r")
    if not ce then return nil end
    local count, tail = sub(after, 1, ce), sub(after, ce + 1)
    if tail ~= "" and byte(tail, 1) ~= 32 then return nil end
    if find(tail, ":warband:", 1, true) then return nil end   -- a warband link (mainline): its English text, all English
    local uk = Piece(word, wk)
    if not uk then return nil end
    return indent .. (open and (open .. uk .. "|r") or uk) .. count .. tail
end

local function Safe(fn)
    return function(en)
        local s = U.Plain(en)
        if not s or s == "" or #s > MAXLEN or find(s, CYR) then return nil end
        local ok, uk = pcall(fn, s)
        if not ok then W.Failed(uk) return nil end
        return type(uk) == "string" and uk ~= s and uk or nil
    end
end
W.Reply, W.Head, W.Syns = Safe(Reply), Safe(Head), Safe(Syns)
