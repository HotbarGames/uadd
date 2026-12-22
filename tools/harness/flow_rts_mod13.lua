-- H2, part 13: step 26 (Road to Sixty 1.24.0, the owner's check of 2026-12-09). Run after flow_rts_mod12.lua.
-- 26: the Stats and Social screens' glued lines (UADD_RoadToSixty/Stats.lua, asked by Screen.lua after the other
--     readers), built from the pin's pieces (R.STATS, by hash, flow_rts_mod13.py) as StatsScreen.lua and
--     SocialScreen.lua glue them: a split bar's names with their shares, yards, "one per <time>", a level and a zone,
--     counts with Ukrainian plurals (1, 3, 5, 11, 21), a worn time and its slot, runs and a level, a zone and its
--     note, two days, a Lately row (day, clock, its list joined by the middle dot, which ours never keeps), a run's
--     list, a player in their colour seen again or grouped, a killer, the first meeting. A zone or NPC no route
--     knows, a part not known, Cyrillic inside: whole English. A summary cell's label takes its plural from the
--     number above it (589, 21, 3), again when that number changes. A bare zone in a row's .name is ours, in another
--     field English. Held and off: English. Mutants "statsread", "statsplural", "statszone", "statscell",
--     "statsname" (flow_rts_mod13.py).
-- No English of Road to Sixty here: only made-up names, numbers and the game's day words.
local H = HARNESS
local R = H.rtsmod
local M = H.rts
local ns = H.ns.UADD_RoadToSixty
local Res = R._.Res

local ZONE = { Zorpvale = "Зорпова долина" }
local NPC = { Gobwick = "Гобвік" }
local function Zone(en) return ZONE[en] end
local function Npc(en) return NPC[en] end
local ITEM = { ["Zorp Blade"] = "Зорпів клинок" }
local function Item(en) return ITEM[en] end
local function Off(on) SlashCmdList.UADD(on and "rts on" or "rts off") M.wait(0.3) end
local function Cyr(s) return type(s) == "string" and s:find("[\208\209]") ~= nil end
local function NoLatin(s) return type(s) == "string" and not s:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):find("%a") end

local function Lines(P)
    local G = "|cffffd100"
    local list = table.concat({ "1h 17m", "281 " .. P.kill .. "s", "57,212" .. P.xp, G .. P.reached:format(56) .. "|r" },
        P.dot)
    return {
        { "a split bar's first name", P.xpKills .. " 0%", "Досвід за вбивства 0%" },
        { "a split bar's second name", P.xpQuests .. " 100%", "за завдання 100%" },
        { "walked", P.walked .. " 100%", "Пішки 100%" },
        { "flown", P.flown .. " 0%", "польотом 0%" },
        { "yards, few form", "2,358,174" .. P.yd, "2,358,174 ярди" },
        { "yards, 21", "21" .. P.yd, "21 ярд" },
        { "one per a time played", P.onePer:format("1h 57m"), "одна на 1 год 57 хв гри" },
        { "a level and a zone", P.levelZone:format(50, "Zorpvale"), "Рівень 50, Зорпова долина" },
        { "deaths, 18", "18 " .. P.deaths, "18 смертей" },
        { "deaths, 3", "3 " .. P.deaths, "3 смерті" },
        { "killed you, 11", P.killedYou:format("11 " .. P.times), "Убив вас 11 разів" },
        { "killed you, 21", P.killedYou:format("21 " .. P.times), "Убив вас 21 раз" },
        { "worn and a slot", P.worn:format("4d 16h", P.wrist), "4 дн. 16 год вдягнено, Зап'ястя" },
        { "runs and a level", "4 " .. P.runs .. ", " .. P.levelLow:format(28), "4 проходження, рівень 28" },
        { "gathered and a zone", "20" .. P.gathered .. ", Zorpvale", "20 зібрано, Зорпова долина" },
        { "a zone and its note", "Zorpvale, " .. P.soFar, "Зорпова долина, поки що" },
        { "moments, 299", "299 " .. P.moment .. "s", "299 моментів" },
        { "runs, 41", "41 " .. P.runs, "41 проходження" },
        { "one death", "1 " .. P.death, "1 смерть" },
        { "a run's list", "1h 17m, 281 " .. P.kill .. "s, 57,212" .. P.xp .. P.youReached:format(56) .. ", 1 " .. P.quest,
            "1 год 17 хв, 281 вбивство, 57,212 досвіду, ви досягли рівня 56, 1 завдання" },
        { "seen again", P.seenAgain .. "|cfff48cbaRaqq|r", "Знову разом: |cfff48cbaRaqq|r" },
        { "killed by a player", P.killedBy .. "|cff0070ddRezz Rezz|r", "Вбивця: |cff0070ddRezz Rezz|r" },
        { "killed by an NPC", P.killedBy .. "Gobwick", "Вбивця: Гобвік" },
        { "grouped", P.grouped:format("|cffaad372Pipun|r", 60), "|cffaad372Pipun|r, рівень 60, у групі з вами" },
        { "a Lately row", P.lately:format("8 Dec", "14:37", list), nil, "  —  " },
        { "two days", P.twoDays:format("5 Nov", "9 Dec"), nil, " до " },
        { "first met", P.firstMet:format("Thursday 5 November", "Zorpvale"), nil, "Зорпова долина" },
    }
