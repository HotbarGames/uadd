-- UADD - Road to Sixty: lines of its Stats and Social screens (and History's run rows) that the code glues from
-- values, counts with an English plural letter, durations in English units, dates and game names (2026-12-09, the
-- owner's check of 1.24.0). Screen.lua asks S.Read after every other reader. Texts read by where they are (a
-- summary cell's label, a bare game name in a row's field): StatsCells.lua.
-- Each shape is known by the hash of its English template (Code.<hash>; none of its English here), rebuilt from the
-- line with its values cut out, or by a count word's hash. Ours: numbers as they are, durations (JournalParts.Dur),
-- days (U.DateUk, only with no Latin left), counts with our plurals (U.Plural); game names only through the routes
-- (lessons 9, 20, 34; a "wait": not kept); a name in its class colour kept as it is (lesson 13). One part not read:
-- the whole line English (lessons 6, 31). Bounded loops (22); our joiner for its middle dot is a dash (51).

local _, ns = ...
local U = UADD
local find, sub, match = string.find, string.sub, string.match

local S = {}
ns.Stats = S

local JP = ns.JournalParts
local Key, Our, Fill, Dur, Last = JP.Key, JP.Our, JP.Fill, JP.Dur, JP.Last
local Zone, Npc = JP.Zone, JP.Npc
local CYR = "[\208-\210]"
local MAXLEN, MAXPARTS = 300, 8

-- A count's word (Code.<hash of the singular>) -> our forms after the number.
local COUNT = {
    ["Code.0f49a0cb"] = "{смерть|смерті|смертей}",
    ["Code.0b88a75a"] = "{проходження|проходження|проходжень}",
    ["Code.7c9e7894"] = "{раз|рази|разів}",
    ["Code.0e3772d5"] = "{момент|моменти|моментів}",
    ["Code.7c998911"] = "{вбивство|вбивства|вбивств}",
    ["Code.103db657"] = "{завдання|завдання|завдань}",
    ["Code.7c989e34"] = "{предмет|предмети|предметів}",
    ["Code.0fea9a72"] = "{матч|матчі|матчів}",
    ["Code.7c9d3d45"] = "{рейд|рейди|рейдів}",
}
-- The code's own plural literals -> their singular's key.
local PLURAL_OF = { ["Code.f87dba9e"] = "Code.0f49a0cb", ["Code.7c9d930d"] = "Code.0b88a75a",
                    ["Code.106d8b87"] = "Code.7c9e7894", ["Code.b4fb0c6a"] = "Code.0fea9a72",
                    ["Code.1044e658"] = "Code.7c9d3d45" }

-- Template keys.
local XP, YD, GATHERED = "Code.0b874aed", "Code.0b874b02", "Code.d1220869"
local REACHED, YOU_REACHED = "Code.3b25ccc9", "Code.bbb458d2"
local ONE_PER, LEVEL_ZONE, KILLED_YOU, WORN = "Code.c7e4ece5", "Code.f8f4014a", "Code.b9a6fb2f", "Code.d702e5a7"
local FROM_DAY, TWO_DAYS, LATELY, A_RAID = "Code.4de27395", "Code.88b5f338", "Code.49f2a9cf", "Code.eca6a7a6"
local SEEN_AGAIN, KILLED_BY, GROUPED, FIRST_MET = "Code.2527104a", "Code.43e60455", "Code.881f8114", "Code.26a4c2a6"
local GEAR = "Code.7c974524"
local DOT = "  \194\183  "                            -- the addon's joiner of a Lately row (its middle dot)
-- A split bar's two names (XP from kills / from quests, walked / flown): ours, the last one written here.
local SPLIT = { ["Code.b27280e0"] = true, ["Code.a46858be"] = true, ["Code.d9e829dd"] = true,
                ["Code.0f71e46b"] = "польотом" }
-- A level card's note after its zone.
local NOTE = { ["Code.1c0c3000"] = true, ["Code.43e81a9d"] = true }
-- A gear slot's name (StatsScreen's own words, ours in data/) and its stand-in for none.
local SLOT = {
    ["Code.7c864557"] = true, ["Code.7c898fe6"] = true, ["Code.6622bdeb"] = true, ["Code.0cf62e3c"] = true,
    ["Code.0e5c52ad"] = true, ["Code.7c8877b0"] = true, ["Code.7c852d29"] = true, ["Code.0e65a51e"] = true,
    ["Code.0d4cf673"] = true, ["Code.7c8bd3d5"] = true, ["Code.5771d7a6"] = true, ["Code.7c82ea56"] = true,
    ["Code.16345445"] = true, ["Code.0024233b"] = true, ["Code.ce3f6676"] = true,
}
-- A level, or a range of levels, in small letters (the code lowers its "Level" line).
local LEVELS = { ["Code.a0d33c66"] = true, ["Code.ef335845"] = true }
local function Num(x) return type(x) == "string" and find(x, "^%d[%d,]*$") ~= nil end

