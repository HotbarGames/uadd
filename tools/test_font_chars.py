"""Fails when a string we ship has a character the game's fonts may not draw.

Allowed: what UADD's Cyrillic file draws (tools/font_chars.py: the client's glyph table, else the hand list:
ASCII, the Cyrillic letters Ё to џ but Ѝ ѝ, Ґ and ґ, and ’ « » — … №). This reads every string
literal in the .lua files each addon's TOC loads (every .toc in the repo, so a new addon is checked
as soon as it has one: our code, the glossaries, Questie's menu strings) as it is written in the
file, and each TOC's Title and Notes lines. Byte escapes such as "\\226\\128\\148" are left out:
they are byte patterns for matching, not text to show.

The same rule is checked at run time on the tracker and on the names we pass to QuestieDB
(tools/harness/flow_original.py).

python3 -m unittest discover -s tools
python3 tools/test_font_chars.py          (lists every bad string: file:line: text)
"""
import os
import re
import sys
import unittest

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.dirname(HERE)
sys.path.insert(0, HERE)
import luatok  # noqa: E402
from test_ukrainian_letters import shipped_lua, tocs  # noqa: E402

# The one list (tools/font_chars.py): the box check at run time uses it too.
import font_chars  # noqa: E402
from font_chars import HAND_ALLOWED, PUNCTUATION  # noqa: E402,F401


def __getattr__(name):
    # ALLOWED: font_chars' rule, read on use (not at import), so a job cache sees the glyph table as an input.
    if name == "ALLOWED":
        return font_chars.ALLOWED
    raise AttributeError(name)



# \ddd byte escapes (after an even number of backslashes): dropped before reading the strings.
BYTE_ESCAPE = re.compile(r"(?<!\\)((?:\\\\)*)\\\d{1,3}")
# A TOC line the game shows: "## Title: ...", "## Notes-ukUA: ...".
TOC_SHOWN = re.compile(r"##\s*(Title|Notes)(-\w+)?\s*:(.*)", re.IGNORECASE)
# Characters no rule may allow: FRIZQT___CYR.TTF draws none of them (tools/test_client_glyphs.py uses them too).
BAD = ("�", "☐", "D\u0080", "ʼ", "中", "Ѡ", "Ӏ", "·", "Ѐ", "Ѝ", "ѝ", "")
# Characters the file draws (its own cmap, checked against the client's measure) that the hand list, the fallback
# with no table, still keeps out.
HAND_ONLY = ("Ü", "–", "“", "”", "„", "‘", "•", "\xa0", "×")
# Files whose texts the addon draws in another font file: (start of the path, that file, characters it may add, why).
# A character counts only while the client's glyph table says that file draws it.
OTHER_FONT = (
    ("UADD_Wuber/data/", "Fonts\\ARIALN.TTF", "·", "UADD_Wuber/Fonts.lua turns Wuber's theme to the game's Arial Narrow; "
     "where a text of it lands on UADD's file, U.Glue swaps the dot (UADD_Wuber/Net.lua; the flow's box check)"),
)


def other_font(path, value):
    """value without the characters that path's own font file surely draws (OTHER_FONT)."""
    import glyph_table
    for start, font, chars, _why in OTHER_FONT:
        if path.startswith(start):
            table = glyph_table.load()
            for ch in chars:
                if table and glyph_table.has(font, ord(ch), table) is True:
                    value = value.replace(ch, "")
    return value


def bad_strings():
    """[(path, line, text)] for every string literal or TOC Title/Notes with a character outside ALLOWED."""
    found = []
    ALLOWED = font_chars.ALLOWED
    for toc in tocs():
        with open(os.path.join(REPO, toc), encoding="utf-8-sig", errors="replace") as f:
            for n, line in enumerate(f, 1):
                m = TOC_SHOWN.match(line.strip())
                if m and not ALLOWED.fullmatch(m.group(3).strip()):
                    found.append((toc, n, m.group(3).strip()))
    for path in shipped_lua():
        full = os.path.join(REPO, path)
        if not os.path.isfile(full):
            continue
        text = BYTE_ESCAPE.sub(r"\1", luatok.read(full))
        for kind, value, line in luatok.tokens(text):
            if kind == luatok.STR and not ALLOWED.fullmatch(value) and not ALLOWED.fullmatch(other_font(path, value)):
                found.append((path, line, value))
    return found


