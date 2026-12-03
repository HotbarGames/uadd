"""UADD/Names.lua and UADD/NameCells.lua (the game names core, local/names-core.md): the real files in a small Lua
world with made-up names (tools/harness/names_world.py; Font.lua and FontObject.lua real too).

U.NameText: each shape (a name, links, counts, joiners, lists, colour codes), every byte of a link kept, all or
nothing, the cheap gates (no route asked), kept answers, a "not now" never kept, a route that throws, odd values;
U.NameFill and a Shapes `n` slot. U.NameCell: ours with our font read back, the hooks (SetText, SetFormattedText, a
button's own SetText, SetFontObject), off and on 100 times, the hold key, a "not now" asked again out of combat,
an error inside, odd cells. The cost in VM steps has a bound. Mutants take each fix out and want a test to fail."""
import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from test_walk_shapes import LUA, caught, run  # noqa: E402  (it puts tools/harness on the path)
from names_world import COST, FILES, RESTUB, WORLD  # noqa: E402

HEAD = r'''
local out, U = {}, UADD
local function is(got, exp, msg) if got ~= exp then out[#out + 1] = msg .. ": " .. tostring(got) end end
local function no(got, msg) is(got, nil, msg) end
local N = U.NameText
local L1 = "|cff1eff00|Hitem:4711::::::::60:::::|h[Gizmo Bolt]|h|r"
local U1 = "|cff1eff00|Hitem:4711::::::::60:::::|h[Гвинт-штука]|h|r"
'''