-- A day ("5 Nov", "Thursday 5 November") in our words, only when no Latin is left.
local function Day(x)
    if type(x) ~= "string" or #x > 40 or not find(x, "%d") then return nil end
    local uk = U.DateUk(x)
    if type(uk) ~= "string" or uk == x or not find(uk, CYR) or find(uk, "%a") then return nil end
    return uk
end

-- Where a duration that starts at a ends, or nil.
local DURS = { "^%d+d %d+h", "^%d+h %d+m", "^%d+m" }
local function DurAt(x, a)
    local s = sub(x, a)
    for _, p in ipairs(DURS) do
        local _, e = find(s, p)
        if e and Dur(sub(s, 1, e)) then return a + e - 1 end
    end
    return nil
end

-- "<n> <word>": our count, its form by the number.
local function Count(x)
    local n, w = match(x, "^(%d[%d,]*) (%a[%a ]*)$")
    if not n or #w > 24 then return nil end
    local k = Key(w)
    local forms = COUNT[k] or COUNT[PLURAL_OF[k] or ""]
    if not forms and sub(w, -1) == "s" then forms = COUNT[Key(sub(w, 1, -2))] end
    if not forms then return nil end
    return U.Plural(n .. " " .. forms, true)
end

-- A character's name in its class colour, kept as it is.
local function Coloured(x)
    if not find(x, "^|c%x%x%x%x%x%x%x%x") or sub(x, -2) ~= "|r" then return nil end
    local name = sub(x, 11, -3)
    if name == "" or #name > 40 or find(name, "[|\n]") then return nil end
    return x
end

-- One part of a list: a duration, a count, xp, a level reached, or such a part in a colour.
local Part
local function Reached(x, key)
    local a = find(x, "%d")
    if not a or not find(x, "^%d+$", a) then return nil end
    if key == YOU_REACHED then
        if Key(", " .. sub(x, 1, a - 1) .. "%s") ~= YOU_REACHED then return nil end
        return "ви досягли рівня " .. sub(x, a)
    end
    if Key(sub(x, 1, a - 1) .. "%s") ~= REACHED then return nil end
    return "досягнуто рівня " .. sub(x, a)
