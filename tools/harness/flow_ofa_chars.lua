-- Step 23 of flow_ofa.py (after flow_ofa.lua, whose helpers it uses): OneForAll 6.7.1's Characters page and recipe
-- page lines glued in code (UADD_OneForAll/Chars.lua; lessons 6, 13, 31, 52). Each line is built here the way the
-- pinned code builds it (lesson 60), with the module's own words for its L texts:
--   UI/Characters.lua:244  the card     table.concat(bits, "  " .. FLT.DOT .. "  "): Level, race, class, realm, faction
--   UI/Characters.lua:421  a row        "Level %d" and money(c.gold - c.gold % 100) (QoL.lua:171, its coin icons)
--   UI/Characters.lua:425  a row's 2nd  REST_HEX .. format(L["Rested %s"], "~" .. pct .. "%") .. "|r", ago(...)
--   UI/Characters.lua:273  rested XP    format("%s%s%d%%|r  |cff9d9d9d(%s)|r", REST_HEX, "~", pct, where)
--   UI/Characters.lua:362  the bank     "|cff9d9d9d" .. format(L["As of the last visit to the bank (%s)."], ago) .. "|r"
--   UI/ProfessionRecipes.lua:1142       "+ " .. format(L["%d offline"], n)
--   UI/ProfessionRecipes.lua:951        r.cat .. "   " .. colour .. L["Known..."] .. "|r" (its category from its data)
-- Each reader: all parts ours -> whole Ukrainian; one unknown part -> whole English (nil from Translate). The realm is
-- kept as it is by its place, also one named like a text of ours (lesson 13); its own "Server %s" is ours.
-- On the screen: held the English, off the English, on again ours. Game names through stubbed routes (lesson 20).
local H = HARNESS
local M = H.ofa
local R, h = M.R, M.h
local Plain, CyrFont, Res, Key, Uadd = h.Plain, h.CyrFont, h.Res, h.Key, h.Uadd

local DOT = "  \194\183  "                       -- "  " .. FLT.DOT .. "  "
local OUT = "  -  "                              -- how the module joins (no "·" of ours, lesson 51)
local REST_HEX, GREY, GREEN = "|cff4d8cff", "|cff9d9d9d", "|cff40ff60"
local COIN_G = "|TInterface\\MoneyFrame\\UI-GoldIcon:0:0:2:0|t"
local COIN_S = "|TInterface\\MoneyFrame\\UI-SilverIcon:0:0:2:0|t"
local CAT, CAT_UK = "Fireworks", "Феєрверки"     -- no text of ours (Atom lacks it): only the stubbed Text route knows it
local BANK = "As of the last visit to the bank (%s)."

