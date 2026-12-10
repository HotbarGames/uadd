-- UADD - Road to Sixty: the parts Journal.lua's readers are built from (lessons 6, 31, 50). A piece of the addon is
-- known by the hash of its English (data/text*.lua keys; no English of Road to Sixty is kept here), a game name
-- (zone, NPC, item, spell) only through a UADD.UALL route (lesson 20), a character's name is kept as it is
-- (lesson 13). Any part not known gives nil; a route that answers "wait" marks the line not to be kept (lesson 34).
-- Plain finds only (lesson 22).

local _, ns = ...
local U = UADD
local find, sub, match = string.find, string.sub, string.match

local P = {}
ns.JournalParts = P

local CYR = "[\208-\210]"
local MAXCUTS = 12
local waited, waits = false, 0
P.CYR, P.MAXLEN = CYR, 300

-- The keys of the addon's pieces (Code.<hash of its English>) that these parts read.
local INSIDE, IN, TO = "Code.000eb1e1", "Code.0b87f7bc", "Code.7c709788"
local UNKNOWN, INSTANCE = "Code.9b3bb635", "Code.02aa85ba"
local GROUPS = { ["Code.0dddcd95"] = true, ["Code.7c8bb125"] = true }
local SHORT, NOTHING = "Code.7ea310b6", "Code.7ed4460f"
local LEVEL, MAPLINE, PLAYED = "Code.399f67fa", "Code.d16f1ff0", "Code.b0229344"

local function Key(s) return "Code." .. U.Hash(s) end
local function Our(k)
    local v = ns.RTS[k]
    return type(v) == "string" and v ~= "" and v or nil
end
local function Is(s, k) return type(s) == "string" and s ~= "" and Key(s) == k end

-- A route said "wait" since the last Unwait.
function P.Unwait() waited = false end
function P.Waited() return waited end
-- How many waits so far (never reset): a caller compares it before and after, leaving Unwait's flag alone.
function P.Waits() return waits end

-- A game name through the names core (U.NameText, UADD/Names.lua: ClassicUA first, then UALL Forever), asked whole
-- (a suffix item "X of Y" is one name: never cut); nil when no source has it. The core's answer is Cyrillic with no
-- Latin left but a Roman numeral (lessons 6, 68: a mixed name is no answer), kept by text; a wait is never kept
-- (lesson 34) and marks the line not to be kept here either. A quest's title goes to the Quest route with no id.
local WHOLE = { whole = true }
local function Route(kind, en)
    if type(en) ~= "string" or en == "" or #en > 80 or find(en, "[|\n]") then return nil end
    if type(U.NameText) ~= "function" then return nil end
    local ok, ua, wait = pcall(U.NameText, en, kind, WHOLE)
    if not ok then return nil end
    if wait then waited, waits = true, waits + 1 end
    if type(ua) ~= "string" or ua == "" or not find(ua, CYR) then return nil end
    return ua
end
local function Zone(x) return Route("zone", x) end
local function Npc(x) return Route("npc", x) end
local function Item(x) return Route("item", x) end
local function Spell(x) return Route("spell", x) end
local function Quest(x) return Route("quest", x) end

-- Its durations in our units (as its "ago" rows read): days and hours, hours and minutes, minutes.
local function Dur(x)
    local d, h = match(x, "^(%d+)d (%d+)h$")
    if d then return d .. " дн. " .. h .. " год" end
    local m
    h, m = match(x, "^(%d+)h (%d+)m$")
    if h then return h .. " год " .. m .. " хв" end
    m = match(x, "^(%d+)m$")
    if m then return m .. " хв" end
    return nil
end

-- The last place of a plain mark in s, or nil.
local function Last(s, mark)
    local at, from = nil, 1
    for _ = 1, MAXCUTS do
        local a = find(s, mark, from, true)
        if not a then break end
        at, from = a, a + 1
    end
    return at
end

-- A character's name as it is: one word, maybe its realm after a dash; no code, no space.
local function Name(x)
    if #x == 0 or #x > 40 or find(x, "[%s|,]") or not find(x, "^[%u\192-\255]") then return nil end
    return x
end

