-- UADD - Road to Sixty: its tooltip lines the code builds from parts (lessons 6, 31, 50): the map scrub's date and
-- played time, and a gear bar's source, when and worn lines. A part is known by the hash of its English (data keys;
-- no English of Road to Sixty is kept here), a game name only through a UADD.UALL route (lesson 20: an NPC, an
-- item, a zone, a quest's title), a character's name kept as it is (lesson 13). One part not known: the whole line
-- stays English (lesson 27). Plain finds and short bounded loops only (lesson 22). T.Maybe is the tooltip gate's
-- cheap part for these shapes (lessons 12, 50): hashes and one anchored find, no route, no fill.

local _, ns = ...
local U = UADD
local find, sub, byte, gsub, match = string.find, string.sub, string.byte, string.gsub, string.match

local T = {}
ns.Tips = T

local P = ns.JournalParts
local Key, Our, Is, Fill, Dur, Name = P.Key, P.Our, P.Is, P.Fill, P.Dur, P.Name
local CYR = P.CYR
local MAXLEN, MAXHEAD, MAXWHEN = 160, 4, 40

-- The keys of the parts (Code.<hash of its English>).
local PLAYED, THISLEVEL = "Code.14ff1b04", "Code.cd418c21"          -- the map scrub's played line: head, tail
local LEVELAT, WEEKAT = "Code.a0d33c66", "Code.08bce918"            -- a gear bar's when: a level, a week at the cap
local WORNNEXT = "Code.e2fa1c2e"                                    -- worn until a when, replaced by an item
local TAILWHEN = { ["Code.7308e22f"] = true, ["Code.1ca21ec9"] = true }   -- a sentence ending in a when
-- glued source lines with a game name (tools/rts_source.py GLUED): the route each name goes through
local NAMED = { ["Code.766b0b86"] = P.Npc, ["Code.774e93da"] = P.Npc, ["Code.ec7cd32e"] = P.Quest }
-- the map's date (Map.lua's format: day, short month, year, time)
local DATE = "^%d%d? %a%a%a %d%d%d%d, %d%d:%d%d$"
-- "<head>%d - %s": a level, then the map's date (a path's first and last trip, a scrub point): the head's key
local LEVELDATE = { ["Code.83a6ef2d"] = true, ["Code.667eca79"] = true, ["Code.16a2068b"] = true }
local PLACE, MAXROUTE = "^%u[%a' :%-]*$", 80                        -- a "<zone> to <zone>" line: letters only

-- A when ("level N", "week N at N") as ours, or nil.
local function When(x)
    if #x > MAXWHEN or not find(x, "^%l") then return nil end
    local form, n = gsub(x, "%d+", "%%d")
    local k = Key(form)
    if (k == LEVELAT and n == 1) or (k == WEEKAT and n == 2) then
        local uk = Our(k)
        if not uk then return nil end
        if n == 1 then return Fill(uk, match(x, "%d+")) end
        local a, b = match(x, "(%d+)%D+(%d+)")
        return a and Fill(uk, a, b) or nil
    end
    return nil
end