R.chars = function()
    local out = {}
    M.inject()
    local ns = H.ns.UADD_OneForAll
    local UA, G = UADD.UALL, UADD.Glossary
    local text = UA.Text
    UA.Text = function(n) if n == CAT then return CAT_UK end return nil end
    local F = _G.OneForAll
    local recipes = F.PROFESSION_RECIPES
    F.PROFESSION_RECIPES = { Alchemy = { { s = 1, cat = CAT }, { s = 2, cat = "Camping" } } }
    ns.Words.Forget()
    local function Tr(s) return ns.Words.Translate(s) end
    local function Fmt(en, ...) local t = ns.OFA[Key(en)] return t and string.format(t, ...) end
    local function Want(name, en, want) local t = Tr(en) Res(out, name, want ~= nil and t == want, Plain(t)) end
    local function English(name, en) local t = Tr(en) Res(out, name, t == nil, Plain(t)) end
    local function Card(bits) return table.concat(bits, DOT) end
    local level, troll, hunter, horde = Tr("Level 50"), G.Text("race.troll"), G.Text("class.hunter"), Tr("Horde")
    local nelf, mage = G.Text("race.night_elf"), G.Text("class.mage")
    local function UK(list) for i = 1, #list do if not list[i] then return nil end end return table.concat(list, OUT) end
    -- 1. the card: a realm with no name ("Server %s", ours), a realm kept as it is, one named like a text of ours
    local server = Tr("Server 6938")
    Want("card: level, race, class, its own \"Server N\", faction",
        Card({ "Level 50", "Troll", "Hunter", "Server 6938", "Horde" }), UK({ level, troll, hunter, server, horde }))
    Want("card: a realm kept as it is", Card({ "Level 50", "Troll", "Hunter", "Zorpmoon", "Horde" }),
        UK({ level, troll, hunter, "Zorpmoon", horde }))
    local ours = Tr("Characters")                -- a whole text of ours: as a realm it stays as typed (lesson 13)
    Res(out, "card: the realm's name is a text of ours", ours ~= nil and ours ~= "Characters", Plain(ours))
    Want("card: a realm named like a text of ours stays as typed", Card({ "Level 50", "Night Elf", "Mage", "Characters", "Horde" }),
        UK({ level, nelf, mage, "Characters", horde }))
    Want("card: no faction, the realm last, named like ours", Card({ "Level 50", "Troll", "Hunter", "Characters" }),
        UK({ level, troll, hunter, "Characters" }))
    Want("card: no race, the realm \"?\"", Card({ "Level 50", "Hunter", "?", "Horde" }), UK({ level, hunter, "?", horde }))
    for _, bits in ipairs({ { "Level 50", "Troll", "Wobbly gizmo", "Zorpmoon", "Horde" },
        { "Level 50", "Troll", "Hunter", "wobbly gizmo", "Horde" }, { "Level 50", "Troll", "Hunter", "Zorpmoon", "Wobblers" },
        { "Level 50", "Wobbleling", "Hunter", "Zorpmoon", "Horde" }, { "Rank 50", "Troll", "Hunter", "Zorpmoon", "Horde" },
        { "Level 50", "Troll", "Hunter", "Hunter", "Horde" } }) do
        English("card: a part unknown, whole English: " .. table.concat(bits, " . "), Card(bits))
    end
    -- 2. a list row: its level and money, then its rested part and when it was seen
    local cash = "12" .. COIN_G .. " 30" .. COIN_S
    Want("row: level and money", "Level 50" .. DOT .. cash, UK({ level, cash }))
    English("row: a part unknown, whole English", "Level 50" .. DOT .. "12 wobbles")
    local function Rest(v) return REST_HEX .. "Rested " .. v .. "|r" end
    local function RestUk(v) local t = Fmt("Rested %s", v) return t and (REST_HEX .. t .. "|r") end
    Want("row 2: another character's rested guess and its age", Rest("~37%") .. DOT .. "3 h ago", UK({ RestUk("~37%"), Tr("3 h ago") }))
    local online = GREEN .. "Online now|r"
    local onlineUk = Tr("Online now") and (GREEN .. Tr("Online now") .. "|r")
    Want("row 2: its own rested and online now", Rest("0%") .. DOT .. online, UK({ RestUk("0%"), onlineUk }))
    for _, en in ipairs({ Rest("~37%") .. DOT .. "wobbly gizmo", Rest("lots") .. DOT .. "3 h ago",
        REST_HEX .. "Wobbled 37%|r" .. DOT .. "3 h ago" }) do
        English("row 2: a part unknown, whole English: " .. Plain(en), en)
    end
    -- 3. the card's rested XP value
    local function RV(where) return string.format("%s%s%d%%|r  |cff9d9d9d(%s)|r", REST_HEX, "~", 37, where) end
    for _, where in ipairs({ "out in the world", "resting in an inn or a city" }) do
        local w = Tr(where)
        Want("rested XP: " .. where, RV(where), w and string.format("%s%s%d%%|r  |cff9d9d9d(%s)|r", REST_HEX, "~", 37, w))
    end
    English("rested XP: a part unknown, whole English", RV("wobbly gizmo"))
    -- 4. the bank line, its age ours or "?"
    local function Bank(age) return GREY .. string.format(BANK, age) .. "|r" end
    local hours = Tr("3 h ago")
    Want("bank: its age", Bank("3 h ago"), hours and Fmt(BANK, hours) and (GREY .. Fmt(BANK, hours) .. "|r"))
    Want("bank: no age", Bank("?"), Fmt(BANK, "?") and (GREY .. Fmt(BANK, "?") .. "|r"))
    English("bank: an age unknown, whole English", Bank("3 wobbles ago"))
    -- 5. the guild list's tail
    local off = Tr("4 offline")
    Want("guild: + N offline", "+ 4 offline", off and ("+ " .. off))
    English("guild: + an unknown text, whole English", "+ wobbly gizmo")
    -- 6. a recipe's category (its own set, by the Text route) and who knows it
    local known = { "|cffffd926" .. "Known|r", "|cff59ff73" .. "Known in your guild|r", "|cff5ab3ff" .. "Known by other players|r" }
    for _, k in ipairs(known) do
        local c, word = k:match("^(|c%x+)(.-)|r$")
        local kuk = Tr(word) and (c .. Tr(word) .. "|r")
        Want("recipe: its category and " .. word, CAT .. "   " .. k, kuk and (CAT_UK .. "   " .. kuk))
    end
    Want("recipe: its category alone", CAT, CAT_UK)
    for _, en in ipairs({ "Wobbly Gizmos   " .. known[2], "Camping   " .. known[2], CAT .. "   |cff59ff73Wobbly gizmo|r",
        "Wobbly Gizmos" }) do
        English("recipe: a part unknown, whole English: " .. Plain(en), en)
    end
    -- 7. on the screen
    local f = CreateFrame("Frame", "OneForAllCharsTest", OneForAllFrame)
    local ens = { Card({ "Level 50", "Night Elf", "Mage", "Characters", "Horde" }), "Level 50" .. DOT .. cash,
        Rest("~37%") .. DOT .. "3 h ago", RV("out in the world"), Bank("3 h ago"), "+ 4 offline", CAT .. "   " .. known[2] }
    local lines, wants = {}, {}
    for i, en in ipairs(ens) do
        lines[i] = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        lines[i]:SetText(en)
        wants[i] = Tr(en)
    end
    -- held, our file draws its English: its "·" swapped where drawn (lesson 51); read through U.Glue.Real
    local function Real(fs) return UADD.Glue.Real(fs, fs:GetText()) end
    local function Shown(want)
        for i, fs in ipairs(lines) do if Real(fs) ~= want[i] then return false end end
        return true
    end
    local function Texts() local t = {} for i, fs in ipairs(lines) do t[i] = Plain(Real(fs)) end return table.concat(t, " | ") end
    -- 8. its gear rows (UI/Characters.lua:312-321, `gearRow`): r.link the item link, r.name:SetText(GetItemInfo(link)),
    -- known by that row and link (Readers.lua `W.CharGear`, lesson 56), the item through the Item route. An unknown
    -- item, a row whose link names another item, and the same name on a label that is no row stay English.
    local A, item, gii = UADD.UALL, UADD.UALL.Item, rawget(_G, "GetItemInfo")
    local HAT, HAT_UK = "Sprocket Hat", "Зубчастий капелюх"
    A.Item = function(n) if n == HAT then return HAT_UK end return item and item(n) end
    local NAMES = { [9101] = HAT, [9102] = "Wobbly Gizmo", [9104] = "Wobbly Gizmo" }
    GetItemInfo = function(l)
        local id = tonumber(tostring(l):match("item:(%d+)"))
        return id and NAMES[id], nil, id and NAMES[id] and 3 or nil
    end
    local function Link(id, name) return "|cff0070dd|Hitem:" .. id .. "::::::::50:::::|h[" .. name .. "]|h|r" end
    local function Gear(link, text)
        local r = CreateFrame("Button", nil, f)
        r.name = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        r.link = link
        r.name:SetText(text)
        return r.name
    end
    local gear = { Gear(Link(9101, HAT), HAT), Gear(Link(9102, "Wobbly Gizmo"), "Wobbly Gizmo"),
        Gear(Link(9103, HAT), HAT), Gear(Link(9104, "Wobbly Gizmo"), HAT) }
    local gloose = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    gloose:SetText(HAT)
    local function Gears(a, c)
        return gear[1]:GetText() == a and gear[2]:GetText() == "Wobbly Gizmo" and gear[3]:GetText() == c
            and gear[4]:GetText() == HAT and gloose:GetText() == HAT
    end
    local function GearsText()
        local t = {} for i, fs in ipairs(gear) do t[i] = tostring(fs:GetText()) end
        return table.concat(t, " | ") .. " | " .. tostring(gloose:GetText())
    end
    M.wait(0.3)
    ns.Screen.Sync() M.wait(0.1)
    local all = true
    for i = 1, #ens do all = all and wants[i] ~= nil and CyrFont(lines[i]) end
    Res(out, "on the screen: ours, in our font", all and Shown(wants), Texts())
    Res(out, "gear rows: the Item route's name by the row's link (also a link the game has no name for yet), in our "
        .. "font; an unknown item, a link naming another item and a label that is no row English",
        Gears(HAT_UK, HAT_UK) and CyrFont(gear[1]) and CyrFont(gear[3]), GearsText())
    M.key(true)
    Res(out, "held: the English", Shown(ens) and Gears(HAT, HAT), Texts() .. " | " .. GearsText())
    M.key(false)
    Res(out, "released: ours again", Shown(wants) and Gears(HAT_UK, HAT_UK), Texts() .. " | " .. GearsText())
    Uadd("off")
    Res(out, "off: the English back", Shown(ens) and Gears(HAT, HAT), Texts() .. " | " .. GearsText())
    Uadd("on")
    ns.Screen.Sync() M.wait(0.1)
    Res(out, "on again: ours", Shown(wants) and Gears(HAT_UK, HAT_UK), Texts() .. " | " .. GearsText())
    A.Item, GetItemInfo = item, gii
    f:Hide()
    F.PROFESSION_RECIPES = recipes
    UA.Text = text
    ns.Words.Forget()
    return out
end