def bad_chars(found):
    """{character: count} of the characters outside ALLOWED in found."""
    out = {}
    ALLOWED = font_chars.ALLOWED
    for _, _, value in found:
        for ch in value:
            if not ALLOWED.fullmatch(ch):
                out[ch] = out.get(ch, 0) + 1
    return out


class FontChars(unittest.TestCase):
    def test_every_shipped_string_is_drawable(self):
        bad = bad_strings()
        chars = ", ".join(f"U+{ord(ch):04X} {ch!r} x{n}" for ch, n in sorted(bad_chars(bad).items()))
        detail = "; ".join(f"{p}:{n}: {v!r}" for p, n, v in bad[:5])
        self.assertEqual(bad, [], f"{len(bad)} strings the font may not draw ({chars}): {detail}")

    def test_the_rule(self):
        # The hand list (font_chars.HAND_ALLOWED, the fallback) and the rule in use (font_chars.ALLOWED: the client's
        # table when there is one). No bad character passes either; with the table, what the file draws passes.
        for ok in ("Підземелля", "«Ґ» — так…", "|cff00ff00[34D]|r", "Ї’жак №3", "Ёџ ґ"):
            self.assertTrue(HAND_ALLOWED.fullmatch(ok), ok)
            self.assertTrue(font_chars.ALLOWED.fullmatch(ok), ok)
        for bad in BAD:
            self.assertFalse(HAND_ALLOWED.fullmatch(bad), repr(bad))
            self.assertFalse(font_chars.ALLOWED.fullmatch(bad), "the rule in use allows " + repr(bad))
        for ch in HAND_ONLY:
            self.assertFalse(HAND_ALLOWED.fullmatch(ch), repr(ch))
            if font_chars.SOURCE == "client":
                self.assertTrue(font_chars.ALLOWED.fullmatch(ch), "the font draws " + repr(ch))
        self.assertEqual(BYTE_ESCAPE.sub(r"\1", r'"\226\128\148" "\\123"'), r'"" "\\123"')

    def test_other_font_only_there_and_only_measured(self):
        from test_client_glyphs import EnvTable
        here, dot = "UADD_Wuber/data/text01.lua", "Зайнято · 2 хв"
        self.assertEqual(other_font(here, dot), "Зайнято  2 хв")
        for path in ("UADD_Wuber/Chat.lua", "UADD_Mastercraft/data/text01.lua", "UADD/Core.lua"):
            self.assertEqual(other_font(path, dot), dot, path)       # drawn in our own file there
        for bad in ("☐", "中", "Ѡ", "�"):
            self.assertFalse(font_chars.ALLOWED.fullmatch(other_font(here, dot + bad)), repr(bad))
        with EnvTable(None):
            self.assertEqual(other_font(here, dot), dot)             # nothing measured: not trusted

    def test_no_table_keeps_the_hand_list(self):
        import glyph_table
        if glyph_table.load() is None:
            self.assertEqual((font_chars.SOURCE, font_chars.RANGES), ("hand", font_chars.HAND_RANGES))
        else:
            self.assertEqual(font_chars.SOURCE, "client")

    def test_every_toc_is_read(self):
        found = tocs()
        self.assertIn("UADD/UADD.toc", found)
        self.assertIn("UADD_Questie/UADD_Questie.toc", found)
        self.assertTrue(TOC_SHOWN.match("## Title: UADD").group(3).strip() == "UADD")
        self.assertTrue(TOC_SHOWN.match("## Notes-ukUA: Так").group(3).strip() == "Так")


def problems(rule_fn, table):
    """What is wrong with the rule `rule_fn(table)` gives: a character the file surely lacks kept, one it is not
    known to draw added (outside the hand list), a protected letter dropped without proof, tab or line break lost."""
    import glyph_table
    font = glyph_table.cyr_font(table)
    rule = {cp for a, b in rule_fn(table) for cp in range(a, b + 1)}
    hand, fmt = font_chars._hand_points(), font_chars.FORMAT
    out = ["U+%04X a box, kept" % cp for cp in sorted(rule - fmt) if glyph_table.has(font, cp, table) is False]
    out += ["U+%04X not known, added" % cp for cp in sorted(rule - hand - fmt)
            if glyph_table.has(font, cp, table) is not True]
    out += ["U+%04X protected, dropped" % cp for cp in sorted(hand - rule)
            if glyph_table.protected(cp) and glyph_table.has(font, cp, table) is not False]
    return out + ["U+%04X format, dropped" % cp for cp in sorted(fmt - rule)]