TEXT = HEAD + r'''
is(N("Gizmo Bolt", "item"), "Гвинт-штука", "1 an item")
is(N("Old Grub", { "zone", "npc" }), "Старий Груб", "1 kinds in order")
is(N("Lost Socks", "quest"), "Загублені шкарпетки", "1 a quest by its title")
is(N("Gizmo Bolt", "text"), "Гвинт-штука", "1 the text route")
no(N("Gizmo Bolt", "bogus"), "1 an unknown kind")
no(N("Nope Thing", "item"), "1 an unknown name")
is(N("Odd Gear II", "item"), "Дивна шестерня II", "1 a Roman numeral stays")
no(N("Half Bad", "item"), "1 Latin left in the answer (lesson 68)")
is(N(L1, "npc"), U1, "2 an item link, byte-exact, by its own kind")
local L2, U2 = "|cff71d5ff|Hspell:555:0|h[Zap Ray]|h|r", "|cff71d5ff|Hspell:555:0|h[Промінь удару]|h|r"
is(N(L1 .. ", " .. L2, "item"), U1 .. ", " .. U2, "2 two links")
is(N("|cffffff00|Hquest:77:60|h[Lost Socks]|h|r", "item"), "|cffffff00|Hquest:77:60|h[Загублені шкарпетки]|h|r",
    "2 a quest link")
is(STATS.questid, 77, "2 the quest link's id")
is(N("3x " .. L1, "item"), "3x " .. U1, "2 a count and a link")
local P = "|Hplayer:Bob|h[Bob]|h"
no(N(P, "item"), "2 a player's link alone: nothing changed")
is(N(P .. ", " .. L1, "item"), P .. ", " .. U1, "2 a player's link stays as it is (lesson 13)")
no(N(L1 .. ", |cff1eff00|Hitem:9::::|h[Nope Thing]|h|r", "item"), "2 one unknown link: all English")
no(N("|cff1eff00|Hitem:1|h[Gizmo Bo...]|h|r", "item"), "2 a name cut short")
no(N(L1 .. " and more", "item"), "2 English glue")
is(N("|cffff0000Gizmo Bolt|r", "item"), "|cffff0000Гвинт-штука|r", "2 a colour code")
is(N("|TInterface\\Icons\\Gear:0|t Gizmo Bolt", "item"), "|TInterface\\Icons\\Gear:0|t Гвинт-штука", "2 an icon")
for _, c in ipairs({ { "3x Gizmo Bolt", "3x Гвинт-штука" }, { "3 x Gizmo Bolt", "3 x Гвинт-штука" },
    { "Gizmo Bolt x3", "Гвинт-штука x3" }, { "Gizmo Bolt (3)", "Гвинт-штука (3)" }, { "3 Gizmo Bolt", "3 Гвинт-штука" },
    { "3\195\151Gizmo Bolt", "3\195\151Гвинт-штука" },
    { "12x Gizmo Bolt, 2x Rusty Key", "12x Гвинт-штука, 2x Іржавий ключ" } }) do
    is(N(c[1], "item"), c[2], "3 a count: " .. c[1])
end
no(N("3x Nope Thing", "item"), "3 a count of an unknown name")
NAMES.Item["Wobbly R"], NAMES.Item["Wobbly Rx2"] = "Хиткий Ер", "Хиткий Ерікс-два"
is(N("Wobbly Rx2", "item"), "Хиткий Ерікс-два", "3 a name ending in x2 with no space: whole, no count")
is(N("Wobbly R x2", "item"), "Хиткий Ер x2", "3 a count after a space")
is(N("Old Grub - Fogmarsh", { "npc", "zone" }), "Старий Груб - Туманні болота", "4 a - b, two kinds")
is(N("Old Grub — Fogmarsh", { "npc", "zone" }), "Старий Груб — Туманні болота", "4 a long dash")
is(N("Fizzle - The Brave", "npc"), "Фіззл — Хоробрий", "4 a name holding a joiner: the whole first")
is(N("Bleakfen, Upper", "zone"), "Похмурі болота, верхні", "4 a name holding a comma")
is(N("Gizmo Bolt, Wobbly Cog, Rusty Key", "item"), "Гвинт-штука, Хиткий зубець, Іржавий ключ", "4 a list")
is(N("Gizmo Bolt\nWobbly Cog", "item"), "Гвинт-штука\nХиткий зубець", "4 a line break")
is(N("Gizmo Bolt  2x Rusty Key", "item"), "Гвинт-штука  2x Іржавий ключ", "4 a wide gap")
is(N(" Gizmo Bolt ", "item"), " Гвинт-штука ", "4 edge spaces kept")
no(N("Gizmo Bolt, Nope Thing", "item"), "4 all or nothing: a list")
no(N("Gizmo Bolt\nNope Thing", "item"), "4 all or nothing: a line break")
no(N("Gizmo Bolt (Old)", "item"), "4 a bracket")
local a = STATS.asks
no(N("Old Гвинт", "item"), "5 Cyrillic in it")
no(N(string.rep("Gizmo ", 60), "item"), "5 too long")
no(N("Gizmo Bolt Gizmo", "item", { maxlen = 10 }), "5 longer than opts.maxlen")
no(N("12:30", "item"), "5 no letter")
no(N("", "item"), "5 empty") no(N(nil, "item"), "5 nil") no(N(5, "item"), "5 a number") no(N({}, "item"), "5 table")
no(N("Gizmo Bolt", nil), "5 no kinds") no(N("Gizmo Bolt", {}), "5 an empty kinds list")
is(STATS.asks, a, "5 the gates ask no route")
is(N("Gizmo Bolt", "item"), "Гвинт-штука", "6 kept") no(N("Nope Thing", "item"), "6 a miss kept")
is(STATS.asks, a, "6 a kept answer asks no route")
U.NameForget() N("Gizmo Bolt", "item")
is(STATS.asks, a + 1, "6 forgotten: asked again")
WAIT["Late Gear"] = true
local got, wait = N("Late Gear", "item")
no(got, "7 not now") is(wait, true, "7 the wait flag")
got, wait = N("Gizmo Bolt, Late Gear", "item")
no(got, "7 a part waits") is(wait, true, "7 a part waits: the line waits")
WAIT["Late Gear"] = nil NAMES.Item["Late Gear"] = "Пізня шестерня"
is(N("Late Gear", "item"), "Пізня шестерня", "7 a wait is never kept")
is(N("Gizmo Bolt, Late Gear", "item"), "Гвинт-штука, Пізня шестерня", "7 the line's wait is never kept")
WAIT["Lost Gear"], U.UALL.IsAvailable = true, function() return false end
got, wait = N("Lost Gear", "item")
no(got, "7 no source: English") no(wait, "7 no source: a miss, no wait flag")
U.UALL.IsAvailable = function() return true end
got, wait = N("Lost Gear", "item")
is(wait, true, "7 no source: never kept, a source on waits again")
WAIT["Lost Gear"], NAMES.Item["Lost Gear"], U.UALL.IsAvailable = nil, "Загублена шестерня", nil
is(N("Lost Gear", "item"), "Загублена шестерня", "7 no source: answered once one is on")
local e = STATS.errors
no(N("Boom", "item"), "8 a route that throws: English")
no(N("Gizmo Bolt, Boom", "item"), "8 a line with it: English")
is(STATS.errors > e, true, "8 reported")
BOOM.Boom = nil NAMES.Item.Boom = "Бум"
is(N("Boom", "item"), "Бум", "8 an error is never kept")
no(N("3x Gizmo Bolt", "item", { whole = true }), "9 whole: no count read")
is(N(L1, "item", { whole = true }), U1, "9 whole: a link still")
no(N(string.rep("Gizmo Bolt, ", 19) .. "Gizmo Bolt", "item"), "10 past 16 parts: English")
is(N("Old Grub, Fogmarsh, Old Grub, Fogmarsh, Old Grub, Fogmarsh", { "item", "spell", "npc", "zone" }),
    "Старий Груб, Туманні болота, Старий Груб, Туманні болота, Старий Груб, Туманні болота", "10 16 names, not routes")
local odd = string.rep("1x ", 8) .. "Nope (Thing)" .. string.rep(" x1", 8)
is(STEPS(N, odd, "item") < 20000, true, "10 an odd line never branches on (lesson 22)")
is(U.NameFill("Здобуто: %s x%d", "item", "Gizmo Bolt", 3), "Здобуто: Гвинт-штука x3", "11 NameFill")
no(U.NameFill("Здобуто: %s", "item", "Nope Thing"), "11 NameFill, an unknown name")
WAIT["Late Cog"] = true
got, wait = U.NameFill("Здобуто: %s", "item", "Late Cog")
no(got, "11 NameFill waits") is(wait, true, "11 NameFill's wait flag")
no(U.NameFill("%d %d", "item", "1"), "11 NameFill, a bad format: nil")
local T, SORT = {}, {}
local k = "Code." .. U.Hash("Looted %s") T[k], SORT[k] = "Здобуто: %s", "n"
local S = U.Shapes(T, SORT, { names = "item" })
is(S.Shapes("Looted 3x Gizmo Bolt"), "Здобуто: 3x Гвинт-штука", "12 a Shapes n slot: a count")
is(S.Shapes("Looted Gizmo Bolt, Rusty Key"), "Здобуто: Гвинт-штука, Іржавий ключ", "12 a Shapes n slot: a list")
no(S.Shapes("Looted Gizmo Bolt, Nope Thing"), "12 a Shapes n slot: all or nothing")
is(S.waits, 0, "12 a miss is no wait")
WAIT["Slow Cog"] = true
no(S.Shapes("Looted Slow Cog"), "12 a Shapes n slot waits") is(S.waits > 0, true, "12 the wait counted (P.waits)")
WAIT["Slow Cog"] = nil
is(STATS.badask, 0, "13 never asked with [ ( | a control code or an edge space (lesson 25)")
return out
'''

