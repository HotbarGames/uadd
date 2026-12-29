"""UADD/Hooks.lua and CharFix's letter rule (box fix, 2026-12-04), in a real Lua 5.1 VM (lupa) with the real glyph
table and test_char_fix's stand-in of the client's FontStrings:
  * CharFix never drops a LETTER (Korean, Chinese, Greek with no font switch): the text stays as it came, how=keep;
  * U.Hooks.Watch: an addon's later SetFont that puts a file not known to have our letters on a Cyrillic text gets our
    font again at once; an English text (off, held) is left; a ping-pong within one frame gives up after MAX (no loop),
    a size slider never does; the same font every frame is cheap; a font set before the hook went on is looked at;
  * the wrap of U.CyrOnLocked: the font hook one frame later (after the module's own), never U.Glue behind a module's
    back (it compares its text at off), never on a game tooltip's line; U.FontBack gives the addon's newest font;
  * U.TipFix (Lines.lua's tooltip lines): (a)+(c), no switch; U.MenuRow: one handler for a game menu row.
Each mutant cuts one part and wants a case to fail.
Alone: python3 -m unittest tools.test_hooks
"""
import os
import sys
import unittest

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import test_char_fix as tcf  # noqa: E402
from hooks_cuts import MUTANTS, STUBS  # noqa: E402
FILES = ["Access.lua", "GlyphHave.lua", "CharFix.lua", "Glue.lua", "<stubs>", "Hooks.lua", "MenuRow.lua"]

