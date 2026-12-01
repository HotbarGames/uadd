"""tools/make_lp_text.py, tools/lp_source.py and tools/lp_rules.py (with tools/key_text.py): which texts are rows, the
checks, a build from made-up review lines, and what UADD_LeatrixPlus's files hold. Made-up English only."""
import re
import sys
import tempfile
import unittest
from pathlib import Path

TOOLS = Path(__file__).resolve().parent
ROOT = TOOLS.parent
sys.path.insert(0, str(TOOLS))
import drift_lp as D  # noqa: E402
import hashtext as H  # noqa: E402
import key_text as K  # noqa: E402
import make_lp_text as M  # noqa: E402
import lp_rules as R  # noqa: E402
import lp_source as S  # noqa: E402

MOD = ROOT / "UADD_LeatrixPlus"
CODE = '''local f = CreateFrame("Frame", "Leatrix_PlusGizmo")
f.title:SetText("Wobbly gizmo")
f.count:SetText(("%d gizmos plonked"):format(3))
f.key:SetText("wobbly_key")
'''


def code(en):
    return "Code." + H.djb2(en)


def addon(folder):
    a = Path(folder) / S.FOLDER
    for rel, text in ((S.TOC, "## Version: 9.9.9\nCode.lua\nWhatsNew.lua\n"), ("Code.lua", CODE),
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
        self.assertEqual(S.version(self.addon), "9.9.9")
        for key, text, batch, places, _ in self.rows:
            self.assertEqual(key, code(text))
            self.assertIn(batch, [n for n, _ in R.BATCHES])
            self.assertTrue(places)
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


class Rules(unittest.TestCase):
    def test_pin(self):
        pin = ROOT / "local" / "addons-pinned" / S.FOLDER
        if not (pin / S.TOC).is_file():
            self.skipTest("no pinned Leatrix Plus (tools/pin_addons.py --only Leatrix_Plus)")
        self.assertEqual(S.version(pin), R.PIN, "Leatrix Plus moved: check lp_rules EXCLUDE, AREAS, STAY again, "
                                                "then set PIN")

    def test_ranges(self):
        last = 0
        for a, b, why in R.EXCLUDE:
            self.assertTrue(last < a <= b and why, (a, b))
            last = b
        nums = {n for n, _ in R.BATCHES}
        self.assertEqual(R.AREAS[0][0], 1)
        for (a, b, n, what), nxt in zip(R.AREAS, R.AREAS[1:] + [None]):
            self.assertTrue(a <= b and n in nums and what, (a, b))
            if nxt:
                self.assertEqual(nxt[0], b + 1, "areas leave no gap")
        self.assertEqual(sorted(nums), list(range(1, len(R.BATCHES) + 1)))
        self.assertTrue(all(what for _, what in R.BATCHES))

    def test_tables(self):
        for table in (R.STAY, R.SORTS, R.TOKENS):
            for key in table:
                self.assertRegex(key, r"^Code\.[0-9a-f]{8}$")
        self.assertTrue(all(R.STAY.values()), "each STAY key says why")
        self.assertFalse(set(R.STAY) & set(R.SORTS))
        for letters in R.SORTS.values():
            self.assertRegex(letters, r"^[vfntu]+$")

    def test_keep(self):
        self.assertEqual(R.keep(code("Gizmo7"), "Gizmo7"), (False, "machine word"))
        self.assertEqual(R.keep(code("wobblyGizmo"), "wobblyGizmo"), (False, "machine word"))
        self.assertEqual(R.keep(code("SHIFT-"), "SHIFT-"), (False, "machine word"))
        self.assertEqual(R.keep(code("see www.gizmo.org"), "see www.gizmo.org"), (False, "web address"))
        self.assertEqual(R.keep(code("/ltp wobble"), "/ltp wobble"), (False, "command or key"))
        self.assertEqual(R.keep(code("Wobbly gizmo"), "Wobbly gizmo", "LibStub"), (False, "machine use"))
        self.assertTrue(R.keep(code("Wobbly gizmo"), "Wobbly gizmo", "MakeCB")[0])
        token = next(iter(R.TOKENS))
        self.assertEqual(R.keep(token, "Gizmo", "")[1], "machine word")
        self.assertTrue(R.keep(token, "Gizmo", "L")[0], "a token inside L[...] is shown")

    def test_box(self):
        self.assertEqual(R.box_limit("MakeCB", "Wobble the gizmo"), 30)
        self.assertIsNone(R.box_limit("MakeCB", "Wobbles the gizmo when you plonk."), "a tip wraps")
        self.assertEqual(R.box_limit("CreateButton", "Plonk"), 7)
        self.assertIsNone(R.box_limit("Print", "Gizmo"))
        R.BOX.add(code("Plonk")); R.LONG[code("Plonk")] = 7
        self.addCleanup(R.BOX.discard, code("Plonk"))
        self.assertTrue(R.check(code("Plonk"), "Plonk", "Плонкнути гаджет"))
        self.assertEqual(R.check(code("Plonk"), "Plonk", "Плонк"), [])


class Files(unittest.TestCase):
    def test_toc(self):
        toc = (MOD / "UADD_LeatrixPlus.toc").read_text(encoding="utf-8")
        self.assertRegex(toc, r"(?m)^## OptionalDeps: UALLF, ClassicUA, Leatrix_Plus$")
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
