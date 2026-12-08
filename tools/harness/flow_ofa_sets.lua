-- Step 27 of flow_ofa.py: its 6.11 gear sets (UADD_OneForAll/Sets.lua, Gear.lua's set line; lessons 6, 13, 20, 31,
-- 56), each line built as the pinned 6.11.0 code builds it:
--   UI/GearSets.lua:310    a slot's tooltip: AddLine(L["You own a better item for this set:"] .. " " .. (name or "?"))
--   UI/GearValue.lua:1406  nameLine(label, format(L["set: %s"], set.name)): "|c<cls><label>|r |cffb0b0b0(<note>)|r|c<cls>:|r "
--                          and its drawLine after it (an arrow and a percent)
--   UI/GearSets.lua:468    format(L["Delete the gear set \"%s\"?"], set.name); :535 the macro note "/ofa set <name>"
--   UI/GearSets.lua:139-140 the head: format(L["Level %s"], lvl) .. " |c<cls><class>|r", the set's name (setFS) beside
--                          its icon (setTex) under that line; :514-527 a row: r.set, r.name (set.name), r.sub (its spec's
--                          label: L[spec], a weight profile's or a Pawn scale's name), r.worn; :558 the spec button's green label
--   Core.lua:485-486       in chat: the name typed after /ofa set, the set list joined with ", "
--   UI/GearPlanner.lua:1001 its choice of a set to plan for: p.label .. "  |cffb0b0b0" .. p.set.name .. "|r"
--   UI/InfoBar.lua:737     the info bar cell's text: set.name or grey(L["Gear Sets"]); :758 its set picker's rows
-- Stand-in words for its new texts (the words come later); game names through stubbed routes (lesson 20).
-- All parts known: whole Ukrainian; one unknown: whole English; the player's names as typed, also named like our words.
local H = HARNESS
local M = H.ofa
local R, h = M.R, M.h
local Tip1, Plain, CyrFont, Res, Key, Uadd = h.Tip1, h.Plain, h.CyrFont, h.Res, h.Key, h.Uadd

local BETTER, SETN = "You own a better item for this set:", "set: %s"
local DEL, MACRO = "Delete the gear set \"%s\"?", "You can change your gear on the info bar or with this macro: %s"
local LIST, NOGEAR = "Your gear sets: %s. Put one on with /ofa set <name>.", "No gear set (or more than one) for \"%s\"."
local WORDS = {
    [BETTER] = { "У вас є кращий предмет для цього набору:" }, [SETN] = { "набір: %s", "f" },
    [DEL] = { "Видалити набір спорядження «%s»?", "f" }, [MACRO] = { "Змінити спорядження можна цим макросом: %s", "f" },
    [LIST] = { "Ваші набори: %s. Вдягнути: /ofa set <назва>.", "f" }, [NOGEAR] = { "Немає одного набору для «%s».", "f" },
    ["You have %d"] = { "У вас %d", "v" }, ["%s  \194\183  %d rewards"] = { "%s  \194\183  нагород: %d", "tv" },
    ["Fury"] = { "Лють" }, ["Holy"] = { "Святість" }, ["Arms"] = { "Зброя" }, ["worn"] = { "одягнене" },
    ["Gear Sets"] = { "Набори спорядження" },
}
local CLS, ARROW = "|cffc79c6e", "|TInterface\\Plonk\\icon_arrow_up:16:16:0:0|t"
local LONG = "Molten Core Tank Set For Tuesday"     -- its label then ends past the old 75-byte head