CELL = HEAD + r'''
local K = { key = "mod" }
local fs = FS("Gizmo Bolt")
is(U.NameCell(fs, "item", K), true, "1 a cell")
is(fs.text, "Гвинт-штука", "1 ours") is(fs.font, "CYR", "1 our font")
is(U.NameShown(fs) and U.NameShown(fs).en, "Gizmo Bolt", "1 its English kept")
is(STATS.glue > 0, true, "1 the glue watch on ours")
fs:SetText("Wobbly Cog") is(fs.text, "Хиткий зубець", "2 a new text")
fs:SetFormattedText("%dx %s", 3, "Rusty Key") is(fs.text, "3x Іржавий ключ", "2 SetFormattedText")
fs:SetText("Nope Thing") is(fs.text, "Nope Thing", "2 no name: English") is(fs.font, "LATIN", "2 its own font back")
fs:SetText("Гвинт") is(fs.text, "Гвинт", "2 another's Ukrainian left")
fs:SetText(nil) fs:SetText(12)
local real, calls = U.NameText, 0
U.NameText = function(...) calls = calls + 1 return real(...) end
fs:SetText("Gizmo Bolt") fs:SetText("Gizmo Bolt")
U.NameText = real
is(calls, 1, "3 the same text asks nothing again") is(fs.text, "Гвинт-штука", "3 ours again")
local h, all = STATS.hooks, true
for _ = 1, 100 do
    OFF.mod = true U.NameSync("mod")
    if fs.text ~= "Gizmo Bolt" or fs.font ~= "LATIN" then all = false end
    OFF.mod = nil U.NameSync("mod")
    if fs.text ~= "Гвинт-штука" or fs.font ~= "CYR" then all = false end
end
is(all, true, "4 off and on 100 times") is(STATS.hooks, h, "4 hooked once")
OFF.mod = true
fs:SetText("Rusty Key") is(fs.text, "Rusty Key", "5 off: the addon's new text as it set it (lesson 23)")
is(fs.font, "LATIN", "5 off: its own font")
OFF.mod = nil U.NameSync("mod") is(fs.text, "Іржавий ключ", "5 on again")
HOLD(true) is(fs.text, "Rusty Key", "6 held: the English") is(fs.font, "CYR", "6 held: in our font")
fs:SetText("Gizmo Bolt") is(fs.text, "Gizmo Bolt", "6 held: a new text English")
HOLD(false) is(fs.text, "Гвинт-штука", "6 released: ours") is(fs.font, "CYR", "6 released: our font")
HOLD(true) OFF.mod = true U.NameSync("mod") is(fs.font, "LATIN", "6 held, then off: its own font back")
HOLD(false) is(fs.text, "Gizmo Bolt", "6 off, released: English")
OFF.mod = nil U.NameSync("mod") is(fs.text, "Гвинт-штука", "6 on again")
HOLD(true)
local f2 = FS("Wobbly Cog") U.NameCell(f2, "item", K) is(f2.text, "Wobbly Cog", "7 built while held: English")
HOLD(false) is(f2.text, "Хиткий зубець", "7 ours on release") is(f2.font, "CYR", "7 our font on release")
local f3 = FS("Gizmo Bolt") f3.nofont = true U.NameCell(f3, "item", K)
is(f3.text, "Gizmo Bolt", "8 no font of ours: English, never boxes")
local f4 = FS("Gizmo Bolt") f4.liar = true U.NameCell(f4, "item", K)
is(f4.text, "Gizmo Bolt", "8 a font call that says yes: read back, English")
fs:SetFontObject("LATIN") is(fs.font, "CYR", "9 the addon's font over ours: ours again")
is(fs.text, "Гвинт-штука", "9 the text stays ours")
WAIT["Late Bolt"] = true
local f5 = FS("Late Bolt") U.NameCell(f5, "item", K) is(f5.text, "Late Bolt", "10 not now: English")
WAIT["Late Bolt"] = nil NAMES.Item["Late Bolt"] = "Пізній гвинт"
INCOMBAT = true TICK() is(f5.text, "Late Bolt", "10 never in combat (lesson 36)")
INCOMBAT = false if STATS.deferred then STATS.deferred() end
is(f5.text, "Пізній гвинт", "10 asked again after combat")
WAIT["Never Gear"] = true
local f6 = FS("Never Gear") U.NameCell(f6, "item", K)
local a = STATS.asks for _ = 1, 15 do TICK() end
is(STATS.asks - a <= 10, true, "10 at most 10 tries")
local fl = STATS.faults
local f7 = FS("Boom Bolt") U.NameCell(f7, "item", K) is(f7.text, "Boom Bolt", "11 a route that throws: English")
U.NameText = function() error("bad") end
fs:SetText("Wobbly Cog")
local f9 = FS("Gizmo Bolt") local okC = pcall(U.NameCell, f9, "item", K)
U.NameText = real
is(okC, true, "11 an error in U.NameCell: none out of it") is(f9.text, "Gizmo Bolt", "11 its text English")
is(fs.text, "Wobbly Cog", "11 an error inside: English") is(STATS.faults > fl, true, "11 counted for the module")
is(U.NameCell(nil, "item", K), false, "12 nil") is(U.NameCell(FS("x"), "bogus", K), false, "12 an unknown kind")
is(U.NameCell(FS("x"), "item", {}), false, "12 no key") is(U.NameCell({}, "item", K), false, "12 no text")
local lk = setmetatable(FS("Gizmo Bolt"), { __newindex = {} })
is(U.NameCell(lk, "item", K), false, "12 a menu row (lesson 38)") is(lk.text, "Gizmo Bolt", "12 a menu row: English")
local lab = FS("Gizmo Bolt") local b = Button(lab)
is(U.NameCell(b, "item", K), true, "13 a button") is(lab.text, "Гвинт-штука", "13 its label ours")
b:SetText("Rusty Key") is(lab.text, "Іржавий ключ", "13 the button's own SetText (lesson 70)")
OFF.other = true h = STATS.hooks
local f8 = FS("Gizmo Bolt") U.NameCell(f8, "item", { key = "other" })
is(STATS.hooks, h, "14 off: no hook (lesson 37)") is(f8.text, "Gizmo Bolt", "14 off: English")
local lb = FS("Gizmo Bolt") local b2 = Button(lb) U.NameCell(b2, "item", { key = "other" })
OFF.other = nil U.NameSync("other") is(f8.text, "Гвинт-штука", "14 on: ours")
b2:SetText("Rusty Key") is(lb.text, "Іржавий ключ", "14 on: a button made while off, its own SetText too")
h = STATS.hooks U.NameCell(fs, "item", K) U.NameCell(fs, "item", K)
is(STATS.hooks, h, "15 the same call again hooks nothing") is(fs.text, "Хиткий зубець", "15 and reads the text")
is(U.NameFill("%s: %s", "item", "Гвинт", "Rusty Key"), "Гвинт: Іржавий ключ", "16 NameFill keeps a Ukrainian value")
local busy, fl2 = U.Glue.Busy, STATS.faults
U.Glue.Busy = function() error("glue") end
is(pcall(fs.SetText, fs, "Rusty Key"), true, "17 our hook threw: nothing into the addon's call (lesson 49)")
U.Glue.Busy = busy
is(fs.text, "Rusty Key", "17 its text as it set it") is(STATS.faults > fl2, true, "17 counted for the module")
return out
'''

