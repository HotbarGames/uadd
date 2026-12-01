-- Step 20 of flow_ofa.py (after flow_ofa.lua, whose helpers it uses): labels its code builds around one of our
-- texts (UADD_OneForAll/Readers.lua, Joined.lua `Prof`): the Armory's faction standing with its numbers, the Gear
-- Planner's header (the player's name kept, its dot through U.Glue), a gear row's level and crafted source, its item
-- rows' names (Readers.lua `W.RowItem`, lesson 56: by the row's entry, the Item route). Whole
-- Ukrainian or whole English; on the screen held (the English in our file, no glyph it lacks), off, on again.
local H = HARNESS
local M = H.ofa
local R, h = M.R, M.h
local Plain, Cyr, CyrFont, Res, Key, Uadd = h.Plain, h.Cyr, h.CyrFont, h.Res, h.Key, h.Uadd

R.labels = function()
    local out = {}
    M.inject()
    local ns = H.ns.UADD_OneForAll
    local G = UADD.Glossary
    ns.Words.Forget()
    local function Tr(s) return ns.Words.Translate(s) end
    local function F(en, ...) return string.format(ns.OFA[Key(en)], ...) end
    local function Want(name, en, want) local t = Tr(en) Res(out, name, t == want, tostring(t)) end
    local function English(name, en) local t = Tr(en) Res(out, name, t == nil, tostring(t)) end
    -- the Armory: "Your standing: %s" with the game's standing word, and its numbers after a wide gap
    Want("standing: the glossary's word and its numbers", "Your standing: Neutral  (400 / 3000)",
        F("Your standing: %s", G.Text("rep.neutral")) .. "  (400 / 3000)")
    Want("standing: a word its own table lacks", "Your standing: Hostile  (0 / 3000)",
        F("Your standing: %s", G.Text("rep.hostile")) .. "  (0 / 3000)")
    Want("standing: no numbers", "Your standing: Exalted", F("Your standing: %s", G.Text("rep.exalted")))
    for _, en in ipairs({ "Your standing: Wobbly  (400 / 3000)", "Your standing: Neutral  (400 / wobbly)",
        "Your standing: Neutral  (400 / 3000) wobbly", "Your standing: Neutral wobbly", "Your standing: " }) do
        English("standing: an unknown part, whole English: " .. en, en)
    end
    -- the Gear Planner's header: the player's name (UnitName), "Level %s" ours, its dot swapped for one our file has
    local me = UnitName("player")
    local lv = F("Level %s", "47")
    Want("header: the player, a level and its dot", me .. "  |cffb0b0b0Level 47  ·|r", me .. "  |cffb0b0b0" .. lv .. "  —|r")
    Want("header: no spec, no dot", me .. "  |cffb0b0b0Level 47|r", me .. "  |cffb0b0b0" .. lv .. "|r")
    for _, en in ipairs({ "Zorp  |cffb0b0b0Level 47  ·|r", me .. "  |cffb0b0b0Level wobbly|r",
        me .. "  |cffb0b0b0Level 47  · wobbly|r", me .. "  |cffb0b0b0Level 47 wobbly|r" }) do
        English("header: not the player or a part unknown, whole English: " .. Plain(en), en)
    end
    -- a gear row's sub line: its level need and a crafted item's source (a profession and its skill)
    local row = Tr("lvl 45  ·  Tailoring 205")
    Res(out, "a gear row: a level need and a profession with its skill", Cyr(row or "") and not (row or ""):find("·", 1, true)
        and (row or ""):find(G.Text("prof.tailoring") .. " 205", 1, true) ~= nil and not Plain(row):find("%a%a"), tostring(row))
    local aid = Tr("lvl 45  ·  First Aid 150")
    Res(out, "a gear row: a profession of two words", (aid or ""):find(G.Text("prof.first_aid") .. " 150", 1, true) ~= nil, tostring(aid))
    for _, en in ipairs({ "lvl 45  ·  Wobbling 205", "lvl 45  ·  Tailoring wobbly", "lvl 45  ·  tailoring 205" }) do
        English("a gear row: an unknown part, whole English: " .. en, en)
    end
    -- on the screen: two labels under its window, held, off, on again
    local f = CreateFrame("Frame", "OneForAllLabelsTest", OneForAllFrame)
    local a = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    local b = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    local sa, sb = "Your standing: Neutral  (400 / 3000)", me .. "  |cffb0b0b0Level 47  ·|r"
    local wa, wb = Tr(sa), Tr(sb)
    -- the Gear Planner's item rows (lesson 56): a row's name line is its entry's item name, the quest mark after it
    -- when a quest gives it; the item through the Item route. An unknown item, and the same name on a label that is
    -- no row, stay English.
    local A, item = UADD.UALL, UADD.UALL.Item
    local HAT, HAT_UK, QMARK = "Sprocket Hat", "Зубчастий капелюх", " |TInterface\\GossipFrame\\AvailableQuestIcon:0|t"
    A.Item = function(n) if n == HAT then return HAT_UK end return item and item(n) end
    local function Row(e)
        local r = CreateFrame("Button", nil, f)
        r.name = r:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        r.e = e
        return r
    end
    local ra, rb, rc = Row({ id = 9001, name = HAT, qid = 77 }), Row({ id = 9002, name = "Wobbly Gizmo" }),
        Row({ id = 9001, name = HAT })
    local loose = f:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    local function Rows(want)
        return ra.name:GetText() == want[1] and rb.name:GetText() == "Wobbly Gizmo" and rc.name:GetText() == want[2]
            and loose:GetText() == HAT
    end
    local function RowsText()
        return table.concat({ tostring(ra.name:GetText()), tostring(rb.name:GetText()), tostring(rc.name:GetText()),
            tostring(loose:GetText()) }, " | ")
    end
    local ours, english = { HAT_UK .. QMARK, HAT_UK }, { HAT .. QMARK, HAT }
    -- its Talent Trees' class list (TalentPlanner.lua `className`, 6.5.0): a side-list button's label holds the
    -- game's LOCALIZED_CLASS_NAMES_MALE word (English on Forever, never written): the glossary's class word, only on
    -- such a label; a class the glossary lacks, and the same word on a label that is no list button, stay English.
    local classes = rawget(_G, "LOCALIZED_CLASS_NAMES_MALE")
    LOCALIZED_CLASS_NAMES_MALE = { WARRIOR = "Warrior", HUNTER = "Hunter", WOBBLER = "Wobbler" }
    local function Nav(text)
        local nb = CreateFrame("Button", nil, f)
        nb._label = nb:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        nb._label:SetText(text)
        return nb._label
    end
    local na, nh, nw, nloose = Nav("Warrior"), Nav("Hunter"), Nav("Wobbler"), f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    nloose:SetText("Warrior")
    local cw, ch = G.Text("class.warrior"), G.Text("class.hunter")
    local function Navs(w, h)
        return na:GetText() == w and nh:GetText() == h and nw:GetText() == "Wobbler" and nloose:GetText() == "Warrior"
    end
    local function NavsText()
        return table.concat({ tostring(na:GetText()), tostring(nh:GetText()), tostring(nw:GetText()),
            tostring(nloose:GetText()) }, " | ")
    end
    -- its Professions page's nearest-trainer rows (UI/Professions.lua `updateTrainers`, 6.5.0): "<NPC>, <zone>" of
    -- the row's own trainer entry, both through their routes; one unknown, or the same text on a label that is no
    -- trainer row, whole English.
    local npc, zone = A.Npc, A.Zone
    A.Npc = function(n) if n == "Gizmo Plonker" then return "Плонкач гаджетів" end return npc and npc(n) end
    A.Zone = function(n) if n == "Sprocket Vale" then return "Долина зубчиків" end return zone and zone(n) end
    local function Trainer(tr, text)
        local r = CreateFrame("Frame", nil, f)
        r.sub = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        r.trainer = tr
        r.sub:SetText(text)
        return r.sub
    end
    local TEN, TUK = "Gizmo Plonker, Sprocket Vale", "Плонкач гаджетів, Долина зубчиків"
    local ta = Trainer({ 1, "Gizmo Plonker", "Tinker", "A", 1416, 1, 2, "Sprocket Vale" }, TEN)
    local tb = Trainer({ 2, "Wobbly Gizmo", "Tinker", "A", 1416, 1, 2, "Sprocket Vale" }, "Wobbly Gizmo, Sprocket Vale")
    local tc = Trainer({ 3, "Gizmo Plonker", "Tinker", "A", 1416, 1, 2, "Wobbly Vale" }, "Gizmo Plonker, Wobbly Vale")
    local tloose = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    tloose:SetText(TEN)
    local function Trainers(want)
        return ta:GetText() == want and tb:GetText() == "Wobbly Gizmo, Sprocket Vale"
            and tc:GetText() == "Gizmo Plonker, Wobbly Vale" and tloose:GetText() == TEN
    end
    local function TrainersText()
        return table.concat({ tostring(ta:GetText()), tostring(tb:GetText()), tostring(tc:GetText()),
            tostring(tloose:GetText()) }, " | ")
    end
    a:SetText(sa) b:SetText(sb)
    ra.name:SetText(HAT .. QMARK) rb.name:SetText("Wobbly Gizmo") rc.name:SetText(HAT) loose:SetText(HAT)
    M.wait(0.3)
    ns.Screen.Sync() M.wait(0.1)
    Res(out, "on the screen: ours, in our font", wa and a:GetText() == wa and b:GetText() == wb and CyrFont(a) and CyrFont(b),
        tostring(a:GetText()) .. " | " .. tostring(b:GetText()))
    Res(out, "item rows: the Item route's name (its quest mark kept), in our font; an unknown item and a label that "
        .. "is no row English", Rows(ours) and CyrFont(ra.name) and CyrFont(rc.name), RowsText())
    Res(out, "class list: the glossary's class words, in our font; a class it lacks and a label that is no list "
        .. "button English", Navs(cw, ch) and CyrFont(na) and CyrFont(nh), NavsText())
    Res(out, "trainer rows: the NPC and zone through their routes, in our font; an unknown part and a label that is "
        .. "no trainer row English", Trainers(TUK) and CyrFont(ta), TrainersText())
    M.key(true)
    Res(out, "class list held: the English", Navs("Warrior", "Hunter"), NavsText())
    Res(out, "trainer rows held: the English", Trainers(TEN), TrainersText())
    Res(out, "held: the English in our file, its dot swapped, no glyph it lacks", a:GetText() == sa
        and b:GetText() == me .. "  |cffb0b0b0Level 47  —|r" and not H.boxGlyph(b), tostring(b:GetText()))
    Res(out, "item rows held: the English", Rows(english), RowsText())
    M.key(false)
    Res(out, "released: ours again", a:GetText() == wa and b:GetText() == wb and Rows(ours), tostring(b:GetText())
        .. " | " .. RowsText())
    Uadd("off")
    Res(out, "off: the English back", a:GetText() == sa and b:GetText() == sb and Rows(english)
        and Navs("Warrior", "Hunter") and Trainers(TEN), tostring(b:GetText()) .. " | " .. RowsText() .. " | "
        .. NavsText() .. " | " .. TrainersText())
    Uadd("on")
    ns.Screen.Sync() M.wait(0.1)
    Res(out, "on again: ours", a:GetText() == wa and b:GetText() == wb and Rows(ours) and Navs(cw, ch) and Trainers(TUK),
        tostring(a:GetText()) .. " | " .. RowsText() .. " | " .. NavsText() .. " | " .. TrainersText())
    A.Item, A.Npc, A.Zone = item, npc, zone
    LOCALIZED_CLASS_NAMES_MALE = classes
    f:Hide()
    return out
end
