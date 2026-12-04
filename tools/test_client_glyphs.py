"""The client's glyph table: its import (tools/glyph_table.py: the record UADD/Glyphs.lua saves and the font files'
own cmaps) and the per-font answer (has, missing, best_font).

RealClient: with the tracked table, the hand list allows nothing UADD's file lacks, the tracked file facts are what
the loose copies give now, and the ties are settled (# Ç Ч ы drawn; Ѐ Ѝ ѐ ѝ · boxes in FRIZQT___CYR). With no table
or no copy it says NOT CHECKED and where it looked (lesson 63).
SelfTest: the importer, the run test, file facts on a font file built here, the per-font answer. The font rule:
tools/test_font_chars.py. The probe, the harness widths, UADD/GlyphHave.lua in Lua and the lists kept twice:
tools/test_client_glyphs_harness.py.

python3 -m unittest tools.test_client_glyphs
"""
import json
import os
import struct
import sys
import tempfile
import unittest

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.dirname(HERE)
sys.path.insert(0, HERE)
sys.path.insert(0, os.path.join(HERE, "harness"))
import font_chars  # noqa: E402
import glyph_record  # noqa: E402
import glyph_table  # noqa: E402
import scan_font  # noqa: E402

CYR = "fonts\\frizqt___cyr.ttf"
ARIALN = "fonts\\arialn.ttf"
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
    """UADD_GLYPHS_JSON pointed at `table` (written to a temporary file) and UADD_ADDONS_DIR at an empty folder
    (no loose font copies: a fake record is not checked against the real files) while inside."""
    def __init__(self, table):
        self.table = table

    def __enter__(self):
        self.dir = tempfile.TemporaryDirectory()
        self.path = os.path.join(self.dir.name, "client_glyphs.json")
        if self.table is not None:
            with open(self.path, "w", encoding="utf-8") as f:
                json.dump(self.table, f)
        self.old = {k: os.environ.get(k) for k in ("UADD_GLYPHS_JSON", "UADD_ADDONS_DIR")}
        os.environ["UADD_GLYPHS_JSON"] = self.path
        os.environ["UADD_ADDONS_DIR"] = os.path.join(self.dir.name, "AddOns")
        os.makedirs(os.environ["UADD_ADDONS_DIR"])
        return self

    def __exit__(self, *exc):
        for k, v in self.old.items():
            if v is None:
                os.environ.pop(k, None)
            else:
                os.environ[k] = v
        self.dir.cleanup()


def fake_table():
    with tempfile.TemporaryDirectory() as d:
        return glyph_table.normalize(glyph_table.latest([write(d, "a.lua", DONE)]))


def files_table():
    """fake_table() with file facts: FRIZQT___CYR's copy agrees (it decides), ARIALN's disagrees (its measure
    counts), ClassicUA's file is not measured (its copy counts)."""
    t = fake_table()
    t["fonts"][CYR]["file"] = {"draws": [[32, 126], [0x401, 0x40C], [0x40E, 0x44F], [0x2013, 0x2013]],
                               "agrees": True}
    t["fonts"][ARIALN] = {"ok": True, "box": 9.0, "widths": {"183": 4.0}, "boxes": [], "verify": [],
                          "unsure": [], "file": {"draws": [[32, 126], [183, 183], [0x400, 0x45F]], "agrees": False}}
    t["fonts"][glyph_table.key(glyph_table.CLASSICUA)] = {"file": {"draws": [[32, 126], [183, 183]]}}
    return t


