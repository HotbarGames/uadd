"""The client's glyph table: the probe in the game (UADD/Glyphs.lua), its import (tools/glyph_table.py), and its use
by the font rule (tools/font_chars.py) and the harness's text widths (tools/harness/wow_widgets.lua).

RealClient: once the table is recorded, the hand list in font_chars.py must allow no character the client draws
as a box in UADD's Cyrillic file; with no table yet it says NOT CHECKED and where it looked (lesson 63).
SelfTest: the importer and the font rule on fake records (the table only tightens the hand list; a "box" verdict
never drops a Ukrainian letter). Sync: the lists kept twice agree. The probe and widths in the harness:
tools/test_client_glyphs_harness.py.

python3 -m unittest tools.test_client_glyphs
"""
import json
import os
import re
import sys
import tempfile
import unittest

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.dirname(HERE)
HARNESS = os.path.join(HERE, "harness")
sys.path.insert(0, HERE)
sys.path.insert(0, HARNESS)
import font_chars  # noqa: E402
import glyph_table  # noqa: E402

CYR = "fonts\\frizqt___cyr.ttf"
DONE = r'''UADD_DB = { ["health"] = { ["glyphs"] = { ["version"] = "1.4.0", ["build"] = 16001, ["at"] = 5,
  ["size"] = 20, ["size2"] = 31, ["done"] = true, ["count"] = 7, ["fonts"] = {
  ["Fonts\\FRIZQT___CYR.TTF"] = { ["ok"] = true, ["box"] = "10.00", ["box2"] = "15.50",
    ["w"] = "65:12.00 66:11.00 1078:13.00 8211:9.00 8212:10.00 8226:10.00 8230:10.00",
    ["boxes"] = "8212", ["unsure"] = "8226 8230", ["tie"] = "" },
  ["Fonts\\ARIALN.TTF"] = { ["ok"] = false } } } } }
'''
UNDONE = r'''UADD_DB = { ["health"] = { ["glyphs"] = { ["version"] = "1.4.0", ["at"] = 9, ["done"] = false,
  ["fonts"] = {} } } }
'''


def write(d, name, text):
    p = os.path.join(d, name)
    with open(p, "w", encoding="utf-8") as f:
        f.write(text)
    return p


class EnvTable:
    """UADD_GLYPHS_JSON pointed at `table` (written to a temporary file) while inside."""
    def __init__(self, table):
        self.table = table

    def __enter__(self):
        self.dir = tempfile.TemporaryDirectory()
        self.path = os.path.join(self.dir.name, "client_glyphs.json")
        if self.table is not None:
            with open(self.path, "w", encoding="utf-8") as f:
                json.dump(self.table, f)
        self.old = os.environ.get("UADD_GLYPHS_JSON")
        os.environ["UADD_GLYPHS_JSON"] = self.path
        return self

    def __exit__(self, *exc):
        if self.old is None:
            os.environ.pop("UADD_GLYPHS_JSON", None)
        else:
            os.environ["UADD_GLYPHS_JSON"] = self.old
        self.dir.cleanup()


def fake_table():
    with tempfile.TemporaryDirectory() as d:
        return glyph_table.normalize(glyph_table.latest([write(d, "a.lua", DONE)]))


def problems(rule_fn, table):
    """What is wrong with the rule `rule_fn(table)` gives: anything outside the hand list (the table may only
    tighten), a protected letter left out, or a proven non-protected box left in."""
    rule = {cp for a, b in rule_fn(table) for cp in range(a, b + 1)}
    hand = font_chars._hand_points()
    out = ["U+%04X added" % cp for cp in sorted(rule - hand)]
    out += ["U+%04X protected, dropped" % cp for cp in sorted(hand - rule) if glyph_table.protected(cp)]
    out += ["U+%04X a box, kept" % cp for cp in sorted(rule & glyph_table.box_set(table, glyph_table.cyr_font(table)))]
    return out


class RealClient(unittest.TestCase):
    def test_hand_list_allows_no_client_box(self):
        table = glyph_table.load()
        if table is None:
            self.skipTest("NOT CHECKED: no client glyph table at %s (UADD/Glyphs.lua records it in the game; "
                          "import with python3 tools/glyph_table.py)" % glyph_table.path())
        bad = glyph_table.hand_boxes(table)
        self.assertEqual(bad, [], "the hand list in tools/font_chars.py allows what the client draws as a box: "
                         + ", ".join("U+%04X" % cp for cp in bad))