end

local function English(P)
    return {
        { "a zone no route knows", P.levelZone:format(50, "Wobblevale") },
        { "a zone no route knows, with its note", "Wobblevale, " .. P.soFar },
        { "an NPC no route knows", P.killedBy .. "Wobblegob" },
        { "a count of a word not ours", "18 wibbles" },
        { "a run's list with a part not ours", "1h 17m, 281 " .. P.kill .. "s, 3 wibbles" },
        { "a split bar with another name", "Wobbled 40%" },
        { "worn in a slot not ours", P.worn:format("4d 16h", "Wobble") },
        { "a name with a code inside", P.seenAgain .. "|cfff48cbaRa|Hx|hqq|r" },
        { "a first meeting in a zone no route knows", P.firstMet:format("Thursday 5 November", "Wobblevale") },
    }
end

local function Run(out, P)
    local bad, nolatin = {}, {}
    for _, c in ipairs(Lines(P)) do
        local got = ns.Stats.Read(c[2])
        if c[3] and got ~= c[3] then bad[#bad + 1] = c[1] .. ": " .. tostring(got) end
        if not c[3] and not (Cyr(got) and NoLatin(got) and got:find(c[4], 1, true)) then
            bad[#bad + 1] = c[1] .. ": " .. tostring(got)
        end
        if c[2]:find("\194\183") and got and got:find("\194\183") then nolatin[#nolatin + 1] = c[1] end
    end
    Res(out, "the Stats and Social lines ours (counts, plurals, times, days, zones, names)", #bad == 0,
        table.concat(bad, " ; "))
    Res(out, "no middle dot left in ours (our font has none)", #nolatin == 0, table.concat(nolatin, " ; "))
    bad = {}
    for _, c in ipairs(English(P)) do
        local got = ns.Stats.Read(c[2])
        if got ~= nil then bad[#bad + 1] = c[1] .. ": " .. tostring(got) end
    end
    Res(out, "a line with one part not ours: whole English", #bad == 0, table.concat(bad, " ; "))

    -- through the walker, on its map window: a summary cell, a bare zone in a row, a line of these
    local root = _G.RoadToSixtyJourneyFrame
    local cell = CreateFrame("Frame", nil, root)
    cell.value = cell:CreateFontString(nil, "OVERLAY")
    cell.label = cell:CreateFontString(nil, "OVERLAY")
    cell.value:SetText("589")
    cell.label:SetText(P.cellPlayers)
    local row = CreateFrame("Button", nil, root)
    row.name = row:CreateFontString(nil, "OVERLAY")
    row.other = row:CreateFontString(nil, "OVERLAY")
    row.name:SetText("Zorpvale")
    row.other:SetText("Zorpvale")
    local tile = root:CreateFontString(nil, "OVERLAY")
    tile:SetText("18 " .. P.deaths)
    ns.Screen.W.Walk(cell)
    ns.Screen.W.Walk(row)
    ns.Screen.W.Walk(root)
    M.wait(0.1)
    local c1 = cell.label:GetText()
    cell.value:SetText("21")
    local c2 = cell.label:GetText()
    cell.value:SetText("3")
    local c3 = cell.label:GetText()
    Res(out, "a summary cell's plural by its number (589, 21, 3)", c1 == "гравців з ваших груп"
        and c2 == "гравець з ваших груп" and c3 == "гравці з ваших груп", table.concat({ tostring(c1), tostring(c2),
        tostring(c3) }, " / "))
    Res(out, "a bare zone in a row's name ours, in another field English",
        row.name:GetText() == "Зорпова долина" and row.other:GetText() == "Zorpvale",
        tostring(row.name:GetText()) .. " / " .. tostring(row.other:GetText()))
    Res(out, "a count on its window ours", tile:GetText() == "18 смертей", tostring(tile:GetText()))
    M.key(true)
    local held = { tile:GetText(), row.name:GetText(), cell.label:GetText() }
    M.key(false)
    Res(out, "held: English", held[1] == "18 " .. P.deaths and held[2] == "Zorpvale" and held[3] == P.cellPlayers,
        table.concat({ tostring(held[1]), tostring(held[2]), tostring(held[3]) }, " / "))
    Off(false)
    local off = { tile:GetText(), row.name:GetText(), cell.label:GetText() }
    cell.value:SetText("5")
    local offAfter = cell.label:GetText()
    Off(true)
    Res(out, "off: English, also after the number changes", off[1] == "18 " .. P.deaths and off[2] == "Zorpvale"
        and off[3] == P.cellPlayers and offAfter == P.cellPlayers,
        table.concat({ tostring(off[1]), tostring(off[2]), tostring(off[3]), tostring(offAfter) }, " / "))
    for _, f in ipairs({ cell, row }) do f:Hide() end

    -- 2026-12-21 audit: a gear bar's item name (the bar's .top frame holds its .text): the Item route; the same name
    -- on a label that is no such bar stays English (lesson 56)
    local bar = CreateFrame("Frame", nil, root)
    bar.top = CreateFrame("Frame", nil, bar)
    bar.text = bar.top:CreateFontString(nil, "OVERLAY")
    local loose = bar.top:CreateFontString(nil, "OVERLAY")
    bar.text:SetText("Zorp Blade")
    loose:SetText("Zorp Blade")
    ns.Screen.W.Walk(bar)
    M.wait(0.1)
    Res(out, "a gear bar's item name ours, another label English",
        bar.text:GetText() == "Зорпів клинок" and loose:GetText() == "Zorp Blade",
        tostring(bar.text:GetText()) .. " / " .. tostring(loose:GetText()))
    bar:Hide()

    -- 2026-12-21 audit: a screen made once and kept hidden (its view on the window); shown by its mode tab, its
    -- Redraw sets a text on a frame the walker never walked (made while hidden): the view's OnShow walks it (lesson
    -- 48 again)
    local view = CreateFrame("Frame", nil, root)
    local body = CreateFrame("Frame", nil, view)
    local box = CreateFrame("Frame", nil, view)          -- its Life page: a pane, its body two levels down
    local lifeBody = CreateFrame("Frame", nil, box)
    view:Hide()
    M.wait(0.2)
    ns.Screen.W.Walk(root)
    M.wait(0.2)
    local late = body:CreateFontString(nil, "OVERLAY")
    view:Show()
    late:SetText("18 " .. P.deaths)
    M.wait(0.2)
    Res(out, "a kept screen shown: a text its redraw made there ours", late:GetText() == "18 смертей",
        tostring(late:GetText()))
    -- review of 4518795: the screen stays shown and a redraw needs more lines (a date range, a profession or a party
    -- member turning up): new texts on its body, no Show, no new frame; each is walked on the next frame
    local more = {}
    for i = 1, 3 do
        more[i] = lifeBody:CreateFontString(nil, "OVERLAY")
        more[i]:SetText((16 + i) .. " " .. P.deaths)
    end
    M.wait(0.2)
    local got = {}
    for i = 1, 3 do got[i] = tostring(more[i]:GetText()) end
    Res(out, "a shown screen's new lines ours", Cyr(got[1]) and Cyr(got[2]) and Cyr(got[3]), table.concat(got, " / "))
    view:Hide()
    tile:SetText("")
end

R[26] = function()
    local out = {}
    local P = R.STATS
    if type(P) ~= "table" then return Res(out, "the Stats and Social lines", nil, "SKIP: " .. tostring(R.STATSwhy)) end
    local UA = UADD.UALL
    local oldZ, oldN, oldA, oldI = UA.Zone, UA.Npc, UA.IsAvailable, UA.Item
    UA.IsAvailable = function() return true end
    UA.Zone, UA.Npc, UA.Item = Zone, Npc, Item
    ns.Words.Forget()
    ns.Screen.W.Forget()
    local ok, err = pcall(Run, out, P)
    UA.Zone, UA.Npc, UA.IsAvailable, UA.Item = oldZ, oldN, oldA, oldI
    ns.Words.Forget()
    ns.Screen.W.Forget()
    if not ok then Res(out, "step 26 ran", false, err) end
    return out
end
