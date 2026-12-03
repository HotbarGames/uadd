-- UADD.MissedText: how the recorder (Missed.lua) reads one text: colour codes and names out, a value or a
-- name told from a sentence, a slot put back as %s by the module's index, and whether a text is worth noting.
-- Pure helpers, no state; Missed.lua makes the table and calls them at run time (this file loads right after it).

local U = UADD
local T = U.MissedText

local MAX_LEN, INFO_LEN = 300, 120     -- MAX_LEN: the same as Missed.lua's
local NAME_LEN, SLOT_LEN = 60, 40

local function Strip(t)
    return (t:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|T.-|t", ""):gsub("|H.-|h(.-)|h", "%1"))
end

-- Names out: an item or player link becomes <link>, a quoted text (a name the player typed) "<name>".
local function Mask(t)
    return (t:gsub("|H.-|h.-|h", "<link>"):gsub('"[^"\n]*"', '"<name>"'))
end

-- A value shown as it is: no letters but a unit of 1 to 3 right after a digit ("1,234", "4h 03m").
local function IsValue(c)
    local from = 1
    while true do
        local a, b = c:find("[A-Za-z]+", from)
        if not a then return true end
        if b - a > 2 or a == 1 or not c:find("^%d", a - 1) then return false end
        from = b + 1
    end
end

-- 1 to 5 words, each capitalised (or a small joining word after the first): a name, a place, an item.
local SMALL = { of = 1, the = 1, de = 1, ["and"] = 1, a = 1, an = 1, ["in"] = 1, on = 1, to = 1, ["for"] = 1,
    with = 1, from = 1, at = 1 }
local function NameLike(c, most)
    c = c:match("^%s*(.-)%s*$")
    if c == "" or #c > (most or NAME_LEN) or c:find("[^%w%s'%-]") or c:find("%s%s") then return false end
    local n = 0
    for w in c:gmatch("%S+") do
        n = n + 1
        if n > 5 or not (w:find("^%u") or (n > 1 and SMALL[w])) then return false end
    end
    return true
end

-- The kind of game name `c` is ("zone", "npc", "item", "spell", "text": a quest title), when a name route
-- gives Ukrainian for it; else nil. A "wait" answer (combat, the key held) is no answer: the text stays a maybe name.
-- The Text route also knows the game's UI words ("Close"): there only two capitalised words or more count.
local KINDS = { "Zone", "Npc", "Item", "Spell", "Text" }
local function UallKind(c)
    local L = U.UALL
    if type(L) ~= "table" then return nil end
    local title = c:find("^%u%S*%s+%u") ~= nil
    for _, kind in ipairs(KINDS) do
        local fn = (title or kind ~= "Text") and L[kind]
        local ok, ua = pcall(function() return type(fn) == "function" and fn(c) or nil end)
        if ok and type(ua) == "string" and ua ~= c and ua:find("[\208-\211]") then return kind:lower() end
    end
end

-- At most INFO_LEN bytes, never a cut letter (a trailing part of a multi-byte letter goes too).
local function Short(s)
    s = U.Plain(s)
    if not s or #s <= INFO_LEN then return s end
    return (s:sub(1, INFO_LEN):gsub("[\192-\255][\128-\191]*$", ""))
end

-- The text with each slot that holds a name or a value as %s, when the module's index matches a
-- template (its words around the slot are the addon's own); nil when none matches.
local function Shape(idx, s)
    if type(idx) ~= "table" or not idx.Match then return nil end
    local ok, id, caps = pcall(idx.Match, idx, s)
    local d = ok and id and idx:Template(id)
    if type(d) ~= "table" or type(d.len) ~= "table" or type(caps) ~= "table" then return nil end
    local out, lit, pos = {}, {}, 1
    for i = 1, #caps do
        local L, c = tonumber(d.len[i]) or 0, caps[i]
        out[#out + 1] = s:sub(pos, pos + L - 1)
        lit[#lit + 1] = out[#out]
        pos = pos + L
        if s:sub(pos, pos + #c - 1) ~= c then return nil end
        local plain = Strip(c)
        out[#out + 1] = (#plain <= SLOT_LEN and (NameLike(plain, SLOT_LEN) or IsValue(plain))) and "%s" or c
        pos = pos + #c
    end
    out[#out + 1] = s:sub(pos)
    lit[#lit + 1] = out[#out]
    if not table.concat(lit, " "):find("%a.-%a.-%a") then return nil end   -- the addon's words: 3 letters at least
    return table.concat(out)
end

-- Worth noting: an English text a person reads, not a value, a name the module keeps, or prose.
local function Worth(spec, t)
    if #t > MAX_LEN or t:find("[\208-\210][\128-\191]") then return false end
    local c = Strip(t)
    local words = c:gsub("<link>", ""):gsub('"<name>"', ""):gsub("%%s", "")
    if not words:find("[A-Za-z][A-Za-z]") or IsValue(words) then return false end
    if spec and spec.title and c:match("^%s*(.-)%s*$") == spec.title then return false end
    if spec and spec.keep and spec.keep(t, c) then return false end
    return true
end

T.Strip, T.Mask, T.NameLike, T.UallKind = Strip, Mask, NameLike, UallKind
T.Short, T.Shape, T.Worth = Short, Shape, Worth
