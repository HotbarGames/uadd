"""UADD/CharFix.lua through UADD/Glue.lua (lesson 76): a character the drawn file lacks never turns a whole text
English and never draws a box. In a real Lua 5.1 VM (lupa) with the real glyph table (UADD/GlyphHave.lua) and a
small stand-in of the client's FontStrings and font objects:
  (a) a look-alike in the same file (ʼ -> ’, − -> -, Ѐ -> Е); (b) another of our files for that text only (Σ: ARIALN),
  its own object back with the next text; with UADD Sans (our own file) in the list, ✓ ☠ ■ ≥ ★ switch the line to
  it; (c) only that character dropped (☠ when no file of ours has it); a real error: the text as it was.
The gate (CharFix.Need) agrees with the table for U+0080-U+2FFF. Each mutant cuts one part and wants a case to fail.
Alone: python3 -m unittest tools.test_char_fix
"""
import os
import unittest

HERE = os.path.dirname(os.path.abspath(__file__))
CORE = os.path.join(HERE, "..", "UADD")
FILES = ["GlyphHave.lua", "CharFix.lua", "Glue.lua"]

WORLD = r"""
CYR, ARN, LAT = "Fonts\\FRIZQT___CYR.TTF", "Fonts\\ARIALN.TTF", "Fonts\\FRIZQT__.TTF"
OURS = "Interface\\AddOns\\UADD\\fonts\\UADDSans.ttf"
UADD = {}
local U = UADD
FAULTS = 0
local OBJ = { __index = {
    GetFont = function(o) return o.file, o.size, o.flags end,
    GetName = function(o) return o.name end,
    SetFont = function(o, p, s, f) o.file, o.size, o.flags = p, s, f end,
    CopyFontObject = function(o, b) o.file, o.size, o.flags, o.color = b.file, b.size, b.flags, b.color end,
} }
function CreateFont(name)
    local o = setmetatable({ name = name, size = 12, flags = "" }, OBJ)
    _G[name] = o
    return o
end
local base = CreateFont("UADD_CyrFont1")
base.file, base.size = CYR, 14
BASE = base
local FS = {}
FS.__index = FS
function FS:SetText(t) self.text = t end
function FS:GetText() return self.text end
function FS:SetFont(p, s, f) self.path, self.size, self.flags, self.hand = p, s, f or "", true end
function FS:SetFontObject(o)
    self.obj = o
    if not self.hand then self.path, self.size, self.flags = o.file, o.size, o.flags end
end
function FS:GetFont() return self.path, self.size, self.flags end
function FS:GetFontObject() return self.obj end
function FS:GetTextColor() return 1, 0.8, 0, 1 end
function FS:SetTextColor(...) self.color = { ... } end
function NewFS(hand)
    local fs = setmetatable({}, FS)
    if hand then fs:SetFont(CYR, 12, "") else fs:SetFontObject(base) end
    return fs
end
function hooksecurefunc(t, name, fn)
    local old = t[name]
    rawset(t, name, function(self, ...) local r = old(self, ...) fn(self, ...) return r end)
end
local function Low(p) return type(p) == "string" and p:gsub("/", "\\"):lower() or nil end
function U.IsCyrFont(p) return Low(p) == Low(CYR) or Low(p) == Low(ARN) end
function U.Locked() return false end
function U.Plain(v) return type(v) == "string" and v or nil end
function U.DB() UADD_DB = UADD_DB or {} return UADD_DB end
function U.ReportError() end
function U.Fault() FAULTS = FAULTS + 1 end
function U.FontObjectOK(fs, o) return type(o) == "table" and o ~= fs and type(o.name) == "string" and _G[o.name] == o end
function U.SetFontObject(fs, o) if not U.FontObjectOK(fs, o) then return false end fs:SetFontObject(o) return true end
local ours = {}
function U.MarkOurObject(o) ours[o] = true end
function U.OurObject(o) return o ~= nil and ours[o] == true end
function U.KeepFont(o, p, s, f) o:SetFont(p, s, f) return true end   -- the real one: flow_font_sweep.py
function U.KeptFont(o) return U.IsCyrFont((o:GetFont())) end
U.CYR_FONTS = { CYR, ARN }
"""

