"""UADD Sans (UADD/fonts/UADDSans.ttf, made by tools/build_font.py): the file we ship is the one the build makes,
UADD/GlyphHave.lua says for it exactly what its own cmap draws, and it ships with its licence.

- the file's sha256 is build_font.OUTPUT_SHA256; with the pinned sources cached (local/fonts-src/), a rebuild is
  byte-identical (else a named skip: run python3 tools/build_font.py once);
- GlyphHave.lua's ranges for it equal its cmap's drawn characters (tools/scan_font.py), full = true; a mutant table
  with one range cut must fail the same compare;
- it draws Cyrillic and the symbols CharFix needs it for (✓ ☠ → ■ ≥ ★), and carries its own name;
- OFL.txt next to it, THIRD-PARTY-NOTICES.md and tools/make_zip.py name it.
Alone: python3 -m unittest tools.test_uadd_font
"""
import hashlib
import os
import re
import sys
import unittest

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.dirname(HERE)
sys.path.insert(0, HERE)
import build_font  # noqa: E402
import glyph_table  # noqa: E402
import scan_font  # noqa: E402

KEY = glyph_table.key(glyph_table.OURS)


def read(rel, mode="r"):
    with open(os.path.join(REPO, rel), mode, **({} if "b" in mode else {"encoding": "utf-8"})) as f:
        return f.read()


def lua_entry(text):
    """(full, {cp drawn}) of UADD Sans in GlyphHave.lua's text, or None."""
    k = KEY.replace("\\", "\\\\")
    m = re.search(r'\["%s"\] = \{ full = (true|false), lack = \{([^}]*)\},([^}]*)\}' % re.escape(k), text)
    if not m:
        return None
    nums = [int(x) for x in re.findall(r"\d+", m.group(3))]
    return m.group(1) == "true", {cp for a, b in zip(nums[::2], nums[1::2]) for cp in range(a, b + 1)}


def mismatch(text, drawn):
    """Why GlyphHave.lua's text disagrees with the file's drawn set, or None."""
    got = lua_entry(text)
    if got is None:
        return "no entry for " + KEY
    if not got[0]:
        return "not full"
    if got[1] != drawn:
        return "differs: %d only in the table, %d only in the file" % (len(got[1] - drawn), len(drawn - got[1]))
    return None


class UaddFont(unittest.TestCase):
    def setUp(self):
        self.data = read("UADD/fonts/UADDSans.ttf", "rb")

    def test_file_is_the_recorded_build(self):
        self.assertEqual(hashlib.sha256(self.data).hexdigest(), build_font.OUTPUT_SHA256,
                         "UADD/fonts/UADDSans.ttf is not the recorded build: python3 tools/build_font.py")

    def test_rebuild_is_byte_identical(self):
        srcs = {n: build_font.cached(n) for n in build_font.SOURCES}
        if any(v is None for v in srcs.values()):
            self.skipTest("NOT CHECKED: pinned sources not cached in local/fonts-src (python3 tools/build_font.py)")
        data, added = build_font.build(srcs)
        self.assertEqual(build_font.check(data, added), [])
        self.assertEqual(data, self.data)
        self.assertEqual(build_font.licence(srcs["ofl"]), read("UADD/fonts/OFL.txt"))

    def test_glyph_have_matches_its_cmap(self):
        drawn = scan_font.drawn_points(self.data)
        self.assertTrue(drawn)
        text = read("UADD/GlyphHave.lua")
        self.assertIsNone(mismatch(text, drawn))
        cut = re.sub(r"(\[\"%s\"\][^\n]*\n[^\n]*\n\s+)\d+, \d+, " % re.escape(KEY.replace("\\", "\\\\")), r"\1", text,
                     count=1)
        self.assertNotEqual(cut, text, "mutant not made")
        self.assertIsNotNone(mismatch(cut, drawn), "mutant: a cut range must be seen")

    def test_draws_what_charfix_needs(self):
        drawn = scan_font.drawn_points(self.data)
        for ch in "Ґґ Єє Іі Її АЯая ʼ’«»—…№·•× ✓✗☠→←↑↓■□▲▼●★♥≥≤∞√Σ":
            if ch != " ":
                self.assertIn(ord(ch), drawn, "U+%04X %s" % (ord(ch), ch))
        for ch in "✅❌⚡":                            # emoji-style ones are left out on purpose
            self.assertNotIn(ord(ch), drawn)

    def test_own_name_and_licence(self):
        from fontTools.ttLib import TTFont
        import io
        f = TTFont(io.BytesIO(self.data))
        self.assertEqual(f["name"].getDebugName(1), "UADD Sans")
        self.assertEqual(f["name"].getDebugName(6), "UADDSans-Regular")
        for n in (1, 3, 4, 6):
            self.assertNotIn("Noto", f["name"].getDebugName(n))
        self.assertIn("Open Font License", f["name"].getDebugName(13))
        self.assertIn("The Noto Project Authors", f["name"].getDebugName(0))
        ofl = read("UADD/fonts/OFL.txt")
        self.assertIn("SIL OPEN FONT LICENSE Version 1.1", ofl)
        self.assertIn("notofonts/symbols", ofl)
        self.assertIn("UADD/fonts/UADDSans.ttf", read("THIRD-PARTY-NOTICES.md"))
        zipper = read("tools/make_zip.py")
        self.assertIn('"fonts/UADDSans.ttf", "fonts/OFL.txt"', zipper)
        self.assertEqual(glyph_table.OURS, build_font.GAME_PATH)


if __name__ == "__main__":
    unittest.main()
