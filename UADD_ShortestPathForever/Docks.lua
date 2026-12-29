-- UADD - Shortest Path Forever: the tracker's departures block (lesson 42 again), for Journey.lua: a dock's title
-- (Core.lua DockTitle), the destinations of its rows (Timetable.Destination), a ride's title ("On board to <title>"),
-- and for Words.lua a status with two or more countdowns. The addon glues them from plain data (Data/Transports.lua,
-- no L), so no key holds the whole: each piece is read alone, all or nothing.
--   lift, tram   "<site>, <stop>"; the site "<town>, <lift word>", "<town> lift" (a template of ours) or a town alone
--   boat, zep.   "<town> <landing>" or "<town> <compass word> <landing>" (UI/Map.lua DockPierName, its L words)
--   destination  "<stop or zone>" joined by its "%s, then %s" (found by the joiner's hash)
-- A stop and a lift word only by their keys here (the same keys as tools/spf_rules.py DOCK_WORDS: test_spf_text); a
-- town, a zone or a tram station only through the zone route (Journey.lua's Name, lesson 9), ours put after a comma.
-- Loaded after Journey.lua: its Put, Name and "not now" flag; Journey.lua and Words.lua call these at translate time.

local _, ns = ...
local J, W = ns.Journey, ns.Words
local find, sub, byte, match = string.find, string.sub, string.byte, string.match
local Key, Put, Name, Waited = W.Key, J.Put, J.Name, J.Waited

local MAXLEN, MAXNAME = 400, 80
local STOPS = { ["Code.0b8826f8"] = true, ["Code.a9edb65a"] = true, ["Code.d2332bb0"] = true, ["Code.d2332baf"] = true }
local LIFTS = { ["Code.f36dd7d7"] = true, ["Code.7ffa253f"] = true, ["Code.11a69241"] = true, ["Code.58f47987"] = true,
    ["Code.d4c71b79"] = true, ["Code.cbd12d23"] = true }
local SITES = { ["Code.32abbaec"] = true }                                          -- "<town> lift"
local LANDS = { ["Code.7c95cac6"] = true, ["Code.10710056"] = true, ["Code.6794ce62"] = true, ["Code.addc0347"] = true }
local PIERS = { ["Code.32adec4d"] = true, ["Code.88b76d8e"] = true, ["Code.0b2b699a"] = true, ["Code.51729e7f"] = true }
local COMPASS = { ["Code.7c961db2"] = true, ["Code.cdb8e01d"] = true, ["Code.100459f0"] = true, ["Code.cdc2cff3"] = true,
    ["Code.7ca00d88"] = true, ["Code.fb1fbb3b"] = true, ["Code.105ee138"] = true, ["Code.fb15cb65"] = true }
local THEN = "Code.6b89c730"                                                        -- "%s, then %s"
local COMMA, MAXCALLS = ", ", 6
J.DOCK_KEYS = { STOPS, LIFTS, SITES }                                               -- for the harness (DOCK_WORDS)

local function Our(x, set)
    local k = Key(x)
    local t = set[k] and ns.SPF[k]
    return type(t) == "string" and t or nil
end

-- Our stop word after a comma: its first letter small (А-Я, Є, І, Ї, Ґ).
local function Lower1(s)
    local a, b = byte(s, 1, 2)
    if a == 208 and b and b >= 144 and b <= 159 then return string.char(208, b + 32) .. sub(s, 3) end
    if a == 208 and b and b >= 160 and b <= 175 then return string.char(209, b - 32) .. sub(s, 3) end
    if a == 208 and (b == 132 or b == 134 or b == 135) then return string.char(209, b + 16) .. sub(s, 3) end
    if a == 210 and b == 144 then return "\210\145" .. sub(s, 3) end
    return s
end

local function Last(s, ch)
    local p, at = nil, 1
    while true do
        local x = find(s, ch, at, true)
        if not x then return p end
        p, at = x, x + 1
    end
end

-- A town or zone: words that each start with a capital ("of" between), then the zone route only.
local function Town(x)
    if x == "" or #x > MAXNAME then return nil end
    local at = 1
    while at <= #x do
        local e = find(x, " ", at, true) or (#x + 1)
        local c = byte(x, at)
        if not (c and c >= 65 and c <= 90) and sub(x, at, e - 1) ~= "of" then return nil end
        at = e + 1
    end
    return Name(x, "zone")
end

local function Stop(x)
    local s = Our(x, STOPS)
    if s then return Lower1(s) end
    return Town(x)
end

local function Site(x)
    local c = find(x, COMMA, 1, true)
    if c then
        local w = Our(sub(x, c + 2), LIFTS)
        local town = w and Town(sub(x, 1, c - 1))
        return town and (town .. COMMA .. w) or nil
    end
    local sp = Last(x, " ")
    if sp then
        local k = Key("%s" .. sub(x, sp))
        local t = SITES[k] and ns.SPF[k]
        if type(t) == "string" then
            local town = Town(sub(x, 1, sp - 1))
            return town and Put(t, town) or nil
        end
    end
    local uk = Town(x)
    if uk or Waited() then return uk end
    return Town("The " .. x)          -- "Great Lift": the sources know it by the game's own name, "The Great Lift"
end

local function Pier(x)
    local sp = Last(x, " ")
    if not sp or sp == 1 then return nil end
    local head, tail = sub(x, 1, sp - 1), sub(x, sp + 1)
    local w = Our(tail, LANDS)
    if w then
        local town = Town(head)
        if town then return town .. COMMA .. w end          -- none: "tower" is also the last word of "<way> tower"
    end
    local k = Key("%s " .. tail)
    local t = PIERS[k] and ns.SPF[k]
    local sp2 = type(t) == "string" and Last(head, " ")
    if not sp2 or sp2 == 1 then return nil end
    local dir = Our(sub(head, sp2 + 1), COMPASS)
    local town = dir and Town(sub(head, 1, sp2 - 1))
    return town and (town .. COMMA .. Put(t, dir)) or nil
end

-- A dock's title, or nil.
local function Dock(x)
    if x == "" or #x > MAXNAME or find(x, "[|\n]") then return nil end
    local c = Last(x, COMMA)
    if not c then return Pier(x) end
    local site = Site(sub(x, 1, c - 1))
    local stop = site and Stop(sub(x, c + 2))
    return stop and (site .. COMMA .. stop) or nil
end

-- A row's destination: its stops (our word; after the first, its first letter small) or zones, joined by the "then"
-- template.
local function Dest(x)
    if x == "" or #x > MAXLEN or find(x, "[|\n]") then return nil end
    local t, out, at, n = ns.SPF[THEN], nil, 1, 0
    while true do
        n = n + 1
        if n > MAXCALLS then return nil end
        local c, e = at, nil
        while true do                                       -- the next ", <word> " whose "%s, <word> %s" is THEN
            c = find(x, COMMA, c, true)
            if not c then break end
            local sp = find(x, " ", c + 2, true)
            if sp and Key("%s" .. sub(x, c, sp) .. "%s") == THEN then e = sp break end
            c = c + 1
        end
        local one = sub(x, at, (c or (#x + 1)) - 1)
        local uk = Our(one, STOPS)
        if uk and out then uk = Lower1(uk) end              -- "Угорі, далі рівень 2": a stop after the first small
        uk = uk or Town(one)
        if not uk then return nil end
        if out then
            if type(t) ~= "string" then return nil end
            out = Put(t, out, uk)
            if not out then return nil end
        else
            out = uk
        end
        if not c then return out end
        at = e + 1
    end
end

-- The addon's own words for a place (Journey/Corpse.lua, its start): no name, so the n slot refuses them.
local OWN = { ["Code.b5502fc0"] = true, ["Code.4b4a1869"] = true }

-- "<words> %s" (a ride's or a step's title, sort n) with a dock's title or such words in its slot, in a colour or bare.
local function Docked(s)
    local at = 1
    for _ = 1, 4 do
        local a = find(s, " ", at, true)
        if not a then return nil end
        local k = Key(sub(s, 1, a) .. "%s")
        local t = ns.SPF[k]
        if type(t) == "string" and ns.SORT[k] == "n" then
            local x = sub(s, a + 1)
            local lead, inner, close = match(x, "^(|c%x%x%x%x%x%x%x%x)(.*)(|r)$")
            if not lead or find(inner, "|", 1, true) then lead, inner, close = "", x, "" end
            local d = Our(inner, OWN) or Dock(inner)
            return d and Put(t, lead .. d .. close) or nil
        end
        at = a + 1
    end
    return nil
end

-- Words.lua 2c. A template whose slots are all countdowns ("leaves %s, then %s": Timetable.Status, two departures
-- known): U.Shapes fills one cut slot, never two clocks. Each "m:ss" a slot in order (up to 4), the key ours with a v
-- per slot; the clocks put back as they are.
local MAXCLOCKS = 4
local function Clocks(s)
    local parts, vals, at = {}, {}, 1
    while #vals < MAXCLOCKS do
        local a, b = find(s, "%d+:%d%d", at)
        if not a then break end
        parts[#parts + 1], vals[#vals + 1], at = sub(s, at, a - 1), sub(s, a, b), b + 1
    end
    if #vals < 2 then return nil end
    parts[#parts + 1] = sub(s, at)
    local k = Key(table.concat(parts, "%s"))
    local t = ns.SPF[k]
    if type(t) ~= "string" or ns.SORT[k] ~= string.rep("v", #vals) then return nil end
    local out, from = {}, 1
    for i = 1, #vals do
        local p, q = find(t, "%s", from, true)
        if not p then return nil end
        out[#out + 1], out[#out + 2], from = sub(t, from, p - 1), vals[i], q + 1
    end
    if find(t, "%s", from, true) then return nil end
    out[#out + 1] = sub(t, from)
    return table.concat(out)
end

-- Its map pin's tooltip, for Chat.lua (UI/Map.lua AddDockTooltip, a pin of two docks or more): the title, its kinds
-- joined by " & ", and each dock's name (LandingName): a dock's title as above, "<zone>, <compass word> <landing>", or
-- "<Compass word> <landing>" alone, its first letter made a capital.
-- Docky: cheap (two hashes at most), by the text alone; DockLine: ours or nil, and true when a route said "not now".
local AND = " & "
function W.Docky(s)
    if #s > MAXNAME or find(s, "[|\n]") then return false end
    local a = find(s, AND, 1, true)
    if a then return ns.SPF[Key(sub(s, 1, a - 1))] ~= nil end
    local c = Last(s, COMMA)
    if c and #s - c < 12 and STOPS[Key(sub(s, c + 2))] then return true end
    local sp = Last(s, " ")
    if not sp or sp == 1 then return false end
    local tail = sub(s, sp + 1)
    if not find(tail, "^%l%l%l%l%l?%l?%l?$") then return false end   -- the eight are 4-7 small letters: no hash for others
    return LANDS[Key(tail)] == true or PIERS[Key("%s " .. tail)] == true
end
local function Way(x)                                       -- "<compass word> <landing>"
    local sp = Last(x, " ")
    local k = sp and Key("%s" .. sub(x, sp))
    local t = k and PIERS[k] and ns.SPF[k]
    local dir = type(t) == "string" and Our(sub(x, 1, sp - 1), COMPASS)
    return dir and Put(t, dir) or nil
end
local function Landing(s)
    local c = Last(s, COMMA)
    if c then
        local way = Way(sub(s, c + 2))
        local town = way and Town(sub(s, 1, c - 1))
        return town and (town .. COMMA .. way) or nil
    end
    local way = Way(string.lower(sub(s, 1, 1)) .. sub(s, 2))
    return way and (UADD.UpperUk(sub(way, 1, 2)) .. sub(way, 3)) or nil
end
local function Kinds(s)
    local out, at = {}, 1
    while #out < 4 do
        local a, b = find(s, AND, at, true)
        local uk, keep = W.Translate(sub(s, at, (a or (#s + 1)) - 1))
        if not uk then
            if keep == false then J.Wait(true) end
            return nil
        end
        out[#out + 1] = #out > 0 and Lower1(uk) or uk
        if not a then return table.concat(out, " та ") end
        at = b + 1
    end
    return nil
end
function W.DockLine(s)
    local was = Waited()
    J.Wait(false)
    local uk
    if find(s, AND, 1, true) then uk = Kinds(s) else uk = Dock(s) or Landing(s) end
    local wait = uk == nil and Waited() == true
    J.Wait(was)
    return uk, wait
end

-- For Words.lua's Look (its goal pin, its arrow, its menu show the same steps): Docked, a "not now" told its way.
function W.Docked(s)
    local was = Waited()
    J.Wait(false)
    local uk = Docked(s)
    if not uk and Waited() then W.P.asked = true end
    J.Wait(was)
    return uk
end

J.Dock, J.Dest, W.Clocks = Dock, Dest, Clocks