CASES = r"""
local U, CF, G = UADD, UADD.CharFix, UADD.Glue
local out = {}
local function ok(name, cond) out[#out + 1] = { name, cond and true or false } end
local function U8(cp)
    if cp < 0x80 then return string.char(cp) end
    if cp < 0x800 then return string.char(192 + math.floor(cp / 64), 128 + cp % 64) end
    return string.char(224 + math.floor(cp / 4096), 128 + math.floor(cp / 64) % 64, 128 + cp % 64)
end
local function Rec(cp) local h = UADD_DB and UADD_DB.health return h and h.charfix and h.charfix[("U+%04X"):format(cp)] end

-- the gate: cheap no for ASCII and plain Ukrainian; yes for every character either file lacks
ok("gate ascii", not CF.Need("Level 14 |cffffffffDone|r"))
ok("gate ukrainian", not CF.Need("Привіт, ґанок! Їжак і єнот. Все"))
local bad = {}
for cp = 0x80, 0x2FFF do
    for _, f in ipairs({ CYR, ARN }) do
        if UADD.GlyphHas(f, cp) == false and not CF.Need("ab" .. U8(cp) .. "cd") then bad[#bad + 1] = cp end
    end
end
ok("gate agrees with the table (" .. #bad .. " missed)", #bad == 0)

-- (a) a look-alike in the same file
local s, alt, uses = CF.Fix("П" .. U8(0x2BC) .. "ять", CYR)
ok("a: modifier apostrophe -> right quote", s == "П\226\128\153ять" and not alt and uses[1][2] == "same")
ok("a: minus -> hyphen", CF.Fix("Шкода " .. U8(0x2212) .. "5", CYR) == "Шкода -5")
ok("a: box line -> hyphen", CF.Fix(U8(0x2500) .. U8(0x2500) .. " Зал", CYR) == "-- Зал")
ok("a: Cyrillic E with grave -> Е", CF.Fix(U8(0x400) .. "ліна", CYR) == "Еліна")
ok("a: nothing in a file that draws it", CF.Fix("П" .. U8(0x2212) .. "5", ARN) == "П" .. U8(0x2212) .. "5")
-- (b) another of our files for the whole text
s, alt, uses = CF.Fix(U8(0x3A3) .. " сума", CYR)
ok("b: sigma -> ARIALN, text kept", s == U8(0x3A3) .. " сума" and alt == ARN and uses[1][2] == "font")
-- (c) dropped: no file of ours draws it; the rest switches when it can
s, alt = CF.Fix(U8(0x2620) .. " Смерть", CYR)
ok("c: skull dropped", s == " Смерть" and not alt)
s, alt = CF.Fix(U8(0x3A3) .. U8(0x2620) .. " ок", CYR)
ok("c+b: skull dropped, sigma by ARIALN", s == U8(0x3A3) .. " ок" and alt == ARN)
s, alt, uses = CF.Fix(U8(0x3A3) .. " сума", CYR, true)
ok("c: no switch allowed: a letter is never dropped, text kept", s == U8(0x3A3) .. " сума" and not alt
    and uses[1][2] == "keep")
ok("unknown file: left alone", CF.Fix(U8(0x2620) .. "x", "Fonts\\NONE.TTF") == U8(0x2620) .. "x")
ok("drawable: Korean no", not G.Drawable(U8(0xD55C) .. U8(0xAE00)))
ok("drawable: a mark dropped, a switch, a look-alike: yes", G.Drawable(U8(0x2620) .. " Ура") and G.Drawable(U8(0x3A3))
    and G.Drawable("П" .. U8(0x2BC) .. "ять"))

-- through Glue on a text drawn in our file
local fs = NewFS()
G.Watch(fs, "mod")
fs:SetText("П" .. U8(0x2BC) .. "ять")
ok("glue a: shown with a right quote", fs:GetText() == "П\226\128\153ять")
ok("glue a: saved once", Rec(0x2BC) and Rec(0x2BC).how == "same" and Rec(0x2BC).mod == "mod" and Rec(0x2BC).n == 1)
fs:SetText(U8(0x3A3) .. " сума")
ok("glue b: ARIALN on that text, text whole", fs:GetFont() == ARN and fs:GetText() == U8(0x3A3) .. " сума"
    and fs:GetFontObject() ~= BASE and U.OurObject(fs:GetFontObject()) and fs.color and fs.color[2] == 0.8)
ok("glue b: saved", Rec(0x3A3) and Rec(0x3A3).how == "font")
fs:SetText("Привіт")
ok("glue b: its own object back with the next text", fs:GetFontObject() == BASE and fs:GetFont() == CYR)
local u = NewFS()
G.Watch(u, "mod")
u:SetText(U8(0x3A3) .. " сума")
u:SetFont(LAT, 12, "")                   -- the addon's Latin file: the file no longer ours
ok("glue b: not ours any more -> its own object back too", u:GetFontObject() == BASE)
local hand = NewFS(true)                 -- a file set by hand stays over any object: no switch, sigma dropped
G.Watch(hand, "mod")
hand:SetText(U8(0x3A3) .. " сума")
ok("glue b refused -> the letter kept", hand:GetText() == U8(0x3A3) .. " сума" and hand:GetFont() == CYR)
fs:SetText(U8(0x2620) .. " Смерть")
ok("glue c: only the skull dropped", fs:GetText() == " Смерть" and Rec(0x2620) and Rec(0x2620).how == "drop")
local lat = setmetatable({}, getmetatable(fs))
lat:SetFont(LAT, 12, "")
G.Watch(lat, "mod")
lat:SetText("a" .. U8(0x2620))
ok("not our file: left as is", lat:GetText() == "a" .. U8(0x2620))
-- a real error: the text as the addon set it, the fault counted
local real = UADD.GlyphHas
UADD.GlyphHas = function() error("odd") end
local f0 = FAULTS
fs:SetText(U8(0x3A9) .. " слово")
UADD.GlyphHas = real
ok("error: the text as it was, fault counted", fs:GetText() == U8(0x3A9) .. " слово" and FAULTS == f0 + 1)
-- (b) with our own file (UADD Sans: Cyrillic and symbols): the marks no client file draws are kept, the line switches
U.CYR_FONTS = { CYR, ARN, OURS }
local line = "Готово " .. U8(0x2713) .. " " .. U8(0x2192) .. " далі " .. U8(0x2620) .. " " .. U8(0x25A0)
local arrowed = line:gsub(U8(0x2192), "->")      -- → has a look-alike in the file itself: (a) comes first
s, alt, uses = CF.Fix(line, CYR)
ok("ours: check, skull, square kept, UADD Sans draws the line", s == arrowed and alt == OURS and #uses == 4
    and uses[1][2] == "same" and uses[2][2] == "font" and uses[4][2] == "font")
s, alt = CF.Fix(U8(0x2265) .. " 60 " .. U8(0x2605) .. " Рівень", ARN)
ok("ours: from ARIALN too (≥ ★)", alt == OURS)
s, alt, uses = CF.Fix("П" .. U8(0x2BC) .. "ять " .. U8(0x2713), CYR)
ok("ours: a look-alike still first, then the switch", alt == OURS and uses[1][2] == "same"
    and s == "П\226\128\153ять " .. U8(0x2713))
U.CYR_FONTS = nil
s, alt = CF.Fix(line, CYR)
ok("ours: in CharFix's own list too", s == arrowed and alt == OURS)
U.CYR_FONTS = { CYR, ARN }
-- the store: 50 keys, then a count
for cp = 0x2600, 0x2640 do CF.Note({ { cp, "drop", U8(cp) } }, "mod", CYR) end
local n = 0
for _ in pairs(UADD_DB.health.charfix) do n = n + 1 end
ok("store capped at 50, then counted", n == 50 and (UADD_DB.health.charfixMore or 0) > 0)
return out
"""

