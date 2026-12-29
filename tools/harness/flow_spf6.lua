-- Step 21 of flow_spf.py: its section of the shared Forever tracker (UADD_ShortestPathForever Journey.lua; Screen.lua's
-- root, Tracked and layout hook; Words.lua Kinded) on the stand-in tracker (spf/ShortestPathForever/Tracker.lua), with
-- the module's real data and SPF's real templates (GPL-3.0-or-later: its English may be here), made-up names on
-- stand-in routes. The texts are built as UI/Tracker.lua and Journey/JourneySteps.lua build them: the header
-- "Journey  <m:ss> · <distance>", the block title after the goal pin's icon, each row "<step>   <grey time>", the
-- place in the header colour, the step's brackets, a hazard note with its level, the guide's second line.
-- Runs after flow_spf.lua (HARNESS.spf.h).
local H = HARNESS
local M, R = H.spf, H.spf.R
local h = M.h
local Res = h.Res

-- One call's ms: the mean of 50, the best of 3 passes (the other cores' work in a full run doubles one pass).
local function Best(tick)
    local best = math.huge
    for _ = 1, 3 do
        local t0 = os.clock()
        for n = 1, 50 do tick(n) end
        best = math.min(best, (os.clock() - t0) * 1000 / 50)
    end
    return best
end

local DOT, DASH = " \194\183 ", " \226\128\148 "
local GREY, GOLD = "|cff808080", "|cffffd100"
local ICON = "|TInterface\\Minimap\\Wobble:12:12|t "
local ZONES = { ["Wobble Vale"] = "Хитка Долина", ["Gizmo Post"] = "Пост Ґизмо", ["Later Glen"] = false,
    ["The Great Gizmo"] = "Великий Ґизмо" }
local ITEMS = { ["Wobblestone"] = "Хиткий камінь" }
local SPELLS = { ["Plonk Walking"] = "Плонк-хода" }

local function Place(p) return GOLD .. p .. "|r" end
local function Row(action, time) return action .. "   " .. GREY .. time .. "|r" end
local function Head(time, dist) return "Journey  " .. time .. DOT .. dist end

-- The journey's rows (key: what the flow reads back); time: the current step's countdown.
local function Rows(time)
    return {
        { k = "use", text = Row("Use Wobblestone", "ready in 0:30" .. DOT .. "0:10") },
        { k = "walk", text = Row("Walk to " .. Place("Gizmo Post"), time) },
        { k = "fly", text = Row("Fly to " .. Place("Gizmo Post, Wobble Vale"), "1:20") },
        { k = "newfp", text = Row("Walk to " .. Place("Wobble Vale") .. " (new flight path)", "0:45") },
        { k = "fail", text = Row("Walk to " .. Place("Wobble Vale") .. " (no walking path)", "0:45") },
        { k = "cast", text = Row("Walk to " .. Place("Wobble Vale") .. " (cast Plonk Walking)", "0:50") },
        { k = "spell", text = Row("Cast Plonk Walking", "0:05") },
        { k = "level", text = "Crosses Wobble Vale (level 18-30)" },
        { k = "level1", text = "Avoids Gizmo Post (level 25)" },
        { k = "hostile", text = "Hostile town: Gizmo Post" },
        { k = "guide", text = Row("Walk to " .. Place("Wobble Vale"), "0:40") .. "\nDescend underground" },
        -- whole English: a place nobody has, a zone in the item slot (the item route only), a spell nobody has
        { k = "unknown", text = Row("Walk to " .. Place("Plonk Mire"), "0:30") },
        { k = "itemzone", text = Row("Use Wobble Vale", "0:30") },
        { k = "nospell", text = Row("Cast Wibble Blast", "0:05") },
        { k = "nolevel", text = "Crosses Plonk Mire (level 18-30)" },
        { k = "later", text = Row("Walk to " .. Place("Later Glen"), "0:30") },
    }
end
local WANT = {
    use = "Використати: Хиткий камінь   " .. GREY .. "готово через 0:30" .. DASH .. "0:10|r",
    fly = "Політ до: " .. GOLD .. "Пост Ґизмо, Хитка Долина|r   " .. GREY .. "1:20|r",
    newfp = "Пішки до: " .. GOLD .. "Хитка Долина|r (новий шлях польоту)   " .. GREY .. "0:45|r",
    fail = "Пішки до: " .. GOLD .. "Хитка Долина|r (немає шляху пішки)   " .. GREY .. "0:45|r",
    cast = "Пішки до: " .. GOLD .. "Хитка Долина|r (застосуйте: Плонк-хода)   " .. GREY .. "0:50|r",
    spell = "Застосувати: Плонк-хода   " .. GREY .. "0:05|r",
    level = "Через: Хитка Долина (рівень 18-30)",
    level1 = "Оминає: Пост Ґизмо (рівень 25)",
    hostile = "Вороже місто: Пост Ґизмо",
    guide = "Пішки до: " .. GOLD .. "Хитка Долина|r   " .. GREY .. "0:40|r\nСпуститися під землю",
}
local function Walk(time) return "Пішки до: " .. GOLD .. "Пост Ґизмо|r   " .. GREY .. time .. "|r" end
local ENGLISH = { "unknown", "itemzone", "nospell", "nolevel", "later" }

