"""tools/make_gb_text.py, tools/gb_source.py and tools/gb_rules.py (with tools/key_text.py): which texts are rows, the
checks, a build from made-up review lines, and what UADD_GlowingBars's files hold. Made-up English only."""
import re
import sys
import tempfile
import unittest
from pathlib import Path

TOOLS = Path(__file__).resolve().parent
ROOT = TOOLS.parent
sys.path.insert(0, str(TOOLS))
import drift_gb as D  # noqa: E402
import hashtext as H  # noqa: E402
import key_text as K  # noqa: E402
import make_gb_text as M  # noqa: E402
import gb_rules as R  # noqa: E402
import gb_source as S  # noqa: E402

MOD = ROOT / "UADD_GlowingBars"
CODE = '''local f = CreateFrame("Frame", "GlowingBarsGizmo")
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


TSTL = '''local ____modules = {}
____modules = {
["lualib_bundle"] = function(...)
error("Wobbly runtime gizmo")
 end,
["addons.glowing-bars.src.locale.texts_constants"] = function(...)
local ____exports = {}
____exports.TEXTS = {
    TAB_GIZMO = "Gizmos",
    OPT_COLOUR = "Colour:",
    COMPARE_UNDER = "under",
}
 end,
["addons.glowing-bars.src.locale.help-texts_constants"] = function(...)
local ____exports = {HELP_GIZMO = "A wobbly gizmo helps."}
 end,
["addons.glowing-bars.src.changelog.release-notes_generated"] = function(...)
local ____exports = {RELEASE_NOTES = {{text = "New: wobbly gizmos plonk."}}}
 end,
["addons.glowing-bars.src.options.scan-report"] = function(...)
local x = "gizmos read "
 end,
["addons.glowing-bars.src.options.thing"] = function(...)
self.bus:emit("gizmo.changed")
local y = require("addons.glowing-bars.src.locale.texts_constants")
f:SetText("Plonk the gizmo")
 end,
}
'''


class Modules(unittest.TestCase):
    """The TSTL module ranges: whole modules left out by name, batches by module, generic filters."""

    def setUp(self):
        self.dir = tempfile.TemporaryDirectory()
        self.addCleanup(self.dir.cleanup)
        a = Path(self.dir.name) / S.FOLDER
        a.mkdir()
        (a / S.TOC).write_text("## Version: 9.9.9\nGlowingBars.lua\n", encoding="utf-8")
        (a / "GlowingBars.lua").write_text(TSTL, encoding="utf-8")
        self.rows, self.why = S.source(a)
        self.en = {r[1]: r for r in self.rows}

    def test_left_out(self):
        for en in ("Wobbly runtime gizmo", "New: wobbly gizmos plonk.", "gizmos read ", "gizmo.changed"):
            self.assertNotIn(en, self.en)
        for en in ("Gizmos", "A wobbly gizmo helps.", "Plonk the gizmo"):
            self.assertIn(en, self.en)

    def test_batches_by_module(self):
        self.assertEqual(self.en["Gizmos"][2], 1)
        self.assertEqual(self.en["A wobbly gizmo helps."][2], 2)
        self.assertEqual(self.en["Gizmos"][4], "TAB_GIZMO", "the note names its locale key")

    def test_keep_and_words(self):
        key = code("Colour:")
        self.assertNotIn("Colour:", self.en, "a label with a colon is left out unless in KEEP")
        old = dict(R.KEEP)
        self.addCleanup(lambda: (R.KEEP.clear(), R.KEEP.update(old)))
        R.KEEP[key] = "a label"
        self.assertEqual(R.keep(key, "Colour:"), (True, ""))
        self.assertEqual(R.keep(code("under"), "under")[0], False, "a lower-case word only through WORDS")


class Real(unittest.TestCase):
    """Every hash in gb_rules names a literal of the pinned Glowing Bars (an update that changes one shows here)."""

    @classmethod
    def setUpClass(cls):
        a = S.addon_dir()
        if not (a / S.TOC).is_file():
            raise unittest.SkipTest("Glowing Bars is not installed or pinned")
        cls.lits = {code(en) for f in S.files(a) for en, *_ in S.LL.literals(a / f)}
        cls.rows = {r[0]: r for r in S.source(a)[0]}

    def test_hashes_known(self):
        for name, table in (("KEEP", R.KEEP), ("NOT_SHOWN", R.NOT_SHOWN), ("SORTS", R.SORTS), ("STAY", R.STAY),
                            ("NOTES", R.NOTES), ("BOX", R.BOX), ("ROUTED", R.ROUTED)):
            gone = sorted(set(table) - self.lits)
            self.assertFalse(gone, f"{name}: no such literal in Glowing Bars {S.version(S.addon_dir())}")

    def test_rows(self):
        for k in list(R.KEEP) + list(R.ROUTED) + [k for k in R.BOX]:
            self.assertIn(k, self.rows, f"{k} must be a row")
        for k in list(R.STAY) + list(R.NOT_SHOWN):
            self.assertNotIn(k, self.rows)
        for k, letters in R.SORTS.items():
            if k in self.rows:
                en = self.rows[k][1]
                self.assertEqual(len(letters), len(K.slots(en)), f"{k}: a letter per slot")
                self.assertNotIn(None, R.sorts(k, en))
        for k, (_, en, *_) in self.rows.items():
            self.assertNotIn(None, R.sorts(k, en), f"{k}: a %s slot with no letter in SORTS")

    def test_batches(self):
        sizes = {}
        for r in self.rows.values():
            sizes[r[2]] = sizes.get(r[2], 0) + 1
        self.assertEqual(sorted(sizes), [n for n, _ in R.BATCHES])
        self.assertTrue(all(n <= R.MAX_BATCH for n in sizes.values()))


class Files(unittest.TestCase):
    def test_toc(self):
        toc = (MOD / "UADD_GlowingBars.toc").read_text(encoding="utf-8")
        self.assertRegex(toc, r"(?m)^## OptionalDeps: UALLF, ClassicUA, GlowingBars$")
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