MUTANTS = {
    "look": ("CharFix.lua", '[0x02BC] = { "\\226\\128\\153", "\'" },', ""),      # a mapping cut
    "switch": ("Glue.lua", "rec = CF.Alt(fs, alt)", "rec = nil"),                   # the font switch cut
    "keepfont": ("Glue.lua", "U.CharFix.Unalt(fs, rec)", "local _ = rec"),          # its own object never back
    "notours": ("Glue.lua", "            Unalt(fs, g.alt)                                    -- then its own", "--"),
    "drop": ("CharFix.lua", 't = Put(t, c, "")\n            uses', "uses"),        # (c) cut
    "gate": ("CharFix.lua", ' or t:find("\\208[\\128\\141]")', ""),                # Ѐ Ѝ not seen
    "cap": ("CharFix.lua", "if n >= MAX then", "if false then"),
    # UADD Sans: not in the glyph table (the marks drop again), or not in CharFix's own list
    "oursfile": ("GlyphHave.lua", '["interface\\\\addons\\\\uadd\\\\fonts\\\\uaddsans.ttf"]', '["x"]'),
    "ourslist": ("CharFix.lua", ', "Interface\\\\AddOns\\\\UADD\\\\fonts\\\\UADDSans.ttf" }', " }"),
}


def lua51():
    try:
        from lupa import lua51 as lupa
    except ImportError:
        return None
    return lupa


