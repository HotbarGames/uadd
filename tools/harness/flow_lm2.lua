-- Steps 7-13 of flow_lm.py and the steps that get a game of their own (R.pages, R.lang, R.auto, R.copy). Run after
-- flow_lm.lua: its helpers come from M.lib, and M.setEnv gives this file the stand-in and the module too.
local H = HARNESS
local M = H.lm
local R, L = M.R, M.lib
local CyrFont, Res, Key, Uadd, Level, Skip = L.CyrFont, L.Res, L.Key, L.Uadd, L.Level, L.Skip
local Texts, Wanted, Is, Show = L.Texts, L.Wanted, L.Is, L.Show
local UK, FED, ZONES, NPCS = M.UK, M.FED, L.ZONES, L.NPCS
local S, ns, T, F
M.onEnv = function(s, _, n, t, f) S, ns, T, F = s, n, t, f end

local function Cat(list) return table.concat(list, " // ") end
local function PL() return S.Lines(S.ptip) end
local function DL() return S.Lines(S.dtip) end
local function XL() return S.Lines(S.distip) end

-- 7 the point-of-interest tooltip (LeaMapsPOITooltip, built new on each hover, glued lines)
R[7] = function()
    if not M.fed() then return Skip("the point-of-interest tooltip") end
    local out = {}
    local V = FED.view
    S.TipDungeon("Zorpwood Hollow", 12, 14)
    local l = PL()
    Res(out, "dungeon: the name is ours (a zone route), the level tail kept, the word and hint ours",
        l[1] == Level(ZONES["Zorpwood Hollow"], 12, 14) and l[2] == FED.dungeon and l[3] == V, Cat(l))
    Res(out, "dungeon: its lines are in a Cyrillic font", CyrFont(LeaMapsPOITooltipTextLeft1) and CyrFont(LeaMapsPOITooltipTextLeft2), "")
    S.TipDungeon("Zorpwood Hollow", 60, 60, true)
    l = PL()
    Res(out, "raid: the word is ours", l[2] == FED.raid, Cat(l))
    S.TipBoat("Zorpwood Hollow", "Fizzle Marsh")
    l = PL()
    Res(out, "boat: its word, two known names, our glue: whole ours",
        l[1] == FED.boat .. " " .. ZONES["Zorpwood Hollow"] .. ", " .. ZONES["Fizzle Marsh"], Cat(l))
    S.TipBoat("Blorp Landing", "Fizzle Marsh")
    l = PL()
    Res(out, "boat with one unknown name: the whole line stays English",
        l[1] == F.boat .. " Blorp Landing, Fizzle Marsh", Cat(l))
    S.TipBoat("Zorpwood Hollow", nil)
    Res(out, "boat with a place only: ours", PL()[1] == FED.boat .. " " .. ZONES["Zorpwood Hollow"], Cat(PL()))
    S.TipFlight("Gribble Post", "Fizzle Marsh")
    Res(out, "flight point: two known names are ours", PL()[1] == ZONES["Gribble Post"] .. ", " .. ZONES["Fizzle Marsh"], Cat(PL()))
    S.TipFlight("Gribble Post", "Blorp Zone")
    Res(out, "flight point with one unknown name: whole English", PL()[1] == "Gribble Post, Blorp Zone", Cat(PL()))
    S.TipDunraid("Blatter Core", "Zorp Depths", "Glork Spire", "Wibble Keep", "Zorp Gardens", "Gloop Lair")
    l = PL()
    Res(out, "five names joined by \", \" and \", |n\": each is ours, the glue kept",
        l[2] == ZONES["Zorp Depths"] .. ", " .. ZONES["Glork Spire"] .. ", " .. ZONES["Wibble Keep"] .. ", |n"
            .. ZONES["Zorp Gardens"] .. ", " .. ZONES["Gloop Lair"], Cat(l))
    S.TipDunraid("Blatter Core", "Zorp Depths", "Glork Spire", "Wibble Keep", "Blorp Zone", "Gloop Lair")
    Res(out, "the five names with one unknown: the whole line stays English",
        PL()[2] == "Zorp Depths, Glork Spire, Wibble Keep, |nBlorp Zone, Gloop Lair", Cat(PL()))
    S.TipSpirit()
    Res(out, "spirit healer: an NPC name through the Npc route", PL()[1] == "Цілитель душ", Cat(PL()))
    M.waiting = true
    S.TipBoat("Gribble Post", "Zorp Gardens")
    Res(out, "a \"not known yet\" answer: the whole line stays English (never kept)",
        PL()[1] == F.boat .. " Gribble Post, Zorp Gardens", Cat(PL()))
    M.waiting = false
    S.TipBoat("Gribble Post", "Zorp Gardens")
    Res(out, "the answer comes later: ours", PL()[1] == FED.boat .. " " .. ZONES["Gribble Post"] .. ", " .. ZONES["Zorp Gardens"],
        Cat(PL()))
    S.HideTips()
    return out
