-- H2, part 14: step 27 (the owner's check of 2026-12-10). Run after flow_rts_mod13.lua.
-- 27: three English leftovers the owner saw.
--     * A History row's death title by the world or by one's own spell (its head from the pin, R.DIED, then the cause
--       as the game names it): ours through the Spell route; a cause no route knows: whole English; a wait: not kept.
--     * A History row's item in its brackets (a loot row: its whole item link; or its colour; or bare): only the name
--       through the Item route, every other byte kept; a name no route knows, another link, two items: English.
--     * A game name alone in its map window's tooltip: a marker's title and a later line are ours (the Zone route);
--       the first line when it is not the owner's title (a character's name heads its marker): English (lesson 13);
--       the same line on a tooltip of the addon outside its map window: English; off: English.
--     Mutants "died", "bracket", "bracketlink", "mapname", "mapfirst", "mapowner" (flow_rts_mod14.py).
-- No English of Road to Sixty here: only made-up names.
local H = HARNESS
local R = H.rtsmod
local M = H.rts
local ns = H.ns.UADD_RoadToSixty
local Res = R._.Res
local S = RTSStandIn

local ZONE = { Zorpvale = "Зорпова долина" }
local ITEM = { ["Zorp Ore"] = "Зорпова руда", ["Wait Ore"] = "Чекова руда" }
local SPELL = { ["Wobble Strike"] = "Хиткий удар", ["Wait Bolt"] = "Чекова стріла" }
local WAITS = { ["Wait Ore"] = true, ["Wait Bolt"] = true }
local over = false
local function Stub(t)
    return function(en)
        if WAITS[en] and not over then return nil, true end
        return t[en]
    end
end
local function Off(on) SlashCmdList.UADD(on and "rts on" or "rts off") M.wait(0.3) end

local LINK = "|cff1eff00|Hitem:2934::::::::|h["
local function Titles(D)
    local head = ns.RTS["Code.ae22efb5"]
    return {
        { "a death by the world", D .. "Wobble Strike", head .. SPELL["Wobble Strike"] },
        { "an item's link", LINK .. "Zorp Ore]|h|r", LINK .. ITEM["Zorp Ore"] .. "]|h|r" },
        { "an item in its colour", "|cff1eff00[Zorp Ore]|r", "|cff1eff00[" .. ITEM["Zorp Ore"] .. "]|r" },
        { "an item bare", "[Zorp Ore]", "[" .. ITEM["Zorp Ore"] .. "]" },
        { "a death by a cause no route knows", D .. "Wobblegob" },
        { "an item no route knows", LINK .. "Wobble Hide]|h|r" },
        { "a link of another kind", "|cff1eff00|Hspell:2934|h[Zorp Ore]|h|r" },
        { "two items", "[Zorp Ore] [Zorp Ore]" },
        { "an item with text after it", "[Zorp Ore] x2" },
        { "an item with an edge space", "[Zorp Ore ]" },
    }
end

local function Row()
    local row = CreateFrame("Button", nil, _G.RoadToSixtyJourneyFrame)
    row.title = row:CreateFontString(nil, "OVERLAY")
    row.detail = row:CreateFontString(nil, "OVERLAY")
    return row
end

local function Hover(m)
    m:GetScript("OnEnter")(m)
    local got = M.tipLines()
    m:GetScript("OnLeave")(m)
    return got
end