end
Part = function(x, inner)
    local uk = Dur(x) or Count(x)
    if uk then return uk end
    local n = match(x, "^(%d[%d,]*) ")
    if n and Key(sub(x, #n + 1)) == XP then return n .. " досвіду" end
    uk = Reached(x, YOU_REACHED) or Reached(x, REACHED)
    if uk then return uk end
    if not inner and find(x, "^|c%x%x%x%x%x%x%x%x") and sub(x, -2) == "|r" then
        uk = Part(sub(x, 11, -3), true)
        return uk and sub(x, 1, 10) .. uk .. "|r" or nil
    end
    return nil
end

-- Parts joined by sep, each read; our joiner between them.
local function List(x, sep, out_sep)
    local out, from = {}, 1
    for _ = 1, MAXPARTS do
        local e = find(x, sep, from, true)
        local uk = Part(sub(x, from, (e or #x + 1) - 1))
        if not uk then return nil end
        out[#out + 1] = uk
        if not e then return table.concat(out, out_sep) end
        from = e + #sep
    end
    return nil
end

-- "<n> yd", "<name> <n>%" (a split bar), "<zone>, <note>", "<n> gathered, <zone>", "Level <n>, <zone>".
local function Stat(x)
    local n = match(x, "^(%d[%d,]*) ")
    if n and Key(sub(x, #n + 1)) == YD then return U.Plural(n .. " {ярд|ярди|ярдів}", true) end
    local name, p = match(x, "^(.-) (%d+)%%$")
    if name and #name <= 24 then
        local w = SPLIT[Key(name)]
        local uk = w == true and Our(Key(name)) or w
        return uk and uk .. " " .. p .. "%" or nil
    end
    local c = Last(x, ", ")
    if not c then return nil end
    local left, right = sub(x, 1, c - 1), sub(x, c + 2)
    if NOTE[Key(right)] then
        local z, note = Zone(left), Our(Key(right))
        return z and note and z .. ", " .. note or nil
    end
    local g = n and Key(sub(left, #n + 1)) == GATHERED and Our(GATHERED)
    if g then
        local z = Zone(right)
        return z and n .. g .. ", " .. z or nil
    end
    local sp = find(left, " ", 1, true)
    if sp and find(left, "^%d+$", sp + 1) and Key(sub(left, 1, sp) .. "%d, %s") == LEVEL_ZONE then
        local z = Zone(right)
        return z and "Рівень " .. sub(left, sp + 1) .. ", " .. z or nil
    end
    return nil
end

-- Templates with a duration or a count in them: "one per <dur> played", "Killed you <count>", "<dur> worn, <slot>",
-- "<count>, <level or levels>", "<count>, from <day>", "<count>, <a raid>".
local function Timed(x)
    local a = find(x, "%d")
    if not a then return nil end
    if a > 1 then
        local e = DurAt(x, a)
        if e and Key(sub(x, 1, a - 1) .. "%s" .. sub(x, e + 1)) == ONE_PER then
            return "одна на " .. Dur(sub(x, a, e)) .. " гри"
        end
        local cnt = Key(sub(x, 1, a - 1) .. "%s") == KILLED_YOU and Count(sub(x, a))
        return cnt and "Убив вас " .. cnt or nil
    end
    local e = DurAt(x, 1)
    if e then
        local c = find(x, ", ", e + 1, true)
        if c and Key("%s" .. sub(x, e + 1, c - 1) .. ", %s") == WORN then
            local slot, sk = sub(x, c + 2), Key(sub(x, c + 2))
            local uk = (SLOT[sk] or sk == GEAR) and (sk == GEAR and "спорядження" or Our(sk))
            return uk and Dur(sub(x, 1, e)) .. " вдягнено, " .. uk or nil
        end
        return nil
    end
    local c = find(x, ", ", 1, true)
    if not c then return nil end
    local cnt, right = Count(sub(x, 1, c - 1)), sub(x, c + 2)
    if not cnt then return nil end
    local b = find(right, "%d")
    if b and Key("%s, " .. sub(right, 1, b - 1) .. "%s") == FROM_DAY then
        local d = Day(sub(right, b))
        return d and cnt .. ", з " .. d or nil
    end
    local lv = right:gsub("%d+", "%%d")
    if LEVELS[Key(lv)] or Key(right) == A_RAID then
        local uk = ns.Words.Translate(right)
        return uk and cnt .. ", " .. uk or nil
    end
    return nil
end

-- "<day> to <day>", also after a head in a colour ("<head>|r  <days>"); a Lately row's day, time and list.
local function Days(x)
    local d1, mid, d2 = match(x, "^(%d+ %a+) (%a+) (%d+ %a+)$")
    if not d1 or Key("%s " .. mid .. " %s") ~= TWO_DAYS then return nil end
    local a, b, uk = Day(d1), Day(d2), Our(TWO_DAYS)
    return a and b and uk and Fill(uk, a, b) or nil
end
local function Dated(x)
    if not find(x, "^|c%x%x%x%x%x%x%x%x") then return nil end
    local r = find(x, "|r", 11, true)
    if not r then return nil end
    local head, after = sub(x, 11, r - 1), sub(x, r + 2)
    local sp = match(after, "^( +)")
    if not sp then return nil end
    local rest = sub(after, #sp + 1)
    local day, clock = match(head, "^(%d+ %a+), (%d%d?:%d%d)$")
    if day then
        if Key(sub(x, 1, 10) .. "%s, %s|r" .. sp .. "%s") ~= LATELY then return nil end
        local d, list = Day(day), List(rest, DOT, "  —  ")
        return d and list and sub(x, 1, 10) .. d .. ", " .. clock .. "|r" .. sp .. list or nil
    end
    local label, dates = ns.Words.Translate(head), Days(rest)
    return label and dates and sub(x, 1, 10) .. label .. "|r" .. sp .. dates or nil
end

-- The Social screen's rows: "Seen again: <name>", "Killed by <name or NPC>", "<name>, level <n>, grouped with you",
-- "first met <day>, in <zone>".
local function Social(x)
    local c = find(x, "|c", 1, true)
    if c and c > 1 then
        local head, rest = sub(x, 1, c - 1), sub(x, c)
        local k = Key(head)
        if (k == SEEN_AGAIN or k == KILLED_BY) and Coloured(rest) then
            return (k == SEEN_AGAIN and "Знову разом: " or "Вбивця: ") .. rest
        end
    end
    if c == 1 then
        local r = find(x, "|r", 11, true)
        local name = r and Coloured(sub(x, 1, r + 1))
        local tail = name and sub(x, r + 2)
        local n = tail and match(tail, "^, %a+ (%d+),")
        if n and Key("%s" .. tail:gsub("%d+", "%%s", 1)) == GROUPED then
            return name .. ", рівень " .. n .. ", у групі з вами"
        end
        return nil
    end
    local sp = 0
    for _ = 1, 3 do                                  -- its head is a few words; the NPC's name after it, no code
        sp = find(x, " ", sp + 1, true)
        if not sp then break end
        if Key(sub(x, 1, sp)) == KILLED_BY then
            local by = sub(x, sp + 1)
            if find(by, "|", 1, true) then return nil end
            local who = Npc(by)
            return who and "Вбивця: " .. who or nil
        end
    end
    local a = find(x, "%u", 2)
    local e = a and find(x, ", ", a, true)
    local z = e and find(x, " ", e + 2, true)
    if z and Key(sub(x, 1, a - 1) .. "%s" .. sub(x, e, z) .. "%s") == FIRST_MET then
        local d, place = Day(sub(x, a, e - 1)), Zone(sub(x, z + 1))
        return d and place and "перша зустріч: " .. d .. ", " .. place or nil
    end
    return nil
end

local function Look(x)
    return Stat(x) or Timed(x) or Dated(x) or Days(x) or Social(x) or Count(x)
        or (find(x, "^%d") and DurAt(x, 1) and find(x, ", ", 1, true) and List(x, ", ", ", ")) or nil
end

-- Ours for a line no other reader took, or nil; the second value: a route said "wait" (keep nothing).
function S.Read(en)
    local x = U.Plain(en)
    if type(x) ~= "string" or x == "" or #x > MAXLEN or find(x, CYR) or find(x, "\n", 1, true) then return nil, false end
    JP.Unwait()
    local ok, uk = pcall(Look, x)
    if not ok then
        pcall(U.ReportError, tostring(uk))
        if U.Fault then pcall(U.Fault, "rts", tostring(uk)) end
        return nil, false
    end
    if type(uk) ~= "string" or uk == "" or uk == x then return nil, JP.Waited() end
    return uk, false
end