end

-- 8 the dungeon map tooltip (LeaMapsDungeonTooltip)
R[8] = function()
    if not M.fed() then return Skip("the dungeon map tooltip") end
    local out = {}
    S.TipLevel("Zorp Gardens")
    local l = DL()
    Res(out, "a level pin: the name through the zone route, the hint ours", l[1] == ZONES["Zorp Gardens"] and l[2] == FED.level, Cat(l))
    S.TipBoss("Gloop the Wobbler", false)
    l = DL()
    Res(out, "a boss pin: the name through the Npc route, the word ours, the level line left", l[1] == NPCS["Gloop the Wobbler"]
        and l[2] == FED.boss and l[3] == "Level 12", Cat(l))
    S.TipBoss("Gloop the Wobbler", true)
    Res(out, "a rare: its word is ours", DL()[2] == FED.rare, Cat(DL()))
    S.TipBoss("Unknown Wobbler", false)
    l = DL()
    Res(out, "a boss with no Ukrainian name stays English, the word beside it is ours", l[1] == "Unknown Wobbler" and l[2] == FED.boss, Cat(l))
    S.dtip:Hide()
    return out
end

-- 9 the discovery tooltip (LeaMapsDiscoveryTooltip) and the hover label "<area> (explored)"
R[9] = function()
    if not M.fed() then return Skip("the discovery tooltip") end
    local out = {}
    S.TipDiscovery("Fizzle Marsh", "Zorp Gardens")
    local l = XL()
    Res(out, "discovery: the header and the two glued sentences (two spaces) are whole ours",
        l[1] == FED.discTitle and l[2] == FED.disc1 .. "  " .. FED.disc2, Cat(l))
    Res(out, "discovery: its area names are ours, its numbers left", LeaMapsDiscoveryTooltipTextRight3:GetText()
        == ZONES["Fizzle Marsh"] and l[3] == "1.", tostring(LeaMapsDiscoveryTooltipTextRight3:GetText()))
    ns.LM[Key(F.disc2)] = nil
    ns.Words.Forget()
    ns.Pins.Off() ns.Pins.On()          -- its tooltip answers are kept by text: start them again
    S.TipDiscovery("Fizzle Marsh")
    l = XL()
    Res(out, "discovery: a sentence with no Ukrainian leaves the glued body whole English",
        l[2] == F.disc1 .. "  " .. F.disc2, Cat(l))
    ns.LM[Key(F.disc2)] = FED.disc2
    ns.Words.Forget()
    ns.Pins.Off() ns.Pins.On()
    S.distip:Hide()
    local fs = S.HoverLabel("Fizzle Marsh", true)
    M.wait(0.2)
    Res(out, "hover label: a known area, our word (explored), the grey tail kept",
        fs:GetText() == ZONES["Fizzle Marsh"] .. " |cff999999(" .. FED.explored .. ")|r" and CyrFont(fs), fs:GetText())
    fs = S.HoverLabel("Blorp Zone", true)
    M.wait(0.2)
    Res(out, "hover label: an unknown area keeps the whole label English",
        fs:GetText() == "Blorp Zone |cff999999(" .. F.explored .. ")|r", fs:GetText())
    return out
end