class SelfTest(unittest.TestCase):
    def test_importer_takes_the_newest_complete_record(self):
        with tempfile.TemporaryDirectory() as d:
            files = [write(d, "a.lua", DONE), write(d, "b.lua", UNDONE), write(d, "c.lua", "not lua {")]
            self.assertEqual(len(glyph_table.records([("f", p) for p in files])), 2)
            rec = glyph_table.latest(files)
        self.assertEqual(rec["at"], 5)                  # the newer one is not done: ignored
        table = glyph_table.normalize(rec)
        f = table["fonts"][CYR]
        self.assertEqual((f["box"], f["boxes"], f["unsure"], f["widths"]["1078"]), (10.0, [8212], [8226, 8230], 13.0))
        self.assertEqual(table["fonts"]["fonts\\arialn.ttf"], {"ok": False})
        self.assertEqual(glyph_table.cyr_font(table), CYR)
        self.assertEqual(glyph_table.glyph_set(table, CYR), {65, 66, 1078, 8211})

    def test_import_writes_the_table_or_only_a_note(self):
        import contextlib
        import io
        with tempfile.TemporaryDirectory() as d, EnvTable(None) as env:
            out = io.StringIO()
            with contextlib.redirect_stdout(out):
                self.assertEqual(glyph_table.main([write(d, "b.lua", UNDONE)]), 0)
            self.assertIn("no glyph table recorded yet", out.getvalue())
            self.assertFalse(os.path.exists(env.path))
            out = io.StringIO()
            with contextlib.redirect_stdout(out):
                self.assertEqual(glyph_table.main([write(d, "a.lua", DONE)]), 0)
            with open(env.path, encoding="utf-8") as f:
                self.assertEqual(json.load(f)["fonts"][CYR]["boxes"], [8212])
            self.assertIn("U+2014", out.getvalue())        # the hand list allows a client box: said
            self.assertEqual(glyph_table.load()["version"], "1.4.0")

    def test_font_rule_comes_from_the_table(self):
        # The table only tightens the hand list: a proven box leaves it; what the client drew that the hand list
        # lacks ("–") stays out; unsure ("…") and unmeasured ("C", "Ї") hand characters stay in.
        table = fake_table()
        rule = font_chars.client_ranges(table)
        self.assertEqual(problems(font_chars.client_ranges, table), [])
        self.assertFalse(any(a <= 0x2013 <= b for a, b in rule))
        with EnvTable(table):
            ok = font_chars.allowed()
            self.assertTrue(ok.fullmatch("ABC\tжЇ…\n"))
            for bad in ("—", "–", "•"):                     # a box; drawn but not in the hand list; unsure, not in it
                self.assertFalse(ok.fullmatch(bad), repr(bad))
            self.assertEqual(glyph_table.hand_boxes(table), [0x2014])    # what RealClient would fail on
            self.assertEqual((font_chars.SOURCE, font_chars.ALLOWED.pattern), ("client", ok.pattern))
        with EnvTable(None):
            self.assertEqual(font_chars.allowed().pattern, font_chars.HAND_ALLOWED.pattern)   # no table: hand list
            self.assertEqual((font_chars.SOURCE, font_chars.RANGES), ("hand", font_chars.HAND_RANGES))

    def test_no_table_keeps_the_hand_list(self):
        table = glyph_table.load()
        if table is None or not glyph_table.hand_boxes(table):
            self.assertEqual((font_chars.SOURCE, font_chars.RANGES), ("hand", font_chars.HAND_RANGES))
        else:
            self.assertEqual(font_chars.SOURCE, "client")

    def test_a_box_verdict_never_drops_a_ukrainian_letter(self):
        # Mutant: the client "measures" «і» as a box. It goes to "verify", stays in the rule, and the importer says
        # "verify in game", not "fix the hand list". A raw table (by hand, an old importer) cannot drop it either.
        import contextlib
        import io
        rec = DONE.replace('["boxes"] = "8212"', '["boxes"] = "1110 8212"').replace("1078:13.00", "1078:13.00 1110:10.00")
        with tempfile.TemporaryDirectory() as d, EnvTable(None) as env:
            out = io.StringIO()
            with contextlib.redirect_stdout(out):
                self.assertEqual(glyph_table.main([write(d, "a.lua", rec)]), 0)
            table = glyph_table.load()
            f = table["fonts"][CYR]
            self.assertEqual((f["boxes"], f["verify"]), ([8212], [1110]))
            self.assertIn("verify in game", out.getvalue())
            self.assertIn("U+0456", out.getvalue())
            self.assertNotIn("U+0456", out.getvalue().split("verify in game")[0])   # not in the hand-list warning
            self.assertEqual(glyph_table.hand_boxes(table), [0x2014])
            self.assertTrue(font_chars.allowed().fullmatch("і"))
            self.assertTrue(font_chars.ALLOWED.fullmatch("і"))
            self.assertEqual(problems(font_chars.client_ranges, table), [])
            self.assertIn(1110, glyph_table.verify_set(table, CYR))
            self.assertTrue(os.path.exists(env.path))
        raw = json.loads(json.dumps(fake_table()))
        raw["fonts"][CYR]["boxes"] = [0x456, 0x41, 0x2014]
        raw["fonts"][CYR].pop("verify", None)
        self.assertEqual(glyph_table.box_set(raw, CYR), {0x2014})
        self.assertEqual(glyph_table.verify_set(raw, CYR), {0x456, 0x41})
        with EnvTable(raw):
            self.assertTrue(font_chars.allowed().fullmatch("іA"))
        self.assertEqual(problems(font_chars.client_ranges, raw), [])

    def test_a_loose_table_adds_nothing(self):
        # Mutant: the client "draws" • × NBSP Ü – “ fine. None may enter the rule, nor the run-time box check's list.
        import boxes
        import test_font_chars
        loose = json.loads(json.dumps(fake_table()))
        f = loose["fonts"][CYR]
        for cp in (0x2022, 0xD7, 0xA0, 0xDC, 0x2013, 0x201C, 0xB7):
            f["widths"][str(cp)] = 9.0
        f["boxes"], f["unsure"] = [], []
        self.assertEqual(problems(font_chars.client_ranges, loose), [])
        with EnvTable(loose):
            for bad in test_font_chars.BAD + ("•", "×", "\xa0", "Ü", "–", "“"):
                self.assertFalse(font_chars.ALLOWED.fullmatch(bad), repr(bad))
                self.assertFalse(font_chars.allowed().fullmatch(bad), repr(bad))
            hand = {cp for a, b in font_chars.HAND_RANGES for cp in range(a, b + 1)}
            drawn = {cp for part in boxes.drawable().split() for a, b in [part.split("-")]
                     for cp in range(int(a), int(b) + 1)}
            self.assertLessEqual(drawn, hand)

    def test_problems_catches_a_loosening_rule(self):
        # The check above must fail on the old rule (what the client drew, plus unsure hand characters).
        def old(table, font=None):
            font = font or glyph_table.cyr_font(table)
            glyphs = glyph_table.glyph_set(table, font)
            ok = glyphs | {cp for cp in glyph_table.unsure_set(table, font) if cp in font_chars._hand_points()}
            return glyph_table.ranges(ok | {0x09, 0x0A})
        self.assertNotEqual(problems(old, fake_table()), [])
        raw = json.loads(json.dumps(fake_table()))
        raw["fonts"][CYR]["boxes"] = [0x456]

        def drops(table, font=None):                        # a rule that trusts any box verdict
            font = font or glyph_table.cyr_font(table)
            bad = set(glyph_table.font_entry(table, font).get("boxes") or ())
            return glyph_table.ranges(font_chars._hand_points() - bad)
        self.assertNotEqual(problems(drops, raw), [])


