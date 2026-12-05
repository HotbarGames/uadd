-- UADD - Road to Sixty: the level-up summary it prints in chat (LevelChat.lua), up to three lines in one go: the head
-- with its own prefix (the new level, the zone where it came, a link that opens its map), then two lines indented by four
-- spaces (how long the last level took, against the one before; then the counts: kills, quests, deaths, distance
-- and money). Chat.lua's print reader hands them here; each line is ours whole or stays English whole.
--   * Every piece is known by the hash of its English (Code.<hash>: no English of Road to Sixty is kept here) and by
--     its colour; the numbers and the colours stay as they are. Each line is its colour runs ("|cff" + 6 hex digits,
--     a text, "|r") and plain gaps; anything else: English.
--   * The head: the zone is kept when it is already Cyrillic (no Latin letter), else asked whole through the Zone
--     route (UADD/Names.lua); unknown or not ready: the head stays English. The link's payload is kept byte for
--     byte (the addon matches it when it is clicked); only its shown text in brackets is ours.
--   * The indented lines are read only right after a head of ours to read (the same second, in order): never
--     another print with four spaces. Durations in its units go through JournalParts.Dur; a count gets the
--     Ukrainian plural of its number (1, 2-4, 5 and more; 11-14 take the third form); money keeps its signs and
--     numbers, its coin letters ours. Its middle dot (a mark our font lacks, lesson 51) becomes a dash.
-- Any error: the line as it was.

local _, ns = ...
local U = UADD
local find, sub, match, gsub = string.find, string.sub, string.match, string.gsub
local concat = table.concat

local D = {}
ns.Ding = D

local CYR = "[\208-\210]"
local GREY, WHITE, GOLD, GREEN, RED = "a0a0a0", "ffffff", "ffd100", "40ff40", "ff5050"
local MAXLEN, MAXRUNS, WINDOW = 600, 40, 1

-- The keys of its pieces (Code.<hash of the English>).
local LINK = "Code.86ebf99e"                                   -- the map link (its level a %d)
local LEVEL, REACHED, IN = "Code.c08d2fdd", "Code.3ddb0d11", "Code.7c70689c"
local TOOK, SAME, THAN = "Code.f0142f83", "Code.4ca3a3e5", "Code.47b48811"
local FASTER, SLOWER, COMMA, DOT = "Code.fce9884a", "Code.1c018141", "Code.00597011", "Code.7c71ec9e"
local LINKAT = "|Haddon:RoadToSixty:level:"

-- Ours (Ukrainian; game.level and game.map of the glossary).
local UK = {
    level = "Рівень ", reached = "досягнуто", at = ": ", open = "Відкрити карту",
    took = "Рівень %d зайняв ", same = ", приблизно як рівень %d", than = ", ніж рівень %d",
    faster = "на %s швидше", slower = "на %s повільніше", sep = " — ",
}
-- A count's word by its English key (one, many): our three forms (1; 2-4; 5 and more).
local KILLS = { "вбивство", "вбивства", "вбивств" }
local QUESTS = { "завдання", "завдання", "завдань" }
local DEATHS = { "смерть", "смерті", "смертей" }
local WALKED = { "ярд пройдено", "ярди пройдено", "ярдів пройдено" }
local COUNTS = {
    ["Code.7c998911"] = { KILLS, true }, ["Code.0fcaaba4"] = { KILLS, false },
    ["Code.103db657"] = { QUESTS, true }, ["Code.17f481aa"] = { QUESTS, false },
    ["Code.0f49a0cb"] = { DEATHS, true }, ["Code.f87dba9e"] = { DEATHS, false },
    ["Code.069aed5a"] = { WALKED, nil },                         -- one text for one and many
}
-- Money: a coin's colour and its letter in the addon, ours.
local COINS = { ffd700 = { "g", "з" }, c7c7cf = { "s", "с" }, eda55f = { "c", "м" } }

local function Key(s) return "Code." .. U.Hash(s) end

