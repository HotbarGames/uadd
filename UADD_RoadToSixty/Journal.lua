-- UADD - Road to Sixty: the lines its History and Characters panels and its map's info line glue together from
-- pieces of its own and game names (lessons 6, 31, 50). Each form has one reader, built from the parts in
-- JournalParts.lua. A piece of the addon is known by the hash of its English (data/text*.lua keys; no English of
-- Road to Sixty is kept here), a game name (zone, NPC, item, spell) only through a UADD.UALL route (lesson 20), a
-- character's or guild's name is kept as it is (lesson 13). Any part not known, or a route that answers "wait",
-- gives nil: the whole line stays English, and a wait is never kept (lesson 34). Which reader runs is told by where
-- the font string is (a History row's title or detail, a Characters row's detail, a day header) or by a template's
-- hash; never by a search over the text. Plain finds only (lesson 22). Screen.lua asks J.Read before the module's
-- other words.

local _, ns = ...
local U = UADD
local find, sub = string.find, string.sub

local J = {}
ns.Journal = J

local P = ns.JournalParts
local CYR, MAXLEN = P.CYR, P.MAXLEN
local Key, Our, Is = P.Key, P.Our, P.Is
local Npc, Item, Spell = P.Npc, P.Item, P.Spell
local Dur, Last, Name, Fill = P.Dur, P.Last, P.Name, P.Fill
local Where, Route2, Group, Taken = P.Where, P.Route2, P.Group, P.Taken
local LevelWhere, Played, MapLine = P.LevelWhere, P.Played, P.MapLine

-- The keys of the addon's pieces (Code.<hash of its English>) that a History row's title reads.
local GROUPED, MORE = "Code.7a31a7d7", "Code.d07f9e74"
local KILLED, PET = "Code.15605f45", "Code.0b889cce"
local GATHER = { ["Code.0dabd412"] = true, ["Code.42f00b89"] = true, ["Code.b2d50518"] = true }
local HEARTH, DIED = "Code.3a7e2f4a", "Code.ae22efb5"