BOUND = {"memo hit": 100, "gate Cyrillic": 50, "gate no letter": 50, "cold name": 500, "cold link": 750,
         "cell same text": 350, "cell new text, kept answer": 500, "cell no name again": 250}


def names(scenario, srcs=None):
    return run(WORLD, FILES, scenario, {"RESTUB": RESTUB, **(srcs or {})})


def both(srcs=None):
    return names(TEXT, srcs) + names(CELL, srcs)


def cost():
    return {k: int(v) for k, v in (x.split("=") for x in names(COST))}


@unittest.skipIf(LUA is None, "lupa is not installed")
class NamesCore(unittest.TestCase):
    def test_text(self):
        self.assertEqual(names(TEXT), [])

    def test_cell(self):
        self.assertEqual(names(CELL), [])

    def test_cost(self):
        steps = cost()
        for name, bound in BOUND.items():
            self.assertLessEqual(steps[name], bound, f"{name}: {steps}")

    def test_mutants_fail(self):
        tell = "if r and t == r.uk then Put(fs, r.en, c) end      -- only"
        mutants = {
            "partial": ("Names.lua", "        if uk == nil then return nil end",
                        "        if uk == nil then uk = sub(s, i, a and a - 1 or -1) end"),
            "wait kept": ("Names.lua", "if now.wait then return nil, true end", "if false then end"),
            "Cyrillic gate": ("Names.lua", "or find(en, CYR) or not", "or not"),
            "no source": ("Names.lua", "if NoSource(R) then", "if false then"),
            "no source kept": ("Names.lua", "if now.bad or now.none then", "if now.bad then"),
            "error kept": ("Names.lua", "if not ok then st.bad, st.stop = true, true", "if not ok then st.stop = true"),
            "ask gate": ("Names.lua", 'or find(x, "[%[%(|%c]") or', "or"),
            "memo": ("Names.lua", "if hit ~= nil then return hit or nil end", ""),
            "link bytes": ("Names.lua", "at = g, x, c[2] + 1", "at = g, x, c[2] + 2"),
            "off English": ("NameCells.lua", tell, "if false then end --"),
            "ours only": ("NameCells.lua", tell, "if r then Put(fs, r.en, c) end --"),
            "hold": ("NameCells.lua", "if U.originalShown then return false end", ""),
            "font read back": ("NameCells.lua", "return yes == true", "return true"),
            "cell pcall": ("NameCells.lua", "local ok, err = pcall(Apply, fs)", "local ok, err = true, Apply(fs)"),
            "combat": ("NameCells.lua", " or U.AfterCombat(function() Retry(fs, t) end)", ""),
            "wait in last": ("NameCells.lua", "if not wait then last[fs]", "if true then last[fs]"),
            "shapes n": ("Shapes.lua", "(NAMES and Names(x) or not NAMES and Item(x))", "Item(x)"),
            "count space": ("Names.lua", '"^(.+)( [xX]%d+)$"', '"^(.+)( ?[xX]%d+)$"'),
            "shapes wait":("Shapes.lua", "if wait then P.asked, P.waits = true, P.waits + 1 end", ""),
            "button on":("NameCells.lua", "btn = btn or c and c.btn", "btn = btn"),
            "step budget": ("Names.lua", "if st.steps > MAXSTEP then st.stop = true end", ""),
            "ask budget": ("Names.lua", "if not Spend(x) then return nil end", "if not Fit then end"),
            "hook guard": ("NameCells.lua", "pcall(hooksecurefunc, o, m, on)", "pcall(hooksecurefunc, o, m, fn)"),
        }
        for name, (file, old, new) in mutants.items():
            with self.subTest(name):
                self.assertIsNone(caught(both, file, old, new), name)


if __name__ == "__main__":
    print("\n".join(f"{k}: {v} VM steps" for k, v in cost().items()))