-- Our template text with its %s/%d filled in order (plain, so a % in a name is no pattern).
local function Fill(uk, ...)
    local out, from = {}, 1
    for i = 1, select("#", ...) do
        local a = find(uk, "%%[sd]", from)
        if not a then return nil end
        out[#out + 1] = sub(uk, from, a - 1) .. select(i, ...)
        from = a + 2
    end
    if find(uk, "%%[sd]", from) then return nil end
    return table.concat(out) .. sub(uk, from)
end

-- Where something happened: a zone, inside an instance, or one of its words.
local function Where(x)
    if Is(x, UNKNOWN) or Is(x, INSTANCE) then return Our(Key(x)) end
    if Is(sub(x, 1, 7), INSIDE) then
        local name = Zone(sub(x, 8))
        local head = Our(INSIDE)
        return name and head and head .. name or nil
    end
    return Zone(x)
end

-- A move: in a zone, or from one place to another.
local function Route2(x)
    if Is(sub(x, 1, 3), IN) then
        local name = Zone(sub(x, 4))
        return name and "Зона: " .. name or nil
    end
    local from, cuts = 1, 0
    while cuts < MAXCUTS do
        local a = find(x, " ", from, true)
        if not a then break end
        cuts = cuts + 1
        if Is(sub(x, a, a + 3), TO) then
            local l, r = Zone(sub(x, 1, a - 1)), Zone(sub(x, a + 4))
            return l and r and l .. " - " .. r or nil
        end
        from = a + 1
    end
    return nil
end

-- A group's kind with its time: the kind alone, or ", " and a duration.
local function Group(x)
    local c = find(x, ", ", 1, true)
    local head = c and sub(x, 1, c - 1) or x
    if not GROUPS[Key(head)] then return nil end
    local uk = Our(Key(head))
    if not uk or not c then return uk end
    local rest = sub(x, c + 2)
    local dur = Dur(rest) or (Is(rest, SHORT) and Our(SHORT)) or nil
    return dur and uk .. ", " .. dur or nil
end

-- What was taken: "N name, N name" (each an item) or its "nothing" word.
local function Taken(x)
    if Is(x, NOTHING) then return Our(NOTHING) end
    local out, from = {}, 1
    for _ = 1, MAXCUTS do
        local c = find(x, ", ", from, true)
        local one = sub(x, from, (c or #x + 1) - 1)
        local n, name = match(one, "^(%d+) (.+)$")
        local ua = n and Item(name)
        if not ua then return nil end
        out[#out + 1] = n .. " " .. ua
        if not c then return table.concat(out, ", ") end
        from = c + 2
    end
    return nil
end

-- A level and where (a death row): its template with the level and the place.
local function LevelWhere(x)
    local sp = find(x, " ", 1, true)
    local dash = find(x, " - ", 1, true)
    if not sp or not dash or sp > dash then return nil end
    local lvl = sub(x, sp + 1, dash - 1)
    if not find(lvl, "^%d+$") and lvl ~= "?" then return nil end
    if Key(sub(x, 1, sp) .. "%s - %s") ~= LEVEL then return nil end
    local place, uk = Where(sub(x, dash + 3)), Our(LEVEL)
    return place and uk and Fill(uk, lvl, place) or nil
end

-- "<duration> played" (a Characters row part, the map's together line).
local function Played(x)
    local sp = Last(x, " ")
    if not sp or not Is(sub(x, sp), PLAYED) then return nil end
    local dur, tail = Dur(sub(x, 1, sp - 1)), Our(PLAYED)
    return dur and tail and dur .. tail or nil
end

-- The map's info line: its template, a level, a zone and a date.
local function MapLine(x)
    local sp = find(x, " ", 1, true)
    local d1 = find(x, " - ", 1, true)
    local d2 = d1 and find(x, " - ", d1 + 3, true)
    if not sp or not d2 or find(x, " - ", d2 + 3, true) then return nil end
    local lvl = sub(x, sp + 1, d1 - 1)
    if not find(lvl, "^%d+$") or Key(sub(x, 1, sp) .. "%d - %s - %s") ~= MAPLINE then return nil end
    local place, date, uk = Zone(sub(x, d1 + 3, d2 - 1)), U.DateUk(sub(x, d2 + 3)), Our(MAPLINE)
    if not date or not find(date, CYR) then return nil end
    return place and uk and Fill(uk, lvl, place, date) or nil
end

-- An item in its brackets (a History loot row's title): bare, in its colour, or its whole item link. Only the name
-- inside goes to the Item route; every other byte (the colour, the link's payload, the brackets) is kept as it is.
-- Any other shape, an odd name or a name no source has: nil (the English stays whole).
local function Bracket(x)
    if type(x) ~= "string" or #x > P.MAXLEN then return nil end
    local o = find(x, "[", 1, true)
    local c = o and find(x, "]", o + 1, true)
    if not c then return nil end
    local pre, name, post = sub(x, 1, o - 1), sub(x, o + 1, c - 1), sub(x, c + 1)
    if name == "" or find(name, "[%[%]|]") or find(name, "^%s") or find(name, "%s$") then return nil end
    local shape = (pre == "" and post == "")
        or (post == "|r" and find(pre, "^|c%x%x%x%x%x%x%x%x$"))
        or (post == "|h|r" and find(pre, "^|c%x%x%x%x%x%x%x%x|Hitem:[^|]*|h$"))
    if not shape then return nil end
    local ua = Item(name)
    return ua and pre .. "[" .. ua .. "]" .. post or nil
end

P.Key, P.Our, P.Is = Key, Our, Is
P.Zone, P.Npc, P.Item, P.Spell, P.Quest = Zone, Npc, Item, Spell, Quest
P.Dur, P.Last, P.Name, P.Fill = Dur, Last, Name, Fill
P.Where, P.Route2, P.Group, P.Taken = Where, Route2, Group, Taken
P.LevelWhere, P.Played, P.MapLine, P.Bracket = LevelWhere, Played, MapLine, Bracket