local function Run(out, D)
    local row, bad = Row(), {}
    for _, c in ipairs(Titles(D)) do
        local got, waited = ns.Journal.Read(c[2], row.title)
        if got ~= c[3] or waited then bad[#bad + 1] = c[1] .. ": " .. tostring(got) .. " " .. tostring(waited) end
    end
    Res(out, "a death's cause and an item in brackets ours; one part not known: whole English", #bad == 0,
        table.concat(bad, " ; "))
    local w1, a1 = ns.Journal.Read(D .. "Wait Bolt", row.title)
    local w2, a2 = ns.Journal.Read(LINK .. "Wait Ore]|h|r", row.title)
    over = true
    ns.Words.Forget()
    local w3 = ns.Journal.Read(D .. "Wait Bolt", row.title)
    local w4 = ns.Journal.Read(LINK .. "Wait Ore]|h|r", row.title)
    over = false
    Res(out, "a cause or an item not ready: a wait, ours once it is", w1 == nil and a1 == true and w2 == nil
        and a2 == true and w3 == ns.RTS["Code.ae22efb5"] .. SPELL["Wait Bolt"]
        and w4 == LINK .. ITEM["Wait Ore"] .. "]|h|r",
        table.concat({ tostring(w1), tostring(a1), tostring(w2), tostring(a2), tostring(w3), tostring(w4) }, " / "))
    -- through the walker, as the History draws them
    row.title:SetText(LINK .. "Zorp Ore]|h|r")
    row.detail:SetText("Wobble")
    ns.Screen.W.Walk(row)
    M.wait(0.1)
    Res(out, "the walker: a loot row's link ours, its payload kept", row.title:GetText() == LINK .. ITEM["Zorp Ore"]
        .. "]|h|r", tostring(row.title:GetText()))
    row:Hide()

    -- the map window's tooltips
    local root = _G.RoadToSixtyJourneyFrame
    local m = S.Marker(root)
    m.title, m.detail = "Zorpvale", "Zorpvale"
    local t1 = Hover(m)
    m.title, m.detail = "Wobble Zorp", "Zorpvale"
    local t2 = Hover(m)
    Res(out, "a marker's title and a later line, a game name alone: ours", t1[1] == ZONE.Zorpvale
        and t1[2] == ZONE.Zorpvale and t2[1] == "Wobble Zorp" and t2[2] == ZONE.Zorpvale,
        table.concat({ tostring(t1[1]), tostring(t1[2]), tostring(t2[1]), tostring(t2[2]) }, " / "))
    -- a first line that is not the owner's title (a character's marker heads with their name): English
    local who = setmetatable({}, { __index = function(_, k) if k == "title" then return "Zorpvale" end return m[k] end })
    m:GetScript("OnEnter")(who)
    local t3 = M.tipLines()
    GameTooltip:Hide()
    Res(out, "a first line not the owner's title: English (a name is told by its source)", t3[1] == "Zorpvale",
        tostring(t3[1]))
    local away = S.Marker(UIParent)
    away.title, away.detail = "Zorpvale", "Zorpvale"
    local t4 = Hover(away)
    Res(out, "the same lines outside its map window: English", t4[1] == "Zorpvale" and t4[2] == "Zorpvale",
        tostring(t4[1]) .. " / " .. tostring(t4[2]))
    m.title, m.detail = "Wobblevale", "Wobblevale"
    local t5 = Hover(m)
    Res(out, "a name no route knows: English", t5[1] == "Wobblevale" and t5[2] == "Wobblevale",
        tostring(t5[1]) .. " / " .. tostring(t5[2]))
    m.title, m.detail = "Zorpvale", "Zorpvale"
    Off(false)
    local t6 = Hover(m)
    Off(true)
    Res(out, "off: English", t6[1] == "Zorpvale" and t6[2] == "Zorpvale", tostring(t6[1]) .. " / " .. tostring(t6[2]))
    m:Hide()
    away:Hide()
end

R[27] = function()
    local out = {}
    local D = R.DIED
    if type(D) ~= "string" then return Res(out, "a death's cause, an item in brackets, a map name", nil, "SKIP: "
        .. tostring(R.DIEDwhy)) end
    local UA = UADD.UALL
    local old = { UA.Zone, UA.Item, UA.Spell, UA.IsAvailable }
    UA.IsAvailable = function() return true end
    UA.Zone, UA.Item, UA.Spell = Stub(ZONE), Stub(ITEM), Stub(SPELL)
    over = false
    ns.Words.Forget()
    ns.Screen.W.Forget()
    local ok, err = pcall(Run, out, D)
    UA.Zone, UA.Item, UA.Spell, UA.IsAvailable = old[1], old[2], old[3], old[4]
    ns.Words.Forget()
    ns.Screen.W.Forget()
    if not ok then Res(out, "step 27 ran", false, err) end
    return out
end
