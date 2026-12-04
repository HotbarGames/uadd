"""The client's glyph table in the harness: the probe (UADD/Glyphs.lua) runs after login without errors, saves the
right shape into a new record and swaps it in only when complete, waits out combat, runs once per version, build and
character set, keeps its error and gives up after three tries; and with a table the harness measures text by it
(tools/harness/wow_glyphs.lua). UADD/GlyphHave.lua answers in Lua as glyph_table.has does, and the lists kept twice
(Python and Lua) stay the same (Sync). The importer: tools/test_client_glyphs.py; the font rule: test_font_chars.py.

python3 -m unittest tools.test_client_glyphs_harness
"""
import os
import re
import sys
import unittest

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.path.insert(0, os.path.join(HERE, "harness"))
import font_chars  # noqa: E402
import glyph_table  # noqa: E402
from test_client_glyphs import CYR, EnvTable, fake_table, files_table  # noqa: E402


def client():
    try:
        import loader
        import session
    except ImportError as e:
        raise unittest.SkipTest("NOT CHECKED: harness not available (%s)" % e)
    c = loader.Client([loader.Addon("UADD", os.path.join(session.REPO, "UADD"), session.FLAVOR)], None, "enUS")
    c.start()
    return c


def glyphs(c, field="glyphs"):
    return c.lua.eval("UADD_DB and UADD_DB.health and UADD_DB.health.%s" % field)


def relogin(c, wait):
    c.lua.execute("HARNESS.fire('PLAYER_LOGIN'); HARNESS.pump(600, function() return %s end, 0.05)" % wait)


