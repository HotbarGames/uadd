-- Steps 23 to 26 of flow_spf.py (SPF 1.62, stand-in spf/ShortestPathForever/Late.lua): 23 its map pins' tooltips (a dock's
-- name, a bare game name), 24 the quest lines under its arrow, 25 its cast prompt, 26 a game where the addon's files run
-- late (HARNESS.spfLate, flow_spf5.late: a game of its own, not in ORDER). The module's real data; SPF is
-- GPL-3.0-or-later: its English may be here; made-up names on stand-in routes. After flow_spf.lua (HARNESS.spf.h).
local H = HARNESS
local M, R = H.spf, H.spf.R
local h = M.h
local Res = h.Res

local ZONES = { ["Wobble Vale"] = "Хитка Долина", ["Gizmo Post"] = "Пост Ґизмо", ["Portal to Wobble"] = "Портал до Хиткої" }
local NPCS = { ["Quix Zorper"] = "Квікс-зорпер" }
local ITEMS = { ["Wobblestone"] = "Хиткий камінь" }
local QUESTS = { ["A Lost Gizmo"] = "Загублений ґаджет" }
local LATE = { ["Later Glen"] = "Пізня Долина", ["Later Zorper"] = "Пізній зорпер" }
local late, asked = false, {}

local function Stub()
    local ua = UADD.UALL
    local old = { Zone = ua.Zone, Npc = ua.Npc, Item = ua.Item, Quest = ua.Quest, IsAvailable = ua.IsAvailable,
        Objective = ua.Objective }
    local function Has(list) return function(en)
        if list[en] then return list[en] end
        if LATE[en] then if late then return LATE[en] end return nil, true end
        return nil
    end end
    ua.IsAvailable = function() return true end
    ua.Zone, ua.Npc, ua.Item = Has(ZONES), Has(NPCS), Has(ITEMS)
    ua.Quest = function(id, en) asked[#asked + 1] = tostring(id) .. ":" .. tostring(en) return QUESTS[en] end
    -- the core's route (its own flow: flow_wp_obj3.py), here with the shapes only, and what it was asked
    ua.Objective = function(en, id)
        asked[#asked + 1] = tostring(id) .. ":" .. en
        local n, name = en:match("^(%d+/%d+) (.+) slain$")
        if n then
            local uk, wait = ua.Npc(name)
            return uk and (uk .. ": " .. n .. " вбито") or nil, wait
        end
        n, name = en:match("^(%d+/%d+) (.+)$")
        local uk = name and ua.Item(name)
        return uk and (n .. " " .. uk) or nil
    end
    local function Forget() UADD.NameForget() h.ns.Words.Forget() h.ns.Screen.W.Forget() end
    Forget()
    late, asked = false, {}
    return function() for k, v in pairs(old) do ua[k] = v end Forget() end
end
local function Tip(pin, ...)
    h.S.PinTip(pin, ...)
    M.wait(0.05)
    local out = {}
    for i = 1, select("#", ...) do out[i] = _G["GameTooltipTextLeft" .. i]:GetText() end
    return out
end
local function Same(a, b)
    for i = 1, math.max(#a, #b) do if a[i] ~= b[i] then return false end end
    return true
end
local function Show(l) local t = {} for i = 1, #l do t[i] = tostring(l[i]) end return table.concat(t, " | ") end

R[23] = function()
    local out, S = {}, h.S
    local errs, boxes, back = #H.errors, h.Boxes(), Stub()
    local dock = S.Pin({ cluster = { docks = {} } })
    local EN = { "Zeppelins & Lifts", "Wobble Vale, west scaffold lift, Top", "Wobble Vale, east scaffold lift, Level 2",
        "Gizmo Post, northwest tower", "Northwest tower", "Wobble Vale" }
    local UA = { "Дирижаблі та підйомники", "Хитка Долина, західний підйомник на риштуванні, угорі",
        "Хитка Долина, східний підйомник на риштуванні, рівень 2", nil, nil, "Хитка Долина" }
    local l = Tip(dock, unpack(EN))
    Res(out, "a dock pin's tooltip: its kinds, each lift's stop and its zone are ours",
        l[1] == UA[1] and l[2] == UA[2] and l[3] == UA[3] and l[6] == UA[6], Show(l))
    Res(out, "a landing by its compass word, with its zone and alone: whole Ukrainian, a capital first",
        h.Whole(l[4]) and l[4]:find("^Пост Ґизмо, ") and h.Whole(l[5]) and l[5]:find("^\208[\144-\175]") ~= nil, Show(l))
    l = Tip(dock, "Plonk Mire, west scaffold lift, Top", "Zeppelins & Wobbles")
    Res(out, "a zone nobody knows, a kind that is not ours: whole English",
        l[1] == "Plonk Mire, west scaffold lift, Top" and l[2] == "Zeppelins & Wobbles", Show(l))
    -- a dock's status the addon capitalised in code: a plain text, a countdown, two of them; the same words on a pin
    -- that may hold the player's title stay
    l = Tip(dock, "No sighting yet", "Leaves 3:37", "Leaves 3:37, then 9:41", "Wobbles 3:37")
    local own = Tip(S.Pin({ point = {} }), "No sighting yet", "Leaves 3:37")
    Res(out, "a dock's status with its first letter made a capital: ours, a capital first; not on the player's pins",
        l[1] == "Ще не бачили" and h.Whole(l[2]) and l[2]:find("^\208[\144-\175].*3:37") and h.Whole(l[3])
        and l[3]:find("^\208[\144-\175].*3:37.*9:41") ~= nil and l[4] == "Wobbles 3:37"
        and own[1] == "No sighting yet" and own[2] == "Leaves 3:37", Show(l) .. " || " .. Show(own))
    local town = S.Pin({ cluster = { services = {} } })
    local flight, portal = S.Pin({ poiInfo = {} }), S.Pin({ portal = {} })
    local mini = S.Pin({ entry = { service = {} } })
    local a, b, c = Tip(town, "Wobble Vale", "Quix Zorper"), Tip(flight, "Gizmo Post", "Gizmo Post, Wobble Vale"),
        Tip(portal, "Portal to Wobble")
    local d = Tip(mini, "Quix Zorper")
    Res(out, "a bare name on its pins (town, NPC, flight point, portal, minimap): the routes' words",
        Same(a, { "Хитка Долина", "Квікс-зорпер" }) and Same(b, { "Пост Ґизмо", "Пост Ґизмо, Хитка Долина" })
        and Same(c, { "Портал до Хиткої" }) and Same(d, { "Квікс-зорпер" }), Show(a) .. " || " .. Show(b) .. " || " .. Show(c))
    -- the player's own titles stand on its goal and stop pins; an NPC's name on a flight point is a player's word too
    local goal = S.Pin({ point = {} })
    a, b = Tip(goal, "Wobble Vale"), Tip(flight, "Quix Zorper")
    S.KeyTip("Wobble Vale")
    c = GameTooltipTextLeft1:GetText()
    Res(out, "the same names on a pin of another kind or with no pin stay as they are",
        a[1] == "Wobble Vale" and b[1] == "Quix Zorper" and c == "Wobble Vale", Show(a) .. " | " .. Show(b) .. " | " .. c)
    h.S.PinTip(town, "Later Glen", "Later Glen, west lift, Top")
    M.wait(0.05)
    local w1, w2 = GameTooltipTextLeft1:GetText(), GameTooltipTextLeft2:GetText()
    late = true
    M.wait(4)
    Res(out, "a name not known yet: English, then ours on the same shown tooltip",
        w1 == "Later Glen" and w2 == "Later Glen, west lift, Top" and GameTooltipTextLeft1:GetText() == "Пізня Долина"
        and GameTooltipTextLeft2:GetText() == "Пізня Долина, західний підйомник, угорі",
        tostring(w1) .. " -> " .. tostring(GameTooltipTextLeft1:GetText()) .. " | " .. tostring(GameTooltipTextLeft2:GetText()))
    -- its goal pin's list of steps: plain, no colour, no time (the owner's «Walk to your corpse», 2026-12-29)
    late = false
    h.ns.Words.Forget() UADD.NameForget()
    h.S.PinTip(goal, "Walk to your corpse", "Walk to Gizmo Post northwest tower", "Walk to Later Glen north pier")
    M.wait(0.05)
    a, b, c = GameTooltipTextLeft1:GetText(), GameTooltipTextLeft2:GetText(), GameTooltipTextLeft3:GetText()
    late = true
    M.wait(4)
    local c2 = GameTooltipTextLeft3:GetText()
    Res(out, "a step on the goal pin: the addon's own place, a landing by its way, a town known later",
        a == "Пішки до: ваше тіло" and b == "Пішки до: Пост Ґизмо, вежа на північному заході"
        and c == "Walk to Later Glen north pier" and c2 == "Пішки до: Пізня Долина, причал на півночі",
        Show({ a, b, c, c2 }))
    M.key(true)
    l = Tip(town, "Wobble Vale")
    M.key(false)
    Res(out, "the original-text key held: English", l[1] == "Wobble Vale", l[1])
    GameTooltip:Hide()
    back()
    Res(out, "no error and no box on the way", #H.errors == errs and h.Boxes() == boxes,
        (#H.errors - errs) .. " errors, " .. (h.Boxes() - boxes) .. " boxes")
    return out
end

local GREEN = "|cff99ff99"
R[24] = function()
    local out, S = {}, h.S
    local errs, boxes, back = #H.errors, h.Boxes(), Stub()
    local log, titles = H.questLog, H.questTitles
    H.questLog = { { title = "A Lost Gizmo", questID = 71, objectives = { { text = "0/4 Quix Zorper slain" },
        { text = "1/8 Wobblestone" } } }, { title = "Plonk", questID = 72, objectives = { { text = "0/2 Later Zorper slain" } } } }
    H.questTitles = { [71] = "A Lost Gizmo" }
    local g = S.Guide()
    M.wait(0.1)
    local function Go(goal, text) S.Go(goal, text) M.wait(0.1) return g.Lines:GetText() end
    local EN = "0/4 Quix Zorper slain\n1/8 Wobblestone"
    local UA = "Квікс-зорпер: 0/4 вбито\n1/8 Хиткий камінь"
    local a = Go({ questIDs = { 71, 72 } }, EN)
    Res(out, "the arrow's quest lines are ours, each asked with its quest's id",
        a == UA and h.CyrFont(g.Lines) and asked[1] == "71:0/4 Quix Zorper slain", tostring(a) .. " | " .. Show(asked))
    a = Go({ questID = 71 }, "Descend into Wobble Vale\n" .. QUEST_WATCH_QUEST_READY .. "\n" .. GREEN .. "1/8 Wobblestone|r")
    Res(out, "its walk instruction, the ready line and a finished line (its colour kept) are ours",
        a == "Спуск: Хитка Долина\nГотово до здачі\n" .. GREEN .. "1/8 Хиткий камінь|r", a)
    asked = {}
    a = Go({ questIDs = { 71 } }, "A Lost Gizmo (turn in)")
    local b = Go({ questIDs = { 71 } }, "A Lost Gizmo (pick up)")
    Res(out, "a guide's action on a quest: its title from the quest route by the id", a == "Загублений ґаджет (здати)"
        and b == "Загублений ґаджет (взяти)" and asked[1] == "71:A Lost Gizmo", tostring(a) .. " | " .. tostring(b))
    a = Go({ questIDs = { 71 } }, "1/8 Wobblestone\n0/3 Plonk Mirer slain")
    b = Go({ questIDs = { 71 } }, "1/8 Wobblestone\nWibble (turn in)")
    Res(out, "one line nobody knows: the whole text English", a == "1/8 Wobblestone\n0/3 Plonk Mirer slain"
        and b == "1/8 Wobblestone\nWibble (turn in)", tostring(a) .. " | " .. tostring(b))
    S.Arrive({ questID = 71 }, EN)
    M.wait(0.3)
    S.sets = 0
    local n = #asked
    M.wait(1)
    Res(out, "the lines at the stop, looked at each frame: ours, no route asked again",
        g.ArrivalLines:GetText() == UA and #asked == n, tostring(g.ArrivalLines:GetText()) .. " asked " .. (#asked - n))
    -- a name not known yet; the arrow never sets the same text again
    a = Go({ questID = 72 }, "0/2 Later Zorper slain")
    late = true
    M.wait(4)
    b = g.Lines:GetText()
    Res(out, "a name not known yet: English, then ours without a new text from the addon",
        a == "0/2 Later Zorper slain" and b == "Пізній зорпер: 0/2 вбито", tostring(a) .. " -> " .. tostring(b))
    late = false
    Go({ questID = 72 }, "1/2 Later Zorper slain")
    n = #asked
    M.wait(120)
    local first = #asked - n
    M.wait(120)
    Res(out, "a name that never comes is asked a few times, then left", first > 0 and first < 12 and #asked - n == first,
        first .. " then " .. (#asked - n - first))
    Go({ questIDs = { 71 } }, EN)
    M.key(true)
    a = g.Lines:GetText()
    M.key(false)
    b = g.Lines:GetText()
    h.Uadd("off")
    local off = g.Lines:GetText()
    h.Uadd("on")
    Res(out, "the key held and off: its English; then ours again", a == EN and b == UA and off == EN and g.Lines:GetText() == UA,
        tostring(a) .. " | " .. tostring(off))
    S.Arrive(nil, nil)
    H.questLog, H.questTitles = log, titles
    back()
    Res(out, "no error and no box on the way", #H.errors == errs and h.Boxes() == boxes,
        (#H.errors - errs) .. " errors, " .. (h.Boxes() - boxes) .. " boxes")
    return out
end

R[25] = function()
    local out, S = {}, h.S
    local boxes, back = h.Boxes(), Stub()
    local fs = S.Prompt("Use Wobblestone")
    M.wait(0.2)
    local a = fs:GetText()
    S.Prompt("Use Unknown Plonk")
    M.wait(0.1)
    Res(out, "its cast prompt is ours, in a Cyrillic font; an item nobody knows: English",
        a == "Використати: Хиткий камінь" and fs:GetText() == "Use Unknown Plonk", tostring(a) .. " | " .. fs:GetText())
    S.Prompt("Use Wobblestone")
    M.wait(0.1)
    Res(out, "ours again, no box", fs:GetText() == a and h.CyrFont(fs) and h.Boxes() == boxes, fs:GetText())
    back()
    return out
end

-- Its files run seconds after the login (ForeverCoreRun.lua): nothing of its was there when the module started.
R[26] = function()
    local out, S = {}, ShortestPathForeverStandIn
    local none = S.panel == nil and S.tracker == nil and rawget(_G, "ShortestPathForeverObjectiveTracker") == nil
    M.wait(3)
    S.Activate()
    M.inject()
    local back = Stub()
    M.wait(0.5)
    Res(out, "nothing of its at our start; its panel made later is ours", none and h.AllOurs(), h.ShowAll(h.Texts()))
    -- blocks of the shared pool, met by no walk: only the layout hook sees them
    local function Entries(t) return { { title = t, rows = { { text = "Walk to Gizmo Post" }, { text = "Descend underground" } } } } end
    S.OtherTrack(Entries("Plonk"))
    M.wait(0.3)
    S.OtherTrack({})
    S.Track("Plonk", Entries("Journey to Wobble Vale"))
    M.wait(0.3)
    local b = S.tracker.used[1]
    Res(out, "its tracker section made later: a block lent to it is ours after its layout",
        b.HeaderText:GetText() == "Подорож до: Хитка Долина" and b.lines[1].Text:GetText() == "Пішки до: Пост Ґизмо"
        and b.lines[2].Text:GetText() == "Спуститися під землю", b.HeaderText:GetText() .. " | " .. b.lines[1].Text:GetText())
    S.Go({ questID = 71 }, "0/4 Quix Zorper slain")
    M.wait(0.2)
    Res(out, "its arrow made later is ours", S.guide.Lines:GetText() == "Квікс-зорпер: 0/4 вбито", S.guide.Lines:GetText())
    S.TabTip()
    Res(out, "its tooltip and its print are ours", GameTooltipTextLeft1:GetText() == h.UK.tab
        and M.say(S.T.say) == S.PREFIX .. h.UK.say, GameTooltipTextLeft1:GetText())
    GameTooltip:Hide()
    back()
    Res(out, "no error on the way", #H.errors == 0, #H.errors)
    return out
end