CASES = r"""
local U, CF, H = UADD, UADD.CharFix, UADD.Hooks
local out = {}
local function ok(name, cond) out[#out + 1] = { name, cond and true or false } end
local function U8(cp)
    if cp < 0x80 then return string.char(cp) end
    if cp < 0x800 then return string.char(192 + math.floor(cp / 64), 128 + cp % 64) end
    return string.char(224 + math.floor(cp / 4096), 128 + math.floor(cp / 64) % 64, 128 + cp % 64)
end
local function Rec(cp) local h = UADD_DB and UADD_DB.health return h and h.charfix and h.charfix[("U+%04X"):format(cp)] end

-- CharFix: a letter is never dropped; a mark still is
local cjk = U8(0x4E2D) .. U8(0x6587) .. " текст"
local s, alt, uses = CF.Fix(cjk, CYR)
ok("keep: Chinese text as it came", s == cjk and not alt and uses[1][2] == "keep")
CF.Note(uses, "mod", CYR)
ok("keep: saved as how=keep", Rec(0x4E2D) and Rec(0x4E2D).how == "keep")
ok("keep: Korean as it came", CF.Fix(U8(0xD55C) .. "а", CYR) == U8(0xD55C) .. "а")
ok("keep: not drawable", not CF.Drawable(cjk))
ok("mark: the skull still dropped", CF.Fix(U8(0x2620) .. " Смерть", CYR) == " Смерть")
ok("mark: a Latin-1 sign is a mark, a Latin letter is not", CF.Mark(0xA9) and CF.Mark(0xD7) and not CF.Mark(0xE4))

-- Hooks.Watch: their later SetFont with a file that lacks our letters
local fs = NewFS()
H.Watch(fs, "mod")
fs:SetText("Привіт")
fs:SetFont(LAT, 12, "")
ok("again: our font back after their Latin SetFont", fs:GetFont() == CYR and fs:GetText() == "Привіт")
fs:SetText("Hello")
fs:SetFont(LAT, 12, "")
ok("english: their font kept (off, held)", fs:GetFont() == LAT)
-- the addon's own hook, on after ours, sets its font (each time a size more) when it reads another: it nests with ours
local function Fights(uk)
    local f, sets = NewFS(), 0
    H.Watch(f, "mod")
    f:SetText(uk)
    hooksecurefunc(f, "SetFont", function(x)
        if x:GetFont() == LAT then return end
        sets = sets + 1
        if sets > 100 then error("no end", 0) end
        x:SetFont(LAT, 12 + sets, "")
    end)
    f:SetFont(LAT, 12, "")
    return f, sets
end
local p, sets = Fights("Привіт")
ok("ping-pong in one frame: gives up after MAX, no loop", GAVEUP[p] == true and p:GetFont() == LAT and sets < 20)
RunTimers()
ok("given up, still Ukrainian: ours a frame later", p:GetFont() == CYR)
p:SetFont(LAT, 90, "")
RunTimers()
ok("given up, a new font: ours a frame later too", p:GetFont() == CYR)
U.FontBack(p, { path = LAT, size = 12 })
ok("given up, off: the font it set last", BACKS[p] and BACKS[p].size == 90)
local give = U.BoxGiveUp
U.BoxGiveUp = function(f) give(f) f:SetText("Hello") end        -- as the real one: whole English
local eng = Fights("Привіт")
U.BoxGiveUp = give
local _, last = eng:GetFont()
U.FontBack(eng, { path = LAT, size = 12 })
ok("given up in English, off: the font it set last", last > 12 and BACKS[eng] and BACKS[eng].size == last)
local fit = NewFS()
H.Watch(fit, "mod")
fit:SetText("Привіт")
for i = 1, 40 do fit:SetFont(LAT, 60 - i, "") end
ok("a size that fits, 40 tried in one frame: never gives up", not GAVEUP[fit] and fit:GetFont() == CYR)
local sl, objects = NewFS(), 0
H.Watch(sl, "mod")
sl:SetText("Привіт")
local take0 = U.CyrOnLocked
U.CyrOnLocked = function(...) objects = objects + 1 return take0(...) end
for i = 1, 300 do NOW = NOW + 0.02 sl:SetFont(LAT, 8 + i, "") end
U.CyrOnLocked = take0
ok("a size slider: 300 frames, never gives up", not GAVEUP[sl] and sl:GetFont() == CYR)
ok("a size slider by hand: no font object asked for", objects == 0)
-- the font kept for off is the addon's newest one: also after one that needs none of ours
local nw = NewFS()
H.Watch(nw, "mod")
nw:SetText("Привіт")
nw:SetFont(LAT, 13, "")
nw:SetText("Hello")
nw:SetFont(LAT, 17, "")
U.FontBack(nw, { path = LAT, size = 12 })
ok("latest: a font set while the text was English", BACKS[nw] and BACKS[nw].size == 17)
local cy = NewFS()
H.Watch(cy, "mod")
cy:SetText("Привіт")
cy:SetFont(LAT, 13, "")
cy:SetFont(ARN, 14, "")
U.FontBack(cy, { path = LAT, size = 12 })
ok("latest: the addon's own Cyrillic file", BACKS[cy] and BACKS[cy].path == ARN and cy:GetFont() == ARN)
BACKS[cy] = nil
U.FontBack(cy, { path = LAT, size = 12 })
ok("latest: given back once, then forgotten", BACKS[cy] and BACKS[cy].size == 12)
local rb = NewFS()
H.Watch(rb, "mod")
rb:SetText("Привіт")
rb:SetFont(LAT, 13, "")
rb:SetFont(CYR, 13, "")
U.FontBack(rb, { path = LAT, size = 12 })
ok("latest: our own file read back is not the addon's", BACKS[rb] and BACKS[rb].path == LAT and BACKS[rb].size == 13)
-- the same font by hand every frame: one SetFont of ours, no take, no save
local sa, takes, take = NewFS(), 0, U.CyrOnLocked
H.Watch(sa, "mod")
sa.noObject = true
sa:SetText("Привіт")
U.CyrOnLocked = function(...) takes = takes + 1 return take(...) end
local saves, save = 0, U.SaveFont
U.SaveFont = function(...) saves = saves + 1 return save(...) end
for _ = 1, 20 do NOW = NOW + 0.02 sa:SetFont(LAT, 12, "") end
U.CyrOnLocked, U.SaveFont = take, save
ok("the same font every frame: by hand, no take, saved once", takes == 0 and saves == 1 and sa:GetFont() == CYR)
-- an addon's own hook that answers our SetFont with its file, inside our call
local an = NewFS()
an.noObject = true
hooksecurefunc(an, "SetFont", function(f)
    if f:GetFont() ~= LAT then f:SetFont(LAT, 12, "") end
end)
H.Watch(an, "mod")
an:SetText("Привіт")
an:SetFont(LAT, 12, "")
ok("their hook answers inside our call: ours by the shared SetFont", an:GetFont() == CYR and not GAVEUP[an])
local o = NewFS()
H.Watch(o, "mod")
o:SetText("Привіт")
for _ = 1, 12 do U.FontBack(o) U.CyrOnLocked(o) end
U.FontBack(o)
ok("off: UADD's own give-back is never fought, off/on never gives up", o:GetFont() == LAT and not GAVEUP[o])
local r = NewFS()
H.Watch(r, "mod")
r:SetText("Привіт")
for _ = 1, 6 do r:SetFont(LAT, 12, "") end
U.CyrOnLocked(r)                                    -- a module puts ours on again: its tries start anew
for _ = 1, 6 do r:SetFont(LAT, 12, "") end
ok("tries anew after a module's own take", not GAVEUP[r] and r:GetFont() == CYR)
local unk = NewFS()
H.Watch(unk, "mod")
unk:SetText("Привіт")
unk:SetFont("Interface\\AddOns\\X\\font.ttf", 12, "")
ok("a file the table does not know: ours", unk:GetFont() == CYR)
U.FontBack(unk, { path = LAT, size = 12 })
ok("and at off the addon's file goes back", BACKS[unk] and BACKS[unk].path == "Interface\\AddOns\\X\\font.ttf")

-- the wrap: our font took on it -> the font hook, one frame later; the addon's newest font kept for off
local w = NewFS()
U.CyrOnLocked(w)
RunTimers()
w:SetText("Привіт")
w:SetFont(LAT, 13, "")
ok("wrap: their later Latin SetFont gets ours again", w:GetFont() == CYR)
U.FontBack(w, { path = LAT, size = 12 })
ok("latest: off gives the addon's newest font, not the module's older record", BACKS[w] and BACKS[w].size == 13)
-- a font set between our take and the hook, one frame later
local gap = NewFS()
U.CyrOnLocked(gap)
gap:SetText("Ні")
gap:SetFont(LAT, 13, "")
RunTimers()
ok("look: a font set before the hook went on gets ours", gap:GetFont() == CYR)
local gb = NewFS()
U.CyrOnLocked(gb)
gb:SetText("Ні")
U.FontBack(gb)
RunTimers()
ok("look: ours given back in that frame is not fought", gb:GetFont() == LAT)
-- MED 3: a module that never heard of Glue compares its text at off (lesson 23): never swapped behind its back
local m, five = NewFS(), "П" .. U8(0x2BC) .. "ять"
U.CyrOnLocked(m)
m:SetText(five)
RunTimers()
m:SetText(five)
local same = m:GetText() == five
if same then m:SetText("Five") end
U.FontBack(m)
ok("off: a module comparing its own text gets its English back", same and m:GetText() == "Five")
-- the module's own font hook (OpenMap: "Cyrillic now" = the addon's choice, record forgotten) runs before ours
local om, rec = NewFS(), nil
U.CyrOnLocked(om)
hooksecurefunc(om, "SetFont", function(f)
    if f.guard then return end
    if U.IsCyrFont((f:GetFont())) then rec = "forgot" return end
    rec, f.guard = "kept", true
    f:SetFont(CYR, 12, "")
    f.guard = false
end)
RunTimers()
om:SetText("Привіт")
om:SetFont(LAT, 12, "")
ok("order: the module's own font hook first, its record kept", rec == "kept" and om:GetFont() == CYR)
-- a game tooltip's line: no hook of ours, no file by hand (lesson 18)
local tl = NewFS()
tl.GetParent = function() return { GetObjectType = function() return "GameTooltip" end } end
U.CyrOnLocked(tl)
RunTimers()
tl:SetText("Привіт")
tl:SetFont(LAT, 12, "")
ok("tip line: left to the game", tl:GetFont() == LAT)

-- U.TipFix: no font switch, a letter kept, not our file left
local t = NewFS()
ok("tip: look-alike", U.TipFix(t, "П" .. U8(0x2BC) .. "ять", "mod") == "П\226\128\153ять")
ok("tip: no switch, the letter kept", U.TipFix(t, U8(0x3A3) .. " сума", "mod") == U8(0x3A3) .. " сума")
local lat = NewFS(true)
lat:SetFont(LAT, 12, "")
ok("tip: not our file: as it came", U.TipFix(lat, "a" .. U8(0x2620), "mod") == "a" .. U8(0x2620))

-- U.MenuRow
local b = { fontString = NewFS() }
ok("menu: ours, CharFix'd", U.MenuRow(b, "Five", "П" .. U8(0x2BC) .. "ять") == b.fontString
    and b.fontString:GetText() == "П\226\128\153ять")
ok("menu: a letter we cannot draw -> English", U.MenuRow(b, "Han", U8(0x4E2D) .. " а") == nil
    and b.fontString:GetText() == "Han")
local nb = { fontString = NewFS() }
nb.fontString.noObject = true
ok("menu: no Cyrillic font -> English kept", U.MenuRow(nb, "Five", "П'ять") == nil and nb.fontString:GetText() == nil)
ok("menu: no word -> English", U.MenuRow(b, "Five", nil) == nil and b.fontString:GetText() == "Five")
local lo, lb = CreateFont("LatObj"), { fontString = NewFS() }
lo.file = LAT
lb.fontString:SetFontObject(lo)
ok("menu: English kept -> its own font back", U.MenuRow(lb, "Han", U8(0x4E2D) .. " а") == nil
    and lb.fontString:GetText() == "Han" and BACKS[lb.fontString] and BACKS[lb.fontString].path == LAT)
local bad = U.MenuDrawer("mod", function() error("odd") end, "Five", "П'ять")
local f0 = FAULTS
bad(b)
ok("menu: an error counts", FAULTS == f0 + 1)
return out
"""


