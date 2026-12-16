"""tools/make_fpf_text.py, tools/fpf_source.py and tools/fpf_rules.py (with tools/key_text.py): which texts are rows, the
checks, a build from made-up review lines, and what UADD_FlightPathFitness's files hold. Made-up English only."""
import re
import sys
import tempfile
import unittest
from pathlib import Path

TOOLS = Path(__file__).resolve().parent
ROOT = TOOLS.parent
sys.path.insert(0, str(TOOLS))
import drift_fpf as D  # noqa: E402
import hashtext as H  # noqa: E402
import key_text as K  # noqa: E402
import make_fpf_text as M  # noqa: E402
import fpf_rules as R  # noqa: E402
import fpf_source as S  # noqa: E402

MOD = ROOT / "UADD_FlightPathFitness"
CODE = '''local f = CreateFrame("Frame", "FlightPathFitnessGizmo")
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

    def test_shown_keys_and_boxes(self):
        for en in ("lower_body", "extraLong", "reps_each_side", "beginner"):
            self.assertIn(en, R.WORDS)
            self.assertTrue(R.keep(code(en), en)[0])
        self.assertFalse(R.keep(code("wobbly"), "wobbly")[0], "other machine words stay out")
        self.assertFalse(R.keep(code("https://wobbly.example/x"), "https://wobbly.example/x")[0], "a link is no text")
        self.assertEqual({r[1] for r in S.source(self.addon)[0]} & set(R.EXTRA), set(R.EXTRA))
        for key in R.BOX:
            self.assertIn(key, R.LONG)
        self.assertTrue(R.check("Code.0e1e39b3", "Start", "Дуже довге слово"), "a popup button box")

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


class Files(unittest.TestCase):
    def test_toc(self):
        toc = (MOD / "UADD_FlightPathFitness.toc").read_text(encoding="utf-8")
        self.assertRegex(toc, r"(?m)^## OptionalDeps: UALLF, ClassicUA, FlightPathFitness$")
        listed = [x.strip() for x in toc.split("\n") if x.strip().endswith(".lua")]
        self.assertEqual(sorted(listed), sorted(p.relative_to(MOD).as_posix() for p in MOD.rglob("*.lua")))
        self.assertEqual([f for f in listed if f.startswith("data/")],
                         [f"data/text{n:02d}.lua" for n in range(1, M.FILES + 1)])

    def test_english_only_with_a_reason(self):
        """Every row of the pinned addon is in our data, stays English by STAY, or is in ENGLISH with why (lesson 97)."""
        a = S.addon_dir(None)
        if not (a and (Path(a) / S.TOC).is_file()):
            self.skipTest(f"{S.FOLDER} is not installed or pinned: no rows to compare")
        ours = set()
        for p in (MOD / "data").glob("*.lua"):
            ours |= set(re.findall(r'^[TS]\["(Code\.[0-9a-f]{8})"\]', p.read_text(encoding="utf-8"), re.M))
        left = {r[0] for r in S.source(a)[0]} - ours - set(R.STAY)
        self.assertEqual(sorted(left - set(R.ENGLISH)), [], "English with no reason: translate it or add it to "
                         "fpf_rules.ENGLISH with why")
        self.assertEqual(sorted(set(R.ENGLISH) - left), [], "stale ENGLISH entries: ours now, or gone from the addon")

    def test_data_holds_hashes_only(self):
        for p in (MOD / "data").glob("*.lua"):
            for line in p.read_text(encoding="utf-8").split("\n"):
                if re.match(r"[TS]\[", line):
                    self.assertRegex(line, r'^[TS]\["Code\.[0-9a-f]{8}"\] = "')


if __name__ == "__main__":
    unittest.main()
