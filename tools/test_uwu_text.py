"""tools/make_uwu_text.py, tools/uwu_source.py and tools/uwu_rules.py (with tools/key_text.py): which texts are rows, the
checks, a build from made-up review lines, and what UADD_ForeverUwU's files hold. Made-up English only."""
import re
import sys
import tempfile
import unittest
from pathlib import Path

TOOLS = Path(__file__).resolve().parent
ROOT = TOOLS.parent
sys.path.insert(0, str(TOOLS))
import drift_uwu as D  # noqa: E402
import hashtext as H  # noqa: E402
import key_text as K  # noqa: E402
import make_uwu_text as M  # noqa: E402
import uwu_rules as R  # noqa: E402
import uwu_source as S  # noqa: E402

MOD = ROOT / "UADD_ForeverUwU"
CODE = '''local f = CreateFrame("Frame", "ForeverUwUGizmo")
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


    def test_plural_ending(self):
        en = "%d wobbly gizmo%s, plonked."
        R.SORTS[code(en)] = "vp"
        self.addCleanup(R.SORTS.pop, code(en))
        self.assertEqual(R.check(code(en), en, "%d {хиткий гаджет|хиткі гаджети|хитких гаджетів}, плонкнуто."), [])
        self.assertTrue(R.check(code(en), en, "%d хиткий гаджет%s, плонкнуто."), "the ending slot stays out")
        self.assertTrue(R.check(code(en), en, "%d хитких гаджетів, плонкнуто."), "a plural is a must")

    def test_hint_limits(self):
        """The two unwrapped hints (Sounds, Emotes) have a letter limit: a longer UA is refused."""
        for key in ("Code.7a543ef8", "Code.26e59d77"):
            self.assertIn(key, R.BOX)
            en = "Untick a wobbly gizmo to keep it quiet."
            fits, over = "Ж" * R.LONG[key], "Ж" * (R.LONG[key] + 1)
            self.assertFalse([p for p in R.check(key, en, fits) if "too long" in p])
            self.assertTrue([p for p in R.check(key, en, over) if "too long" in p])

    def test_commands_stay(self):
        for en in ("/wobble, /gizmo", "/wobble"):
            self.assertFalse(R.keep(code(en), en)[0])


PIN = S.addon_dir(None)


@unittest.skipUnless((Path(PIN) / S.TOC).is_file(), "no Forever UwU to read")
class Pinned(unittest.TestCase):
    """The real addon: the Mochiy lock (decision 1), the glued lines, the prints kept to the chosen ones."""
    @classmethod
    def setUpClass(cls):
        cls.rows, cls.why = S.source(PIN)
        cls.keys = {r[0] for r in cls.rows}
        cls.every = {}
        for f in S.files(PIN):
            for en, *_ in S.LL.literals(Path(PIN) / f):
                cls.every[code(en)] = en

    def test_mochiy_never_a_row(self):
        for k in R.MOCHIY:
            self.assertIn(k, self.every, f"{k}: the Mochiy anchor is gone from the addon: look again (uwu_rules)")
            self.assertNotIn(k, self.keys)
            self.assertIn(k, R.STAY)
        for f in ("Captions.lua", "Bubble.lua"):
            self.assertTrue(f.startswith(S.FILES_OUT) or f in S.FILES_OUT, f)

    def test_glued_lines_found(self):
        self.assertNotIn("glued line gone", self.why)
        for _, parts, letters, _ in R.SYNTH:
            for p in parts:
                if p.startswith("Code.") and p not in R.ALONE:
                    self.assertIn(p, R.STAY, f"{p}: a piece of a glued line is no row of its own (lesson 6)")
                    self.assertNotIn(p, self.keys)

    def test_prints_only_the_chosen(self):
        for key, _, _, places, _ in self.rows:
            if places[0][0] == "ForeverUwU.lua" and key in self.every:
                self.assertIn(key, R.ONLY["ForeverUwU.lua"])

    def test_data_has_no_stay(self):
        for p in (MOD / "data").glob("*.lua"):
            text = p.read_text(encoding="utf-8")
            for k in R.STAY:
                self.assertNotIn(f'T["{k}"]', text, f"{k} stays English: {R.STAY[k]}")


class Files(unittest.TestCase):
    def test_toc(self):
        toc = (MOD / "UADD_ForeverUwU.toc").read_text(encoding="utf-8")
        self.assertRegex(toc, r"(?m)^## OptionalDeps: UALLF, ClassicUA, ForeverUwU$")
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
