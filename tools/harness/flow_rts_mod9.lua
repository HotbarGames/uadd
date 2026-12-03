-- H2, part 9: step 21 (2026-12-03, the owner's shots: the map markers' popups all English). Run after
-- flow_rts_mod8.lua.
-- 21: a map marker's hover, as the addon builds it (the stand-in's Card.lua): with gear, its hover card (an unnamed
--     frame on UIParent, TOOLTIP strata, made on the first hover: UADD_RoadToSixty/Screen.lua finds it by its maker
--     and shape and walks it); without, GameTooltip with the title and the detail, lines joined by "\n" (Words.lua's
--     gate and reader for several lines). Every line ours: the whole text Ukrainian; one unknown zone: the whole
--     detail English; the portrait's character name kept (lesson 13); held and off: English; on again: ours.
--     Review 2026-12-03: another addon's frames of the card's shape around it, a throw in the first search, a zone
--     whose name is not ready (no miss, nothing kept). Mutants "popupwalk", "tipnl", "cardfirst", "cardname",
--     "cardlook", "missedwait" (flow_rts_mod9.py).
-- The addon's English pieces (the level head, the screenshot line, "inside", one word) come from the pin at run time
-- (R.POP, flow_rts_mod9.py); the zones are made up, answered by a stubbed Zone route (lesson 20).
local H = HARNESS
local R = H.rtsmod
local S, M, U = RTSStandIn, H.rts, UADD
local ns = H.ns.UADD_RoadToSixty
local Res = R._.Res

