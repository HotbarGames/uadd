-- H2, part 4: step 15, Road to Sixty's tooltip lines built from parts (UADD_RoadToSixty/Tips.lua; lessons 6, 12, 50,
-- 56): the map scrub's date and played time, and a gear bar's source, when and worn lines. Run after
-- flow_rts_mod3.lua. Its pieces are the real addon's English, read by flow_rts_mod.py from the pin at run time and
-- put in R.EN2 by role (nil when the addon cannot be read: the step is a SKIP); the map's dates are R.DATES. No
-- English of Road to Sixty is written here: only made-up names (zones, NPCs, items, quests) that stubbed UADD.UALL
-- routes answer (lesson 20). Each line is built as the addon glues it and checked: ours whole through
-- Words.Translate; one unknown name: whole English; a route's "wait": English now and ours once it answers (not
-- kept, lesson 34); the tooltip gate (Words.Maybe) lets each shape in and an unrelated line not; on the stand-in's
-- real tooltip (its stack in AddOns/RoadToSixty) each line shows ours or its English.
local H = HARNESS
local R = H.rtsmod
local S, M, U = RTSStandIn, H.rts, UADD
local ns = H.ns.UADD_RoadToSixty
local W = ns.Words
local Res = R._.Res

local function Key(en) return "Code." .. U.Hash(en) end
local function Plain(s) return (tostring(s or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end
local function Cyr(s) return Plain(s):find("[\208\209]") ~= nil end
-- whole: Cyrillic and no Latin left but the character's name kept as it is
local function Whole(s) return Cyr(s) and not (Plain(s):gsub("Quix", "")):find("%a") end
local function F(uk, ...)
    if type(uk) ~= "string" then return nil end
    local out, from = {}, 1
    for i = 1, select("#", ...) do
        local a = uk:find("%%[sd]", from)
        if not a then return nil end
        out[#out + 1] = uk:sub(from, a - 1) .. select(i, ...)
        from = a + 2
    end
    return table.concat(out) .. uk:sub(from)
end

-- The made-up game names the stubbed routes know; each route waits on its own names until R.waitOver.
local ZONE = { Zorpvale = "Зорпова долина", Plonkmoor = "Плонькові болота" }
local NPC = { ["Gnasher Quix"] = "Гризун Квікс" }
local ITEM = { ["Zorp Ore"] = "Зорпова руда" }
-- "Mixed Quest": a source that gives a title with Latin letters left (the English in part): no answer (whole English)
local QUEST = { ["Wobble Quest"] = "Хитке завдання", ["Mixed Quest"] = "Хитке Quest" }
local LATE = { Zone = { Waitvale = "Чекальна долина" }, Npc = { Waitgob = "Чекгоб" }, Item = { ["Wait Ore"] = "Чекова руда" },
    Quest = { ["Wait Quest"] = "Чекове завдання" } }
local function Stub(t, late)
    return function(en)
        if late[en] then
            if not R.waitOver then return nil, true end
            return late[en]
        end
        return t[en]
    end
end
local function QuestStub(_, en) return Stub(QUEST, LATE.Quest)(en) end     -- UADD.UALL.Quest(id, englishTitle)

-- The cases: { name, English as the addon glues it, our line (nil: whole English), ours once a wait is over }.
local function Cases(E, T, G)
    local lvl, lvlUk = E.levelat:format(30), F(T.levelat, "30")
    local wk, wkUk = E.weekat:format(2, 60), F(T.weekat, "2", "60")
    local list = {
        -- the map scrub's played line (Map.lua): a head and a duration, then maybe a tail and a second one
        { "played: days and hours", E.played .. "4d 3h", T.played .. "4 дн. 3 год" },
        { "played, this level", E.played .. "4d 3h" .. E.thislevel .. "3h 21m",
            T.played .. "4 дн. 3 год" .. T.thislevel .. "3 год 21 хв" },
        { "played, this level, minutes", E.played .. "5m" .. E.thislevel .. "5m", T.played .. "5 хв" .. T.thislevel .. "5 хв" },
        { "played: odd units", E.played .. "4 days", nil },
        { "played, this level: odd units", E.played .. "5m" .. E.thislevel .. "5 wobbles", nil },
        -- a gear bar's got line: "<zone or Got>, <when>", the enchant line "<by>, <when>"
        { "a when alone", lvl, lvlUk },
        { "zone, level", "Zorpvale, " .. lvl, ZONE.Zorpvale .. ", " .. lvlUk },
        { "zone, week at the cap", "Plonkmoor, " .. wk, ZONE.Plonkmoor .. ", " .. wkUk },
        { "an unknown zone, level", "Nowhere Glade, " .. lvl, nil },
        { "a waiting zone, level", "Waitvale, " .. lvl, nil, LATE.Zone.Waitvale .. ", " .. lvlUk },
        { "got, level", E.got .. ", " .. lvl, T.got .. ", " .. lvlUk },
        { "enchanted by a name, week", E.enchby .. "Quix, " .. wk, (F(G.enchby, "Quix") or "?") .. ", " .. wkUk },
        { "enchanted by a phrase, level", E.enchby .. "Quix the Bold, " .. lvl, nil },
        -- worn lines
        { "worn from the start", E.wornstart:format(lvl), F(T.wornstart, lvlUk) },
        { "worn until", E.wornuntil:format(wk), F(T.wornuntil, wkUk) },
        { "worn until, replaced by an item", E.wornnext:format(lvl, "Zorp Ore"), F(T.wornnext, lvlUk, ITEM["Zorp Ore"]) },
        { "worn until, replaced by an unknown item", E.wornnext:format(lvl, "Odd Rock"), nil },
        { "worn until, replaced by a waiting item", E.wornnext:format(wk, "Wait Ore"), nil,
            F(T.wornnext, wkUk, LATE.Item["Wait Ore"]) },
        { "worn until an odd when", E.wornuntil:format("level 30 or so"), nil },
        -- source lines (glued in code: tools/rts_source.py GLUED)
        { "dropped by an NPC", E.dropby .. "Gnasher Quix", F(G.dropby, NPC["Gnasher Quix"]) },
        { "dropped by a mob", E.dropby .. E.mob, G.mob },
        { "bought from an NPC", E.boughtby .. "Gnasher Quix", F(G.boughtby, NPC["Gnasher Quix"]) },
        { "dropped by an unknown NPC", E.dropby .. "Mystery Gob", nil },
        { "dropped by a waiting NPC", E.dropby .. "Waitgob", nil, F(G.dropby, LATE.Npc.Waitgob) },
        { "quest reward: its title", E.quest .. E.colon .. "Wobble Quest", F(G.quest, QUEST["Wobble Quest"]) },
        { "quest reward: an unknown title", E.quest .. E.colon .. "Odd Errand", nil },
        { "quest reward: a title with Latin left", E.quest .. E.colon .. "Mixed Quest", nil },
        { "quest reward: a waiting title", E.quest .. E.colon .. "Wait Quest", nil, F(G.quest, LATE.Quest["Wait Quest"]) },
        { "quest reward: its number", E.quest .. E.colon .. E.questno .. "12", F(G.questno, "12") },
    }
    -- the map scrub's date (Map.lua's format), each month, through the core's month names
    if type(R.DATES) == "table" then
        for i, d in ipairs(R.DATES) do list[#list + 1] = { "the map's date, month " .. i, d, U.DateUk(d) } end
    end
    return list
end

local function Tip(line)
    local was = S.T.tipLine
    S.T.tipLine = line
    S.Tip()
    S.T.tipLine = was
    local got = M.tipLines()[2]
    GameTooltip:Hide()
    return got
end

local function Run(out)
    local E = R.EN2
    local T = {}
    for role, en in pairs(E) do T[role] = ns.RTS[Key(en)] end
    -- the glued source lines' keys (rts_source.GLUED), from the pieces
    local G = { enchby = ns.RTS[Key(E.enchby .. "%s")], dropby = ns.RTS[Key(E.dropby .. "%s")],
        mob = ns.RTS[Key(E.dropby .. E.mob)], boughtby = ns.RTS[Key(E.boughtby .. "%s")],
        quest = ns.RTS[Key(E.quest .. E.colon .. "%s")], questno = ns.RTS[Key(E.quest .. E.colon .. E.questno .. "%s")] }
    local miss = {}
    for _, role in ipairs({ "played", "thislevel", "levelat", "weekat", "wornnext", "wornuntil", "wornstart", "got" }) do
        if not Cyr(T[role]) then miss[#miss + 1] = role end
    end
    for _, k in ipairs({ "enchby", "dropby", "mob", "boughtby", "quest", "questno" }) do
        if not Cyr(G[k]) then miss[#miss + 1] = "glued " .. k end
    end
    Res(out, "our data has each tooltip piece's and glued line's Ukrainian", #miss == 0, table.concat(miss, " "))

    local cases = Cases(E, T, G)
    -- 1. Words.Translate: ours whole, an unknown name nil, a wait nil
    local wrong, nWait = {}, 0
    for _, c in ipairs(cases) do
        local uk = W.Translate(c[2])
        local ok = uk == c[3] and (c[3] == nil or Whole(c[3]))
        if c[4] then ok = uk == nil nWait = nWait + 1 end
        if not ok then wrong[#wrong + 1] = c[1] .. ": " .. tostring(uk) end
    end
    Res(out, "Words reads each real tooltip form (" .. #cases .. " lines): ours whole, an unknown name nil, a wait nil",
        #wrong == 0 and nWait >= 4 and #cases >= 28, table.concat(wrong, " | "))
    -- 2. the gate lets each shape in, an unrelated line not
    local shut = {}
    for _, c in ipairs(cases) do
        if not W.Maybe(c[2]) and (c[3] or c[4]) then shut[#shut + 1] = c[1] end
    end
    -- a when at the end or before ", " is no shape by itself: its head or the part before ", " must be Worn's
    local lv = E.levelat:format(30)
    for _, x in ipairs({ "Zorpvale, Wobble 3", "Wobble Zorp", "Zorp 12 wobbles", "Plonk at 3, zorp 4",
        "Wobble " .. lv, "wobbly gizmo, " .. lv, "Wobble " .. lv .. ", zorp gizmo" }) do
        if W.Maybe(x) then shut[#shut + 1] = "let in: " .. x end
    end
    Res(out, "the tooltip gate (Words.Maybe) lets each form in and unrelated lines not", #shut == 0, table.concat(shut, " | "))
    -- 3. on the stand-in's tooltip: ours, or its English where a name is unknown or waits
    W.Forget()
    local bad = {}
    for _, c in ipairs(cases) do
        local got = Tip(c[2])
        if got ~= (c[3] or c[2]) then bad[#bad + 1] = c[1] .. ": " .. tostring(got) end
    end
    Res(out, "on the addon's tooltip: each form ours; an unknown or waiting name: the whole line English", #bad == 0,
        table.concat(bad, " | "))
    -- 4. a wait is not kept: once the route answers, the same line is ours (Words and the tooltip)
    R.waitOver = true
    local late = {}
    for _, c in ipairs(cases) do
        if c[4] then
            local uk, got = W.Translate(c[2]), Tip(c[2])
            if uk ~= c[4] or got ~= c[4] or not Whole(c[4]) then
                late[#late + 1] = c[1] .. ": " .. tostring(uk) .. " / " .. tostring(got)
            end
        end
    end
    Res(out, "a wait is not kept: the same line after the route answers is ours", #late == 0 and nWait > 0,
        table.concat(late, " | "))
    -- 5. odd input: no error, never a mixed line
    local odd, Tp = {}, ns.Tips
    for _, x in ipairs({ false, 12, "", E.played, E.played .. "4d 3h" .. E.thislevel, E.wornnext, E.dropby, E.quest .. E.colon,
        ", " .. E.levelat:format(3), (E.levelat:format(3) .. ", "):rep(30), E.played .. ("1h 1m, "):rep(40),
        E.wornnext:format("%s", "%d"), E.dropby .. "|cffff0000Quix|r", E.enchby .. "Quix, " .. E.weekat:format(1, 2) .. "\n2",
        ("Zorp "):rep(400) }) do
        local ok1, a = pcall(W.Translate, x)
        local ok2, b = pcall(Tp.Read, x)
        local ok3 = pcall(Tp.Maybe, type(x) == "string" and x or "")
        if not (ok1 and ok2 and ok3) or (a ~= nil and not Whole(a)) or (b and not Whole(b)) then
            odd[#odd + 1] = tostring(x):sub(1, 30) .. " -> " .. tostring(a) .. " / " .. tostring(b)
        end
    end
    Res(out, "odd input (no string, empty, bare pieces, 3 KB, a code, a line break): no error, never a mixed line",
        #odd == 0, table.concat(odd, " | "))
end

R[15] = function()
    local out = {}
    if type(R.EN2) ~= "table" then
        return Res(out, "tooltip lines built from parts", nil, "SKIP: the addon's pieces not readable " .. tostring(R.EN2why))
    end
    local UA = UADD.UALL
    local old = { UA.Zone, UA.Npc, UA.Item, UA.Quest, UA.IsAvailable }
    UA.IsAvailable = function() return true end   -- a source is on: its "not now" is a real wait
    UA.Zone, UA.Npc, UA.Item = Stub(ZONE, LATE.Zone), Stub(NPC, LATE.Npc), Stub(ITEM, LATE.Item)
    UA.Quest = QuestStub
    R.waitOver = false
    W.Forget()
    local ok, err = pcall(Run, out)
    UA.Zone, UA.Npc, UA.Item, UA.Quest, UA.IsAvailable = old[1], old[2], old[3], old[4], old[5]
    R.waitOver = false
    W.Forget()
    if not ok then Res(out, "step 15 ran", false, err) end
    return out
end