-- 10 the pins' tooltips: held, off (private tooltips: built again at the next hover), on again
R[10] = function()
    if not M.fed() then return Skip("the pin tooltips held and off") end
    local out = {}
    local en = F.boat .. " Zorpwood Hollow, Fizzle Marsh"
    local uk = FED.boat .. " " .. ZONES["Zorpwood Hollow"] .. ", " .. ZONES["Fizzle Marsh"]
    M.key(true)
    S.TipBoat("Zorpwood Hollow", "Fizzle Marsh")
    Res(out, "held: a pin tooltip is whole English", PL()[1] == en and PL()[2] == F.view, Cat(PL()))
    S.HideTips()
    M.key(false)
    S.TipBoat("Zorpwood Hollow", "Fizzle Marsh")
    Res(out, "released: the next hover is ours", PL()[1] == uk, Cat(PL()))
    Uadd("off")
    local shown = PL()[1]
    S.TipBoat("Zorpwood Hollow", "Fizzle Marsh")
    Res(out, "off: the tooltip shown turns English, the next hover is English",
        shown == en and PL()[1] == en and PL()[2] == F.view and not CyrFont(LeaMapsPOITooltipTextLeft1), Cat(PL()))
    Uadd("on")
    S.TipBoat("Zorpwood Hollow", "Fizzle Marsh")
    Res(out, "on again: ours", PL()[1] == uk, Cat(PL()))
    M.key(true)                          -- held over ours: English in our font, its record kept (ours is still on)
    local held = PL()[1] == en
    Uadd("off")
    Res(out, "held over ours, then off: English in its own font (the record kept while held)",
        held and PL()[1] == en and not CyrFont(LeaMapsPOITooltipTextLeft1), Cat(PL()))
    M.key(false)
    Uadd("on")
    S.HideTips()
    return out
end

