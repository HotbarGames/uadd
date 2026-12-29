-- Step 13 of flow_ofa.py (after flow_ofa.lua, whose helpers it uses): the lines OneForAll fills or glues for its
-- tooltips, its History and its dungeon tracker.
local H = HARNESS
local M = H.ofa
local R, h = M.R, M.h
local Tip1, Plain, Cyr, CyrFont, Res, Key, Uadd = h.Tip1, h.Plain, h.Cyr, h.CyrFont, h.Res, h.Key, h.Uadd

-- Step 13: tooltip lines that OneForAll fills or glues before they are drawn (a head and names, numbers in a text,
-- its "OFA" mark with an arrow and a grey part, two words with a slash, a History row): each through a real
-- tooltip, whole Ukrainian or whole English; the same line from other code, and off, stay English.
R.tips = function()
    local out = {}
    M.inject()
    local S, ns = OneForAllStandIn, H.ns.UADD_OneForAll
    local T = S.T
    local A, oldTip, dungeons = UADD.UALL, T.tip, rawget(OneForAll, "DUNGEONS")
    local zone, npc, item, spell, text = A.Zone, A.Npc, A.Item, A.Spell, A.Text
    local Names = { ["Sprocket Vale"] = "Долина зубчиків", ["Gizmo Plonker"] = "Плонкач гаджетів",
        ["Old Wobbler"] = "Старий хитун", ["Sprocket Hat"] = "Капелюх зубчика", ["Plonk Shield"] = "Щит плонку",
        ["Pattern: Sprocket Hat"] = "Викрійка: Капелюх зубчика", ["Sprocket Keep - Cogyard"] = "Твердиня зубчика - Двір",
        ["Plonk Point"] = "Мис плонку" }
    local Words = { ["Wobble Hold"] = "Хиткий оплот", ["Library Book"] = "Бібліотечна книга", ["Book"] = "Книга" }
    A.Zone = function(n) return (n == "Sprocket Vale" or n == "Sprocket Keep - Cogyard" or n == "Plonk Point")
        and Names[n] or nil end
    A.Text = function(n) return Words[n] end
    A.Npc = function(n) return (n == "Gizmo Plonker" or n == "Old Wobbler") and Names[n] or nil end
    A.Item = function(n) return (n == "Sprocket Hat" or n == "Pattern: Sprocket Hat") and Names[n] or nil end
    A.Spell = function(n) return n == "Plonk Shield" and Names[n] or nil end
    OneForAll.DUNGEONS = { { name = "Sprocket Vale" } }
    ns.Words.Forget()
    local function Mine(line) T.tip = line S.Tip() local t = Tip1() GameTooltip:Hide() return t end
    local function Other(line)
        GameTooltip:SetOwner(UIParent) GameTooltip:AddLine(line) GameTooltip:Show()
        local t = Tip1()
        GameTooltip:Hide()
        return t
    end
    local function Whole(s)                                -- Ukrainian, and no English word left
        local p = Plain(s):gsub("|T[^|]*|t", ""):gsub("OFA", "")
        return Cyr(s) and not p:find("%a%a")
    end
    local OFA, UP = "|cffc8961eOFA|r ", "|TInterface\\Plonk\\icon_arrow_up:16:16:0:0|t "
    local ours = {
        "Killed after 12:34", "Left-click: target and mark with a skull", "Loot rolls",
        "Click: who rolled what on the loot of this run", "In your log: 1 / 4", "On your wishlist: Sprocket Hat",
        "Coordinates: 12.3, 45.6", "Last scan here: 26 |4Min:Min; ago", "Ready again in about 26 |4Min:Min;.",
        "Sort by Level", "Object: Sprocket Hat", "Territory: Neutral", "Flight time: about 2:05", "Flight time: 12:40",
        OFA .. "|TInterface\\Plonk\\star:14:14|t Wishlist",
        "Rank 0/5",                                -- its talent tooltip (6.5.0, the owner's shot of 2026-11-30)
    }
    for _, line in ipairs(ours) do
        local t = Mine(line)
        Res(out, "whole Ukrainian: " .. Plain(line):gsub("|T.-|t ", ""), Whole(t), t)
    end
    local function Want(name, line, want) local t = Mine(line) Res(out, name, t == want, t) end
    local head, target = ns.OFA[Key("Drops from:")], ns.OFA[Key("Target:")]
    Want("drops: a boss and a dungeon the sources know", "Drops from: Gizmo Plonker (Sprocket Vale)",
        head .. " Плонкач гаджетів (Долина зубчиків)")
    Want("drops: two and a count", "Drops from: Gizmo Plonker (Sprocket Vale), Old Wobbler (Sprocket Vale) +3",
        head .. " Плонкач гаджетів (Долина зубчиків), Старий хитун (Долина зубчиків) +3")
    Want("target: an NPC the sources know", "Target: Old Wobbler", target .. " Старий хитун")
    Want("target: a player's name kept", "Target: |cff0070ddZorp|r", target .. " |cff0070ddZorp|r")
    Want("target: you", "Target: |cffff4040>> You <<|r", target .. " |cffff4040>> " .. ns.OFA[Key("You")] .. " <<|r")
    h.TargetUnit(Want, target)                     -- "Target: <pet or player>" by the unit (flow_ofa_target.lua)
    -- 2026-11-27 missed log ("Target: <NPC>"): the sources may answer "not now" (combat, the hold key, ClassicUA
    -- not ready). The line is whole English then, and never kept: the next fill asks again and is ours.
    local npcNow = A.Npc
    A.Npc = function(n) if n == "Old Wobbler" then return nil, true end return npcNow(n) end
    ns.Words.Forget()
    local waitLine = Mine("Target: Old Wobbler")
    A.Npc = npcNow
    local nextLine = Mine("Target: Old Wobbler")
    Res(out, "target: an NPC that must wait: whole English, ours on the next fill",
        waitLine == "Target: Old Wobbler" and nextLine == target .. " Старий хитун", waitLine .. " / " .. nextLine)
    -- 2026-12-02 missed log ("Drops from: <boss> (<dungeon>)", hovered in a dungeon): the boss or the place may
    -- wait (combat, ClassicUA not ready); whole English then, never kept: the next fill is ours. A boss name with an
    -- apostrophe, as real ones have, is asked whole.
    local zoneNow, ZW = A.Zone, "Drops from: Gizmo Plonker (Sprocket Vale)"
    A.Npc = function(n) if n == "Gizmo Plonker" then return nil, true end return npcNow(n) end
    ns.Words.Forget()
    local bossWait = Mine(ZW)
    A.Npc = npcNow
    A.Zone = function(n) if n == "Sprocket Vale" then return nil, true end return zoneNow(n) end
    local placeWait = Mine(ZW)
    A.Zone = zoneNow
    local after = Mine(ZW)
    Res(out, "drops: a boss or a place that must wait: whole English, ours on the next fill",
        bossWait == ZW and placeWait == ZW and after == head .. " Плонкач гаджетів (Долина зубчиків)",
        bossWait .. " / " .. placeWait .. " / " .. after)
    A.Npc = function(n) if n == "Gizmo Plonk'ar" then return "Плонкач гаджетів" end return npcNow(n) end
    Want("drops: a boss with an apostrophe", "Drops from: Gizmo Plonk'ar (Sprocket Vale)",
        head .. " Плонкач гаджетів (Долина зубчиків)")
    A.Npc = npcNow
    -- 6.2.17 missed lines: a spell (the Spell route, not Item), an item mid-line, a vendor or its quartermaster word,
    -- a class from the glossary, a recipe item whole, players' names kept (a class after a twink's name ours).
    local function F(en, ...) return string.format(ns.OFA[Key(en)], ...) end
    local hunter = UADD.Glossary.Text("class.hunter")
    Want("click: a spell through the Spell route", "Click: cast Plonk Shield", F("Click: cast %s", "Щит плонку"))
    Want("click: an item on a hand", "Click: use Sprocket Hat on your main hand",
        F("Click: use %s on your main hand", "Капелюх зубчика"))
    Want("sold by: a vendor the sources know", "Sold by Old Wobbler", F("Sold by %s", "Старий хитун"))
    Want("sold by: its quartermaster word", "Sold by profession quartermaster",
        F("Sold by %s", ns.OFA[Key("profession quartermaster")]))
    Want("level: a class from the glossary", "Level 40 Hunter", F("Level %s %s", "40", hunter))
    Want("a recipe item, whole", "Pattern: Sprocket Hat", "Викрійка: Капелюх зубчика")
    Want("guild: players' names kept", "Guild: Zorp, Pozick Hunt, Smörgi +2",
        ns.OFA[Key("Guild:")] .. " Zorp, Pozick Hunt, Smörgi +2")
    Want("twinks: names kept, a class ours", "Twinks: Zorp (Hunter), Blip",
        ns.OFA[Key("Twinks:")] .. " Zorp (" .. hunter .. "), Blip")
    -- 2026-11-29 missed log: a wing in the sources' " - " form, a place only the Text route names, its map pins'
    -- "To <zone>", a Library Book (the Text route: ClassicUA's objects) and where it lies, a flight stop
    -- "<place>, <zone>", the dungeon list's quest counters (numbers: W.Headed, lesson 50).
    Want("drops: a wing the sources name with a dash", "Drops from: Gizmo Plonker (Sprocket Keep: Cogyard)",
        head .. " Плонкач гаджетів (Твердиня зубчика - Двір)")
    Want("drops: a place only the Text route names", "Drops from: Old Wobbler (Wobble Hold)",
        head .. " Старий хитун (Хиткий оплот)")
    Want("a map pin: To and a zone", "To Sprocket Vale", F("To %s", "Долина зубчиків"))
    Want("a Library Book", "Library Book", "Бібліотечна книга")
    Want("a Library Book and its box", "Library Book (Book)", "Бібліотечна книга (Книга)")
    Want("a Library Book whose box is the addon's own word", "Library Book (Unknown)",
        "Бібліотечна книга (" .. ns.OFA[Key("Unknown")] .. ")")
    Want("a flight stop: a place and its zone", "Plonk Point, Sprocket Vale", "Мис плонку, Долина зубчиків")
    -- the 2026-11-29 evening log: the Gear Planner title's hover, its sources and its slot (our words, W.Headed)
    Want("gear planner: its sources", "Sources: all", F("Sources: %s", ns.OFA[Key("all")]))
    Want("gear planner: its slot", "Suggested: Head", F("Suggested: %s", ns.OFA[Key("Head")]))
    -- its buff reminder's weapon line (QoL.lua `label`): an item through the Item route, the hand ours (W.Headed)
    Want("buff reminder: an item on its main hand", "Sprocket Hat (main hand)",
        "Капелюх зубчика (" .. ns.OFA[Key("main hand")] .. ")")
    Want("buff reminder: an item on its off hand", "Sprocket Hat (off hand)",
        "Капелюх зубчика (" .. ns.OFA[Key("off hand")] .. ")")
    H.ofa.h.BuffList(out, Res, Plain, Key)
    for _, line in ipairs({ "Wobbly Gizmo (main hand)", " (off hand)", "Sprocket Hat (wobbly hand)",
        "Sprocket Hat  (main hand)", "Sprocket Hat |cffffffff(main hand)" }) do
        Want("buff reminder: an unknown part, whole English: " .. Plain(line), line, line)
    end
    Res(out, "buff reminder: the same line from other code stays English",
        Other("Sprocket Hat (main hand)") == "Sprocket Hat (main hand)", Other("Sprocket Hat (main hand)"))
    for _, line in ipairs({ "3 quests completed of 3 currently relevant/available to your character.",
        "Available: 0  |  Unavailable: 5", "Completed: 3  |  In log: 0", "On a bookshelf inside a pirate building." }) do
        local t = Mine(line)
        Res(out, "whole Ukrainian: " .. line, Whole(t), t)
    end
    for _, line in ipairs({ "To Wobbly Gizmo", "To ", "To Sprocket Vale wobbly","Library Book (Wobbly)",
        "Library Book (Book) wobbly", "Library Book wobbly", "Plonk Point, Wobbly Gizmo", "Wobbly Gizmo, Sprocket Vale",
        "Drops from: Gizmo Plonker (Sprocket Keep: Wobbly)", "Drops from: Gizmo Plonker (Wobbly Hold)",
        "Available: 0  |  Wobbly: 5", "Completed: 3  |  In log: wobbly", "3 quests completed of 3 wobbly gizmos." }) do
        Want("an unknown piece, whole English: " .. line, line, line)
    end
    for _, line in ipairs({ "Click: cast Wobbly Gizmo", "Click: cast ", "Click: cast Sprocket Hat",
        "Click: use Wobbly Gizmo on your off hand", "Click: use  on your main hand", "Sold by Wobbly Gizmo",
        "Sold by wobbly vendors", "Level 40 Wobbly", "Level 40 Hunter wobbly", "Level wobbly Hunter",
        "Pattern: Wobbly Gizmo", "Pattern: ", "Guild: Zorp, wobbly gizmo", "Guild: Zorp   Wobbly gizmo", "Guild: ",
        "Twinks: Zorp (Wobbly)", "Twinks: Zorp (Hunter) wobbly", "Guild: Zorp, Blip +x", "Flight time: about wobbly",
        "Flight time: 2:05 wobbly" }) do
        Want("an unknown piece, whole English: " .. Plain(line), line, line)
    end
    for _, line in ipairs({ "Drops from: Gizmo Plonker (Wobbly Den)", "Drops from: Wobbly Gizmo (Sprocket Vale)",
        "Drops from: Gizmo Plonker (Sprocket Vale), Wobbly Gizmo (Sprocket Vale)", "Drops from: Gizmo Plonker",
        "Drops from: ", "Last scan here: 26 |4Wob:Wobs; ago", "Last scan here: 2 wobble ago", "Coordinates: 1.2, wobble",
        "Drops from: Gizmo Plonker (Sprocket Vale) wobble", "Target: Wobbly Gizmo", "Target: ",
        "Target: |cff0070ddWobbly Gizmo|r", "Target: |cffff4040>> Wobbly <<|r", OFA .. "Wobbly gizmo",
        OFA .. "|TInterface\\Plonk" }) do
        Want("an unknown piece, whole English: " .. Plain(line), line, line)
    end
    -- 6.5.0 gear tooltip (UI/GearValue.lua): "<spec or profile>:" in a colour, an arrow, a percent, its grey notes
    -- on lines of their own. A spec of its set: the sources' word (lesson 52), Frost its SENSE word; a profile or a
    -- Pawn scale the player named kept as typed (lesson 13); an item through the Item route; one unknown: English.
    local gw, chardb, pawn = rawget(OneForAll, "GEAR_WEIGHTS"), rawget(_G, "OneForAllCharDB"), rawget(_G, "PawnCommon")
    OneForAll.GEAR_WEIGHTS = { WARRIOR = { specs = { { name = "Arms" }, { name = "Fury" } } },
        ROGUE = { specs = { { name = "Subtlety" } } }, MAGE = { specs = { { name = "Frost" } } } }
    OneForAllCharDB = { gearProfiles = { { name = "Zorp's tank" }, { name = "Fury Plonk" } } }
    PawnCommon = { Scales = { ["Wobbly Mine"] = { }, ["Wobbly Pawn"] = { Provider = "Plonk" } } }
    Words.Fury, Words.Subtlety = "Лють", "Хитрість"
    ns.Words.Forget()
    local GA, GD = "|A:bags-greenarrow:16:15|a", "|TInterface\\Plonk\\icon_arrow_down:16:16:0:0|t"
    local FURY, FURYUK, SAME = "|cffc79c6eFury:|r ", "|cffc79c6eЛють:|r ", "About the same value as your worn item"
    local same, grey = ns.OFA[Key(SAME)], "      |cffb0b0b0"
    Want("gear: a spec, up", FURY .. GA .. "+4.0%", FURYUK .. GA .. "+4.0%")
    Want("gear: a spec, up, overall", FURY .. GA .. "+4.0% (overall 2.0%)",
        FURYUK .. GA .. "+4.0% " .. F("(overall %s%%)", "2.0"))
    Want("gear: a spec, down", FURY .. GD .. " -12%", FURYUK .. GD .. " -12%")
    Want("gear: a spec, the slot empty", FURY .. GA .. " (slot empty)", FURYUK .. GA .. " " .. ns.OFA[Key("(slot empty)")])
    Want("gear: a spec, the same value", FURY .. SAME, FURYUK .. same)
    Want("gear: Frost, its spec word (SENSE)", "|cff69ccf0Frost:|r " .. SAME,
        "|cff69ccf0" .. UADD.Glossary.Text("spec.frost") .. ":|r " .. same)
    Want("gear: its own name kept", "|cffc8961eOneForAll:|r " .. SAME, "|cffc8961eOneForAll:|r " .. same)
    Want("gear: its custom weights", "|cffc8961eCustom weights:|r " .. SAME,
        "|cffc8961e" .. ns.OFA[Key("Custom weights")] .. ":|r " .. same)
    Want("gear: no talents spent, Leveling", "|cff8788eeLeveling:|r " .. SAME,
        "|cff8788ee" .. ns.OFA[Key("Leveling")] .. ":|r " .. same)
    Want("gear: Leveling, the slot empty", "|cff8788eeLeveling:|r " .. GA .. " (slot empty)",
        "|cff8788ee" .. ns.OFA[Key("Leveling")] .. ":|r " .. GA .. " " .. ns.OFA[Key("(slot empty)")])
    Want("gear: a profile the player named, kept", "|cffc8961eZorp's tank:|r " .. SAME, "|cffc8961eZorp's tank:|r " .. same)
    Want("gear: a Pawn scale the player named, kept", "|cffc79c6eWobbly Mine:|r " .. SAME, "|cffc79c6eWobbly Mine:|r " .. same)
    Want("gear: a set bonus lost", "    |cffb0b0b0(set bonus lost)|r " .. GD .. " -1.5%",
        "    |cffb0b0b0" .. ns.OFA[Key("(set bonus lost)")] .. "|r " .. GD .. " -1.5%")
    Want("gear: a note, the item it replaces", grey .. "(replaces Sprocket Hat)|r",
        grey .. F("(replaces %s)", "Капелюх зубчика") .. "|r")
    Want("gear: a note, the two-hander's partner from the bank",
        grey .. "(with Sprocket Hat from your bank in the off hand, against your two-hander)|r",
        grey .. F("(with %s in the off hand, against your two-hander)", F("%s from your bank", "Капелюх зубчика")) .. "|r")
    Want("gear: a note of its own", grey .. "(worn item has no value for you)|r",
        grey .. ns.OFA[Key("(worn item has no value for you)")] .. "|r")
    for _, line in ipairs({ "|cffc79c6eArms:|r " .. SAME, "|cfffff569Subtlety:|r " .. SAME, "|cffc79c6eWobbly Pawn:|r " .. SAME,
        "|cffc79c6eFury Plonk:|r " .. GA .. " (wobbly)", FURY .. GA .. " (wobbly gizmo)", FURY .. GA .. "+4.0% wobbly",
        FURY .. GA .. "+4.0% (wobbly 2.0%)", FURY .. "About the same value as your wobbly item", "|cffc79c6eWobbly:|r " .. GA .. "+4.0%",
        "    |cffb0b0b0(set bonus wobbly)|r " .. GD .. " -1.5%", grey .. "(replaces Wobbly Gizmo)|r", grey .. "(replaces item:123)|r",
        grey .. "(replaces Sprocket Hat) wobbly|r", grey .. "(with Wobbly Gizmo in the main hand, against your two-hander)|r",
        grey .. "(with Sprocket Hat in the wobbly hand, against your two-hander)|r", grey .. "(wobbly gizmo)|r" }) do
        Want("gear: an unknown piece, whole English: " .. Plain(line), line, line)
    end
    Res(out, "gear: its lines from other code stay English", Other(FURY .. SAME) == FURY .. SAME
        and Other(grey .. "(replaces Sprocket Hat)|r") == grey .. "(replaces Sprocket Hat)|r", Other(FURY .. SAME))
    OneForAllCharDB.gearProfiles[3] = { name = "Fury" }
    ns.Words.Forget()
    Want("gear: a profile named like a spec, kept", FURY .. SAME, FURY .. same)
    OneForAll.GEAR_WEIGHTS, OneForAllCharDB, PawnCommon, Words.Fury, Words.Subtlety = gw, chardb, pawn, nil, nil
    ns.Words.Forget()
    -- 6.7.1 BiS rows in item tooltips (QoL.lua QoL.BisLines, the 2026-12-02 missed log; flow_ofa.py checks the pin
    -- still builds them so): its head "BiS <dot> <list>" (the gate let no dot line through), "<class> - all specs"
    -- and "<spec> <class>" (a spec of its BIS_LISTS: the sources' word, lesson 52; the class: the glossary), its
    -- rank on the right. A spec no source has, NO_WORD, one not in its lists, an unknown class: whole English.
    local bis, cnames = rawget(OneForAll, "BIS_LISTS"), rawget(_G, "LOCALIZED_CLASS_NAMES_MALE")
    OneForAll.BIS_LISTS = { MAGE = { Arcane = {}, Fire = {} }, WARLOCK = { Affliction = {} },
        DRUID = { ["Feral DPS"] = {} }, HUNTER = { ["Beast Mastery"] = {} } }
    LOCALIZED_CLASS_NAMES_MALE = { MAGE = "Mage", WARLOCK = "Warlock", DRUID = "Druid", HUNTER = "Hunter" }
    Words.Affliction, Words["Beast Mastery"] = "Лихо", "Володіння звірами"
    ns.Words.Forget()
    local DOT = "  \194\183  "
    local mage, lock = UADD.Glossary.Text("class.mage"), UADD.Glossary.Text("class.warlock")
    Want("bis: its head, two words of ours, its dot drawn as ours", "BiS" .. DOT .. "Pre Raid",
        ns.OFA[Key("BiS")] .. "  -  " .. ns.OFA[Key("Pre Raid")])
    Want("bis: a class, all its specs", "Mage - all specs", F("%s - all specs", mage))
    Want("bis: a spec of its lists, the sources' word, and a class", "Affliction Warlock", lock .. " (Лихо)")
    local function Row(l, r)
        T.tip, T.right = l, r
        S.Row()
        local a, b = Tip1(), GameTooltipTextRight1:GetText()
        GameTooltip:Hide()
        T.right = nil
        return tostring(a), tostring(b)
    end
    local l, r = Row("Mage - all specs", "2nd BiS")
    Res(out, "bis: a row of two sides, both ours", l == F("%s - all specs", mage) and r == ns.OFA[Key("2nd BiS")],
        l .. " | " .. r)
    l, r = Row("Affliction Warlock", "BiS")
    Res(out, "bis: a spec row, both sides ours", l == lock .. " (Лихо)" and r == ns.OFA[Key("BiS")], l .. " | " .. r)
    for _, line in ipairs({ "Feral DPS Druid", "Beast Mastery Hunter", "Wobbly Warlock", "Fire Wobbly",
        "Arcane Warlock", "Affliction Wobbly", "Wobbly - all specs", "Mage, Druid - all specs", "Mage - wobbly specs",
        "BiS" .. DOT .. "Wobbly", "Wobbly" .. DOT .. "Pre Raid" }) do
        Want("bis: an unknown part, whole English: " .. Plain(line), line, line)
    end
    Res(out, "bis: its lines from other code stay English", Other("Mage - all specs") == "Mage - all specs"
        and Other("BiS" .. DOT .. "Pre Raid") == "BiS" .. DOT .. "Pre Raid", Other("Mage - all specs"))
    OneForAll.BIS_LISTS, LOCALIZED_CLASS_NAMES_MALE = bis, cnames
    Words.Affliction, Words["Beast Mastery"] = nil, nil
    ns.Words.Forget()
    local line = "Drops from: Gizmo Plonker (Sprocket Vale)"
    Res(out, "the same lines from other code stay English", Other(line) == line and Other(ours[1]) == ours[1]
        and Other(ours[7]) == ours[7], Other(line))
    local real, calls = ns.Words.Translate, 0
    ns.Words.Translate = function(s) calls = calls + 1 return real(s) end
    local size = ns.Words.CacheSize()
    for i = 1, 50 do Other("Wobbly plonk: " .. i) Other("OFA " .. i) Other("Level " .. i .. " Beast") end
    ns.Words.Translate = real
    Res(out, "other code's lines: no look-up, the cache as it was", calls == 0 and ns.Words.CacheSize() == size,
        calls .. " calls, " .. ns.Words.CacheSize() - size)
    local Tr = ns.Words.Translate
    local sl = Tr("Rare / Optional")
    Res(out, "two words of ours and a slash", Whole(sl) and sl:find(" / ", 1, true) ~= nil, sl)
    Res(out, "a slash with an unknown word: English", Tr("Rare / Wobbly") == nil and Tr("Wobbly / Optional") == nil, "")
    local row = Tr("23.11. 14:05  |cffffffff12:34|r  |cff59ff73Completed|r")
    Res(out, "a History row: the date and clock kept, the state ours", Whole(row)
        and row:find("23.11. 14:05  |cffffffff12:34|r  |cff59ff73", 1, true) == 1, row)
    local f = CreateFrame("Frame", "OneForAllRunTracker", UIParent)
    local fs = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    fs:SetText("Rare / Optional")
    M.wait(0.3)
    ns.Screen.Sync() M.wait(0.1)
    Res(out, "its dungeon tracker window (made on first use): ours", sl and fs:GetText() == sl and CyrFont(fs), fs:GetText())
    Uadd("off")
    Res(out, "off: English", Mine(line) == line and Mine(ours[1]) == ours[1] and fs:GetText() == "Rare / Optional",
        Mine(line))
    Uadd("on")
    Res(out, "on again: ours", Whole(Mine(line)), Mine(line))
    A.Npc = function() error("plonk") end
    ns.Words.Forget()
    Res(out, "a names source that fails: whole English", Mine(line) == line, Mine(line))
    A.Zone, A.Npc, A.Item, A.Spell, A.Text, T.tip, OneForAll.DUNGEONS = zone, npc, item, spell, text, oldTip, dungeons
    ns.Words.Forget()
    return out
end
