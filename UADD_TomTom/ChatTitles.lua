-- UADD - TomTom: the titles TomTom itself gives a waypoint. They stay English in its table, for good.
--
-- TomTom saves a title with its waypoint, makes the waypoint's key from it, prints it and SENDS it to other players
-- (lessons 14, 113 and 114). So its own title texts are on the keep list (tools/tt_rules.py TITLES), and ours shows only
-- where the title is drawn: on the arrow (Title.lua), in a pin's tooltip (ns.TipTitle) and in a chat line that is ours as a
-- whole (ns.ChatWords).
--
-- A title is TomTom's by its SOURCE, never by its words alone (lesson 13): the waypoint keeps who made it (from, corpse), so
-- the same words typed with /way, sent by another player or given by another addon stay. A place that does not tell its
-- waypoint shows the English. Not to be told apart: TomTom's plain title typed to the letter with /way.
--
-- UADD 1.6.3 and older had them in the table, so waypoints were saved with our words: boxes in a chat whose font has no
-- Ukrainian letters, also with this module off. ns.TitlesBack gives such a saved title TomTom's own text again, once,
-- on or off, before TomTom loads its waypoints at login. Only a title that is ours to the letter, by the same source.

local _, ns = ...
local U = UADD

-- TomTom's title, ours of 1.6.3 and older (as it was: never changed with the glossary), and its waypoint's source.
local WAY = "TomTom waypoint"
local GIVEN = {
    { WAY, "Точка маршруту TomTom", function(from) return from == "TomTom/wm" or from == "TomTom/way" end },
    { "Wayback", "Збережене місце", function(from) return from == "TomTom/wayb" end },
    { "My Corpse", "Моє тіло", function(_, way) return way.corpse == true end },
}
local FROM = { "Waypoint from ", "Точка маршруту від " }      -- and the sender's name
local MAP, MAP_WAS = "Unnamed Map", "Карта без назви"

local function From(way) return type(way.from) == "string" and way.from or "" end

-- TomTom's own title for a waypoint whose title t is TomTom's (i: 1) or ours of 1.6.3 (2), by its source; or nil.
local function Given(way, t, i)
    local from = From(way)
    for _, g in ipairs(GIVEN) do
        if t == g[i] then return g[3](from, way) and g[1] or nil end
    end
    local who = from:match("^TomTom/(.+)$")
    return who and t == FROM[i] .. who and FROM[1] .. who or nil
end

-- Our words for the title en of the waypoint way, or nil: not TomTom's own, or its waypoint is not known.
function ns.TitleWord(en, way)
    if type(way) ~= "table" then return nil end
    -- A waypoint with no title: TomTom's menu gives the arrow its plain one.
    local own = way.title == en and Given(way, en, 1) or way.title == nil and en == WAY
    local uk = own and ns.Words.Translate(en)
    return type(uk) == "string" and uk ~= en and uk or nil
end

-- The waypoint the arrow points to. TomTom sets it before it writes the title; a TomTom that does not tell: nil.
function ns.Target()
    local A = ns.Addon()
    local private = A and rawget(A, "private")
    local get = type(private) == "table" and private.GetCrazyArrowTarget
    if type(get) ~= "function" then return nil end
    local ok, way = pcall(get)
    return ok and way or nil
end

-- A line of a pin's tooltip that is its waypoint's title -> true, ours or nil (English). Any other line: false.
function ns.TipTitle(s)
    local tip = rawget(_G, "TomTomTooltip")
    local pin = type(tip) == "table" and tip.GetOwner and tip:GetOwner()
    local way = type(pin) == "table" and pin.uid
    if type(way) == "table" and way.title == s then return true, ns.TitleWord(s, way) or ns.TipPlace(s) end
    for _, g in ipairs(GIVEN) do if s == g[1] then return true, nil end end
    return s:sub(1, #FROM[1]) == FROM[1], nil
end

-- The waypoint of TomTom's next chat line: it adds one, or points the arrow to it, before it prints the title.
local last, watched = setmetatable({}, { __mode = "v" }), false
local function Note(_, way) last.way = type(way) == "table" and way or nil end
function ns.WatchWays()
    local A = ns.Addon()
    if watched or not A then return end
    watched = true
    for _, name in ipairs({ "SetWaypoint", "SetCrazyArrow" }) do
        if type(rawget(A, name)) == "function" then hooksecurefunc(A, name, Note) end
    end
end

-- A chat line of TomTom's with that waypoint's title in it, the title ours too: "(<title> - ", "'<title>'". One that does
-- not fit as a whole then is tried as it came. A line of /way list does not tell its waypoint: its title stays English.
local AROUND = { { "(", " - " }, { "'", "'" } }
local function WithTitle(s)
    local way = last.way
    local en = way and way.title
    local uk = type(en) == "string" and ns.TitleWord(en, way)
    if not uk then return nil end
    for _, e in ipairs(AROUND) do
        local a, b = s:find(e[1] .. en .. e[2], 1, true)
        if a then return s:sub(1, a) .. uk .. s:sub(b - #e[2] + 1) end
    end
    return nil
end
ns.ChatWords = {
    Translate = function(s)
        local t = type(s) == "string" and WithTitle(s)
        return t and ns.Words.Translate(t) or ns.Words.Translate(s)
    end,
    Maybe = function(s) return ns.Words.Maybe(s) end,
}

-- TomTom's own title for a saved waypoint whose title is ours, or nil.
local function Own(way)
    local t = way.title
    if type(t) ~= "string" then return nil end
    for i = 1, 3 do if type(way[i]) ~= "number" then return nil end end      -- damaged: no key can be made for it
    if t:sub(1, #MAP_WAS) == MAP_WAS then  -- the block's click
        local from, rest = From(way), (": %.2f, %.2f"):format(way[2] * 100, way[3] * 100)
        if from ~= "TomTom/Block" then rest = rest .. " - " .. from end
        return t == MAP_WAS .. rest and MAP .. rest or nil
    end
    return Given(way, t, 2)
end

-- Every profile's saved waypoints. TomTom finds one by a key made from its title: it moves to its new key (when the same
-- place has TomTom's own title already, that one stays and ours goes).
function ns.TitlesBack()
    local db, A, sv = U.DB("tomtom"), ns.Addon(), rawget(_G, "TomTomWaypointsM")
    if db.titlesBack or not A or type(A.GetKey) ~= "function" or type(sv) ~= "table" then return end
    local list = {}
    for _, profile in pairs(type(sv.profiles) == "table" and sv.profiles or {}) do
        for _, ways in pairs(type(profile) == "table" and profile or {}) do
            for key, way in pairs(type(ways) == "table" and ways or {}) do
                local own = type(way) == "table" and Own(way)
                if own then
                    local new = A:GetKey({ way[1], way[2], way[3], title = own })
                    list[#list + 1] = { ways, key, way, own, new }
                end
            end
        end
    end
    for _, e in ipairs(list) do
        local ways, key, way, own, new = unpack(e)
        if way.desc == way.title then way.desc = own end
        way.title = own
        ways[key] = nil
        if ways[new] == nil then ways[new] = way end
    end
    db.titlesBack = true
end
