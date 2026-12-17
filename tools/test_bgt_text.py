"""tools/make_bgt_text.py, tools/bgt_source.py and tools/bgt_rules.py (with tools/key_text.py): which texts are rows, the
checks, a build from made-up review lines, and what UADD_Baganator's files hold. Made-up English only."""
import re
import sys
import tempfile
import unittest
from pathlib import Path

TOOLS = Path(__file__).resolve().parent
ROOT = TOOLS.parent
sys.path.insert(0, str(TOOLS))
import drift_bgt as D  # noqa: E402
import hashtext as H  # noqa: E402
import key_text as K  # noqa: E402
import make_bgt_text as M  # noqa: E402
import bgt_rules as R  # noqa: E402
import bgt_source as S  # noqa: E402

MOD = ROOT / "UADD_Baganator"
CODE = '''local f = CreateFrame("Frame", "BaganatorGizmo")
f.title:SetText(addonTable.Locales.WOBBLY)
f.dev:SetText("Wobbly debug line")
f.key:SetText("wobbly_key")
'''
LOCALES = '''local addonTable = select(2, ...)
local Locales = {
  enUS = {},
  frFR = {},
}
local L = Locales.enUS
L["WOBBLY"] = "Wobbly gizmo"
L["PLONKED"] = "%d gizmos plonked"
L["GROUPING_ERA_0_2"] = "Fizzy flask"
L["SLASH_WOBBLE"] = "wobble"
local L = Locales.frFR
L["WOBBLY"] = "Gadget branlant"
'''


def code(en):
    return "Code." + H.djb2(en)


def addon(folder):
    a = Path(folder) / S.FOLDER
    for rel, text in ((S.TOC, "## Version: 9.9.9\nLocales.lua\nCode.lua\nWhatsNew.lua\n"), ("Code.lua", CODE),
                      ("Locales.lua", LOCALES),
                      ("WhatsNew.lua", 'f:SetText("Newer wobbly gizmo")\n')):
        (a / rel).parent.mkdir(parents=True, exist_ok=True)
        (a / rel).write_text(text, encoding="utf-8")
    return a


class Text(unittest.TestCase):
    def setUp(self):
        self.dir = tempfile.TemporaryDirectory()
        self.addCleanup(self.dir.cleanup)
        self.addon = addon(self.dir.name)
        self.rows, self.why = S.source(self.addon)

    def test_rows(self):
        en = {r[1] for r in self.rows}
        self.assertIn("Wobbly gizmo", en)
        self.assertIn("%d gizmos plonked", en)
        self.assertNotIn("Newer wobbly gizmo", en, "its news stays English (lesson 43)")
        self.assertNotIn("Gadget branlant", en, "only the enUS block")
        self.assertNotIn("WOBBLY", en, "a locale key is no text")
        self.assertNotIn("Wobbly debug line", en, "a code literal is no row unless in SHOWN")
        self.assertNotIn("Fizzy flask", en, "Era grouping names are game names (KEYS_OUT)")
        self.assertNotIn("wobble", en, "a slash command word")
        self.assertEqual(len(self.rows), 2)
        self.assertEqual(S.version(self.addon), "9.9.9")
        for key, text, batch, places, note in self.rows:
            self.assertEqual(key, code(text))
            self.assertIn(batch, [n for n, _ in R.BATCHES])
            self.assertEqual(places[0][0], "Locales.lua")
            self.assertRegex(note, r"^[A-Z_]+: ", "the note starts with its locale key")
        self.assertEqual([r[1] for r in D.extract(self.addon)], [r[0] for r in self.rows])

    def test_check(self):
        en = "%d gizmos plonked"
        self.assertEqual(R.sorts(code(en), en), ["v"])
        self.assertEqual(R.check(code(en), en, "%d {гаджет|гаджети|гаджетів} плонкнуто"), [])
        self.assertTrue(R.check(code(en), en, "{гаджет|гаджети|гаджетів} плонкнуто %d"))
        self.assertTrue(R.check(code(en), en, "гаджети плонкнуто"))

    def test_build(self):
        local = Path(self.dir.name) / "local"
        M.review(self.rows, local)
        text = next(iter(sorted(local.glob("review_*.txt")))).read_text(encoding="utf-8")
        self.assertIn(code("Wobbly gizmo"), text)
        K.write_data(M, [K.lua_entry("T", code("Wobbly gizmo"), "Хиткий гаджет")], "9.9.9", Path(self.dir.name) / "out")
        out = (Path(self.dir.name) / "out" / "text01.lua").read_text(encoding="utf-8")
        self.assertIn(f'T["{code("Wobbly gizmo")}"] = "Хиткий гаджет"', out)


class Pinned(unittest.TestCase):
    """The rules' tables against the installed (or pinned) Baganator: no stale hash, every slot sorted."""

    def setUp(self):
        self.addon = S.addon_dir()
        if not (self.addon / S.TOC).is_file():
            self.skipTest("Baganator not found (set UADD_ADDONS_DIR)")
        self.values = {}
        for en, _, _, _, lk, ok in S.entries(self.addon, S.LOCALES):
            if ok and lk:
                self.values.setdefault(code(en), (en, set()))[1].add(lk)
        self.rows, _ = S.source(self.addon)

    def test_tables_name_real_texts(self):
        for name, table in (("SORTS", R.SORTS), ("STAY", R.STAY), ("BOX", R.BOX), ("LONG", R.LONG)):
            for key in table:
                self.assertIn(key, self.values, f"{name} names a text its enUS block no longer has")
        keys = set().union(*(v[1] for v in self.values.values()))
        for lk in list(R.NOTES) + list(S.KEYS_OUT):
            self.assertIn(lk, keys, "a note or KEYS_OUT names a gone locale key")

    def test_every_slot_sorted(self):
        for key, en, *_ in self.rows:
            self.assertNotIn(None, R.sorts(key, en), f"{key}: a %s slot with no letter in SORTS")
        for key, letters in R.SORTS.items():
            self.assertEqual(len(R.sorts(key, self.values[key][0])), len(letters), key)

    def test_rows_and_batches(self):
        self.assertGreater(len(self.rows), 300)
        sizes = {}
        for r in self.rows:
            sizes[r[2]] = sizes.get(r[2], 0) + 1
        self.assertTrue(all(n <= R.MAX_BATCH for n in sizes.values()), sizes)
        self.assertFalse({r[0] for r in self.rows} & set(R.STAY))


class Files(unittest.TestCase):
    def test_toc(self):
        toc = (MOD / "UADD_Baganator.toc").read_text(encoding="utf-8")
        self.assertRegex(toc, r"(?m)^## OptionalDeps: UALLF, ClassicUA, Baganator$")
        listed = [x.strip() for x in toc.split("\n") if x.strip().endswith(".lua")]
        self.assertEqual(sorted(listed), sorted(p.relative_to(MOD).as_posix() for p in MOD.rglob("*.lua")))
        self.assertEqual([f for f in listed if f.startswith("data/")],
                         [f"data/text{n:02d}.lua" for n in range(1, M.FILES + 1)])

    def test_data_holds_hashes_only(self):
        for p in (MOD / "data").glob("*.lua"):
            for line in p.read_text(encoding="utf-8").split("\n"):
                if re.match(r"[TS]\[", line):
                    self.assertRegex(line, r'^[TS]\["Code\.[0-9a-f]{8}"\] = "')


if __name__ == "__main__":
    unittest.main()