class Harness(unittest.TestCase):
    def test_probe_runs_once_saves_the_shape_and_waits_out_combat(self):
        with EnvTable(None):                                       # no table: the harness's 6 per byte
            c = client()
            c.lua.execute("HARNESS.GlyphTable()")                  # read now, inside (it is read once)
        # combat at the start: nothing measured until it ends
        c.lua.execute("HARNESS.combat = true; HARNESS.pump(400, function() return false end, 0.05)")
        self.assertIsNone(glyphs(c))
        self.assertIsNone(glyphs(c, "glyphsNext"))
        c.lua.execute("HARNESS.combat = false; HARNESS.fire('PLAYER_REGEN_ENABLED')")
        c.lua.execute("HARNESS.pump(400, function() local h = UADD_DB.health "
                      "return h ~= nil and h.glyphsNext ~= nil end, 0.05)")
        g = glyphs(c, "glyphsNext")
        self.assertIsNotNone(g, "no record after the fight")
        self.assertFalse(g["done"], "all in one frame: the budget did not spread the work")
        self.assertIsNone(glyphs(c), "an unfinished record took the complete one's place")
        # a fight in the middle: it stops, then goes on
        c.lua.execute("HARNESS.combat = true; HARNESS.pump(100, function() return false end, 0.05)")
        self.assertFalse(glyphs(c, "glyphsNext")["done"])
        self.assertIsNone(glyphs(c))
        c.lua.execute("HARNESS.combat = false; HARNESS.fire('PLAYER_REGEN_ENABLED')")
        c.lua.execute("HARNESS.pump(400, function() local g = UADD_DB.health.glyphs return g ~= nil and g.done end, 0.05)")
        g = glyphs(c)
        self.assertTrue(g["done"])
        self.assertIsNone(glyphs(c, "glyphsNext"))
        self.assertIsNone(g["tries"])
        self.assertEqual((g["version"], g["build"], g["client"], g["size"], g["size2"]),
                         (c.lua.eval("UADD.version"), 16001, "69913", 20, 31))
        self.assertRegex(g["points"], r"^\d+:\d+$")
        self.assertEqual(int(g["points"].split(":")[0]), g["count"])
        fonts = {k: dict(g["fonts"][k].items()) for k in g["fonts"]}
        self.assertEqual(sorted(fonts), sorted(glyph_table.FILE_FONTS))
        self.assertIn("ok", fonts.pop(glyph_table.CLASSICUA))    # ClassicUA's file: the harness may lack it
        for name, f in fonts.items():
            self.assertTrue(f["ok"], name)
            self.assertEqual(f["box"], "18.00", name)            # the harness: 6 per byte, a private-use char is 3
            self.assertEqual(len(f["w"].split()), g["count"], name)
            self.assertIn("1078:12.00", f["w"].split(), name)     # ж: 2 bytes
            self.assertIn(str(0x2014), f["boxes"].split(), name)  # 3 bytes: box-wide at both sizes here
            self.assertEqual(f["tie"], "", name)
        self.assertEqual(list(c.errors()), [])
        table = glyph_table.normalize(dict({k: g[k] for k in g if k != "fonts"}, fonts=fonts))
        self.assertEqual(glyph_table.cyr_font(table), CYR)        # the saved shape imports
        # once per version: a new login does not measure again; a new version does
        c.lua.execute("UADD_DB.health.glyphs.at = -1; HARNESS.fire('PLAYER_LOGIN'); "
                      "HARNESS.pump(300, function() return false end, 0.05)")
        self.assertEqual(glyphs(c)["at"], -1)
        c.lua.execute("UADD_DB.health.glyphs.version = '0'; HARNESS.fire('PLAYER_LOGIN'); "
                      "HARNESS.pump(600, function() return UADD_DB.health.glyphs.at ~= -1 "
                      "and UADD_DB.health.glyphs.done end, 0.05)")
        self.assertTrue(glyphs(c)["done"])
        self.assertNotEqual(glyphs(c)["at"], -1)
        # a new character set or client build measures again
        for field, value in (("points", "'0:0'"), ("client", "'1'")):
            c.lua.execute("UADD_DB.health.glyphs.%s = %s; UADD_DB.health.glyphs.at = -1" % (field, value))
            relogin(c, "UADD_DB.health.glyphs.at ~= -1")
            g = glyphs(c)
            self.assertTrue(g["done"], field)
            self.assertEqual((g["points"].split(":")[0], g["client"]), (str(g["count"]), "69913"), field)
        self.assertEqual(list(c.errors()), [])

    def test_a_failing_probe_keeps_the_old_table_and_gives_up_after_three_tries(self):
        c = client()
        c.lua.execute("HARNESS.pump(600, function() local g = UADD_DB.health and UADD_DB.health.glyphs "
                      "return g ~= nil and g.done end, 0.05)")
        self.assertTrue(glyphs(c)["done"])
        # the width method fails: each try saves its error; the old complete record stays
        c.lua.execute("UADD_DB.health.glyphs.version = '0'; HARNESS.__w = HARNESS.Widget.GetUnboundedStringWidth; "
                      "HARNESS.Widget.GetUnboundedStringWidth = nil")
        for n in (1, 2, 3, 3):
            c.lua.execute("HARNESS.fire('PLAYER_LOGIN'); HARNESS.pump(400, function() return false end, 0.05)")
            nxt = glyphs(c, "glyphsNext")
            self.assertIsNotNone(nxt, "try %d: no try record" % n)
            self.assertEqual(nxt["tries"], n)
            self.assertFalse(nxt["done"])
            self.assertTrue(nxt["err"], "try %d: no error saved" % n)
            self.assertEqual((glyphs(c)["version"], glyphs(c)["done"]), ("0", True))
        # the method back and a new version: it measures and swaps
        c.lua.execute("HARNESS.Widget.GetUnboundedStringWidth = HARNESS.__w; UADD.version = UADD.version .. 'x'")
        relogin(c, "UADD_DB.health.glyphs.version ~= '0' and UADD_DB.health.glyphs.done")
        self.assertEqual(glyphs(c)["version"], c.lua.eval("UADD.version"))
        self.assertIsNone(glyphs(c, "glyphsNext"))

    def test_widths_follow_what_the_text_draws(self):
        # Ukrainian on a hand-set Latin file: boxes; on a family (its Cyrillic member): the Cyrillic file's widths;
        # a file the table lacks: 6 per byte.
        table = {"size": 20, "fonts": {
            CYR: {"ok": True, "box": 10.0, "widths": {"65": 12.0, "1078": 13.0}, "boxes": [], "unsure": []},
            "fonts\\frizqt__.ttf": {"ok": True, "box": 8.0, "widths": {"65": 12.0, "1078": 8.0}, "boxes": [],
                                    "verify": [1078], "unsure": []}}}
        with EnvTable(table):
            c = client()
            w = c.lua.eval("""(function()
                local f = CreateFrame("Frame")
                local zh = "\\208\\182"
                local hand = f:CreateFontString() hand:SetFont("Fonts\\\\FRIZQT__.TTF", 20) hand:SetText("A" .. zh .. zh)
                local o = CreateFont("UADDTestGlyphFamily") o:SetFont("Fonts\\\\FRIZQT__.TTF", 20)
                rawset(o, "__cyrMember", true)
                local fam = f:CreateFontString() fam:SetFontObject(o) fam:SetText("A" .. zh .. zh)
                local other = f:CreateFontString() other:SetFont("Fonts\\\\MORPHEUS.TTF", 20) other:SetText("A" .. zh)
                if not other:GetFont() then other.__font = { "Fonts\\\\MORPHEUS.TTF", 20 } end
                return ("%g %g %g"):format(hand:GetStringWidth(), fam:GetStringWidth(), other:GetStringWidth())
            end)()""")
        self.assertEqual(str(w).split(), ["28", "38", "18"])

    def test_harness_widths_come_from_the_table(self):
        with EnvTable(fake_table()):
            c = client()
            w = c.lua.eval("""(function()
                local f = CreateFrame("Frame") local fs = f:CreateFontString()
                fs:SetFont("Fonts\\\\FRIZQT___CYR.TTF", 10) fs:SetText("A|cffff0000B|r")
                local a = fs:GetStringWidth()
                fs:SetText("AB\\nA") local b = fs:GetStringWidth()
                fs:SetText("\\226\\128\\148") local box = fs:GetStringWidth()
                fs:SetWidth(3) local wrap = fs:IsTruncated()
                fs:SetWordWrap(false) local cut = fs:IsTruncated()
                fs:SetWidth(50) local fits = fs:IsTruncated()
                return ("%g %g %g "):format(a, b, box) .. tostring(wrap) .. " " .. tostring(cut) .. " " .. tostring(fits)
            end)()""")
        self.assertEqual(str(w).split(), ["11.5", "11.5", "5", "false", "true", "false"])

    def test_no_table_keeps_six_per_byte(self):
        with EnvTable(None):
            c = client()
            w = c.lua.eval('(function() local fs = CreateFrame("Frame"):CreateFontString() fs:SetText("Ab") '
                           'fs:SetWidth(1) fs:SetWordWrap(false) return fs:GetStringWidth() .. " " .. '
                           'tostring(fs:IsTruncated()) end)()')
        self.assertEqual(str(w).split(), ["12", "false"])

    def test_glyph_has_in_lua(self):
        try:
            from lupa import lua51
        except ImportError:
            self.skipTest("NOT CHECKED: lupa (Lua 5.1) is not installed")
        t = files_table()
        lua = lua51.LuaRuntime(unpack_returned_tuples=True)
        lua.execute("UADD = {}")
        lua.execute(font_chars.have_lua(t))
        has = lua.eval("UADD.GlyphHas")
        for font in glyph_table.FILE_FONTS:
            for cp in (0x09, 0x1F, 0x20, 0x41, 0x7E, 0x7F, 0xB7, 0x400, 0x401, 0x40C, 0x40D, 0x416, 0x44F, 0x450,
                       0x2013, 0x2014, 0x2022, 0x10000):
                self.assertEqual(has(font.replace("\\", "/"), cp), glyph_table.has(font, cp, t), (font, hex(cp)))
        self.assertIsNone(has(None, 0x41))
        self.assertIsNone(has(CYR, "A"))
        self.assertIsNone(has("Fonts\\MORPHEUS.TTF", 0x41))