def ttf(cmap, glyphs, units=1000):
    """A minimal TrueType file: cmap (format 4) {cp: glyph id}, glyphs [(outline bytes, advance)]; glyph 0 is the
    .notdef box."""
    def table_cmap():
        cps = sorted(cmap) + [0xFFFF]
        seg = len(cps)
        ends = b"".join(struct.pack(">H", c) for c in cps)
        starts = ends
        deltas = b"".join(struct.pack(">H", ((cmap[c] if c in cmap else 1) - c) & 0xFFFF) for c in cps)
        sub = struct.pack(">HHHHHHH", 4, 16 + seg * 8, 0, seg * 2, 0, 0, 0) + ends + b"\0\0" + starts + deltas \
            + b"\0\0" * seg
        return struct.pack(">HHHHI", 0, 1, 3, 1, 12) + sub
    glyf, loca, at = b"", b"", 0
    for shape, _adv in glyphs:
        loca += struct.pack(">I", at)
        glyf += shape
        at += len(shape)
    loca += struct.pack(">I", at)
    head = bytearray(54)
    struct.pack_into(">H", head, 18, units)
    struct.pack_into(">h", head, 50, 1)
    hhea = bytearray(36)
    struct.pack_into(">H", hhea, 34, len(glyphs))
    hmtx = b"".join(struct.pack(">Hh", adv, 0) for _s, adv in glyphs)
    tabs = [(b"cmap", table_cmap()), (b"glyf", glyf), (b"head", bytes(head)), (b"hhea", bytes(hhea)),
            (b"hmtx", hmtx), (b"loca", loca)]
    out, off = b"", 12 + 16 * len(tabs)
    dirs, body = b"", b""
    for tag, data in tabs:
        dirs += struct.pack(">4sIII", tag, 0, off + len(body), len(data))
        body += data + b"\0" * (-len(data) % 4)
    out = struct.pack(">IHHHH", 0x00010000, len(tabs), 0, 0, 0) + dirs + body
    return out


# A file like FRIZQT___CYR: A (a glyph), space (blank: drawn), Ѝ (blank: a box), • (mapped to the box's shape), #
# (a letter as wide as the box: a tie), a private-use point (never drawn).
FONT = ttf({0x41: 1, 0x20: 2, 0x40D: 2, 0x2022: 3, 0x23: 4, 0xE000: 1},
           [(b"BOXBOXBOX", 500), (b"AAAAAAAA", 600), (b"", 250), (b"BOXBOXBOX", 500), (b"HASHHASH", 700)])
MEASURED = {"ok": True, "box": 14.0, "widths": {"65": 12.0, "35": 14.0, "8226": 14.0, "1037": 14.0, "32": 5.0},
            "boxes": [35, 8226], "verify": [1037], "unsure": []}