def read(name):
    if name == "<stubs>":
        return STUBS
    return tcf.read(name)


def run(srcs):
    L = tcf.lua51().LuaRuntime(unpack_returned_tuples=True, encoding="utf-8")
    L.execute(tcf.WORLD)
    load = L.eval("function(s, n) return assert(loadstring(s, n)) end")
    try:
        for name in FILES:
            load(srcs[name], "@UADD/" + name)()
        out = load(CASES, "@cases")()
    except Exception as e:  # noqa: BLE001 - a thrown case is a failed case
        return [("threw: %s" % e, False)]
    return [(str(out[i][1]), bool(out[i][2])) for i in range(1, len(out) + 1)]


@unittest.skipIf(tcf.lua51() is None, "lupa (Lua 5.1) is not installed")
class Hooks(unittest.TestCase):
    def test_cases(self):
        res = run({n: read(n) for n in FILES})
        self.assertEqual([n for n, good in res if not good], [])

    def test_mutants(self):
        alive = []
        for name, (f, old, new) in MUTANTS.items():
            srcs = {n: read(n) for n in FILES}
            self.assertTrue(old in srcs[f], "mutant %s: its cut is not in %s" % (name, f))
            srcs[f] = srcs[f].replace(old, new, 1)
            if not [c for c, good in run(srcs) if not good]:
                alive.append(name)
        self.assertEqual(alive, [], "every case still passes without them")

    def test_lines(self):
        for n in ("Hooks.lua", "CharFix.lua", "Lines.lua"):
            self.assertLessEqual(read(n).count("\n"), 300, n)

    def test_lines_use_tipfix(self):
        self.assertIn("U.TipFix(fs, uk, o.missed)", read("Lines.lua"))


if __name__ == "__main__":
    unittest.main()
