"""tools/make_wfit_text.py, tools/wfit_source.py and tools/wfit_rules.py (with tools/key_text.py): which texts are rows, the
checks, a build from made-up review lines, and what UADD_WoWFitness's files hold. Made-up English only; the Pinned class
reads the pinned WoW Fitness (skipped when it is not there) and names no English."""
import re
import sys
import tempfile
import unittest
from pathlib import Path

TOOLS = Path(__file__).resolve().parent
ROOT = TOOLS.parent
sys.path.insert(0, str(TOOLS))
import drift_wfit as D  # noqa: E402
import hashtext as H  # noqa: E402
import key_text as K  # noqa: E402
import make_wfit_text as M  # noqa: E402
import wfit_rules as R  # noqa: E402
import wfit_source as S  # noqa: E402

MOD = ROOT / "UADD_WoWFitness"
LOCALES = '''local ADDON, ns = ...
ns.lang = "enUS"
ns.LOCALES = {}
ns.LANGUAGE_OPTIONS = {
    { value = "enUS", text = "Wobblish" },
}
ns.LOCALES.deDE = {
    ["Wobbly gizmo"] = "Wackeliges Ding",
}
ns.LOCALES.ruRU = {
    ["Wobbly gizmo"] = "Шаткая штука",
    ["Gizmo sent"] = "Штука отправлена",
    ["Plonk"] = "Плюх",
    [" plonks"] = " плюхов",
}
'''
CODE = '''local _, ns = ...
local L = ns.L
f.title:SetText(L["Wobbly gizmo"])
f.count:SetText(("%d gizmos plonked"):format(3))
f.key:SetText("wobbly_key")
f.n:SetText(n .. L[" plonks"])
'''
SHARE = '''local _, ns = ...
local L = ns.L
local function Lines() return { L["Gizmo sent"] } end
'''


def code(en):
    return "Code." + H.djb2(en)


def addon(folder):
    a = Path(folder) / S.FOLDER
    for rel, text in ((S.TOC, "## Version: 9.9.9\nLocales.lua\nCode.lua\nShare.lua\nWhatsNew.lua\n"),
                      ("Locales.lua", LOCALES), ("Code.lua", CODE), ("Share.lua", SHARE),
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
        self.assertIn("Wobbly gizmo", en, "an L text: a key of the Russian table")
        self.assertIn("Plonk", en, "a Russian table key with no place in code (built at run time) is a row")
        self.assertIn(" plonks", en, "a glued piece keeps its edge space (lesson 80)")
        self.assertIn("%d gizmos plonked", en, "a shown code literal outside L")
        self.assertNotIn("Newer wobbly gizmo", en, "its news stays English (lesson 43)")
        self.assertNotIn("Gizmo sent", en, "a text only in Share.lua's sent lines stays English")
        self.assertFalse({"Wackeliges Ding", "Шаткая штука", "Wobblish"} & en, "other locales, hints, language names")
        self.assertEqual(self.why.get("only in lines left out (sent, debug)"), 1)
        self.assertEqual(S.version(self.addon), "9.9.9")
        for key, text, batch, places, note in self.rows:
            self.assertEqual(key, code(text))
            self.assertIn(batch, [n for n, _ in R.BATCHES])
        row = next(r for r in self.rows if r[1] == "Wobbly gizmo")
        self.assertIn("ru: Шаткая штука", row[4], "the Russian is the hint in the head line")
        self.assertEqual(row[3], [("Code.lua", 3)])
        self.assertEqual([r[1] for r in D.extract(self.addon)], [r[0] for r in self.rows])

    def test_check(self):
        en = "%d gizmos plonked"
        self.assertEqual(R.sorts(code(en), en), ["v"])
        self.assertEqual(R.check(code(en), en, "%d {гаджет|гаджети|гаджетів} плонкнуто"), [])
        self.assertTrue(R.check(code(en), en, "{гаджет|гаджети|гаджетів} плонкнуто %d"))
        self.assertTrue(R.check(code(en), en, "гаджети плонкнуто"))
        self.assertTrue(R.check(code("  /wf wobble - a gizmo"), "  /wf wobble - a gizmo", "  гаджет"),
                        "the /wf command stays")
        self.assertTrue(R.check(code("a||b gizmo"), "a||b gizmo", "а гаджет"), "|| stays")

    def test_usage_cut(self):
        # A /wf command of choices is cut to /wf (our data holds none of it); one with no choices is a row as it is.
        self.assertEqual(R.usage("Plonk: /wf wobble a||b [x||y Gizmo]"), "Plonk: /wf")
        self.assertEqual(R.usage("  /wf wobble a||b [x||y] - plonk the gizmo"), "  /wf - plonk the gizmo")
        self.assertIsNone(R.usage("  /wf wobble - plonk a||b"))
        self.assertIsNone(R.usage("Plonk: /wf wobble gizmo"))

    def test_build(self):
        local = Path(self.dir.name) / "local"
        M.review(self.rows, local)
        text = next(iter(sorted(local.glob("review_*.txt")))).read_text(encoding="utf-8")
        self.assertIn(code("Wobbly gizmo"), text)
        self.assertIn("ru: Шаткая штука", text)
        K.write_data(M, [K.lua_entry("T", code("Wobbly gizmo"), "Хиткий гаджет")], "9.9.9", Path(self.dir.name) / "out")
        out = (Path(self.dir.name) / "out" / "text01.lua").read_text(encoding="utf-8")
        self.assertIn(f'T["{code("Wobbly gizmo")}"] = "Хиткий гаджет"', out)
        self.assertNotIn("Wobbly", out)


class Pinned(unittest.TestCase):
    """The tables against the pinned WoW Fitness: every recipe builds, no mark points at a text that is gone."""

    @classmethod
    def setUpClass(cls):
        a = S.addon_dir()
        if not a or not (Path(a) / S.TOC).is_file():
            raise unittest.SkipTest("WoW Fitness is not pinned or installed")
        cls.rows, cls.why = S.source(a)
        cls.keys = {r[0] for r in cls.rows}
        cls.en = {r[0]: r[1] for r in cls.rows}

    def test_glued_all_build(self):
        self.assertFalse([w for w in self.why if w.startswith("glued")], self.why)
        self.assertLessEqual(set(S.GLUED), self.keys)

    def test_marks_point_at_rows(self):
        for name, table in (("SORTS", R.SORTS), ("LONG", R.LONG), ("NOTES", R.NOTES), ("SHOWN", S.SHOWN)):
            self.assertEqual(sorted(set(table) - self.keys), [], name + " names a key that is no row")
        self.assertEqual(sorted(set(R.STAY) & self.keys), [])
        self.assertEqual(self.why.get("stays English"), len(R.STAY), "each STAY key is a text of the addon")

    def test_every_slot_sorted(self):
        unsorted = [k for k in self.keys if None in R.sorts(k, self.en[k])]
        self.assertEqual(unsorted, [])

    def test_usage_rows_cut(self):
        self.assertEqual(self.why.get("usage: command cut to /wf"), 2, self.why)
        self.assertEqual([k for k, en in self.en.items() if R.usage(en) is not None], [])

    def test_one_batch(self):
        self.assertEqual({r[2] for r in self.rows}, {1})
        self.assertGreater(len(self.rows), 300)


class Files(unittest.TestCase):
    def test_toc(self):
        toc = (MOD / "UADD_WoWFitness.toc").read_text(encoding="utf-8")
        self.assertRegex(toc, r"(?m)^## OptionalDeps: UALLF, ClassicUA, WoWFitness$")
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