class Sync(unittest.TestCase):
    """The lists kept twice, in Python and in Lua, stay the same."""
    def read(self, rel):
        with open(os.path.join(glyph_table.REPO, rel), encoding="utf-8") as f:
            return f.read()

    def lua_list(self, rel, name):
        m = re.search(r"local %s = \{([^}]*)\}" % name, self.read(rel))
        return tuple(s.replace("\\\\", "\\") for s in re.findall(r'"([^"]*)"', m.group(1)))

    def test_candidates_match_font_lua(self):
        self.assertEqual(self.lua_list("UADD/Font.lua", "CANDIDATES"), glyph_table.CANDIDATES)
        friz = re.search(r'local FRIZ = "([^"]*)"', self.read("UADD/BoxGuard.lua")).group(1).replace("\\\\", "\\")
        self.assertEqual((friz, glyph_table.FRIZ), (glyph_table.FRIZ, friz))
        self.assertEqual(self.lua_list("UADD/Glyphs.lua", "FILES"), glyph_table.FILE_FONTS,
                         "UADD/Glyphs.lua FILES: Font.lua CANDIDATES in order, BoxGuard.lua FRIZ, ClassicUA's file")
        self.assertEqual([p.lower() for p in self.lua_list("tools/harness/wow_glyphs.lua", "CYR_FILES")],
                         [p.lower() for p in glyph_table.CANDIDATES])
        self.assertEqual(set(glyph_table.COPIES), {glyph_table.key(f) for f in glyph_table.FILE_FONTS})

    def test_measured_matches_glyphs_lua(self):
        src = self.read("UADD/Glyphs.lua")
        pairs = {(int(a, 16), int(b or a, 16)) for a, b in re.findall(r"Add\((0x[0-9A-F]+)(?:, (0x[0-9A-F]+))?\)", src)}
        marks = re.search(r"local MARKS = \{([^}]*)\}", src).group(1)
        pairs |= {(int(x, 16), int(x, 16)) for x in re.findall(r"0x[0-9A-F]+", marks)}
        self.assertEqual(pairs, {(a, b) for a, b in glyph_table.MEASURED}, "UADD/Glyphs.lua Points() and MARKS "
                         "must measure what tools/glyph_table.py MEASURED says")
        self.assertIn("RUN = ", src)
        self.assertIn("RUN_EPS", self.read("tools/glyph_record.py"))

    def test_glyph_chars_is_current(self):
        self.assertEqual(self.read("UADD/GlyphChars.lua"), font_chars.chars_lua(),
                         "run python3 tools/glyph_table.py --write-chars")

    def test_both_files_load(self):
        toc = self.read("UADD/UADD.toc").split()
        self.assertLess(toc.index("GlyphChars.lua"), toc.index("Glyphs.lua"))
        self.assertLess(toc.index("Font.lua"), toc.index("Glyphs.lua"))
        if "GlyphHave.lua" in toc:
            self.assertLess(toc.index("Font.lua"), toc.index("GlyphHave.lua"))


if __name__ == "__main__":
    unittest.main()