-- 11 the zone menu rows (game names, nameless) stay English in v1 (the lead's decision, 2026-12-01), and the zone
-- label "<zone> (N-M)" is left to ClassicUA and UALL Forever: each whole English, in the font it was drawn in
R[11] = function()
    local out = {}
    local row, other = S.ZoneRow("Fizzle Marsh"), S.ZoneRow("Blorp Zone")
    local label = S.ZoneLabel("Fizzle Marsh", 1, 10)
    local f1, f2, f3 = row:GetFont(), other:GetFont(), label:GetFont()
    local function Kept(fs, en, was) return fs:GetText() == en and fs:GetFont() == was and not CyrFont(fs) end
    M.wait(0.5)
    Res(out, "a zone menu row with a name we know stays whole English, in its own font (v1)",
        Kept(row, "Fizzle Marsh", f1), tostring(row:GetText()) .. " / " .. tostring(row:GetFont()))
    Res(out, "a zone menu row with an unknown name stays whole English, in its own font",
        Kept(other, "Blorp Zone", f2), tostring(other:GetText()) .. " / " .. tostring(other:GetFont()))
    Res(out, "the zone label \"<zone> (N-M)\" is left to the others: untouched, in its own font",
        Kept(label, Level("Fizzle Marsh", 1, 10), f3), label:GetText())
    M.key(true)
    local held = Kept(row, "Fizzle Marsh", f1)
    M.key(false)
    Res(out, "held and released: the zone menu row stays whole English, in its own font",
        held and Kept(row, "Fizzle Marsh", f1), row:GetText())
    return out
end

-- 12 combat: a panel made in a fight stays English until it ends; turned on in a fight, ours when it ends
R[12] = function()
    local out, fight = {}, InCombatLockdown
    InCombatLockdown = function() return true end
    local fs = S.Panel()
    M.wait(1.5)
    local during = fs:GetText()
    InCombatLockdown = fight
    H.fire("PLAYER_REGEN_ENABLED")
    M.wait(1.2)
    Res(out, "a panel made in a fight stays English until the fight ends, then is ours",
        during == T.late and fs:GetText() == UK.late, tostring(during) .. " | " .. tostring(fs:GetText()))
    Uadd("off")
    InCombatLockdown = function() return true end
    Uadd("on")
    InCombatLockdown = fight
    H.fire("PLAYER_REGEN_ENABLED")
    M.wait(0.1)
    Res(out, "turned on in a fight: ours when the fight ends", Is(Texts(), Wanted(true)), Show(Texts()))
    return out
end

-- 13 five errors turn the module off; on again, the pins' hooks work (a Guard, never U.Safe: lesson 19)
R[13] = function()
    local out, fed, mt, en, uk = {}, M.fed(), getmetatable(ns.LM), nil, nil
    if fed then
        en, uk = F.boat .. " Zorpwood Hollow, Fizzle Marsh", FED.boat .. " " .. ZONES["Zorpwood Hollow"] .. ", " .. ZONES["Fizzle Marsh"]
        S.TipBoat("Zorpwood Hollow", "Fizzle Marsh")
    end
    setmetatable(ns.LM, { __index = function() error("lm: planted error") end })
    for i = 1, 6 do pcall(ns.Words.Translate, "Plonk wibble " .. i) end
    setmetatable(ns.LM, mt)
    M.wait(0.3) S.Redraw() M.wait(0.1)
    Res(out, "5 errors turn the module off, English back", not ns.On() and Is(Texts(), Wanted(false)),
        tostring(ns.On()) .. " | " .. Show(Texts()))
    if not fed then return out end
    Res(out, "off for errors: a pin tooltip line of ours turns English, in its own font",
        PL()[1] == en and not CyrFont(LeaMapsPOITooltipTextLeft1), Cat(PL()))
    S.HideTips()
    Uadd("on")
    S.TipBoat("Zorpwood Hollow", "Fizzle Marsh")
    local fs = S.HoverLabel("Fizzle Marsh", true)
    M.wait(0.2)
    Res(out, "on again after the off for errors: the pin tooltip and the hover label are ours",
        PL()[1] == uk and fs:GetText() == ZONES["Fizzle Marsh"] .. " |cff999999(" .. FED.explored .. ")|r",
        Cat(PL()) .. " | " .. tostring(fs:GetText()))
    S.HideTips()
    return out
end

-- a hidden page walked when it is shown
function R.pages()
    M.inject()
    local out = {}
    local title, cb = S.ShowPage()
    M.wait(0.3)
    Res(out, "a hidden page walked when it is shown: title and checkbox are ours",
        title:GetText() == UK.hid and cb.f:GetText() == UK.cb .. "*", title:GetText() .. " | " .. cb.f:GetText())
    return out
end

-- its own language set to another one (3 and up): the module is off, its English stays, it says so once
function R.lang()
    M.setEnv(Leatrix_MapsStandIn, UADD, H.ns.UADD_LeatrixMaps)
    for k, uk in pairs(UK) do if T[k] then ns.LM[Key(T[k])] = uk end end
    ns.Words.Forget()
    S.Redraw()
    M.wait(0.3)
    local out = {}
    Res(out, "its language is another one: the module is off and its texts stay English",
        not ns.On() and Is(Texts(), Wanted(false)), tostring(ns.On()) .. " | " .. Show(Texts()))
    Res(out, "its language is another one: not in our font", not CyrFont(S.title), "")
    local said = 0
    for _, line in ipairs(H.chat) do if tostring(line):find("Leatrix Maps: ", 1, true) then said = said + 1 end end
    Res(out, "its language is another one: the module says so in the chat, once", said == 1, said)
    return out
end

-- its language is the automatic setting (1) or English (2): the module is on
function R.auto()
    M.inject()
    return Res({}, "its language is automatic or English: ours", ns.On() and Is(Texts(), Wanted(true)), Show(Texts()))
end

-- a panel made later copies our Ukrainian reload hint into a new label (lesson 45: boxes)
local function Boxes() local b = H.cyrBoxes(3) return #b == 0, table.concat(b, "; ") end
function R.copy()
    local out = {}
    M.inject()
    local en = T.hint
    Res(out, "the main reload hint is ours", S.hint:GetText() == UK.hint and CyrFont(S.hint), S.hint:GetText())
    local f, fs = S.CopyPanel()
    Res(out, "the copy is made as our Ukrainian in a font with no Cyrillic", fs:GetText() == UK.hint and not CyrFont(fs),
        fs:GetText())
    f:Show()
    M.wait(0.5)
    Res(out, "shown: the copy is Ukrainian in a Cyrillic font", fs:GetText() == UK.hint and CyrFont(fs),
        tostring(fs:GetText()) .. " / " .. tostring(fs:GetFont()))
    Res(out, "shown: no boxes", Boxes())
    M.key(true)
    Res(out, "held: the copy is English", fs:GetText() == en, fs:GetText())
    Res(out, "held: no boxes", Boxes())
    M.key(false)
    Res(out, "released: ours again", fs:GetText() == UK.hint and CyrFont(fs), fs:GetText())
    Uadd("off")
    Res(out, "off: the copy is English in its own font", fs:GetText() == en and not CyrFont(fs),
        tostring(fs:GetText()) .. " / " .. tostring(fs:GetFont()))
    Res(out, "off: no boxes", Boxes())
    Uadd("on")
    M.wait(0.5)
    Res(out, "on: ours again, in a Cyrillic font", fs:GetText() == UK.hint and CyrFont(fs), fs:GetText())
    return out
end
