-- Steps 33 and 34 of flow_ofa.py (OneForAll 6.23.0).
-- 33 (UADD_OneForAll/Later.lua, Trained.lua; lessons 34, 36, 103): a name whose source says "not now" when its text is
--   set (the owner's trainer window of 2026-12-28): ours later by itself, never in combat, not for ever; a spell row asks
--   with its spell's id.
-- 34 (UADD_OneForAll/SetWords.lua, Born.lua, Screen.lua; lessons 6, 9, 13, 14, 31, 56): its gear set texts, each built
--   as the pinned code builds it (flow_ofa_shapes.py SET_SHAPES): the tooltip's "Set:" line, its questions in
--   OneForAllConfirm and the addon's own read of them, its note over the game's question, its Auto switch window, a
--   supporter's name on its Community page. The sets' names are the player's: as typed, also named like our words.
local H = HARNESS
local M = H.ofa
local R, h = M.R, M.h
local Tip1, Plain, CyrFont, Res, Key, Uadd = h.Tip1, h.Plain, h.CyrFont, h.Res, h.Key, h.Uadd

local function Fresh(ns)
    ns.Words.Forget()
    UADD.NameForget()
    ns.Screen.W.Forget()
end

R.later = function()
    local out = {}
    M.inject()
    local ns, A = H.ns.UADD_OneForAll, UADD.UALL
    local spell, item, info = A.Spell, A.Item, GetSpellInfo
    local busy, asks, ids = true, 0, {}
    local NAMES = { [201] = "Plonk Drain", [202] = "Gizmo Zap", [203] = "Wobble Never" }
    GetSpellInfo = function(id) return NAMES[id] end
    A.Spell = function(n, id)
        asks = asks + 1
        ids[n] = id or ids[n]
        if n == "Gizmo Zap" then return id == 202 and "Гаджет-удар" or nil end     -- its API answers by id, busy or not
        if n == "Wobble Never" then return nil, true end
        if busy then return nil, true end
        return n == "Plonk Drain" and "Плонк-висмоктування" or nil
    end
    A.Item = function(n) if busy then return nil, true end return n == "Sprocket Hat" and "Капелюх зубчика" or nil end
    Fresh(ns)
    local old = rawget(_G, "OneForAllTrainerSpells")
    local f = CreateFrame("Frame", "OneForAllTrainerSpells", UIParent)
    f:SetSize(470, 632)
    f.child = CreateFrame("Frame", nil, f)
    f.child:SetSize(430, 500)
    local GREY = "   |cff9d9d9d"
    local function Row(text, id, label)
        local r = CreateFrame("Frame", nil, f.child)
        r:SetSize(430, 22)
        r.name = r:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        r.name:SetWidth(290) r.name:SetWordWrap(false)
        r.id, r.label = id, label
        r.name:SetText(text)
        return r.name
    end
    local RANK = GREY .. "Rank 3|r"
    local bare, tail = Row("Plonk Drain", 201, "Plonk Drain"), Row("Plonk Drain" .. RANK, 201, "Plonk Drain")
    local zap, zapTail = Row("Gizmo Zap", 202, "Gizmo Zap"), Row("Gizmo Zap" .. RANK, 202, "Gizmo Zap")
    local never = Row("Wobble Never", 203, "Wobble Never")
    local q = f:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    local rank = GREY .. string.format(ns.OFA[Key("Rank %s")] or "?", 3) .. "|r"
    M.wait(0.3)
    ns.Screen.Sync() M.wait(0.2)
    Res(out, "a spell row asks with its own id: ours at once while names wait", zap:GetText() == "Гаджет-удар",
        Plain(zap:GetText()))
    Res(out, "a spell row with a tail too", zapTail:GetText() == "Гаджет-удар" .. rank, Plain(zapTail:GetText()))
    Res(out, "a source says \"not now\": English meanwhile", bare:GetText() == "Plonk Drain"
        and tail:GetText() == "Plonk Drain" .. RANK, Plain(bare:GetText()))
    H.combat = true
    busy = false
    local n = asks
    M.wait(5)
    Res(out, "in combat nothing is asked again", asks == n and bare:GetText() == "Plonk Drain", asks - n)
    H.combat = false
    M.wait(5)
    Res(out, "its source ready: ours by itself, nothing set again", bare:GetText() == "Плонк-висмоктування" and CyrFont(bare),
        Plain(bare:GetText()))
    Res(out, "the row with a tail too", tail:GetText() == "Плонк-висмоктування" .. rank, Plain(tail:GetText()))
    M.wait(60)
    n = asks
    M.wait(30)
    Res(out, "a source never ready: asked a few times, then left alone", asks == n and never:GetText() == "Wobble Never",
        asks - n)
    -- a text of another kind (its question's item link), the same way; set anew meanwhile: the old one is not asked
    busy = true
    Fresh(ns)
    local chardb = rawget(_G, "OneForAllCharDB")
    OneForAllCharDB = { gearSets = { { name = "Holy" } } }
    local LINK = "|cff1eff00|Hitem:501::::::::20:::::|h[%s]|h|r"
    local ASK = "%s is in your gear set: %s. Do you really want to sell it?"
    q:SetText(string.format(ASK, LINK:format("Sprocket Hat"), "Holy"))
    M.wait(0.2)
    local first = q:GetText()
    busy = false
    M.wait(5)
    Res(out, "an item's link that had to wait: ours later", first == string.format(ASK, LINK:format("Sprocket Hat"), "Holy")
        and q:GetText() == string.format(ns.OFA[Key(ASK)] or "?", LINK:format("Капелюх зубчика"), "Holy"), Plain(q:GetText()))
    f:Hide()
    _G.OneForAllTrainerSpells, OneForAllCharDB = old, chardb
    GetSpellInfo, A.Spell, A.Item = info, spell, item
    Fresh(ns)
    return out
end

R.sets623 = function()
    local out = {}
    M.inject()
    local S, ns = OneForAllStandIn, H.ns.UADD_OneForAll
    local T, A = S.T, UADD.UALL
    local item, oldTip, chardb, people = A.Item, T.tip, rawget(_G, "OneForAllCharDB"), rawget(OneForAll, "SUPPORTERS")
    A.Item = function(n) return ({ ["Sprocket Hat"] = "Капелюх зубчика", ["Gizmo Boots"] = "Чоботи гаджета" })[n] end
    OneForAllCharDB = { gearSets = { { name = "Tank" }, { name = "Dungeon" }, { name = "Big Tank" } } }
    OneForAll.SUPPORTERS = { T.button }
    Fresh(ns)
    local function O(en) return ns.OFA[Key(en)] end
    local function F(en, ...) local t = O(en) return t and string.format(t, ...) or "?" end
    local function Link(n, id) return ("|cff1eff00|Hitem:%d::::::::20:::::|h[%s]|h|r"):format(id, n) end
    local HAT, HATUK = Link("Sprocket Hat", 501), Link("Капелюх зубчика", 501)
    local BOOTS, BOOTSUK = Link("Gizmo Boots", 502), Link("Чоботи гаджета", 502)
    local ODD = Link("Wobbly Gizmo", 503)

    -- 1. an item's tooltip
    local function Tip(name, line, want)
        T.tip = line S.Tip()
        local t = Tip1() GameTooltip:Hide()
        Res(out, name, t == (want or line), Plain(t))
    end
    local HEAD = "|cffffd100Set:|r "
    local SETUK = "|cffffd100" .. (O("Set:") or "?") .. "|r "
    Tip("tooltip: its sets, the names as typed", HEAD .. "Tank, Dungeon", SETUK .. "Tank, Dungeon")
    Tip("tooltip: one set", HEAD .. "Big Tank", SETUK .. "Big Tank")
    Tip("tooltip: a name that is no set of the player's: English", HEAD .. "Tank, Wobbly gizmo")

    -- 2. its questions, as UI.Confirm draws them (its text, then the height), and the addon's own read of them
    local f = CreateFrame("Frame", "OneForAllConfirm", UIParent)
    f:SetSize(380, 130)
    f.text = f:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    f.text:SetWidth(330)
    local label = f.text
    M.wait(0.2)
    ns.Screen.Sync() M.wait(0.2)
    local function Ask(text)
        f.text:SetText(text)
        f:SetHeight((f.text:GetStringHeight() or 14) + 90)
        f:Show()
    end
    local function Mine(text) return f.text:GetText() == text end       -- question() of SetGuard and GearSwitch
    local SELL, DE = "%s is in your gear set: %s. Do you really want to sell it?",
        "%s is in your gear set: %s. Do you really want to disenchant it?"
    local SOLD = "Sold from your gear set: %s. Buy it back?"
    local PUT, BACK = "%s: put on your gear set \"%s\"?", "Put your gear set \"%s\" back on?"
    local function Q(name, en, want)
        Ask(en)
        Res(out, "question: " .. name, label:GetText() == (want or en) and (not want or CyrFont(label)), Plain(label:GetText()))
        Res(out, "question: " .. name .. ": the addon still knows it", want == nil and Mine(label:GetText()) or Mine(en), "")
    end
    Ask(SELL:format(HAT, "Tank, Dungeon"))
    Res(out, "question: sell", label:GetText() == F(SELL, HATUK, "Tank, Dungeon"), Plain(label:GetText()))
    Res(out, "question: not one the addon reads back: its field is the label", rawget(f, "text") == label, "")
    Ask(DE:format(HAT, "Big Tank"))
    Res(out, "question: disenchant", label:GetText() == F(DE, HATUK, "Big Tank"), Plain(label:GetText()))
    Ask(SELL:format(ODD, "Tank"))
    Res(out, "question: an item no source has: English", label:GetText() == SELL:format(ODD, "Tank"), Plain(label:GetText()))
    Q("buy it back", SOLD:format(HAT), F(SOLD, HATUK))
    Q("buy two back", SOLD:format(HAT .. ", " .. BOOTS), F(SOLD, HATUK .. ", " .. BOOTSUK))
    Q("buy back, one no source has: English", SOLD:format(HAT .. ", " .. ODD))
    Q("put a set on", PUT:format("Dungeon", "Dungeon"), F(PUT, O("Dungeon") or "?", "Dungeon"))
    Q("put on: a place no word of ours: English", PUT:format("Wobbly", "Tank"))
    Q("put on: no set of the player's: English", PUT:format("Dungeon", "Wobbly"))
    Q("put the old set back", BACK:format("Tank"), F(BACK, "Tank"))
    M.key(true)
    Res(out, "question, held: the English, still known", label:GetText() == BACK:format("Tank") and Mine(BACK:format("Tank")),
        Plain(label:GetText()))
    M.key(false)
    Res(out, "question, released: ours, still known", label:GetText() == F(BACK, "Tank") and Mine(BACK:format("Tank")),
        Plain(label:GetText()))
    Ask("Wobbly question?")
    Res(out, "question: the next one is on the label itself", rawget(f, "text") == label and label:GetText() == "Wobbly question?",
        Plain(label:GetText()))
    f:Hide()

    -- 3. its chat lines
    local P = "|cff66ccffOneForAll:|r "
    local function Chat(name, en, want)
        local got = ns.Chat.Line(P .. en)
        Res(out, "chat: " .. name, want and got == P .. want or (not want and (got == nil or got == P .. en)), Plain(got or "nil"))
    end
    local CAN, DONE = "You can disenchant %s now: click it with Disenchant once more.", "Gear set \"%s\" put on."
    local STOP = "%s is in your gear set: %s. Press Escape to stop disenchanting!"
    Chat("disenchant it now", CAN:format(HAT), F(CAN, HATUK))
    Chat("a set put on", DONE:format("Dungeon"), F(DONE, "Dungeon"))
    Chat("a set put on, not the player's: English", DONE:format("Wobbly"))
    Chat("stop disenchanting", STOP:format(HAT, "Tank"), F(STOP, HATUK, "Tank"))

    -- 4. its note over the game's own question
    local NOTE = "This item is in your gear set: %s"
    local note = S.GearNote(NOTE:format("Dungeon"))
    M.wait(0.2)
    Res(out, "note: ours, the set as typed", note:GetText() == F(NOTE, "Dungeon") and CyrFont(note), Plain(note:GetText()))
    S.GearNote(NOTE:format("Wobbly"))
    Res(out, "note: no set of the player's: English", note:GetText() == NOTE:format("Wobbly"), Plain(note:GetText()))
    S.GearNote(NOTE:format("Tank"))

    -- 5. its Auto switch window, made on its first open
    local win = CreateFrame("Frame", "OneForAllGearSwitch", UIParent)
    win:SetSize(540, 330)
    local head = win:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    head:SetText("Gear Sets - Auto switch")
    local hint = win:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    hint:SetWidth(508)
    local HINT = "When you leave the place, the set you wore before comes back. Nothing is switched in combat: "
        .. "it waits until the fight is over."
    hint:SetText(HINT)
    win.rows = {}
    local OFF = "|cff9a9a9aOff|r"
    for i, v in ipairs({ { "Dungeon", "Dungeon", "Ask" }, { "Raid", OFF, "Automatic" } }) do
        local r = {}
        r.label = win:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        r.label:SetWidth(150)
        r.set, r.mode = OneForAll.UI.GoldButton(win, "", 220, 26), OneForAll.UI.GoldButton(win, "", 106, 26)
        win.rows[i] = r
        r.label:SetText(v[1] .. (i == 2 and "\n|cff9a9a9aNot learned yet|r" or ""))
        r.set.label:SetText(v[2]) r.mode.label:SetText(v[3])
    end
    M.wait(0.3)
    local a, b = win.rows[1], win.rows[2]
    local want = { { head, (O("Gear Sets") or "?") .. " - " .. (O("Auto switch") or "?"), "Gear Sets - Auto switch" },
        { hint, O(HINT), HINT }, { a.label, O("Dungeon"), "Dungeon" }, { a.mode.label, O("Ask"), "Ask" },
        { b.label, (O("Raid") or "?") .. "\n|cff9a9a9a" .. (O("Not learned yet") or "?") .. "|r",
            "Raid\n|cff9a9a9aNot learned yet|r" },
        { b.set.label, "|cff9a9a9a" .. (O("Off") or "?") .. "|r", OFF }, { b.mode.label, O("Automatic"), "Automatic" },
        { note, F(NOTE, "Tank"), NOTE:format("Tank") } }
    local function All(i)
        local bad = {}
        for _, w in ipairs(want) do
            if w[1]:GetText() ~= w[i] then bad[#bad + 1] = Plain(w[1]:GetText()) end
        end
        return table.concat(bad, " | ")
    end
    Res(out, "window: ours", All(2) == "" and CyrFont(head), All(2))
    Res(out, "window: a set named like a word of ours: as typed", a.set.label:GetText() == "Dungeon", Plain(a.set.label:GetText()))
    M.key(true)
    Res(out, "window, held: the English", All(3) == "", All(3))
    M.key(false)
    Res(out, "window, released: ours", All(2) == "", All(2))
    Uadd("off")
    Res(out, "window, off: the English", All(3) == "", All(3))
    Uadd("on") M.wait(0.3)
    Res(out, "window, on again: ours", All(2) == "" and a.set.label:GetText() == "Dungeon", All(2))

    -- 6. its Community page: a supporter's name in its script font, also one like a word of ours
    local page = CreateFrame("Frame", nil, OneForAllFrame)
    local who, other = page:CreateFontString(nil, "OVERLAY", "GameFontHighlight"), page:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    who:SetFont("Interface\\AddOns\\OneForAll\\Fonts\\IMFeENrm28P.ttf", 20, "")
    who:SetText(T.button) other:SetText(T.button)
    M.wait(0.2) ns.Screen.Sync() M.wait(0.2)
    Res(out, "community: a supporter's name as typed", who:GetText() == T.button, Plain(who:GetText()))
    Res(out, "community: the same words elsewhere: ours", other:GetText() == O(T.button), Plain(other:GetText()))

    page:Hide() win:Hide() S.gearNote:Hide()
    T.tip, A.Item, OneForAllCharDB, OneForAll.SUPPORTERS = oldTip, item, chardb, people
    _G.OneForAllGearSwitch, _G.OneForAllConfirm = nil, nil
    Fresh(ns)
    return out
end
