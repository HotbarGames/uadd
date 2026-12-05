-- H2, part 11: steps 23 and 24 (Road to Sixty 1.23.1, 2026-12-05). Run after flow_rts_mod10.lua.
-- 23: a bare value alone in a label of its windows (UADD_RoadToSixty/Bare.lua, asked last by Screen.lua): its
--     durations ("Nd Nh", "Nh Nm", "Nm") and its days (the pin's own day shapes, R.DATES and R.DAYS) ours; anything
--     else English; a label on its map window shows ours, held its English. Its range bar's mode menu
--     (Menu.lua): the pin's four labels (R.RANGES) ours in a Cyrillic font; three of them, or one row foreign: all
--     English; held: English. Mutants "barehook", "rangeall" (flow_rts_mod11.py).
-- 24: its level-up summary (UADD_RoadToSixty/Ding.lua through Chat.lua's print reader), built from the pin's pieces
--     (R.DING) as LevelChat.lua builds it: the head ours with the zone through the names core (stubbed), its link's
--     payload byte for byte and only its shown text ours; the zone unknown: the head English, its next lines still
--     ours; the time line (faster, slower, about as long; a colour that does not fit: English); the counts line with
--     Ukrainian plurals (1, 3, 5, 11, 12, 21), the deaths red, money with its signs; a four-space print with no head
--     just before, after another print, or seconds later: English; a link with another text: English; held and off:
--     English. Mutants "dingnext", "dingfew", "dinglink", "dingwindow" (flow_rts_mod11.py).
-- No English of Road to Sixty here: only made-up words and numbers.
local H = HARNESS
local R = H.rtsmod
local M, U = H.rts, UADD
local ns = H.ns.UADD_RoadToSixty
local Res = R._.Res
local C = H.compositor

local function Cyr(s) return type(s) == "string" and s:find("[\208\209]") ~= nil end
local function CyrFont(fs) local p = fs and fs:GetFont() return p and U.IsCyrFont(p) and true or false end
local function Off(on) SlashCmdList.UADD(on and "rts on" or "rts off") M.wait(0.3) end
local function Color(hex, t) return "|cff" .. hex .. t .. "|r" end

-- ── Step 23 ──────────────────────────────────────────────────────────────────────────────────

local function Open(labels)
    local b = RTSStandIn.Together(labels)
    b:GetScript("OnClick")(b)
end
local function Rows()
    local out, r = {}, C.rows()
    for i = 1, 10 do local fs = r[i] if fs then out[#out + 1] = { fs:GetText(), CyrFont(fs) } end end
    return out
end
local function Are(rows, labels, ours)
    if #rows ~= #labels then return false end
    for i, r in ipairs(rows) do
        local want = ours and ns.Words.Translate(labels[i]) or labels[i]
        if not want or r[1] ~= want or (ours and not (Cyr(r[1]) and r[2])) then return false end
    end
    return true
end
local function Show(rows)
    local t = {}
    for _, r in ipairs(rows) do t[#t + 1] = tostring(r[1]) end
    return table.concat(t, ", ")
end

R[23] = function()
    local out = {}
    local B = ns.Bare
    local durs = { ["2h 15m"] = "2 год 15 хв", ["3d 4h"] = "3 дн. 4 год", ["0m"] = "0 хв", ["14m"] = "14 хв" }
    local bad = {}
    for en, uk in pairs(durs) do if B.Read(en) ~= uk then bad[#bad + 1] = en .. "=" .. tostring(B.Read(en)) end end
    for _, en in ipairs({ "2h wobbly", "5 gizmos", "Zorp 3", "|cffaabbcc2h 15m|r", "2h  15m", "15", "Wibble" }) do
        if B.Read(en) ~= nil then bad[#bad + 1] = en .. "=" .. tostring(B.Read(en)) end
    end
    Res(out, "a bare duration ours; any other English nil", #bad == 0, table.concat(bad, " ; "))

    if type(R.DATES) == "table" then
        local days, wrong = 0, {}
        for _, list in ipairs({ R.DATES, R.DAYS or {} }) do
            for _, d in ipairs(list) do
                local uk, got = U.DateUk(d), B.Read(d)
                if type(uk) == "string" and Cyr(uk) and not uk:find("%a") and d:find("%d") then
                    days = days + 1
                    if got ~= uk then wrong[#wrong + 1] = d .. "=" .. tostring(got) end
                end
            end
        end
        Res(out, "the pin's day shapes: ours (as UADD.DateUk)", days > 0 and #wrong == 0, days .. " days; " .. table.concat(wrong, " ; "))
    end

    -- a label on its map window: ours by the walker, held its English
    local f = RoadToSixtyJourneyFrame
    local fs = f:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    fs:SetPoint("TOPRIGHT", f, "TOPRIGHT", -30, -90)
    fs:SetText("2h 15m")
    f:Show() ns.Screen.Later() M.wait(0.1)
    local a = fs:GetText()
    M.key(true)
    local held = fs:GetText()
    M.key(false)
    Res(out, "a bare duration on its window: ours, held its English", a == "2 год 15 хв" and held == "2h 15m",
        tostring(a) .. " | " .. tostring(held))

    if type(R.RANGES) ~= "table" then
        return Res(out, "range bar's mode menu", nil, "SKIP: " .. tostring(R.DINGwhy))
    end
    local modes, bad0 = { R.RANGES[1], R.RANGES[2], R.RANGES[3], R.RANGES[4] }, #C.bad
    Open(modes)
    local rows = Rows()
    Res(out, "range mode menu: its 4 rows ours, in a Cyrillic font", Are(rows, modes, true), Show(rows))
    M.key(true)
    rows = Rows()
    Res(out, "range mode menu held: its English", Are(rows, modes, false), Show(rows))
    M.key(false)
    C.close()
    local three = { modes[1], modes[2], modes[3] }
    Open(three)
    rows = Rows()
    Res(out, "three of its range modes only: all English", Are(rows, three, false), Show(rows))
    C.close()
    local other = { modes[1], modes[2], modes[3], "Wibble plonk" }
    Open(other)
    rows = Rows()
    Res(out, "a range menu with a row not of the four: all English", Are(rows, other, false), Show(rows))
    C.close()
    local b = {}
    for i = bad0 + 1, #C.bad do b[#b + 1] = C.bad[i] end
    Res(out, "no forbidden access on a lent row", #b == 0, table.concat(b, " ; "))
    return out
end

-- ── Step 24 ──────────────────────────────────────────────────────────────────────────────────

local GREY, WHITE, GOLD, GREEN, RED = "a0a0a0", "ffffff", "ffd100", "40ff40", "ff5050"
local SPACED = "|cff33ff99Road to Sixty|r: "
local ZONE = { Zorpvale = "Зорпова долина" }
local function Zone(en) return ZONE[en] end

local function Say(line) local n = #H.chat print(line) return H.chat[n + 1] end
local function Commas(n)
    local s = tostring(math.abs(n))
    while true do local k s, k = s:gsub("^(%d+)(%d%d%d)", "%1,%2") if k == 0 then break end end
    return (n < 0 and "-" or "") .. s
end

-- As LevelChat.lua builds them, from its pieces (P).
local function HeadEn(P, level, zone, link)
    return SPACED .. ("%s %s%s %s"):format(Color(GOLD, P.level .. level), Color(GREY, P.reached),
        zone and (Color(GREY, P["in"]) .. Color(WHITE, zone)) or "", (link or P.link):format(level))
end
local function TookEn(P, level, took, diff, hex)
    local s = Color(GREY, P.took:format(level - 1)) .. Color(WHITE, took)
    if not diff then return "    " .. s .. Color(GREY, P.same:format(level - 2)) end
    local word = hex == GREEN and P.faster or P.slower
    if hex == "wrong" then hex, word = RED, P.faster end
    return "    " .. s .. Color(GREY, P.comma) .. Color(hex, diff .. " " .. word) .. Color(GREY, P.than:format(level - 2))
end
local function Part(P, n, one, many, hex) return Color(hex or WHITE, Commas(n)) .. Color(GREY, " " .. (n == 1 and P[one] or P[many])) end
local function CountsEn(P, kills, money)
    local parts = { Part(P, kills, "kill", "kills"), Part(P, 2, "quest", "quests"), Part(P, 1, "death", "deaths", RED),
        Part(P, 4210, "walked", "walked") }
    if money then parts[#parts + 1] = money end
    return "    " .. table.concat(parts, Color(GREY, P.dot))
end
local KILLS = { [1] = "вбивство", [3] = "вбивства", [5] = "вбивств", [11] = "вбивств", [12] = "вбивств", [21] = "вбивство",
    [1234] = "вбивства" }
local function CountsUk(kills, money)
    local parts = { Color(WHITE, Commas(kills)) .. Color(GREY, " " .. KILLS[kills]),
        Color(WHITE, "2") .. Color(GREY, " завдання"), Color(RED, "1") .. Color(GREY, " смерть"),
        Color(WHITE, "4,210") .. Color(GREY, " ярдів пройдено") }
    if money then parts[#parts + 1] = money end
    return "    " .. table.concat(parts, Color(GREY, " — "))
end

local function Run(out, P)
    local link = P.link:format(21)
    local open = link:gsub("%[.-%]", "[Відкрити карту]", 1)
    local headUk = SPACED .. Color(GOLD, "Рівень 21") .. " " .. Color(GREY, "досягнуто") .. Color(GREY, ": ")
        .. Color(WHITE, ZONE.Zorpvale) .. " " .. open
    local h = Say(HeadEn(P, 21, "Zorpvale"))
    local t = Say(TookEn(P, 21, "1h 12m", "6m", GREEN))
    local m = "+" .. Color("ffd700", "3g") .. " " .. Color("c7c7cf", "12s") .. " " .. Color("eda55f", "0c")
    local mUk = "+" .. Color("ffd700", "3з") .. " " .. Color("c7c7cf", "12с") .. " " .. Color("eda55f", "0м")
    local c = Say(CountsEn(P, 84 - 79, m))
    local tUk = "    " .. Color(GREY, "Рівень 20 зайняв ") .. Color(WHITE, "1 год 12 хв") .. Color(GREY, ", ")
        .. Color(GREEN, "на 6 хв швидше") .. Color(GREY, ", ніж рівень 19")
    Res(out, "level-up head ours, its link's payload byte for byte, only the link's text ours", h == headUk
        and h:find(link:sub(1, link:find("[", 1, true)), 1, true) ~= nil, tostring(h))
    Res(out, "level-up time line ours (faster, green)", t == tUk, tostring(t))
    Res(out, "level-up counts line ours (plurals, red deaths, money)", c == CountsUk(5, mUk), tostring(c))

    local s = Say(HeadEn(P, 30, nil)) and Say(TookEn(P, 30, "45m", "2h 3m", RED))
    Res(out, "no zone: the head ours; slower (red) ours",
        s == "    " .. Color(GREY, "Рівень 29 зайняв ") .. Color(WHITE, "45 хв") .. Color(GREY, ", ")
        .. Color(RED, "на 2 год 3 хв повільніше") .. Color(GREY, ", ніж рівень 28"), tostring(s))
    Say(HeadEn(P, 12, "Zorpvale"))
    s = Say(TookEn(P, 12, "20m", nil))
    Res(out, "about as long ours", s == "    " .. Color(GREY, "Рівень 11 зайняв ") .. Color(WHITE, "20 хв")
        .. Color(GREY, ", приблизно як рівень 10"), tostring(s))
    Say(HeadEn(P, 12, "Zorpvale"))
    local en = TookEn(P, 12, "20m", "3m", "wrong")
    Res(out, "faster in red: English", Say(en) == en, "")

    local got, bad = {}, {}
    for _, n in ipairs({ 1, 3, 5, 11, 12, 21, 1234 }) do
        Say(HeadEn(P, 40, "Zorpvale"))
        local line = Say(CountsEn(P, n, "-" .. Color("eda55f", "7c")))
        got[#got + 1] = tostring(line)
        if line ~= CountsUk(n, "-" .. Color("eda55f", "7м")) then bad[#bad + 1] = n end
    end
    Res(out, "counts plurals 1,3,5,11,12,21,1234 and money below zero", #bad == 0, table.concat(got, " || "))

    -- the zone unknown: the head English, its next lines ours
    local hz = HeadEn(P, 22, "Nowhere Glade")
    local a, b = Say(hz), Say(TookEn(P, 22, "9m", nil))
    Res(out, "zone unknown: the head English whole, its next line still ours", a == hz and Cyr(b), tostring(b))
    -- a link with another text: English, and its next lines too
    local other = HeadEn(P, 23, "Zorpvale", P.link:gsub("%[.-%]", "[Wibble]", 1))
    local ot = TookEn(P, 23, "9m", nil)
    a, b = Say(other), Say(ot)
    Res(out, "a link with another text: English, its next lines too", a == other and b == ot, tostring(a))
    -- a four-space line with no head, after another print, seconds later: English
    local lone = CountsEn(P, 3)
    Res(out, "a four-space print with no head: English", Say(lone) == lone, "")
    Say(HeadEn(P, 24, "Zorpvale")) Say("Wibble plonk")
    local late = TookEn(P, 24, "9m", nil)
    Res(out, "a four-space print after another print: English", Say(late) == late, "")
    Say(HeadEn(P, 24, "Zorpvale")) M.wait(2)
    Res(out, "a four-space print seconds after the head: English", Say(late) == late, "")
    -- held, off: English
    M.key(true)
    local hh = HeadEn(P, 25, "Zorpvale")
    local h1, h2 = Say(hh), Say(TookEn(P, 25, "9m", nil))
    M.key(false)
    Res(out, "held: the summary English", h1 == hh and h2 == TookEn(P, 25, "9m", nil), tostring(h1))
    Off(false)
    h1, h2 = Say(hh), Say(TookEn(P, 25, "9m", nil))
    Off(true)
    Res(out, "off: the summary English", h1 == hh and h2 == TookEn(P, 25, "9m", nil), tostring(h1))
end

R[24] = function()
    local out = {}
    local P = R.DING
    if type(P) ~= "table" then return Res(out, "level-up summary", nil, "SKIP: " .. tostring(R.DINGwhy)) end
    local UA = UADD.UALL
    local oldZ, oldA = UA.Zone, UA.IsAvailable
    UA.IsAvailable = function() return true end
    UA.Zone = Zone
    ns.Words.Forget()
    local ok, err = pcall(Run, out, P)
    UA.Zone, UA.IsAvailable = oldZ, oldA
    ns.Words.Forget()
    if not ok then Res(out, "step 24 ran", false, err) end
    return out
end