-- A History row's title: a group with names, a death with its killer or its cause, something gathered, an item
-- (alone, or in its brackets: P.Bracket).
local function Title(x)
    if Is(x, HEARTH) then return Item(x) end
    if find(x, "[", 1, true) then return P.Bracket(x) end
    local from, cuts = 1, 0
    while cuts < 4 do
        local a = find(x, " ", from, true)
        if not a then break end
        cuts = cuts + 1
        local head, rest = sub(x, 1, a), sub(x, a + 1)
        if Is(head, GROUPED) then
            -- an optional tail of its own after the names: a joiner word, a count, a word (three spaces from the end)
            local tail = ""
            local m = Last(rest, " ")
            local n0 = m and Last(sub(rest, 1, m - 1), " ")
            local lead = n0 and Last(sub(rest, 1, n0 - 1), " ")
            local n = lead and sub(rest, n0 + 1, m - 1)
            if n and find(n, "^%d+$") and Key(sub(rest, lead, n0) .. "%d" .. sub(rest, m)) == MORE then
                tail = Fill(Our(MORE) or "", n)
                if not tail then return nil end
                rest = sub(rest, 1, lead - 1)
            end
            local names, f = {}, 1
            for _ = 1, 40 do
                local c = find(rest, ", ", f, true)
                local one = Name(sub(rest, f, (c or #rest + 1) - 1))
                if not one then return nil end
                names[#names + 1] = one
                if not c then break end
                f = c + 2
            end
            local uk = Our(GROUPED)
            return uk and uk .. table.concat(names, ", ") .. tail or nil
        end
        if Key(head .. "%s%s") == KILLED then
            local note, killer = "", rest
            if sub(rest, -1) == ")" then
                local o = Last(rest, " (")
                if not o then return nil end
                killer = sub(rest, 1, o - 1)
                local inner, parts, f, whole = sub(rest, o + 2, -2), {}, 1, false
                for _ = 1, 8 do
                    local c = find(inner, ", ", f, true)
                    local one = sub(inner, f, (c or #inner + 1) - 1)
                    local ua = (Is(one, PET) and Our(PET)) or Spell(one)
                    if not ua then return nil end
                    parts[#parts + 1] = ua
                    if not c then whole = true break end
                    f = c + 2
                end
                if not whole then return nil end            -- more parts than read: none dropped, whole English
                note = " (" .. table.concat(parts, ", ") .. ")"
            end
            local who, uk = Npc(killer), Our(KILLED)
            return who and uk and Fill(uk, who, note) or nil
        end
        -- a death by the world or by one's own spell: its head, then the cause (a spell's name, as the game names it)
        if cuts == 1 and Is(head, DIED) then
            local uk, ua = Our(DIED), Spell(rest)
            return uk and ua and uk .. ua or nil
        end
        if cuts == 1 and GATHER[Key(sub(x, 1, a - 1))] then
            local word, ua = Our(Key(sub(x, 1, a - 1))), Item(rest)
            return word and ua and word .. ": " .. ua or nil
        end
        from = a + 1
    end
    return nil
end

-- A History row's detail: where alone, a move, a flight, a level and where, a group or a haul and where.
local function Detail(x)
    local uk = LevelWhere(x)
    if uk then return uk end
    local dash = Last(x, " - ")
    if dash then
        local left, place = sub(x, 1, dash - 1), Where(sub(x, dash + 3))
        local l = Group(left) or Taken(left)
        return l and place and l .. " - " .. place or nil
    end
    local c = Last(x, ", ")
    if c then
        local dur, move = Dur(sub(x, c + 2)), Route2(sub(x, 1, c - 1))
        return dur and move and move .. ", " .. dur or nil
    end
    return Route2(x) or Where(x)
end

-- A Characters row's detail: its parts joined by " - ", each kept (a guild), ours or a zone.
local function Char(x)
    local out, from = {}, 1
    for _ = 1, 6 do
        local c = find(x, " - ", from, true)
        local one = sub(x, from, (c or #x + 1) - 1)
        local uk
        if find(one, "^<") and sub(one, -1) == ">" then
            uk = one
        else
            uk = Played(one) or ns.Words.Translate(one) or Where(one)
        end
        if not uk then return nil end
        out[#out + 1] = uk
        if not c then return table.concat(out, " - ") end
        from = c + 3
    end
    return nil
end

-- Which field of a row this font string is: "title", "detail", "header" (History) or "char" (Characters).
local function Place(fs)
    if type(fs) ~= "table" or type(fs.GetParent) ~= "function" then return nil end
    local ok, p = pcall(fs.GetParent, fs)
    if not ok or type(p) ~= "table" then return nil end
    if rawget(p, "detail") == fs then
        if type(rawget(p, "entry")) == "table" then return "char" end
        if rawget(p, "title") ~= nil then return "detail" end
    end
    if rawget(p, "title") == fs and rawget(p, "detail") ~= nil and type(rawget(p, "entry")) ~= "table" then
        return "title"
    end
    if rawget(p, "header") == fs then return "header" end
    return nil
end

local READ = { title = Title, detail = Detail, char = Char }

-- Our Ukrainian for this line by where it shows, or nil; the second value is true when a route said "wait"
-- (the caller keeps nothing then).
function J.Read(en, fs)
    local s = U.Plain(en)
    if type(s) ~= "string" or s == "" or #s > MAXLEN or find(s, CYR) or find(s, "\n", 1, true) then return nil, false end
    P.Unwait()
    local ok, uk = pcall(function()
        local at = Place(fs)
        if at == "header" then
            if not find(s, "%d") then return nil end
            local d = U.DateUk(s)
            return d and find(d, CYR) and d or nil
        end
        local r = READ[at]
        return (r and r(s)) or MapLine(s) or Played(s)
    end)
    if not ok then
        pcall(U.ReportError, tostring(uk))
        if U.Fault then pcall(U.Fault, "rts", tostring(uk)) end
        return nil, false
    end
    if type(uk) ~= "string" or uk == "" or uk == s then uk = nil end
    if uk then return uk, false end
    return nil, P.Waited()
end

-- For tests: the readers by name.
J.T = { Title = Title, Detail = Detail, Char = Char, MapLine = MapLine, Played = Played, Dur = Dur }
