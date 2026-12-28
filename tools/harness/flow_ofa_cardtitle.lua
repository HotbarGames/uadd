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
    -- lesson 2 again (the owner's game of 2026-12-27): a card first made in a fight. No walk runs then, and ClassicUA is
    -- not probed for a name not asked before (uall_cua.lua: "not now"): ours at once all the same, with no frame between
    local fight, asked, locked = false, {}, InCombatLockdown
    InCombatLockdown = function() return fight end
    A.Spell = function(n)
        if n ~= "Gizmo Brew" then return spellNow(n) end
        if not fight then asked[n] = true end
        if asked[n] then return "Відвар гізмо" end
        return nil, true
    end
    OneForAllCharDB.buffReminders = { ["Gizmo Brew"] = 30 }
    H.fire("PLAYER_REGEN_DISABLED")
    fight = true                                    -- the client locks down after that event
    local born = Card("Gizmo Brew", "Gizmo Brew")
    local atOnce = born.title:GetText() or ""
    Res(out, "title: a card first made in a fight: ours at once", atOnce == "Відвар гізмо" and CyrFont(born.title), Plain(atOnce))
    -- the same with a long name, in QoL.lua checkBuffs' real order: card(i)'s snooze button still shown at the SetText,
    -- hidden or shown for good after it. Off: ours at once in the fight, no "width" saved; on: English, its "width" saved
    -- with the room beside the button. Then its option turned (checkBuffs again): each title follows it at once
    A.Item = function(n, id)
        if n == "Gizmo Tonic" or n == "Gizmo Draft" then return "Слабка Чаклунська Олія" end
        return itemNow(n, id)
    end
    H.glyphWidths = false
    UADD.MissedCommand("on")
    local function Long(en, zz)
        local c = Card(nil, "")
        c.zz = CreateFrame("Button", nil, c)
        c.zz:SetSize(18, 16)
        local asks, now = 0, A.Item                 -- how many times the source is asked in that run
        A.Item = function(...) asks = asks + 1 return now(...) end
        c.run = function(on, other)
            local name = other or en
            asks = 0
            c.spell = name .. "@mh" c.title:SetText(name) c.zz:SetShown(on)
            return c.title:GetText() or "", asks
        end
        return c, c.run(zz)
    end
    local function Why(en)
        local r = type(UADD_DB.health) == "table" and UADD_DB.health.lost
        for _, e in pairs(type(r) == "table" and r.list or {}) do
            if e.mod == "oneforall" and e.en == en then return tostring(e.why) .. " " .. tostring(e.px) end
        end
        return "no row"
    end
    local cOff, l1 = Long("Gizmo Tonic", false)
    local cOn, l2 = Long("Gizmo Draft", true)
    local w1, w2, f1 = Why("Gizmo Tonic"), Why("Gizmo Draft"), CyrFont(cOff.title)
    Res(out, "title: a long name on a card first made in a fight, its snooze button hidden after the SetText: ours at once,"
        .. " no \"width\" saved", l1 == "Слабка Чаклунська Олія" and f1 and w1 == "no row", Plain(l1) .. ", " .. w1)
    Res(out, "title: the same with its snooze button on: English, its \"width\" saved with the room beside it",
        l2 == "Gizmo Draft" and w2:find("^width %d+/176/%d+$") ~= nil, Plain(l2) .. ", " .. w2)
    local _, a1 = cOff.run(false)
    local _, a2 = cOn.run(true)
    Res(out, "title: its snooze button set as it was: nothing asked a second time", a1 <= 1 and a2 == 1,
        a1 .. ", " .. a2)
    local l3, l4 = cOff.run(true), cOn.run(false)
    local l5, l6 = cOff.run(true), cOn.run(false)
    Res(out, "title: its snooze option turned on, off: English, ours, at once and at the next run too", l3 == "Gizmo Tonic"
        and l5 == l3 and l4 == "Слабка Чаклунська Олія" and l6 == l4 and CyrFont(cOn.title),
        Plain(l3) .. " / " .. Plain(l4) .. ", " .. Plain(l5) .. " / " .. Plain(l6))
    cOn.run(true)
    local l7 = cOn.run(false, "Gizmo Tonic")
    Res(out, "title: reused for another buff in the run that turns its snooze button off: ours at once",
        l7 == "Слабка Чаклунська Олія" and CyrFont(cOn.title), Plain(l7))
    UADD.MissedCommand("clear") UADD.MissedCommand("off")
    H.glyphWidths = hand
    cOff:Hide() cOn:Hide()
    fight = false H.fire("PLAYER_REGEN_ENABLED") M.wait(1.2)
    InCombatLockdown = locked
    born:Hide()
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
    -- refused before a source is asked: a shown card with no buff, another buff's title, no bare name; a hidden spare: none
    Card(nil, "Gizmo None") Card("Gizmo Ward", "Gizmo Else") Card("Gizmo [Odd]", "Gizmo [Odd]")
    local spare = Card(nil, "")
    spare:Hide() spare.title:SetText("Gizmo Spare") M.wait(0.3)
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
    Res(out, "title: refused before a source is asked, /uadd missed on: why saved (nobuff, other, odd; a hidden spare: "
        .. "nothing)", why["Gizmo None"] == "nobuff" and why["Gizmo Else"] == "other" and why["Gizmo [Odd]"] == "odd"
        and why["Gizmo Spare"] == nil, ("%s, %s, %s, %s"):format(tostring(why["Gizmo None"]), tostring(why["Gizmo Else"]),
        tostring(why["Gizmo [Odd]"]), tostring(why["Gizmo Spare"])))
    UADD.MissedCommand("clear") UADD.MissedCommand("off")
    M.cardTip(out, Card, Why)
    OneForAllCharDB, C_Item.GetItemNameByID, A.Item = chardb, byName, itemNow
end

-- The card's own tooltip (QoL.lua card's OnEnter: its owner the card, the buff's name alone or "<item> (<hand>)" first).
-- The owner's game of 2026-12-28: every title ours, yet the name net saw "Mage Armor" and "Arcane Intellect" English:
-- this line. The file is named as OneForAll's, for the stack. Lessons 53, 56, 110
local TIP = (loadstring or load)([[
local owner, line = ...
GameTooltip:SetOwner(owner, "ANCHOR_TOP") GameTooltip:AddLine(line, 1, 0.82, 0) GameTooltip:Show()
return GameTooltipTextLeft1:GetText()]], "@Interface/AddOns/OneForAll/QoL.lua")

function M.cardTip(out, Card, Why)
    local A = UADD.UALL
    local spellNow, itemNow, wait = A.Spell, A.Item, false
    A.Spell = function(n)
        if n == "Gizmo Slow" or (wait and n == "Gizmo Veil") then return nil, true end
        return (n == "Gizmo Veil" and "Вуаль гізмо") or (n == "Gizmo Mist" and "Туман гізмо") or nil
    end
    A.Item = function(n) if n == "Gizmo Balm" then return "Бальзам гізмо" end return nil end
    UADD.MissedCommand("clear") UADD.MissedCommand("on")
    local veil, mist, none = Card("Gizmo Veil", "Gizmo Veil"), Card("Gizmo Mist", "Gizmo Mist"), Card("Gizmo Null", "Gizmo Null")
    local balm = Card("Gizmo Balm@mh", "Gizmo Balm", "Main hand  run out")
    M.wait(0.3)
    local other = TIP(UIParent, "Gizmo Veil")        -- not on its card: a name alone is not ours to judge (first: lesson 53)
    M.wait(0.2) UADD.MissedCommand("clear") UADD.MissedCommand("on")     -- that line's own missed note
    local t1, font = TIP(veil, "Gizmo Veil"), CyrFont(GameTooltipTextLeft1)
    M.wait(4)                                       -- the name net reads the tooltip while it shows
    local m = UADD_DB.missed
    local game = m and m.mods and m.mods.oneforall and m.mods.oneforall.game or {}
    local noted = false
    for _, e in pairs(game) do if e.t == "Gizmo Veil" then noted = tostring(e.p) end end
    Res(out, "card tooltip: the buff's name ours, the name net notes nothing", t1 == "Вуаль гізмо" and font and not noted,
        Plain(t1 or "") .. ", noted: " .. tostring(noted))
    local alike = CreateFrame("Frame", nil, UIParent)    -- a frame with a card's fields, outside the reminder
    alike.spell, alike.title = "Gizmo Veil", veil.title
    local other2 = TIP(alike, "Gizmo Veil")
    Res(out, "card tooltip: the same name on another owner's tooltip stays English", other == "Gizmo Veil"
        and other2 == "Gizmo Veil", Plain(other or "") .. " / " .. Plain(other2 or ""))
    local hand = H.ns.UADD_OneForAll.Words.Translate("main hand")
    local t2, t3 = TIP(balm, "Gizmo Balm (main hand)"), TIP(mist, "Gizmo Mist")
    Res(out, "card tooltip: a weapon's item with its hand, then another card: ours", t3 == "Туман гізмо"
        and t2 == "Бальзам гізмо (" .. tostring(hand) .. ")", Plain(t2 or "") .. " / " .. Plain(t3 or ""))
    local t4, t5 = TIP(none, "Gizmo Null"), TIP(veil, "Gizmo Mist")
    Res(out, "card tooltip: a name no source has, a name that is not the card's: English", t4 == "Gizmo Null"
        and t5 == "Gizmo Mist", Plain(t4 or "") .. " / " .. Plain(t5 or ""))
    wait = true
    local t6 = TIP(veil, "Gizmo Veil")
    wait = false M.wait(1.2)
    local t7 = GameTooltipTextLeft1:GetText()
    Res(out, "card tooltip: a source's \"not now\" asked again while it shows: ours", t6 == "Gizmo Veil" and t7 == "Вуаль гізмо",
        Plain(t6 or "") .. " -> " .. Plain(t7 or ""))
    M.key(true)
    local t8 = TIP(veil, "Gizmo Veil")
    M.key(false)
    Res(out, "card tooltip: held: English", t8 == "Gizmo Veil", Plain(t8 or ""))
    GameTooltip:Hide()
    -- lesson 108: the two waits that ended with nothing saved: a source that says "not now" to the last try (10, each 3 s),
    -- a snooze button the addon never set after the title (3 s)
    UADD.MissedCommand("clear") UADD.MissedCommand("on")
    local wide = "Слабка Чаклунська Олія"
    A.Item = function(n) if n == "Gizmo Unset" then return wide end return nil end
    local glyphs = H.glyphWidths
    H.glyphWidths = false
    local slow, unset = Card("Gizmo Slow", "Gizmo Slow"), Card("Gizmo Unset@mh", "")
    unset.zz = CreateFrame("Button", nil, unset)
    unset.zz:SetSize(18, 16)
    unset.title:SetText("Gizmo Unset")
    M.wait(4)
    local why = {}
    local function Read()
        for _, e in pairs(UADD_DB.health.lost.list) do if e.mod == "oneforall" then why[e.en .. " " .. e.why] = true end end
    end
    Read()
    local early = why["Gizmo Slow tries"]
    M.wait(32) Read()
    H.glyphWidths = glyphs
    Res(out, "title: a \"not now\" to the last try, a snooze button never set: why saved (tries, zz)", not early
        and (why["Gizmo Slow later"] and why["Gizmo Slow tries"] and why["Gizmo Unset zz"] and why["Gizmo Unset width"]) == true,
        ("%s %s %s %s"):format(tostring(early), tostring(why["Gizmo Slow tries"]), tostring(why["Gizmo Unset zz"]),
        tostring(why["Gizmo Unset width"])))
    for _, c in ipairs({ veil, mist, none, balm, slow, unset }) do c:Hide() end
    UADD.MissedCommand("clear") UADD.MissedCommand("off")
    A.Spell, A.Item = spellNow, itemNow
end