-- The line's colour runs { hex, text } and plain gaps { false, text }; nil when it holds anything else.
local function Runs(s)
    local out, i, n = {}, 1, #s
    while i <= n do
        if #out >= MAXRUNS then return nil end
        if sub(s, i, i + 3) == "|cff" then
            local hex = sub(s, i + 4, i + 9)
            local e = find(s, "|r", i + 10, true)
            if not find(hex, "^%x%x%x%x%x%x$") or not e then return nil end
            local t = sub(s, i + 10, e - 1)
            if find(t, "|", 1, true) then return nil end
            out[#out + 1] = { hex, t }
            i = e + 2
        else
            local e = find(s, "|", i, true) or (n + 1)
            if e <= n and sub(s, e, e + 3) ~= "|cff" then return nil end
            out[#out + 1] = { false, sub(s, i, e - 1) }
            i = e
        end
    end
    return out
end

local function Build(runs)
    local out = {}
    for i, r in ipairs(runs) do out[i] = r[1] and ("|cff" .. r[1] .. r[2] .. "|r") or r[2] end
    return concat(out)
end

-- A text with one number: (the key of its English with %d for it, the number); else nil.
local function Num(t)
    local a, b = find(t, "%d+")
    if not a or find(t, "%d", b + 1) then return nil end
    return Key(sub(t, 1, a - 1) .. "%d" .. sub(t, b + 1)), tonumber(sub(t, a, b))
end

local function Is(r, hex, key) return r ~= nil and r[1] == hex and Key(r[2]) == key end

-- The plural form of n: 1 (and 21, 31, but not 11); 2-4 (not 12-14); else the third.
local function Form(forms, n)
    n = math.abs(n)
    local m10, m100 = n % 10, n % 100
    if m10 == 1 and m100 ~= 11 then return forms[1] end
    if m10 >= 2 and m10 <= 4 and (m100 < 12 or m100 > 14) then return forms[2] end
    return forms[3]
end

local function Dur(t)
    local JP = ns.JournalParts
    return JP and JP.Dur(t) or nil
end

-- The head: (the level, ours or nil); nil when it is no level-up head.
local function Head(rest)
    local li = find(rest, LINKAT, 1, true)
    if not li or li < 2 or sub(rest, li - 1, li - 1) ~= " " then return nil end
    local link = sub(rest, li)
    local n, after = match(link, "^|Haddon:RoadToSixty:level:(%d+)()|h")
    if not n or Key(LINKAT .. "%d" .. sub(link, after)) ~= LINK then return nil end
    local level = tonumber(n)
    local r = Runs(sub(rest, 1, li - 2))
    if not r or (#r ~= 3 and #r ~= 5) or r[1][1] ~= GOLD or r[2][1] ~= false or r[2][2] ~= " " then return nil end
    local head, lv = match(r[1][2], "^(%D+)(%d+)$")
    if not head or Key(head) ~= LEVEL or tonumber(lv) ~= level then return nil end
    if not Is(r[3], GREY, REACHED) then return nil end
    if #r == 5 and not (Is(r[4], GREY, IN) and r[5][1] == WHITE and r[5][2] ~= "") then return nil end
    local out = { { GOLD, UK.level .. n }, { false, " " }, { GREY, UK.reached } }
    if #r == 5 then
        local zone = r[5][2]
        local uk = find(zone, CYR) and not find(zone, "%a") and zone or nil
        if not uk and ns.JournalParts then uk = ns.JournalParts.Zone(zone) end
        if not uk then return level, nil end                  -- unknown or not ready: the head stays English
        out[4], out[5] = { GREY, UK.at }, { WHITE, uk }
    end
    local a = find(link, "[", 1, true)
    local b = a and find(link, "]", a, true)
    if not b then return level, nil end
    return level, Build(out) .. " " .. sub(link, 1, a) .. UK.open .. sub(link, b)
end

-- The time line: (ours or nil, true) when it is one; nil when not.
local function Took(s, level)
    local r = Runs(s)
    if not r or not r[1] or r[1][1] ~= GREY then return nil end
    local k, n = Num(r[1][2])
    if k ~= TOOK or n ~= level - 1 then return nil end
    local took = r[2] and r[2][1] == WHITE and Dur(r[2][2])
    if not took then return nil, true end
    local out = { { GREY, UK.took:format(n) }, { WHITE, took } }
    if #r == 3 then
        local k3, m = Num(r[3][2] or "")
        if r[3][1] ~= GREY or k3 ~= SAME or m ~= level - 2 then return nil, true end
        out[3] = { GREY, UK.same:format(m) }
    elseif #r == 5 then
        if not Is(r[3], GREY, COMMA) or (r[4][1] ~= GREEN and r[4][1] ~= RED) then return nil, true end
        local t = r[4][2]
        local sp = match(t, "^.*() ")
        local d, word = sp and Dur(sub(t, 1, sp - 1)), sp and Key(sub(t, sp + 1))
        local k5, m = Num(r[5][2] or "")
        local how = (word == FASTER and r[4][1] == GREEN and UK.faster) or (word == SLOWER and r[4][1] == RED and UK.slower)
        if not d or not how or r[5][1] ~= GREY or k5 ~= THAN or m ~= level - 2 then return nil, true end
        out[3], out[4], out[5] = { GREY, ", " }, { r[4][1], how:format(d) }, { GREY, UK.than:format(m) }
    elseif #r ~= 2 then
        return nil, true
    end
    return Build(out), true
end

-- A count as the code writes it ("1,234", maybe a minus): the number, else nil.
local function Count(t)
    if not find(t, "^%-?%d[%d,]*$") then return nil end
    return tonumber((gsub(t, ",", "")))
end

-- The counts line: ours or nil.
local function Counts(s)
    local r = Runs(s)
    if not r or #r == 0 then return nil end
    local out, i, parts = {}, 1, 0
    while i <= #r do
        if parts > 0 then
            if not Is(r[i], GREY, DOT) then return nil end
            out[#out + 1] = { GREY, UK.sep }
            i = i + 1
        end
        local a, b = r[i], r[i + 1]
        if not a then return nil end
        if a[1] and b and b[1] == GREY and sub(b[2], 1, 1) == " " then
            local n, c = Count(a[2]), COUNTS[Key(sub(b[2], 2))]
            if not n or not c or (c[2] ~= nil and c[2] ~= (n == 1)) then return nil end
            out[#out + 1] = a
            out[#out + 1] = { GREY, " " .. Form(c[1], n) }
            i = i + 2
        elseif a[1] == false and (a[2] == "+" or a[2] == "-") then
            out[#out + 1] = a
            i = i + 1
            local coins = 0
            while i <= #r do
                local x = r[i]
                if coins > 0 then
                    if x[1] ~= false or x[2] ~= " " then break end
                    out[#out + 1] = x
                    i = i + 1
                    x = r[i]
                end
                local coin = x and x[1] and COINS[x[1]]
                local num = coin and match(x[2], "^(%d+)" .. coin[1] .. "$")
                if not num then return nil end
                out[#out + 1] = { x[1], num .. coin[2] }
                coins, i = coins + 1, i + 1
            end
            if coins == 0 then return nil end
        else
            return nil
        end
        parts = parts + 1
    end
    return Build(out)
end

local state                                    -- { level, when, the next line (2 or 3) } after a head
local function Now() return type(GetTime) == "function" and GetTime() or 0 end

-- A print with its "Road to Sixty" prefix, the rest given: ours for a level-up head, else nil.
function D.First(rest)
    state = nil
    if type(rest) ~= "string" or #rest > MAXLEN then return nil end
    local ok, level, uk = pcall(Head, rest)
    if not ok or not level then return nil end
    state = { level, Now(), 2 }
    return uk
end

-- A print that starts with four spaces: ours when it is the next line of the head just read, else nil.
function D.Next(s)
    local st = state
    if not st or type(s) ~= "string" then return nil end
    if #s > MAXLEN or Now() - st[2] > WINDOW or sub(s, 1, 4) ~= "    " then state = nil return nil end
    local body = sub(s, 5)
    if st[3] == 2 then
        local ok, uk, was = pcall(Took, body, st[1])
        if ok and was then
            st[3] = 3
            return uk and ("    " .. uk) or nil
        end
    end
    state = nil
    local ok, uk = pcall(Counts, body)
    return ok and uk and ("    " .. uk) or nil
end

function D.Reset() state = nil end