def read(name):
    with open(os.path.join(CORE, name), encoding="utf-8") as f:
        return f.read()


def run(srcs):
    """[(case, ok)]; a Lua error is one failed case."""
    L = lua51().LuaRuntime(unpack_returned_tuples=True, encoding="utf-8")
    L.execute(WORLD)
    load = L.eval("function(s, n) return assert(loadstring(s, n)) end")
    try:
        for name in FILES:
            load(srcs[name], "@UADD/" + name)()
        out = load(CASES, "@cases")()
    except Exception as e:  # noqa: BLE001 - a thrown case is a failed case
        return [("threw: %s" % e, False)]
    return [(str(out[i][1]), bool(out[i][2])) for i in range(1, len(out) + 1)]


@unittest.skipIf(lua51() is None, "lupa (Lua 5.1) is not installed")
class CharFix(unittest.TestCase):
    def test_cases(self):
        bad = [name for name, good in run({n: read(n) for n in FILES}) if not good]
        self.assertEqual(bad, [])

    def test_mutants(self):
        for name, (f, old, new) in MUTANTS.items():
            srcs = {n: read(n) for n in FILES}
            self.assertIn(old, srcs[f], name)
            srcs[f] = srcs[f].replace(old, new, 1)
            bad = [c for c, good in run(srcs) if not good]
            self.assertTrue(bad, "mutant %s: every case still passes" % name)

    def test_lines(self):
        for n in ("CharFix.lua", "Glue.lua"):
            self.assertLessEqual(read(n).count("\n"), 300, n)


class Print(unittest.TestCase):
    def test_quiet(self):
        import contextlib
        import io
        import sys
        sys.path.insert(0, HERE)
        import health_boxes
        saved = [{"UADD_DB": {"health": {"charfixMore": 2, "charfix": {
            "U+02BC": {"how": "same", "n": 3, "mod": "dj", "at": 1764800000},
            "U+03A3": {"how": "font", "n": 1, "font": "Fonts\\ARIALN.TTF"}, "bad": {"n": 9}}}}}]
        buf = io.StringIO()
        with contextlib.redirect_stdout(buf):
            n = health_boxes.char_fixes(saved)
        out = buf.getvalue()
        self.assertEqual(n, 3)
        self.assertNotIn("!!!", out)
        self.assertIn("U+02BC: a look-alike, module dj, 3 times", out)
        self.assertIn("U+03A3: another of our fonts (Fonts\\ARIALN.TTF)", out)
        self.assertIn("2 more", out)
        with contextlib.redirect_stdout(io.StringIO()) as quiet:
            self.assertEqual(health_boxes.char_fixes([{"UADD_DB": {"health": {}}}]), 0)
        self.assertEqual(quiet.getvalue(), "")


if __name__ == "__main__":
    unittest.main()
