-- Step 24 of flow_ofa.py, its buff card titles' game names (UADD_OneForAll/CardWait.lua), called by flow_ofa_cards.lua
-- with its cards' maker (a card 270 wide in "OneForAllBuffReminder", its title set as QoL.lua sets it). The Item route
-- is the step's stub; each case puts it back.
local H = HARNESS
local M = H.ofa
local h = M.h
local Plain, CyrFont, Res = h.Plain, h.CyrFont, h.Res

function M.cardTitles(out, Card)
    local ns = H.ns.UADD_OneForAll
    local A = UADD.UALL
    local itemNow = A.Item
    -- a title shown before the sources settle: English; ours with no new SetText within 3 s (owner's shot, 2026-12-17)
    local settled = false
    A.Item = function(n)
        if n ~= "Gizmo Grease" then return itemNow(n) elseif settled then return "Мастило гізмо" end return nil, true end
    local late = Card("Gizmo Grease@mh", "Gizmo Grease", "Main hand  run out")
    M.wait(0.3) ns.Screen.Sync() M.wait(0.3)
    local before = late.title:GetText()
    settled = true M.wait(3.5)
    local now = late.title:GetText() or ""
    Res(out, "title: not now at first (sources settling): English, then ours with no new SetText", before == "Gizmo Grease"
        and now == "Мастило гізмо" and CyrFont(late.title), Plain(before or "") .. " -> " .. Plain(now))
    -- an item only ClassicUA's API knows, by its id (the owner's shot, 2026-12-20: "Minor Wizard Oil" English with
    -- ClassicUA on): by English alone its probe, still looking for its zone text, gives nothing (no "not now"). The id
    -- is OneForAll's own (OneForAllCharDB.buffIDs, QoL.lua AddBuffReminder); one the game names otherwise is not passed
    local chardb, byName = rawget(_G, "OneForAllCharDB"), C_Item.GetItemNameByID
    OneForAllCharDB = { buffIDs = { ["Gizmo Oil@mh"] = "i20744", ["Gizmo Oil@oh"] = "i20745" } }
    C_Item.GetItemNameByID = function(id) if id == 20745 then return "Sprocket Grease" end return byName(id) end
    A.Item = function(n, id)
        if n == "Gizmo Oil" and (id == 20744 or id == 20745) then return "Слабка олія гізмо" end
        return itemNow(n, id)
    end
    local byId = Card("Gizmo Oil@mh", "Gizmo Oil", "Main hand  run out")
    local otherId = Card("Gizmo Oil@oh", "Gizmo Oil", "Off hand  run out")
    M.wait(0.3) ns.Screen.Sync() M.wait(0.3)
    local t1, t2 = byId.title:GetText() or "", otherId.title:GetText() or ""
    Res(out, "title: an item ClassicUA's API knows by its id (OneForAll's own): ours", t1 == "Слабка олія гізмо"
        and CyrFont(byId.title), Plain(t1))
    Res(out, "title: an id the game names as another item is not passed: English", t2 == "Gizmo Oil", Plain(t2))
    -- the snooze button's room only while it shows (lesson 5 again, the owner's game of 2026-12-20: "Minor Wizard Oil"
    -- English, U.Lost "width", the button off by default). In QoL.lua checkBuffs' order on a card already hooked:
    -- c.spell, c.title:SetText, then layoutCard and c.zz:SetShown(false); no SetText after. At its real card (270) and
    -- size (GameFontNormalLarge 16): ours (191 by the client's glyphs, twice its English) fits the 202 of a card with no
    -- button, not the 176 beside one
    A.Item = function(n, id)
        if n == "Gizmo Tonic" then return "Слабка Чаклунська Олія" end
        return itemNow(n, id)
    end
    local function Snooze()                        -- its card(i): the button made shown, hidden later by checkBuffs
        local c = Card("Gizmo Tonic@mh", "", "Main hand  run out")
        c.zz = CreateFrame("Button", nil, c)
        c.zz:SetSize(18, 18)
        return c
    end
    -- measured by the client's own glyph widths (wow_glyphs.lua), not the flow's hand model (wow_button.lua)
    local hand = H.glyphWidths
    H.glyphWidths = false
    local off, on = Snooze(), Snooze()
    M.wait(0.3) ns.Screen.Sync() M.wait(0.3)
    for _, c in ipairs({ off, on }) do c.spell = "Gizmo Tonic@mh" c.title:SetText("Gizmo Tonic") end
    off.zz:SetShown(false) on.zz:SetShown(true)
    M.wait(3.5)
    H.glyphWidths = hand
    local z1, z2 = off.title:GetText() or "", on.title:GetText() or ""
    Res(out, "title: no snooze button shown: its room is ours, asked again once the card is laid out",
        z1 == "Слабка Чаклунська Олія" and CyrFont(off.title), Plain(z1))
    Res(out, "title: ours wider than the room beside its snooze button: English", z2 == "Gizmo Tonic", Plain(z2))
    -- lesson 53 again (the owner's game of 2026-12-22, titles English all session): held, a card is reused for
    -- another buff, then hidden as a spare (checkBuffs: c.spell nil); the release redraws it with no buff, and that "no"
    -- must not be kept for its English: shown again with that buff, ours
    local spellNow = A.Spell
    A.Spell = function(n)
        if n == "Gizmo Ward" then return "Оберіг гізмо" elseif n == "Gizmo Armor" then return "Обладунок гізмо" end
        return spellNow(n)
    end
    local reused = Card("Gizmo Ward", "Gizmo Ward")
    M.wait(0.3) ns.Screen.Sync() M.wait(0.3)
    local first = reused.title:GetText() or ""
    M.key(true)
    reused.spell = "Gizmo Armor" reused.title:SetText("Gizmo Armor") M.wait(0.3)
    reused:Hide() reused.spell = nil M.wait(0.3)
    M.key(false) M.wait(1)
    reused.spell = "Gizmo Armor" reused.title:SetText("Gizmo Armor") reused:Show() M.wait(0.3)
    local again = reused.title:GetText() or ""
    Res(out, "title: held, reused for another buff, hidden with none, released, shown again with it: ours",
        first == "Оберіг гізмо" and again == "Обладунок гізмо" and CyrFont(reused.title),
        Plain(first) .. " -> " .. Plain(again))
    reused:Hide()
    A.Spell = spellNow
    -- lesson 108: a title that ends English says why, saved only while /uadd missed on (no source: route; too wide)
    UADD.MissedCommand("on")
    A.Item = function(n, id)
        if n == "Gizmo Wide" then return "Надзвичайно довга назва мастила гізмо, що ніяк не влізе в картку" end
        return itemNow(n, id)
    end
    local miss = Card("Gizmo Nowhere@mh", "Gizmo Nowhere", "Main hand  run out")
    local wide = Card("Gizmo Wide@mh", "Gizmo Wide", "Main hand  run out")
    M.wait(0.3) ns.Screen.Sync() M.wait(0.3)
    local rec = type(UADD_DB.health) == "table" and UADD_DB.health.lost
    local why, px = {}, {}
    for _, e in pairs(type(rec) == "table" and rec.list or {}) do
        if e.mod == "oneforall" then why[e.en], px[e.en] = e.why, e.px end
    end
    local m, w = miss.title:GetText() or "", wide.title:GetText() or ""
    Res(out, "title: ends English with /uadd missed on: why saved (no source: route; too wide: width, with its "
        .. "numbers: ours/room/English px)", m == "Gizmo Nowhere" and w == "Gizmo Wide" and why["Gizmo Nowhere"] == "route"
        and why["Gizmo Wide"] == "width" and tostring(px["Gizmo Wide"]):find("^%d+/%d+/%d+$") ~= nil,
        Plain(m) .. " / " .. Plain(w) .. ": " .. tostring(why["Gizmo Nowhere"]) .. ", " .. tostring(why["Gizmo Wide"])
        .. " " .. tostring(px["Gizmo Wide"]))
    UADD.MissedCommand("clear") UADD.MissedCommand("off")
    OneForAllCharDB, C_Item.GetItemNameByID, A.Item = chardb, byName, itemNow
end