class FontRule(unittest.TestCase):
    """The rule from the client's glyph table (fake tables from tools/test_client_glyphs.py)."""

    def test_from_a_measure(self):
        # A measure only (no file): what the client drew as a letter joins ("–"), a proven box leaves ("—"),
        # unsure hand characters stay ("…"), unsure others stay out ("•"), unmeasured hand letters stay.
        import glyph_table
        from test_client_glyphs import EnvTable, fake_table
        table = fake_table()
        self.assertEqual(problems(font_chars.client_ranges, table), [])
        with EnvTable(table):
            ok = font_chars.allowed()
            self.assertTrue(ok.fullmatch("ABC\tжЇ…–\n"))
            for bad in ("—", "•"):
                self.assertFalse(ok.fullmatch(bad), repr(bad))
            self.assertEqual(glyph_table.hand_boxes(table), [0x2014])
            self.assertEqual((font_chars.SOURCE, font_chars.ALLOWED.pattern), ("client", ok.pattern))
        with EnvTable(None):
            self.assertEqual(font_chars.allowed().pattern, font_chars.HAND_ALLOWED.pattern)   # no table: hand list
            self.assertEqual((font_chars.SOURCE, font_chars.RANGES), ("hand", font_chars.HAND_RANGES))

    def test_from_a_deciding_file(self):
        # The file decides: exactly what it draws, plus tab and line break; also the run-time box check's list.
        sys.path.insert(0, os.path.join(HERE, "harness"))
        import boxes
        from test_client_glyphs import EnvTable, files_table
        t = files_table()
        self.assertEqual(problems(font_chars.client_ranges, t), [])
        with EnvTable(t):
            self.assertTrue(font_chars.ALLOWED.fullmatch("Жук – ok\t\n"))
            for bad in ("Ѐ", "·", "—", "ї", "\xa0"):
                self.assertFalse(font_chars.ALLOWED.fullmatch(bad), repr(bad))
            drawn = {cp for part in boxes.drawable().split() for a, b in [part.split("-")]
                     for cp in range(int(a), int(b) + 1)}
            self.assertEqual(drawn, {cp for a, b in font_chars.client_ranges(t) for cp in range(a, b + 1)})

    def test_a_box_verdict_never_drops_a_ukrainian_letter(self):
        # Mutant: the client "measures" «і» as a box. It goes to "verify", stays in the rule, and the importer says
        # "verify in game", not "fix the hand list". A raw table (by hand, an old importer) cannot drop it either.
        import contextlib
        import io
        import json
        import tempfile
        import glyph_table
        from test_client_glyphs import CYR, DONE, EnvTable, fake_table, write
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
            self.assertIsNone(glyph_table.has(CYR, 0x456, table))
            self.assertEqual(problems(font_chars.client_ranges, table), [])
            self.assertTrue(os.path.exists(env.path))
        raw = json.loads(json.dumps(fake_table()))
        raw["fonts"][CYR]["boxes"] = [0x456, 0x41, 0x2014]
        raw["fonts"][CYR].pop("verify", None)
        self.assertEqual(glyph_table.box_set(raw, CYR), {0x2014})
        self.assertEqual(glyph_table.verify_set(raw, CYR), {0x456, 0x41})
        with EnvTable(raw):
            self.assertTrue(font_chars.allowed().fullmatch("іA"))
        self.assertEqual(problems(font_chars.client_ranges, raw), [])

    def test_problems_catches_a_bad_rule(self):
        import json
        import glyph_table
        from test_client_glyphs import CYR, fake_table, files_table
        self.assertIn("U+00B7 a box, kept", problems(
            lambda t, font=None: glyph_table.ranges(font_chars._hand_points() | {0xB7}), files_table()))
        raw = json.loads(json.dumps(fake_table()))
        raw["fonts"][CYR]["boxes"] = [0x456]

        def drops(table, font=None):                         # a rule that trusts any box verdict
            bad = set(glyph_table.font_entry(table, glyph_table.cyr_font(table)).get("boxes") or ())
            return glyph_table.ranges(font_chars._hand_points() - bad)
        self.assertIn("U+0456 protected, dropped", problems(drops, raw))
        self.assertIn("U+2022 not known, added", problems(               # unsure characters let in
            lambda t, font=None: glyph_table.ranges(font_chars._hand_points() | {0x2022}), fake_table()))


def main():
    bad = bad_strings()
    for path, line, value in bad:
        print(f"{path}:{line}: {value!r}")
    for ch, n in sorted(bad_chars(bad).items()):
        print(f"U+{ord(ch):04X} {ch!r}: {n}")


if __name__ == "__main__":
    main()