local S, T, rows, late
local function Plan(time)
    rows = Rows(time)
    return { { title = ICON .. "Journey to " .. Place("Wobble Vale"), rows = rows } }
end
local function Block() return S.tracker.used[1] end
local function Shown(k)
    local b = Block()
    if not b then return nil end
    for i, r in ipairs(rows) do if r.k == k then return b.lines[i].Text:GetText(), r.text, b.lines[i].Text end end
end
local function Stub()
    local ua = UADD.UALL
    local old = { Zone = ua.Zone, Item = ua.Item, Spell = ua.Spell, IsAvailable = ua.IsAvailable }
    ua.IsAvailable = function() return true end
    ua.Zone = function(en, ...)
        if ZONES[en] then return ZONES[en] end
        if en == "Later Glen" then if late then return "Пізня Долина" end return nil, true end
        return old.Zone and old.Zone(en, ...) or nil
    end
    ua.Item = function(en, ...) if ITEMS[en] then return ITEMS[en] end return old.Item and old.Item(en, ...) or nil end
    ua.Spell = function(en, ...) if SPELLS[en] then return SPELLS[en] end return old.Spell and old.Spell(en, ...) or nil end
    UADD.NameForget() h.ns.Words.Forget() h.ns.Screen.W.Forget()
    return function()
        for k, v in pairs(old) do ua[k] = v end
        UADD.NameForget() h.ns.Words.Forget() h.ns.Screen.W.Forget()
    end
end

