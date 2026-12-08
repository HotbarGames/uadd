"""tools/make_dt_text.py, tools/dt_source.py and tools/dt_rules.py (with tools/key_text.py): which texts are rows, the
checks, a build from made-up review lines, and what UADD_Details's files hold. Made-up English only."""
import re
import sys
import tempfile
import unittest
from pathlib import Path

TOOLS = Path(__file__).resolve().parent
ROOT = TOOLS.parent
sys.path.insert(0, str(TOOLS))
import drift_dt as D  # noqa: E402
import hashtext as H  # noqa: E402
import key_text as K  # noqa: E402
import make_dt_text as M  # noqa: E402
import dt_rules as R  # noqa: E402
import dt_source as S  # noqa: E402

MOD = ROOT / "UADD_Details"
CODE = '''local Loc = LibStub("AceLocale-3.0"):GetLocale("Details")
local f = CreateFrame("Frame", "DetailsGizmo")
f.title:SetText("Wobbly gizmo")
f.count:SetText(format("%d gizmos plonked", 3))
f.key:SetText("wobbly_key")
f.loc:SetText(Loc["STRING_WOBBLY"])
f.help:SetText(Loc["STRING_SLASH_SHOW"])
print("Wobbly print line")
Details:Msg("(debug) wobbly gizmo dumped")
Details:Msg("Wobbly gizmo failed:", err)
local b = DF:CreateButton(f, nil, 80, 20, "Wobble")
'''
LOCALE = '''local L = LibStub("AceLocale-3.0"):NewLocale("Details", "enUS", true)
L["STRING_WOBBLY"] = "Wobbly locale text"
L["STRING_SLASH_SHOW"] = "wobble"
L["STRING_UNUSED"] = "Unused wobbly text"
'''
FILES = ((S.TOC, "## Version: 9.9.9\nlocales\\Details-enUS.lua\nCode.lua\nWhatsNew.lua\nframes\\window_news.lua\n"),
         ("Code.lua", CODE), (S.LOCALE, LOCALE), ("WhatsNew.lua", 'f:SetText("Newer wobbly gizmo")\n'),
         ("frames/window_news.lua", 'f:SetText("Newest wobbly gizmo")\n'))


def code(en):
    return "Code." + H.djb2(en)


def addon(folder, files=FILES):
    a = Path(folder) / S.FOLDER
    for rel, text in files:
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

    def test_locale_and_places(self):
        en = {r[1] for r in self.rows}
        self.assertIn("Wobbly locale text", en, "a Loc value the code reads is a row")
        self.assertNotIn("Unused wobbly text", en, "a Loc value no loaded file reads is not")
        self.assertNotIn("wobble", en, "a slash word stays English (STAY_LOC, lesson 14)")
        self.assertNotIn("Newest wobbly gizmo", en, "the news window is out (FILES_OUT)")
        self.assertNotIn("Wobbly print line", en, "print is not a shown place")
        self.assertNotIn("(debug) wobbly gizmo dumped", en, "developer output")
        self.assertNotIn("Wobbly gizmo failed:", en, "a piece glued to values")
        self.assertNotIn("wobbly_key", en)
        self.assertIn("Wobble", en)
        self.assertIn(code("Wobble"), R.BOX, "a button is a fixed box")
        self.assertTrue(R.check(code("Wobble"), "Wobble", "Дуже довге хитання"), "too long for its box")
        self.assertEqual(R.check(code("Wobble"), "Wobble", "Хитання"), [])

    def test_keep_range_anchor(self):
        files = FILES + (("functions/slash.lua", 'Details:Msg("Wobbly slash line")\n'),)
        a = addon(Path(self.dir.name) / "b", ((S.TOC, FILES[0][1] + "functions\\slash.lua\n"), *files[1:]))
        with self.assertRaises(SystemExit, msg="an anchor of KEEP_RANGES is gone: the tool stops (lesson 60)"):
            S.source(a)

    def test_split(self):
        rows = [[code(f"wobble {i}"), f"wobble {i}", 1 + (i >= 700), [("x.lua", i)], ""] for i in range(1000)]
        out = R.split(rows)
        sizes = {}
        for r in out:
            sizes[r[2]] = sizes.get(r[2], 0) + 1
        self.assertEqual(sorted(sizes.values()), [232, 234, 234, 300], "equal parts; a group starts a batch")
        self.assertEqual([n for n, _ in R.BATCHES], [1, 2, 3, 4])
        self.assertTrue(all(n <= R.MAX_BATCH for n in sizes.values()))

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


class Real(unittest.TestCase):
    def test_every_slot_sorted(self):
        """Each slot of every real template has its letter in SORTS (or is a value by its form)."""
        a = S.addon_dir()
        if not (Path(a) / S.TOC).is_file():
            self.skipTest("Details not found (pin or UADD_ADDONS_DIR)")
        rows, _ = S.source(a)
        self.assertTrue(rows)
        loose = [r[0] for r in rows if None in R.sorts(r[0], r[1])]
        self.assertEqual(loose, [], "add their letters to dt_rules.SORTS (read each call site)")


class Files(unittest.TestCase):
    def test_toc(self):
        toc = (MOD / "UADD_Details.toc").read_text(encoding="utf-8")
        self.assertRegex(toc, r"(?m)^## OptionalDeps: UALLF, ClassicUA, Details$")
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