local ZONE = { Zorpvale = "Зорпова долина" }
local WAIT = {}                                  -- zones whose name is "not ready yet" (the route's wait)
local function Zone(en)
    if WAIT[en] then return nil, true end
    return ZONE[en]
end

-- Another addon's frame on UIParent with the card's shape (named: with the portrait's .name FontString too).
local function Foreign(named)
    local f = CreateFrame("Frame", nil, UIParent)
    f:SetFrameStrata("TOOLTIP")
    CreateFrame("DressUpModel", nil, f)
    local p = CreateFrame("Frame", nil, f)
    if named then p.name = p:CreateFontString(nil, "OVERLAY", "GameFontNormal") end
    f:Hide()
    return f
end
local function Key(en) return "Code." .. U.Hash(en) end
local function Ours(s) return type(s) == "string" and s:find("[\208\209]") ~= nil and not s:find("%a") end

local function Run(out, root, P)
    local date = R.DATES[11]
    local title = P.reached .. "10"
    local detail = "Zorpvale\n" .. date .. "\n" .. P.shot
    local inside = P.inside .. "Zorpvale\n" .. date
    local unknown = "Nowhere Glade\n" .. date .. "\n" .. P.shot
    local dateUk, shotUk = U.DateUk(date), ns.RTS[Key(P.shot)]
    local want = ZONE.Zorpvale .. "\n" .. tostring(dateUk) .. "\n" .. tostring(shotUk)
    local wantIn = tostring(ns.RTS[Key(P.inside)]) .. ZONE.Zorpvale .. "\n" .. tostring(dateUk)

    -- the gear card: made on the first hover, found and walked on the next frame. Around it (review 2026-12-03):
    -- another addon's frame of the same shape before it (A) and one with no portrait name after it (B): the card is
    -- the newest frame of the full shape; the first search throws: reported, and the next frame of its (S.Other)
    -- finds the card all the same
    local m = S.Marker(root)
    m.gear, m.title, m.detail = true, title, detail
    local A = Foreign(true)
    local oldChildren, oldFault, oldReport = U.Children, U.Fault, U.ReportError
    local threw, faults = 0, 0
    U.Children = function(f, ...)
        if f == UIParent and threw == 0 then threw = 1 error("rts flow: planted error in the card search") end
        return oldChildren(f, ...)
    end
    U.Fault = function() faults = faults + 1 end
    U.ReportError = function() end
    local okT, errT = pcall(function()
        H.hover(m)
        local B = Foreign(false)
        M.wait(0.2)
        U.Children = oldChildren
        S.Other() M.wait(0.2)
        A:Hide() B:Hide()
    end)
    U.Children, U.Fault, U.ReportError = oldChildren, oldFault, oldReport
    Res(out, "the card search threw once, reported", okT and threw == 1 and faults == 1,
        tostring(errT or "") .. " threw " .. threw .. " faults " .. faults)
    local c = S.card
    if not c then return Res(out, "the stand-in made its card", false, "no S.card") end
    local t1, n1 = c.title:GetText(), c.note:GetText()
    Res(out, "gear card: the title and a note of 3 lines (zone, date, screenshot) ours", Ours(t1) and n1 == want,
        tostring(t1) .. " || " .. tostring(n1))
    H.unhover(m)
    m.detail = inside
    H.hover(m)
    local n2 = c.note:GetText()
    H.unhover(m)
    m.detail = unknown
    c.who = P.gear
    H.hover(m)
    local n3, who = c.note:GetText(), c.portrait.name:GetText()
    Res(out, "gear card shown again: 'inside' ours at once; an unknown zone: the whole note English; a name kept",
        n2 == wantIn and n3 == unknown and who == P.gear, table.concat({ tostring(n2), tostring(n3), tostring(who) }, " || "))
    H.unhover(m)
    c.who = nil
    -- a zone the route says "wait" for: the note English, no miss noted, nothing kept; once known: ours at once
    local oldMissed, misses = U.Missed, {}
    U.Missed = function(key, en) if key == "rts" then misses[#misses + 1] = tostring(en) end end
    local okW, errW = pcall(function()
        m.detail = "Nowhere Glade\n" .. date      -- a text not shown before (a shown one is kept: asked no more)
        H.hover(m) H.unhover(m)
        local missUnknown = #misses
        -- a zone no earlier step asked: since 2026-12-03 the names core keeps each real answer (a miss too) by text,
        -- and an earlier step's tooltip re-ask (U.TipWait) may ask its own made-up zones again with this step's stub
        WAIT.Waitmoor = true
        m.detail = "Waitmoor\n" .. date
        H.hover(m)
        local w1, missWait = c.note:GetText(), #misses - missUnknown
        H.unhover(m)
        WAIT.Waitmoor, ZONE.Waitmoor = nil, "Чекальна долина"
        H.hover(m)
        local w2 = c.note:GetText()
        H.unhover(m)
        Res(out, "a zone not ready: English, no miss (an unknown one: a miss); ready: ours on the next show",
            missUnknown > 0 and missWait == 0 and w1 == m.detail and w2 == "Чекальна долина\n" .. tostring(dateUk),
            table.concat({ missUnknown, missWait, tostring(w1), tostring(w2) }, " || "))
    end)
    U.Missed, WAIT.Waitmoor, ZONE.Waitmoor = oldMissed, nil, nil
    if not okW then Res(out, "the wait check ran", false, errW) end
    m.detail = detail
    H.hover(m)
    M.key(true) M.wait(0.1)
    local held = c.note:GetText()
    M.key(false) M.wait(0.1)
    local rel = c.note:GetText()
    SlashCmdList.UADD("rts off") M.wait(0.3)
    local off = c.note:GetText()
    SlashCmdList.UADD("rts on") M.wait(0.3)
    local again = c.note:GetText()
    Res(out, "gear card held and off: English; released and on again: ours",
        held == detail and rel == want and off == detail and again == want,
        table.concat({ tostring(held), tostring(rel), tostring(off), tostring(again) }, " || "))
    H.unhover(m)
    m:Hide()

    -- no gear: GameTooltip, the title and the detail as two lines
    local tip = S.Marker(root)
    tip.title, tip.detail = title, detail
    local L1, L2 = rawget(_G, "GameTooltipTextLeft1"), rawget(_G, "GameTooltipTextLeft2")
    H.hover(tip)
    local a1, a2 = L1 and L1:GetText(), L2 and L2:GetText()
    H.unhover(tip)
    tip.detail = unknown
    H.hover(tip)
    local b2 = L2 and L2:GetText()
    H.unhover(tip)
    tip:Hide()
    Res(out, "marker tooltip: the title and the 3-line detail ours; an unknown zone: the whole detail English",
        Ours(a1) and a2 == want and b2 == unknown, table.concat({ tostring(a1), tostring(a2), tostring(b2) }, " || "))
end

R[21] = function()
    local out = {}
    local P = R.POP
    if type(P) ~= "table" or type(R.DATES) ~= "table" then
        return Res(out, "map popups", nil, "SKIP: the addon's pieces not readable " .. tostring(R.POPwhy or R.ENwhy))
    end
    local root = rawget(_G, "RoadToSixtyJourneyFrame")
    if type(root) ~= "table" then return Res(out, "the map window is there", false, "no RoadToSixtyJourneyFrame") end
    local UA = UADD.UALL
    local old, oldA = UA.Zone, UA.IsAvailable
    UA.IsAvailable = function() return true end   -- a source is on: its "not now" is a real wait
    UA.Zone = Zone
    ns.Words.Forget()
    local ok, err = pcall(Run, out, root, P)
    UA.Zone, UA.IsAvailable = old, oldA
    ns.Words.Forget()
    if not ok then Res(out, "step 21 ran", false, err) end
    return out
end