class Sync(unittest.TestCase):
    def read(self, rel):
        with open(os.path.join(REPO, rel), encoding="utf-8") as f:
            return f.read()

    def lua_list(self, rel, name):
        m = re.search(r"local %s = \{([^}]*)\}" % name, self.read(rel))
        return tuple(s.replace("\\\\", "\\") for s in re.findall(r'"([^"]*)"', m.group(1)))

    def test_candidates_match_font_lua(self):
        self.assertEqual(self.lua_list("UADD/Font.lua", "CANDIDATES"), glyph_table.CANDIDATES)
        friz = re.search(r'local FRIZ = "([^"]*)"', self.read("UADD/BoxGuard.lua")).group(1).replace("\\\\", "\\")
        self.assertEqual((friz, glyph_table.FRIZ), (glyph_table.FRIZ, friz))
        self.assertEqual(self.lua_list("UADD/Glyphs.lua", "FILES"), glyph_table.CANDIDATES + (glyph_table.FRIZ,),
                         "UADD/Glyphs.lua FILES: Font.lua CANDIDATES in order, then BoxGuard.lua FRIZ")
        self.assertEqual([p.lower() for p in self.lua_list("tools/harness/wow_glyphs.lua", "CYR_FILES")],
                         [p.lower() for p in glyph_table.CANDIDATES])

    def test_measured_matches_glyphs_lua(self):
        src = self.read("UADD/Glyphs.lua")
        pairs = {(int(a, 16), int(b or a, 16)) for a, b in re.findall(r"Add\((0x[0-9A-F]+)(?:, (0x[0-9A-F]+))?\)", src)}
        marks = re.search(r"local MARKS = \{([^}]*)\}", src).group(1)
        pairs |= {(int(x, 16), int(x, 16)) for x in re.findall(r"0x[0-9A-F]+", marks)}
        self.assertEqual({(a, b) for a, b in pairs}, {(a, b) for a, b in glyph_table.MEASURED}, "UADD/Glyphs.lua "
                         "Points() and MARKS must measure what tools/glyph_table.py MEASURED says")

    def test_glyph_chars_is_current(self):
        self.assertEqual(self.read("UADD/GlyphChars.lua"), glyph_table.chars_lua(),
                         "run python3 tools/glyph_table.py --write-chars")

    def test_both_files_load(self):
        toc = self.read("UADD/UADD.toc").split()
        self.assertLess(toc.index("GlyphChars.lua"), toc.index("Glyphs.lua"))
        self.assertLess(toc.index("Font.lua"), toc.index("Glyphs.lua"))


if __name__ == "__main__":
    unittest.main()