-- The departures block (lesson 42 again): built as UI/Tracker.lua builds it from Data/Transports.lua's docks (Core.lua
-- DockTitle "<site>, <name>", UI/Map.lua DockPierName "<town> <landing>", Timetable.Destination and Status), the real
-- stop and lift words of the data, made-up towns. key: { block title or row, the English, ours or false (English) }.
local LIFT, PIER, GOLDP = "Підйомник до: ", "На борту до: ", function(p) return GOLD .. p .. "|r" end
local DEPART = {
    { "lift", "Wobble Vale, south lift, Bottom", "Хитка Долина, південний підйомник, унизу" },
    { "town lift", "Gizmo Post lift, Top", "Пост Ґизмо, підйомник, угорі" },
    { "scaffold", "Wobble Vale, west scaffold lift, Level 3", "Хитка Долина, західний підйомник на риштуванні, рівень 3" },
    { "the site", "Great Gizmo, Top", "Великий Ґизмо, угорі" },
    { "tram", "Wobble Vale, Gizmo Post", "Хитка Долина, Пост Ґизмо" },
    { "pier", "Gizmo Post north pier", "Пост Ґизмо, причал на півночі" },
    { "dock", "Gizmo Post dock", "Пост Ґизмо, причал" },
    -- the landing word is the same alone and after a compass word (the owner's Orgrimmar row, 2026-12-29)
    { "tower", "Gizmo Post tower", "Пост Ґизмо, вежа" },
    { "way tower", "Gizmo Post northwest tower", "Пост Ґизмо, вежа на північному заході" },
    { "way landing", "Gizmo Post north landing", "Пост Ґизмо, майданчик на півночі" },
    { "way station", "Gizmo Post north station", "Пост Ґизмо, станція на півночі" },
    { "no way tower", "Gizmo Post wobbly tower", false },
    -- the addon's own words for a place in a name's slot
    { "corpse", Row("Walk to " .. Place("your corpse"), "0:39"),
      "Пішки до: " .. GOLDP("ваше тіло") .. "   " .. GREY .. "0:39|r" },
    { "corpse no way", Row("Walk to " .. Place("your corpse") .. " (no walking path)", "0:39"),
      "Пішки до: " .. GOLDP("ваше тіло") .. " (немає шляху пішки)   " .. GREY .. "0:39|r" },
    { "start", Row("Walk to " .. Place("your position"), "0:39"),
      "Пішки до: " .. GOLDP("ваша позиція") .. "   " .. GREY .. "0:39|r" },
    { "not its words", Row("Walk to " .. Place("your gizmo"), "0:39"), false },
    { "ride", "On board to Gizmo Post north pier", PIER .. "Пост Ґизмо, причал на півночі" },
    { "step", Row("Lift to " .. Place("Wobble Vale, south lift, Top"), "1:20"),
      LIFT .. GOLDP("Хитка Долина, південний підйомник, угорі") .. "   " .. GREY .. "1:20|r" },
    { "here", "Top   here" .. DOT .. "leaves 0:12", "Угорі   тут" .. DASH .. "відправляється 0:12" },
    { "unseen", GREY .. "Top   no sighting yet|r", GREY .. "Угорі   ще не бачили|r" },
    { "calls", "Level 3, then Level 2, then Bottom   arrives 0:30" .. DOT .. "leaves 0:45",
      "Рівень 3, далі рівень 2, далі унизу   прибуває 0:30" .. DASH .. "відправляється 0:45" },
    { "boat", "Wobble Vale, then Gizmo Post   docked" .. DOT .. "leaves 1:02",
      "Хитка Долина, далі Пост Ґизмо   стоїть" .. DASH .. "відправляється 1:02" },
    { "two times", "Top   here" .. DOT .. "leaves 0:12, then 0:42", "Угорі   тут" .. DASH .. "відправляється 0:12, далі 0:42" },
    { "rides", "arrives 0:30", "прибуває 0:30" },
    -- whole English: a town nobody has, a lift word or a stop that is not ours, a call nobody has, odd pier words
    { "unknown town", "Plonk Mire, south lift, Bottom", false },
    { "unknown lift", "Wobble Vale, wobbly lift, Bottom", false },
    { "unknown stop", "Wobble Vale, south lift, Attic", false },
    { "unknown row", "Attic   here" .. DOT .. "leaves 0:12", false },
    { "unknown call", "Wobble Vale, then Plonk Mire   docked" .. DOT .. "leaves 1:02", false },
    { "unknown pier", "Gizmo Post wobbly pier", false },
    { "unknown dock", "Gizmo Post wobble", false },
    { "unseen unknown", GREY .. "Attic   no sighting yet|r", false },
    { "lower town", "wobble Vale, south lift, Top", false },
}

local function Departures(out)
    UADD.NameForget() h.ns.Words.Forget() h.ns.Screen.W.Forget()
    local rows = {}
    for i, d in ipairs(DEPART) do rows[i] = { text = d[2] } end
    S.Track("Lifts", { { title = DEPART[1][2], rows = rows } })
    M.wait(0.5)
    local b, sec = Block(), S.tracker
    Res(out, "departures: the section's header", sec.Header.Text:GetText() == "Підйомники", sec.Header.Text:GetText())
    local ti = b and b.HeaderText:GetText()
    Res(out, "departures: the block title (a lift's site and stop)", ti == DEPART[1][3], ti)
    for i, d in ipairs(DEPART) do
        local got = b and b.lines[i] and b.lines[i].Text:GetText()
        local want = d[3] or d[2]
        Res(out, "departures: " .. d[1] .. (d[3] and " is ours" or " stays whole English"), got == want, got)
    end
    -- a tick: each second the rows' countdowns change
    local ms = Best(function(n)
        local r = {}
        for i, d in ipairs(DEPART) do r[i] = { text = (d[2]:gsub("0:12", "0:" .. string.format("%02d", n % 60))) } end
        S.Track("Lifts", { { title = DEPART[1][2], rows = r } })
    end)
    Res(out, "departures: a tick costs under 5 ms", ms < 5, string.format("%.2f ms", ms))
    -- the hold key: English while held, ours on release; off: English
    M.key(true)
    local held = b and b.HeaderText:GetText()
    M.key(false)
    local back = b and b.HeaderText:GetText()
    Res(out, "departures: hold key: the title English while held, ours on release",
        held == DEPART[1][2] and back == DEPART[1][3], tostring(held) .. " | " .. tostring(back))
    S.Track("Journey", {})
end

R[21] = function()
    local out = {}
    S, T = h.S, h.T
    local back = Stub()
    late = false
    -- another addon's section first: two blocks with many lines, let go, so SPF's section takes them from the pool
    local other = {}
    for i = 1, 2 do
        local r = {}
        for j = 1, 20 do r[j] = { text = "Other wobble line " .. j } end
        other[i] = { title = "Other wobble block " .. i, rows = r }
    end
    S.OtherTrack(other) S.OtherTrack({})
    M.wait(0.3)
    local pooled = S.Pool()
    S.Track(Head("2:05", "230 yd"), Plan("2:05"))
    M.wait(0.5)
    local sec, b = S.tracker, Block()
    Res(out, "tracker: its blocks were lent from the pool another section let go (no new frame)", pooled >= 1 and
        b ~= nil and b:GetParent() == sec.ContentsFrame, pooled)
    local hd = sec.Header.Text:GetText()
    Res(out, "tracker: the header (clock a value, distance ours, our comma for the dot)", hd == "Подорож  2:05, 230 ярд.", hd)
    Res(out, "tracker: the header in a Cyrillic font", h.CyrFont(sec.Header.Text), "")
    local ti = b and b.HeaderText:GetText()
    Res(out, "tracker: the block title, its icon kept, the place of the routes in its colour",
        ti == ICON .. "Подорож до: " .. GOLD .. "Хитка Долина|r", ti)
    local w = Shown("walk")
    Res(out, "tracker: a step row: the step ours, the gap and the grey time kept", w == Walk("2:05"), w)
    for k, want in pairs(WANT) do
        local got = Shown(k)
        Res(out, "tracker: row " .. k, got == want, got)
    end
    for _, k in ipairs(ENGLISH) do
        local got, en = Shown(k)
        Res(out, "tracker: row " .. k .. " stays whole English", got == en, got)
    end
    local _, _, fs = Shown("fly")
    Res(out, "tracker: a row of ours in a Cyrillic font", h.CyrFont(fs), "")
    -- a countdown tick: only texts change (UpdateText); ours at once, in the same call, and cheap
    local ms = Best(function(i)
        S.Track(Head("2:" .. string.format("%02d", 59 - i), "230 yd"), Plan("2:" .. string.format("%02d", 59 - i)))
    end)
    local w2, hd2 = Shown("walk"), sec.Header.Text:GetText()
    Res(out, "tracker: a tick: the new time ours in the same call (header and row)",
        w2 == Walk("2:09") and hd2 == "Подорож  2:09, 230 ярд.", tostring(w2) .. " | " .. tostring(hd2))
    Res(out, "tracker: a tick costs under 5 ms", ms < 5, string.format("%.2f ms", ms))
    -- the other distance forms of Core/Distance.lua
    local forms = {}
    for _, d in ipairs({ { "1.2k yd", "1.2к ярд." }, { "75 m", "75 м" }, { "2.5 km", "2.5 км" } }) do
        S.Track(Head("2:09", d[1]), Plan("2:09"))
        local got = sec.Header.Text:GetText()
        if got ~= "Подорож  2:09, " .. d[2] then forms[#forms + 1] = d[1] .. " -> " .. tostring(got) end
    end
    Res(out, "tracker: the header with each distance form (k yd, m, km) is ours", #forms == 0, table.concat(forms, " | "))
    -- a "not now" from a route is never kept: once known, the next layout gives ours
    late = true
    S.Relayout()
    local lt = Shown("later")
    Res(out, "tracker: a place that was \"not now\" is ours at the next layout",
        lt == "Пішки до: " .. GOLD .. "Пізня Долина|r   " .. GREY .. "0:30|r", lt)
    -- the hold key: English while held, ours again on release
    M.key(true)
    local held, en = Shown("fly")
    local hh = sec.Header.Text:GetText()
    M.key(false)
    -- held, the English sits in our font, which has no middle dot: U.Glue shows it as a comma (lesson 51)
    Res(out, "tracker: hold key: English while held", held == en and type(hh) == "string" and not hh:find("[\208\209]")
        and hh:find("^Journey  2:09") ~= nil and hh:find("2.5 km", 1, true) ~= nil, tostring(held) .. " | " .. tostring(hh))
    Res(out, "tracker: hold key: ours on release", Shown("fly") == WANT.fly, Shown("fly"))
    -- off: English back; on: ours
    h.Uadd("off")
    local off, enf = Shown("fly")
    local offt = b.HeaderText:GetText()
    h.Uadd("on")
    S.Relayout() M.wait(0.3)
    Res(out, "tracker: off: English back (row and title)", off == enf and offt == ICON .. "Journey to " .. Place("Wobble Vale"),
        tostring(off) .. " | " .. tostring(offt))
    Res(out, "tracker: on: ours again", Shown("fly") == WANT.fly, Shown("fly"))
    -- SPF's blocks go back to the pool; another section takes one and sets a text of ours there: never ours
    S.Track("Journey", {})
    S.OtherTrack({ { title = "Walk to Wobble Vale", rows = { { text = "Journey to Wobble Vale" }, { text = "Hostile town: Gizmo Post" } } } })
    M.wait(0.3)
    local ob = S.other.used[1]
    local ot, o1, o2 = ob and ob.HeaderText:GetText(), ob and ob.lines[1].Text:GetText(), ob and ob.lines[2].Text:GetText()
    Res(out, "tracker: a block lent to another section: its texts stay as that section set them",
        ot == "Walk to Wobble Vale" and o1 == "Journey to Wobble Vale" and o2 == "Hostile town: Gizmo Post",
        tostring(ot) .. " | " .. tostring(o1) .. " | " .. tostring(o2))
    Res(out, "tracker: the section's header alone", sec.Header.Text:GetText() == "Подорож", sec.Header.Text:GetText())
    S.OtherTrack({})
    Departures(out)
    back()
    return out
end