class RealClient(unittest.TestCase):
    def table(self):
        table = glyph_table.load()
        if table is None:
            self.skipTest("NOT CHECKED: no client glyph table at %s (UADD/Glyphs.lua records it in the game; "
                          "import with python3 tools/glyph_table.py)" % glyph_table.path())
        return table

    def test_hand_list_allows_no_client_box(self):
        table = self.table()
        bad = glyph_table.hand_boxes(table)
        self.assertEqual(bad, [], "the hand list in tools/font_chars.py allows what the client draws as a box: "
                         + ", ".join("U+%04X" % cp for cp in bad))

    def test_file_facts_are_what_the_copies_give_now(self):
        table, seen = self.table(), []
        for font in glyph_table.FILE_FONTS:
            entry = table["fonts"].get(glyph_table.key(font)) or {}
            if "file" not in entry:
                continue
            measured = {k: v for k, v in entry.items() if k != "file"}
            now = glyph_table.file_facts(font, measured or None, table.get("size") or 20)
            if now is None:
                continue
            seen.append(font)
            self.assertEqual(json.loads(json.dumps(now)), entry["file"], font + ": run python3 tools/glyph_table.py")
        if not seen:
            import addons_path
            self.skipTest("NOT CHECKED: no loose font copies (%s) under %s"
                          % (", ".join(sorted(glyph_table.COPIES.values())), addons_path.addons_dir()))

    def test_the_ties_are_settled(self):
        table = self.table()
        f = table["fonts"].get(CYR, {}).get("file")
        if not f:
            self.skipTest("NOT CHECKED: no file facts for FRIZQT___CYR (its copy: %s)" % glyph_table.COPIES[CYR])
        self.assertTrue(f["agrees"], f.get("conflict"))
        self.assertEqual(sorted(int(cp) for cp in f["settled"]), [0x23, 0xC7, 0x427, 0x44B])
        for ch in "#ÇЧы–“”„‘•×\xa0":
            self.assertIs(glyph_table.has(CYR, ord(ch), table), True, repr(ch))
        for ch in "ЀЍѐѝ·":
            self.assertIs(glyph_table.has(CYR, ord(ch), table), False, repr(ch))
        self.assertIs(glyph_table.has(ARIALN, 0xB7, table), True)
        self.assertEqual(glyph_table.best_font("a·b", table=table), ARIALN)
        self.assertEqual(glyph_table.best_font("Чи так?", table=table), CYR)

    def test_glyph_have_is_current(self):
        table = self.table()
        with open(glyph_table.GLYPH_LUA, encoding="utf-8") as f:
            self.assertEqual(f.read(), font_chars.have_lua(table), "run python3 tools/glyph_table.py --write-lua")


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
        self.assertEqual(table["fonts"][ARIALN], {"ok": False})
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

    def test_the_run_test_decides_a_tie(self):
        # Glyphs.lua: # and Ч measured box-wide at both sizes (a tie moved them to "unsure"); 12 of each against 12
        # boxes: # adds up to another width (a letter), the box point does not (a box).
        rec = {"fonts": {"Fonts\\FRIZQT___CYR.TTF": {
            "ok": True, "box": "13.87", "w": "35:13.87 1063:13.87 183:13.87 65:12.00",
            "boxes": "", "unsure": "35 1063 183", "tie": "35", "wide": "35 1063 183",
            "runbox": "166.40", "run": "35:162.20 1063:166.40 183:166.40"}}}
        f = glyph_record.normalize(rec)["fonts"][CYR]
        self.assertEqual((f["runglyph"], f["boxes"], f["verify"], f["unsure"]), ([35], [183], [1063], []))
        rec["fonts"]["Fonts\\FRIZQT___CYR.TTF"]["run"] = "35:166.42 1063:166.40 183:166.40"   # within RUN_EPS
        self.assertEqual(glyph_record.normalize(rec)["fonts"][CYR]["boxes"], [35, 183])

    def test_file_facts_on_a_built_font(self):
        self.assertEqual(scan_font.drawn_points(FONT), {0x20, 0x41, 0x23})   # Ѝ blank, • the box, E000: out
        old = glyph_record.MIN_AGREE
        glyph_record.MIN_AGREE = 3
        try:
            f = glyph_table.file_facts(glyph_table.CANDIDATES[0], MEASURED, 20, data=FONT)
            self.assertEqual((f["agrees"], f["conflict"], f["settled"], f["units"]), (True, [], {"35": 14.0}, 1000))
            self.assertEqual(f["draws"], [[32, 32], [35, 35], [65, 65]])
            # The copy lacks a letter the client drew: a conflict, the copy is not used.
            bad = dict(MEASURED, widths=dict(MEASURED["widths"], **{"66": 11.0}))
            self.assertEqual(glyph_table.file_facts(CYR, bad, 20, data=FONT)["conflict"], [66])
            # A measured box the copy draws far from box-wide (a box size mismatch, another file): a conflict.
            self.assertEqual(glyph_table.file_facts(CYR, dict(MEASURED, box=20.0), 20, data=FONT)["agrees"], False)
        finally:
            glyph_record.MIN_AGREE = old
        self.assertFalse(glyph_table.file_facts(CYR, MEASURED, 20, data=FONT)["agrees"])    # too few verdicts

    def test_has_missing_best_font(self):
        t = files_table()
        self.assertIs(glyph_table.has("Fonts/FRIZQT___CYR.TTF", 0x416, t), True)      # any slashes and case
        self.assertIs(glyph_table.has(CYR, 0x400, t), False)                          # a deciding file
        self.assertIs(glyph_table.has(CYR, 0xB7, t), False)
        self.assertIs(glyph_table.has(ARIALN, 0xB7, t), True)                         # its copy disagrees: measure
        self.assertIs(glyph_table.has(ARIALN, 0x416, t), None)                        # not measured: not known
        self.assertIs(glyph_table.has(glyph_table.CLASSICUA, 0xB7, t), True)          # unmeasured file: copy
        self.assertIs(glyph_table.has("Fonts\\MORPHEUS.TTF", 0x41, t), None)
        self.assertIs(glyph_table.has(CYR, 0x41, None), glyph_table.has(CYR, 0x41, glyph_table.load()))
        self.assertEqual(glyph_table.missing(CYR, "Ж·\tЀ\n", t), [0xB7, 0x400])
        self.assertEqual(glyph_table.best_font("Ж – так", table=t), CYR)
        self.assertIsNone(glyph_table.best_font("Ж·", table=t))
        self.assertEqual(glyph_table.best_font("a·", fonts=(CYR, glyph_table.CLASSICUA), table=t),
                         glyph_table.key(glyph_table.CLASSICUA))
        self.assertEqual(glyph_table.lack_set(t, CYR, {0x41, 0xB7}), {0xB7})



if __name__ == "__main__":
    unittest.main()
