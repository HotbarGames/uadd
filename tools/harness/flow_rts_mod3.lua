-- H2, part 3: step 14, the glued lines of Road to Sixty's History and Characters panels and its map's info line
-- (UADD_RoadToSixty/Journal.lua; lessons 6, 31, 50). Run after flow_rts_mod.lua and flow_rts_mod2.lua.
-- Its pieces are the real addon's English, read by flow_rts_mod.py from the pin at run time and put in R.EN by role
-- (nil when the addon cannot be read: the step is a SKIP). No English of Road to Sixty is written here: only made-up
-- names (zones, NPCs, items, spells) that stubbed UADD.UALL routes answer (lesson 20). Each form is built as the
-- addon glues it, on the font string where it shows, and checked: ours whole; one unknown name: whole English; a
-- route's "wait": English now and ours on the next SetText (not kept, lesson 34); held and off: English, then ours.
local H = HARNESS
local R = H.rtsmod
local S, M, U = RTSStandIn, H.rts, UADD
local ns = H.ns.UADD_RoadToSixty
local W, J = ns.Words, ns.Journal
local Res = R._.Res

local function Key(en) return "Code." .. U.Hash(en) end
local function Cyr(s) return tostring(s or ""):find("[\208\209]") ~= nil end
local function CyrFont(fs) local p = fs and fs.GetFont and fs:GetFont() return p and U.IsCyrFont(p) and true or false end
-- Our template filled in order, plainly (as the reader does).
local function F(uk, ...)
    local out, from = {}, 1
    for i = 1, select("#", ...) do
        local a = uk:find("%%[sd]", from)
        if not a then return nil end
        out[#out + 1] = uk:sub(from, a - 1) .. select(i, ...)
        from = a + 2
    end
    return table.concat(out) .. uk:sub(from)
end

-- The made-up game names the stubbed routes know; a "W" name waits until R.waitOver.
local ZONE = { Zorpvale = "Зорпова долина", Plonkmoor = "Плонькові болота", ["Wibble Hollow"] = "Хитка улоговина",
    Waitvale = "Чекальна долина" }
local NPC = { ["Gnasher Quix"] = "Гризун Квікс", Waitgob = "Чекгоб" }
local ITEM = { ["Zorp Ore"] = "Зорпова руда", ["Plonk Herb"] = "Плонь-трава", ["Wait Ore"] = "Чекова руда" }
local SPELL = { ["Wobble Strike"] = "Хиткий удар", ["Wait Bolt"] = "Чекова стріла" }
local WAITS = { Waitvale = true, Waitgob = true, ["Wait Ore"] = true, ["Wait Bolt"] = true }
local function Stub(t)
    return function(en)
        if WAITS[en] and not R.waitOver then return nil, true end
        return t[en]
    end
end

-- The cases: { name, field, English as the addon glues it, our line (nil: whole English), ours once a wait is over }.
local function Cases(E, T)
    local G, Kill, Lvl, Map = E.grouped, E.killed, E.level, E.mapline
    local zone, inside = ZONE.Zorpvale, T.inside .. ZONE["Wibble Hollow"]
    local date, day = R.DATES[1], R.DAYS[1]
    local mapUk = F(T.mapline, "12", zone, U.DateUk(date) or "?")
    local seen = E.seen .. E.ago:format(3)
    return {
        -- History titles
        { "grouped with 3 names and the tail", "title", G .. "Quix, Zorpina, Blip" .. E.more:format(2),
            T.grouped .. "Quix, Zorpina, Blip" .. F(T.more, "2") },
        { "grouped with one name", "title", G .. "Quix", T.grouped .. "Quix" },
        { "grouped: a name in small letters", "title", G .. "Quix, zorp", nil },
        { "killed by, pet and spell", "title", Kill:format("Gnasher Quix", " (" .. E.pet .. ", Wobble Strike)"),
            F(T.killed, NPC["Gnasher Quix"], " (" .. T.pet .. ", " .. SPELL["Wobble Strike"] .. ")") },
        { "killed by, three parts: none dropped", "title",
            Kill:format("Gnasher Quix", " (" .. E.pet .. ", Wobble Strike, Wobble Strike)"),
            F(T.killed, NPC["Gnasher Quix"], " (" .. T.pet .. ", " .. SPELL["Wobble Strike"] .. ", "
                .. SPELL["Wobble Strike"] .. ")") },
        { "killed by, a spell", "title", Kill:format("Gnasher Quix", " (Wobble Strike)"),
            F(T.killed, NPC["Gnasher Quix"], " (" .. SPELL["Wobble Strike"] .. ")") },
        { "killed by, no note", "title", Kill:format("Gnasher Quix", ""), F(T.killed, NPC["Gnasher Quix"], "") },
        { "killed by an unknown NPC", "title", Kill:format("Mystery Gob", " (" .. E.pet .. ")"), nil },
        { "killed by, an unknown spell", "title", Kill:format("Gnasher Quix", " (Odd Bolt)"), nil },
        { "killed by, a waiting NPC", "title", Kill:format("Waitgob", ""), nil, F(T.killed, NPC.Waitgob, "") },
        { "killed by, a waiting spell", "title", Kill:format("Gnasher Quix", " (" .. E.pet .. ", Wait Bolt)"), nil,
            F(T.killed, NPC["Gnasher Quix"], " (" .. T.pet .. ", " .. SPELL["Wait Bolt"] .. ")") },
        { "mined", "title", E.mined .. " Zorp Ore", T.mined .. ": " .. ITEM["Zorp Ore"] },
        { "gathered", "title", E.gathered .. " Plonk Herb", T.gathered .. ": " .. ITEM["Plonk Herb"] },
        { "gathered an unknown item", "title", E.gathered .. " Odd Rock", nil },
        { "mined a waiting item", "title", E.mined .. " Wait Ore", nil, T.mined .. ": " .. ITEM["Wait Ore"] },
        { "the hearthstone", "title", E.hearth, "Камінь повернення" },
        -- History details
        { "level N - zone", "detail", Lvl:format(12, "Zorpvale"), F(T.level, "12", zone) },
        { "level ? - inside an instance", "detail", Lvl:format("?", E.inside .. "Wibble Hollow"), F(T.level, "?", inside) },
        { "level N - an unknown zone", "detail", Lvl:format(12, "Nowhere Glade"), nil },
        { "level N - a waiting zone", "detail", Lvl:format(7, "Waitvale"), nil, F(T.level, "7", ZONE.Waitvale) },
        { "party, hours - zone", "detail", E.party .. ", 1h 5m - Zorpvale", T.party .. ", 1 год 5 хв - " .. zone },
        { "party, minutes - zone", "detail", E.party .. ", 5m - Plonkmoor", T.party .. ", 5 хв - " .. ZONE.Plonkmoor },
        { "raid, under a minute - inside", "detail", E.raid .. ", " .. E.short .. " - " .. E.inside .. "Wibble Hollow",
            T.raid .. ", " .. T.short .. " - " .. inside },
        { "party - zone", "detail", E.party .. " - Zorpvale", T.party .. " - " .. zone },
        { "party, an unknown duration", "detail", E.party .. ", 5 wobbles - Zorpvale", nil },
        { "raid - an unknown zone", "detail", E.raid .. ", 5m - Nowhere Glade", nil },
        { "items - zone", "detail", "2 Zorp Ore, 1 Plonk Herb - Zorpvale",
            "2 " .. ITEM["Zorp Ore"] .. ", 1 " .. ITEM["Plonk Herb"] .. " - " .. zone },
        { "nothing taken - zone", "detail", E.nothing .. " - Zorpvale", T.nothing .. " - " .. zone },
        { "items, one unknown", "detail", "2 Zorp Ore, 1 Odd Rock - Zorpvale", nil },
        { "items, one waiting", "detail", "2 Zorp Ore, 1 Wait Ore - Plonkmoor", nil,
            "2 " .. ITEM["Zorp Ore"] .. ", 1 " .. ITEM["Wait Ore"] .. " - " .. ZONE.Plonkmoor },
        { "a bare zone (a loot row)", "detail", "Zorpvale", zone },
        { "a move in a zone", "detail", E.inn .. "Zorpvale", "Зона: " .. zone },
        { "a move from a zone to a zone", "detail", "Zorpvale" .. E.to .. "Plonkmoor", zone .. " - " .. ZONE.Plonkmoor },
        { "a move to an unknown zone", "detail", "Zorpvale" .. E.to .. "Nowhere Glade", nil },
        { "a move in a waiting zone", "detail", E.inn .. "Waitvale", nil, "Зона: " .. ZONE.Waitvale },
        { "a flight with hours", "detail", E.flight:format("Zorpvale", "Plonkmoor", "1h 5m"),
            zone .. " - " .. ZONE.Plonkmoor .. ", 1 год 5 хв" },
        { "a flight with days", "detail", E.flight:format("Plonkmoor", "Zorpvale", "1d 2h"),
            ZONE.Plonkmoor .. " - " .. zone .. ", 1 дн. 2 год" },
        { "a flight from an unknown zone", "detail", E.flight:format("Nowhere Glade", "Zorpvale", "5m"), nil },
        { "a flight to a waiting zone", "detail", E.flight:format("Zorpvale", "Waitvale", "5m"), nil,
            zone .. " - " .. ZONE.Waitvale .. ", 5 хв" },
        -- the Characters panel
        { "a character: guild, zone, now, played", "char",
            "<Wobble Guild> - Zorpvale - " .. E.playing .. " - 8d 3h" .. E.played,
            "<Wobble Guild> - " .. zone .. " - " .. T.playing .. " - 8 дн. 3 год" .. T.played },
        { "a character: zone, seen", "char", "Plonkmoor - " .. seen, ZONE.Plonkmoor .. " - " .. tostring(W.Translate(seen)) },
        { "a character in an unknown zone", "char", "<Wobble Guild> - Nowhere Glade - " .. E.playing, nil },
        { "a character in a waiting zone", "char", "Waitvale - " .. E.playing, nil, ZONE.Waitvale .. " - " .. T.playing },
        -- the map's info line, its played line, a day header
        { "the map's info line", "info", Map:format(12, "Zorpvale", date), mapUk },
        { "the map's info line, an unknown zone", "info", Map:format(12, "Nowhere Glade", date), nil },
        { "the map's info line, a waiting zone", "info", Map:format(3, "Waitvale", date), nil,
            F(T.mapline, "3", ZONE.Waitvale, U.DateUk(date) or "?") },
        { "the map's played line", "info", "2h 5m" .. E.played, "2 год 5 хв" .. T.played },
        { "the map's played line, odd units", "info", "2 hours" .. E.played, nil },
        { "a day header", "header", day, U.DateUk(day) },
        { "a day header with an unknown word", "header", day .. " Wobble", nil },
    }
end

-- A History row (title, detail, header), a Characters row (an entry) and the map's info line, as the addon makes them.
local function Rows(pane)
    local hist = CreateFrame("Frame", nil, pane)
    for _, k in ipairs({ "title", "detail", "header" }) do
        hist[k] = hist:CreateFontString(nil, "OVERLAY", k == "detail" and "GameFontDisableSmall" or "GameFontNormal")
    end
    local char = CreateFrame("Frame", nil, pane)
    char.entry = { name = "Quix" }
    char.title = char:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    char.detail = char:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    return { title = hist.title, detail = hist.detail, header = hist.header, char = char.detail,
        info = pane:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall") }
end

local function Run(out)
    local E = R.EN
    local T = {}
    for role, en in pairs(E) do T[role] = ns.RTS[Key(en)] end
    -- format pieces with no row of their own: their hashes are Journal.lua's keys
    Res(out, "the pieces 'In ' and ' to ' hash to Journal.lua's keys (Code.0b87f7bc, Code.7c709788)",
        Key(E.inn) == "Code.0b87f7bc" and Key(E.to) == "Code.7c709788", Key(E.inn) .. " " .. Key(E.to))
    local miss = {}
    for _, role in ipairs({ "grouped", "more", "killed", "pet", "mined", "gathered", "inside", "party", "raid", "short",
        "nothing", "level", "mapline", "played", "playing", "seen" }) do
        if type(T[role]) ~= "string" or not Cyr(T[role]) then miss[#miss + 1] = role end
    end
    Res(out, "our data has each piece's Ukrainian", #miss == 0, table.concat(miss, " "))
    -- U.DateUk on the map's date format (Map.lua's FormatTime) for each month, and on the day headers
    local bad = {}
    for _, list in ipairs({ R.DATES, R.DAYS }) do
        for _, d in ipairs(list) do
            local uk = U.DateUk(d)
            if not uk or not Cyr(uk) or uk:find("%a") then bad[#bad + 1] = d .. " -> " .. tostring(uk) end
        end
    end
    Res(out, "U.DateUk turns the map's dates (12 months) and the day headers (7 days) whole", #R.DATES == 12 and
        #R.DAYS == 7 and #bad == 0, #R.DATES .. " dates, " .. #R.DAYS .. " days; wrong: " .. table.concat(bad, " | "))

    local cases = Cases(E, T)
    local pane = CreateFrame("Frame", nil, RoadToSixtyJourneyFrame)
    M.wait(0.1)
    -- 1. the reader alone (J.Read with the font string of its place): ours, nil, or nil and a wait
    local rows, wrong, nWait = {}, {}, 0
    for i, c in ipairs(cases) do
        rows[i] = Rows(pane)
        local uk, waited = J.Read(c[3], rows[i][c[2]])
        local ok = uk == c[4]
        if c[5] then ok = uk == nil and waited == true nWait = nWait + 1 end
        if not ok or (c[4] and (not Cyr(c[4]) or c[4]:find("Zorpvale", 1, true))) then
            wrong[#wrong + 1] = c[1] .. ": " .. tostring(uk) .. " / " .. tostring(waited)
        end
    end
    Res(out, "Journal reads each real glued form (" .. #cases .. " lines): ours whole, an unknown name nil, a wait nil+wait",
        #wrong == 0 and nWait >= 7, table.concat(wrong, " | "))
    local hearth = ITEM[E.hearth]
    ITEM[E.hearth] = nil
    U.NameForget()                         -- the names core keeps answers by text: the route's answer changed
    local h = J.Read(E.hearth, rows[1].title)
    ITEM[E.hearth] = hearth
    U.NameForget()
    Res(out, "the hearthstone with no route answer: English", h == nil, tostring(h))
    -- 2. on screen through the module's walker: ours in a Cyrillic font, English where nil
    for i, c in ipairs(cases) do rows[i][c[2]]:SetText(c[3]) end
    ns.Screen.Later() M.wait(0.2)
    local function Look(label, after)
        local bad2 = {}
        for i, c in ipairs(cases) do
            local fs = rows[i][c[2]]
            local want = after == "en" and c[3] or (after == "late" and c[5]) or c[4] or c[3]
            local got = fs:GetText()
            if got ~= want or (Cyr(got) and not CyrFont(fs)) then
                bad2[#bad2 + 1] = c[1] .. ": " .. tostring(got)
            end
        end
        Res(out, label, #bad2 == 0, table.concat(bad2, " | "))
    end
    Look("on screen: each form ours in a Cyrillic font; an unknown or waiting name: the whole line English")
    M.key(true)
    Look("held: every line the addon's English", "en")
    M.key(false)
    Look("released: ours again")
    SlashCmdList.UADD("rts off") M.wait(0.3)
    Look("/uadd rts off: every line the addon's English", "en")
    SlashCmdList.UADD("rts on") M.wait(0.3) ns.Screen.Later() M.wait(0.2)
    Look("/uadd rts on: ours again")
    -- 3. a wait is not kept: the same text set again once the route answers is ours
    R.waitOver = true
    for i, c in ipairs(cases) do if c[5] then rows[i][c[2]]:SetText(c[3]) end end
    M.wait(0.1)
    local late = {}
    for i, c in ipairs(cases) do
        if c[5] and rows[i][c[2]]:GetText() ~= c[5] then late[#late + 1] = c[1] .. ": " .. tostring(rows[i][c[2]]:GetText()) end
    end
    Res(out, "a wait is not kept: the same line set again after the route answers is ours", #late == 0 and nWait > 0,
        table.concat(late, " | "))
    -- 4. odd input: no error, nothing
    local odd = {}
    for _, x in ipairs({ false, 12, "", ("Zorp, "):rep(500), "|cffff0000" .. E.grouped .. "Quix|r\n2", E.grouped,
        E.killed, E.level, E.inn, E.to, E.flight }) do
        local ok, uk = pcall(J.Read, x, rows[1].title)
        if not ok or (uk ~= nil and not Cyr(uk)) then odd[#odd + 1] = tostring(x):sub(1, 30) .. " -> " .. tostring(uk) end
    end
    Res(out, "odd input (no string, empty, 3 KB, a code, bare pieces): no error, never a mixed line", #odd == 0,
        table.concat(odd, " | "))
    -- 5. the duration reader alone
    local D = J.T.Dur
    local dur = { D("3d 4h"), D("1h 5m"), D("5m"), D("5 m"), D("1h"), D("3d") }
    Res(out, "durations: days and hours, hours and minutes, minutes ours; other shapes nil",
        dur[1] == "3 дн. 4 год" and dur[2] == "1 год 5 хв" and dur[3] == "5 хв" and not dur[4] and not dur[5] and not dur[6],
        table.concat({ tostring(dur[1]), tostring(dur[2]), tostring(dur[3]) }, " / "))
    pane:Hide()
end

R[14] = function()
    local out = {}
    if type(R.EN) ~= "table" then
        return Res(out, "glued History, Characters and map lines", nil, "SKIP: the addon's pieces not readable " ..
            tostring(R.ENwhy))
    end
    local UA = UADD.UALL
    local old = { UA.Zone, UA.Npc, UA.Item, UA.Spell, UA.IsAvailable }
    UA.IsAvailable = function() return true end   -- a source is on: its "not now" is a real wait
    ITEM[R.EN.hearth] = "Камінь повернення"
    UA.Zone, UA.Npc, UA.Item, UA.Spell = Stub(ZONE), Stub(NPC), Stub(ITEM), Stub(SPELL)
    R.waitOver = false
    W.Forget()
    local ok, err = pcall(Run, out)
    UA.Zone, UA.Npc, UA.Item, UA.Spell, UA.IsAvailable = old[1], old[2], old[3], old[4], old[5]
    R.waitOver = false
    W.Forget()
    if not ok then Res(out, "step 14 ran", false, err) end
    return out
end