-- A when that ends at e: where it starts and ours, or nil. It is two words ("level N") or four ("week N at N").
local function WhenAt(s, e)
    local sp, i = {}, e
    while i > 0 and e - i < MAXWHEN and #sp < 4 do
        if byte(s, i) == 32 then sp[#sp + 1] = i end
        i = i - 1
    end
    for _, n in ipairs({ 2, 4 }) do
        local a = sp[n] and sp[n] + 1 or (#sp == n - 1 and i == 0 and 1) or nil
        if a then
            local uk = When(sub(s, a, e))
            if uk then return a, uk end
        end
    end
    return nil
end

-- The map scrub's date line, through the core's month names.
local function Date(s)
    if not find(s, DATE) then return nil end
    local d = U.DateUk(s)
    return d and find(d, CYR) and d or nil
end

-- "<head>N - <date>": its key by the head before the level, the date through the core's month names; nil when it
-- is not this shape or the date is no map date; false when ours is missing.
local function LevelDate(s)
    local d = find(s, " - ", 1, true)
    if not d or d > MAXWHEN or not find(s, DATE, d + 3) then return nil end
    local sp = d - 1
    while sp > 0 and byte(s, sp) ~= 32 do sp = sp - 1 end
    local lvl = sub(s, sp + 1, d - 1)
    if sp < 1 or not find(lvl, "^%d+$") then return nil end
    local k = Key(sub(s, 1, sp) .. "%d - %s")
    if not LEVELDATE[k] then return nil end
    local uk, date = Our(k), Date(sub(s, d + 3))
    return uk and date and Fill(uk, lvl, date) or false
end

-- "<zone> to <zone>" (a path's tooltip): both through the Zone route (JournalParts.Route2), else nil.
local function Route(s)
    if #s > MAXROUTE or not find(s, " to ", 1, true) or not find(s, PLACE) then return nil end
    return P.Route2(s)
end

-- "<head><duration>" or "<head><duration><tail><duration>" (the map scrub's played time).
local function Played(s)
    local sp = find(s, " ", 1, true)
    if not sp or not Is(sub(s, 1, sp), PLAYED) then return nil end
    local head, rest = Our(PLAYED), sub(s, sp + 1)
    if not head then return false end
    local d = Dur(rest)
    if d then return head .. d end
    local c = find(rest, ", ", 1, true)
    local d1 = c and Dur(sub(rest, 1, c - 1))
    local tail = Our(THISLEVEL)
    if not d1 or not tail then return false end
    -- the tail piece, then a duration of one or two words
    local e, seen = #rest, 0
    while e > c and seen < 2 do
        if byte(rest, e) == 32 then
            seen = seen + 1
            if Is(sub(rest, c, e), THISLEVEL) then
                local d2 = Dur(sub(rest, e + 1))
                return d2 and head .. d1 .. tail .. d2 or false
            end
        end
        e = e - 1
    end
    return false
end

-- "<head> <name>": a glued source line whose name goes through its route (an NPC, a quest's title).
local function Named(s)
    local from = 1
    for _ = 1, MAXHEAD do
        local a = find(s, " ", from, true)
        if not a then return nil end
        local k = Key(sub(s, 1, a) .. "%s")
        local route = NAMED[k]
        if route then
            local uk = Our(k)
            local ua = uk and route(sub(s, a + 1))
            return ua and Fill(uk, ua) or false
        end
        from = a + 1
    end
    return nil
end

-- The part before ", <when>": a whole text of ours, one of ours with a character's name, or a zone.
local function Left(x)
    local W = ns.Words
    local uk = W and W.P and W.P.Exact(x)
    if uk then return uk end
    local from = 1
    for _ = 1, MAXHEAD do
        local a = find(x, " ", from, true)
        if not a then break end
        local k = Key(sub(x, 1, a) .. "%s")
        if ns.SORT[k] == "f" and Our(k) then
            local name = Name(sub(x, a + 1))
            return name and Fill(Our(k), name) or nil
        end
        from = a + 1
    end
    return P.Zone(x)
end

-- A gear bar's when lines: "<sentence> <when>", "<left>, <when>", "<head> <when>, <middle> <item>".
local function Worn(s)
    local a, uk = WhenAt(s, #s)
    if a then
        local k = Key(sub(s, 1, a - 1) .. "%s")
        if TAILWHEN[k] then
            local t = Our(k)
            return t and Fill(t, uk) or false
        end
        if a > 3 and sub(s, a - 2, a - 1) == ", " then
            local l = Left(sub(s, 1, a - 3))
            return l and l .. ", " .. uk or false
        end
    end
    local c = find(s, ", ", 1, true)
    a, uk = nil, nil
    if c then a, uk = WhenAt(s, c - 1) end
    if not a then return nil end
    local head, from = sub(s, 1, a - 1) .. "%s", c + 2
    for _ = 1, MAXHEAD do
        local j = find(s, " ", from, true)
        if not j then return nil end
        if Key(head .. sub(s, c, j) .. "%s") == WORNNEXT then
            local t, item = Our(WORNNEXT), P.Item(sub(s, j + 1))
            return t and item and Fill(t, uk, item) or false
        end
        from = j + 1
    end
    return nil
end

-- The gate's part for Left: the same cuts, hashes only. A zone is not asked (no route in the gate): a part that may
-- be a zone's name (a capital first, only letters, spaces, ' - :) is let in, Read asks the route.
local function LeftMaybe(x)
    local W = ns.Words
    if W and W.P and W.P.Exact(x) then return true end
    local from = 1
    for _ = 1, MAXHEAD do
        local a = find(x, " ", from, true)
        if not a then break end
        local k = Key(sub(x, 1, a) .. "%s")
        if ns.SORT[k] == "f" and Our(k) then return Name(sub(x, a + 1)) ~= nil end
        from = a + 1
    end
    return #x <= 80 and find(x, "^%u[%a' :%-]*$") ~= nil
end

-- The gate's part for Worn: true only where Worn's own cuts find one of its shapes (a TAILWHEN sentence, a part
-- LeftMaybe lets in before ", ", WORNNEXT's head), never for any line that just ends in a when.
local function WornMaybe(s)
    local a = WhenAt(s, #s)
    if a then
        local k = Key(sub(s, 1, a - 1) .. "%s")
        if TAILWHEN[k] then return Our(k) ~= nil end
        if a > 3 and sub(s, a - 2, a - 1) == ", " then return LeftMaybe(sub(s, 1, a - 3)) end
    end
    local c = find(s, ", ", 1, true)
    a = c and WhenAt(s, c - 1)
    if not a then return false end
    local head, from = sub(s, 1, a - 1) .. "%s", c + 2
    for _ = 1, MAXHEAD do
        local j = find(s, " ", from, true)
        if not j then return false end
        if Key(head .. sub(s, c, j) .. "%s") == WORNNEXT then return Our(WORNNEXT) ~= nil end
        from = j + 1
    end
    return false
end

-- Our Ukrainian for one such line; false when it is one of these shapes and must stay English (a name no source
-- has); nil when it is none of them (other readers may try).
function T.Read(s)
    if type(s) ~= "string" or s == "" or #s > MAXLEN or find(s, "[|\n]") then return nil end
    local uk = Date(s)
    if uk then return uk end
    uk = Played(s)
    if uk ~= nil then return uk end
    uk = Named(s)
    if uk ~= nil then return uk end
    uk = Route(s)
    if uk ~= nil then return uk end
    if not find(s, "%d") then return nil end
    uk = LevelDate(s)
    if uk ~= nil then return uk end
    return Worn(s)
end

-- Cheap: may this tooltip line be one of these shapes, or one of ours with its numbers in (lesson 12 again: the
-- numbers are in the hash, so a whole-text key never lets "Level 30" through)? No route, no fill.
function T.Maybe(s)
    if #s > MAXLEN or find(s, "[|\n]") then return false end
    if find(s, DATE) then return true end
    local sp = find(s, " ", 1, true)
    if not sp then return false end
    if Is(sub(s, 1, sp), PLAYED) then return true end
    -- a level and the map's date after " - " (LevelDate); a "<zone> to <zone>" line of letters only (Route): Read
    -- checks the key, asks the routes
    local d = find(s, " - ", 1, true)
    if d and d <= MAXWHEN and find(s, DATE, d + 3) then return true end
    if #s <= MAXROUTE and find(s, " to ", 1, true) and find(s, PLACE) then return true end
    local from = 1
    for _ = 1, MAXHEAD do
        local a = find(s, " ", from, true)
        if not a then break end
        if ns.RTS[Key(sub(s, 1, a) .. "%s")] ~= nil then return true end
        from = a + 1
    end
    if not find(s, "%d") then return false end
    if #s <= 60 and find(s, "^[^%%]*$") then
        if ns.RTS[Key((gsub(s, "%d+", "%%d")))] ~= nil or ns.RTS[Key((gsub(s, "%d+", "%%s")))] ~= nil then
            return true
        end
    end
    return WornMaybe(s)
end

-- For tests: the readers by name.
T.T = { When = When, WhenAt = WhenAt, Date = Date, Played = Played, Named = Named, Left = Left, Worn = Worn,
    LeftMaybe = LeftMaybe, WornMaybe = WornMaybe, LevelDate = LevelDate, Route = Route }