R.sets = function()
    local out = {}
    M.inject()
    local S, ns = OneForAllStandIn, H.ns.UADD_OneForAll
    local T = S.T
    local A = UADD.UALL
    local item, text, oldTip = A.Item, A.Text, T.tip
    local kept, sorts = {}, {}
    for en, w in pairs(WORDS) do
        local k = Key(en)
        kept[k], sorts[k] = ns.OFA[k], ns.SORT[k]
        ns.OFA[k], ns.SORT[k] = w[1], w[2]
    end
    local gw, chardb = rawget(OneForAll, "GEAR_WEIGHTS"), rawget(_G, "OneForAllCharDB")
    OneForAll.GEAR_WEIGHTS = { WARRIOR = { specs = { { name = "Fury" } } } }
    OneForAllCharDB = { gearSets = { { name = "Tank" }, { name = "Holy" }, { name = "Big Tank" }, { name = LONG } },
        gearProfiles = { { name = "Fury Plonk" }, { name = "Arms" } } }
    local ITEMS = { ["Sprocket Hat"] = "Капелюх зубчика", ["Tarnished Undermine Real"] = "Потьмяніла реалка" }
    A.Item = function(n) return ITEMS[n] end
    A.Text = function(n) return n == "Fury" and "Лють" or nil end
    ns.Words.Forget()
    UADD.NameForget()
    ns.Screen.W.Forget()
    local function O(en) return ns.OFA[Key(en)] end
    local function F(en, ...) local t = O(en) return t and string.format(t, ...) end
    local function Mine(line) T.tip = line S.Tip() local t = Tip1() GameTooltip:Hide() return t end
    local function Tip(name, line, want) local t = Mine(line) Res(out, name, t == (want or line), Plain(t)) end
    local function Is(name, en, want)
        local got = ns.Words.Translate(en)
        Res(out, name, want ~= false and got ~= nil and got == want or (want == false and got == nil), Plain(got or en))
    end
    -- 1. a slot's tooltip: its better item through the Item route
    local b = BETTER .. " "
    Tip("slot tip: the better item, ours", b .. "Sprocket Hat", O(BETTER) .. " Капелюх зубчика")
    Tip("slot tip: its name still loading (\"?\"): English", b .. "?")
    Tip("slot tip: an item no source has: English", b .. "Wobbly Gizmo")
    Res(out, "slot tip: the gate lets it in", ns.Words.Maybe(b .. "Sprocket Hat") == true, "")
    -- 2. its gear tooltip's line for a set and a spec (nameLine, drawLine)
    local function Pair(lab, set) return CLS .. lab .. "|r |cffb0b0b0(" .. string.format(SETN, set) .. ")|r" .. CLS .. ":|r " .. ARROW .. "+4.0%" end
    local function Ours(lab, set) return CLS .. lab .. "|r |cffb0b0b0(" .. F(SETN, set) .. ")|r" .. CLS .. ":|r " .. ARROW .. "+4.0%" end
    Tip("gear tip: a spec and its set, ours, the set as typed", Pair("Fury", "Tank"), Ours("Лють", "Tank"))
    Tip("gear tip: a set named like a word of ours: as typed", Pair("Fury", "Holy"), Ours("Лють", "Holy"))
    Tip("gear tip: a weight profile and a set: both as typed", Pair("Fury Plonk", "Tank"), Ours("Fury Plonk", "Tank"))
    Tip("gear tip: a long set name", Pair("Fury", LONG), Ours("Лють", LONG))
    Tip("gear tip: a set the player has not: English", Pair("Fury", "Zorp"))
    Tip("gear tip: a spec no source has: English", Pair("Wobbly", "Tank"))
    Res(out, "gear tip: the gate lets it in", ns.Words.Maybe(Pair("Fury", "Tank")) == true, "")
    -- 3. its texts with a set's name (GearSets.lua :468, :535; Core.lua :485-486, in chat)
    Is("delete box: the set's name as typed", string.format(DEL, "Holy"), F(DEL, "Holy"))
    Is("delete box: a name of two words", string.format(DEL, "Big Tank"), F(DEL, "Big Tank"))
    Is("delete box: no set of the player's: English", string.format(DEL, "Wobbly Gizmo"), false)
    Is("macro note: its macro with the set's name", string.format(MACRO, "/ofa set Big Tank"), F(MACRO, "/ofa set Big Tank"))
    Is("macro note: no set picked", string.format(MACRO, "/ofa set \"setname\""), F(MACRO, "/ofa set \"setname\""))
    Is("macro note: other words in the slot: English", string.format(MACRO, "wobbly gizmo"), false)
    Is("macro note: a name that is no set of the player's: English", string.format(MACRO, "/ofa set Wobbly"), false)
    Is("chat: its set list", string.format(LIST, "Tank, Holy, Big Tank"), F(LIST, "Tank, Holy, Big Tank"))
    Is("chat: a list with a name that is no set: English", string.format(LIST, "Tank, wobbly gizmo"), false)
    Is("chat: what the player typed after /ofa set", string.format(NOGEAR, "big t"), F(NOGEAR, "big t"))
    Is("chat: typed text no set starts with: English", string.format(NOGEAR, "wobbly gizmo"), false)
    local line = ns.Chat.Line("|cff66ccffOneForAll:|r " .. string.format(LIST, "Tank, Holy"))
    Res(out, "chat: the line with its prefix", line == "|cff66ccffOneForAll:|r " .. (F(LIST, "Tank, Holy") or "?"), Plain(line or "nil"))
    -- 4. the Gear Planner's choice of a set to plan for (GearPlanner.lua :1001)
    local G = "  |cffb0b0b0"
    Is("planner: a spec and a set named like a word of ours", "Fury" .. G .. "Holy|r", "Лють" .. G .. "Holy|r")
    Is("planner: a weight profile and a set: as typed", "Fury Plonk" .. G .. "Tank|r", false)
    Is("planner: a spec no source has: English", "Wobbly" .. G .. "Holy|r", false)
    Is("planner: a grey part that is no set of the player's: not taken as one", "Fury" .. G .. "Wobbly gizmo|r", false)
    -- 5. its Reals on the Armory's Reputation page (Armory.lua :929-930, :1030; UADD_OneForAll/Reals.lua)
    local REW, DOT = "%s  \194\183  %d rewards", "  \194\183  "
    local rew = O(REW) and F("You have %d", 12) and UADD.Plural(string.format(O(REW), F("You have %d", 12), 9), true)
    Is("reals: its row's line, its head a template of ours", "You have 12" .. DOT .. "9 rewards", rew or "?")
    Is("reals: a head no text of ours: English", "Wobbly 12" .. DOT .. "9 rewards", false)
    local RN = ns.Words.RealsName
    Res(out, "reals: its token's name through the Item route", RN(nil, "Tarnished Undermine Real") == "Потьмяніла реалка", "")
    Res(out, "reals: another item's name is no token", RN(nil, "Sprocket Hat") == nil, "")
    ITEMS["Tarnished Undermine Real"] = nil
    UADD.NameForget()
    Res(out, "reals: a token name no source has: English", RN(nil, "Tarnished Undermine Real") == false, "")
    ITEMS["Tarnished Undermine Real"] = "Потьмяніла реалка"
    UADD.NameForget()
    -- 4. its Gear Sets page on the screen
    local view = CreateFrame("Frame", nil, OneForAllFrame)
    local head = CreateFrame("Frame", nil, view)
    local who = head:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    local tex = head:CreateTexture(nil, "ARTWORK")
    tex:SetPoint("TOPLEFT", who, "BOTTOMLEFT", 0, -2)
    local setFS = head:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    setFS:SetPoint("LEFT", tex, "RIGHT", 5, 0)
    local function Row(set, spec)
        local r = CreateFrame("Button", nil, view)
        r.set = { name = set }
        r.name = r:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        r.sub = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        r.worn = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        r.name:SetText(set) r.sub:SetText(spec) r.worn:SetText("worn")
        return r
    end
    local r1, r2 = Row("Holy", "Fury"), Row("Tank", "Arms")   -- "Arms": a weight profile the player named so
    local spec1 = view:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    local spec2 = view:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    local plain = view:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    local icon = view:CreateTexture(nil, "ARTWORK")
    icon:SetPoint("TOPLEFT", view, "TOPLEFT", 4, -4)
    plain:SetPoint("LEFT", icon, "RIGHT", 5, 0)    -- beside an icon too, but no level line over it
    who:SetText(string.format("Level %s", 60) .. " " .. CLS .. "Warrior|r")
    setFS:SetText("Holy")
    spec1:SetText("|cff7dff8aArms|r") spec2:SetText("|cff7dff8aFury|r")
    plain:SetText("Holy")                          -- the same words on a label that is none of these: ours
    local token = view:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    token:SetText("Tarnished Undermine Real")       -- its Reals row's name (Armory.lua :929)
    local list = { r1.name, r1.sub, r1.worn, r2.name, r2.sub, setFS, spec1, spec2, plain, who, token }
    local ens = {} for i, fs in ipairs(list) do ens[i] = fs:GetText() end
    local cls = UADD.Glossary.Text("class.warrior")
    local wants = { "Holy", "Лють", "одягнене", "Tank", "Arms", "Holy", "|cff7dff8aArms|r", "|cff7dff8aЛють|r",
        "Святість", (O("Level %s") or "?"):format(60) .. " " .. CLS .. tostring(cls) .. "|r", "Потьмяніла реалка" }
    Is("head: a class the glossary lacks: English", "Level 60 " .. CLS .. "Wobbler|r", false)
    local function Shown(want)
        for i, fs in ipairs(list) do if fs:GetText() ~= want[i] then return false end end
        return true
    end
    local function Texts() local t = {} for i, fs in ipairs(list) do t[i] = Plain(fs:GetText()) end return table.concat(t, " | ") end
    M.wait(0.3)
    ns.Screen.Sync() M.wait(0.1)
    Res(out, "page: its words ours, in our font; the player's names as typed, by their place",
        Shown(wants) and CyrFont(r1.sub) and CyrFont(plain), Texts())
    M.key(true)
    Res(out, "page held: the English", Shown(ens), Texts())
    M.key(false)
    Res(out, "page released: ours again", Shown(wants), Texts())
    Uadd("off")
    Res(out, "page off: the English", Shown(ens), Texts())
    Uadd("on")
    ns.Screen.Sync() M.wait(0.1)
    Res(out, "page on again: ours, names as typed", Shown(wants), Texts())
    -- 6. its info bar (InfoBar.lua :733-737, its cell :1073-1079): the worn set's name as typed, its grey "Gear Sets"
    -- ours; its set picker (:756-759, UI.OpenDropDown's rows): "<icon> <set>  (<spec>)", the set as typed, both or English
    local function Cell(text)
        local c = CreateFrame("Button", nil, view)
        c.key = "gearsets"
        c.icon = c:CreateTexture(nil, "ARTWORK") c.icon:SetPoint("LEFT", c, "LEFT", 0, 0)
        c.text = c:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        c.text:SetPoint("LEFT", c.icon, "RIGHT", 4, 0) c.text:SetText(text)
        return c
    end
    local cell, idle = Cell("Holy"), Cell("|cff9d9d9dGear Sets|r")
    local dd = CreateFrame("Frame", nil, view)
    dd.owner = cell
    local IC, SP = "|TInterface\\Icons\\INV_Chest_Chain_04:16:16:0:0:64:64:5:59:5:59|t ", "  |cff9a9a9a("
    local function Pick(label)
        local r = CreateFrame("Button", nil, dd)
        r.text = r:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        r.check, r.del = r:CreateTexture(nil, "OVERLAY"), r:CreateTexture(nil, "OVERLAY")
        r.text:SetText(label)
        return r.text
    end
    local bar = { cell.text, idle.text, Pick(IC .. "Holy" .. SP .. "Fury)|r"), Pick(IC .. "Holy"),
        Pick(IC .. "Tank" .. SP .. "Wobbly)|r"), Pick(IC .. "Tank" .. SP .. "Arms)|r"), Pick(IC .. "Zorp" .. SP .. "Fury)|r") }
    local barEn = {} for i, fs in ipairs(bar) do barEn[i] = fs:GetText() end
    local barUk = { "Holy", "|cff9d9d9d" .. tostring(O("Gear Sets")) .. "|r", IC .. "Holy" .. SP .. "Лють)|r", barEn[4],
        barEn[5], barEn[6], barEn[7] }        -- a spec no source has, a weight profile, a set not the player's: English
    local function BarIs(want) for i, fs in ipairs(bar) do if fs:GetText() ~= want[i] then return false end end return true end
    local function BarTexts() local t = {} for i, fs in ipairs(bar) do t[i] = Plain(fs:GetText()) end return table.concat(t, " | ") end
    local function Bar(name, want) Res(out, "info bar " .. name, BarIs(want), BarTexts()) end
    ns.Screen.Sync() M.wait(0.1)
    Bar("on: the worn set and the picker's sets as typed (one named like a word of ours), its own words ours", barUk)
    M.key(true) Bar("held: the English", barEn)
    M.key(false) Bar("released: ours again, the sets as typed", barUk)
    Uadd("off") Bar("module off: the English", barEn)
    Uadd("on") ns.Screen.Sync() M.wait(0.1) Bar("module on again: ours, the sets as typed", barUk)
    SlashCmdList.UADD("all off") M.wait(0.3) Bar("UADD off: the English", barEn)
    SlashCmdList.UADD("all on") M.wait(0.3) ns.Screen.Sync() M.wait(0.1)
    Bar("UADD on again: ours, the sets as typed", barUk)
    view:Hide()
    for k in pairs(kept) do ns.OFA[k], ns.SORT[k] = kept[k], sorts[k] end
    OneForAll.GEAR_WEIGHTS, OneForAllCharDB = gw, chardb
    A.Item, A.Text, T.tip = item, text, oldTip
    ns.Words.Forget()
    UADD.NameForget()
    return out
end
