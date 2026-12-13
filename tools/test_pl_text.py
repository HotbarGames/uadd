"""tools/make_pl_text.py, tools/pl_source.py and tools/pl_rules.py (with tools/key_text.py): which texts are rows, the
checks, a build from made-up review lines, and what UADD_Plater's files hold. Made-up English only."""
import re
import sys
import tempfile
import unittest
from pathlib import Path

TOOLS = Path(__file__).resolve().parent
ROOT = TOOLS.parent
sys.path.insert(0, str(TOOLS))
import drift_pl as D  # noqa: E402
import hashtext as H  # noqa: E402
import key_text as K  # noqa: E402
import lua_literals as LL  # noqa: E402
import make_pl_text as M  # noqa: E402
import pl_rules as R  # noqa: E402
import pl_source as S  # noqa: E402

MOD = ROOT / "UADD_Plater"
CODE = '''local LOC = DF.Language.GetLanguageTable("Plater")
local f = CreateFrame("Frame", "PlaterGizmo")
f.title:SetText("Wobbly gizmo")
f.count:SetText(format("%d gizmos plonked", 3))
f.key:SetText("wobbly_key")
f.loc:SetText(LOC["WOBBLY_LOC"])
local menu = {
    {type = "label", get = function() return "Wobbly label:" end, text_template = DF:GetTemplate("font", "X")},
    {type = "toggle", name = "WOBBLY_NAME", desc = "Plain wobbly desc."},
    {type = "range", name = string.format("|T%s:16:16|t @WOBBLY_NAME@", icon)},
}
print("Wobbly print line")
local b = DF:CreateButton(f, nil, 80, 20, "Wobble")
'''
LOCALE = '''local L = DF.Language.RegisterLanguage("Plater", "enUS")
L["WOBBLY_LOC"] = "Old wobbly locale text"
L["WOBBLY_LOC"] = "Wobbly locale text"
L["WOBBLY_NAME"] = "Wobbly name"
L["WOBBLY_UNUSED"] = "Unused wobbly text"
'''
FILES = ((S.TOC, "## Version: 9.9.9\nlocales\\enUS.lua\nCode.lua\nPlater_ChangeLog.lua\nPlater_ScriptLibrary.lua\n"),
         ("Code.lua", CODE), (S.LOCALE, LOCALE), ("Plater_ChangeLog.lua", 'f:SetText("Newer wobbly gizmo")\n'),
         ("Plater_ScriptLibrary.lua", 'f:SetText("Saved wobbly script")\n'))


def code(en):
    return "Code." + H.djb2(en)


def addon(folder, files=FILES):
    a = Path(folder) / S.FOLDER
    for rel, text in files:
        (a / rel).parent.mkdir(parents=True, exist_ok=True)
        (a / rel).write_text(text, encoding="utf-8")
    return a


def pinned():
    a = S.addon_dir()
    if not (Path(a) / S.TOC).is_file():
        raise unittest.SkipTest("Plater not found (pin or UADD_ADDONS_DIR)")
    return Path(a)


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
        self.assertNotIn("Newer wobbly gizmo", en, "the changelog stays English (lesson 43)")
        self.assertNotIn("Saved wobbly script", en, "the script library is saved and matched by name (lesson 14)")
        self.assertEqual(S.version(self.addon), "9.9.9")
        for key, text, batch, places, _ in self.rows:
            self.assertEqual(key, code(text))
            self.assertIn(batch, [n for n, _ in R.BATCHES])
            self.assertTrue(places)
        self.assertEqual([r[1] for r in D.extract(self.addon)], [r[0] for r in self.rows])

    def test_locale_and_places(self):
        en = {r[1] for r in self.rows}
        self.assertIn("Wobbly locale text", en, "a phrase the code reads is a row; the key's last line wins")
        self.assertNotIn("Old wobbly locale text", en)
        self.assertNotIn("Unused wobbly text", en, "a phrase no loaded file reads is not")
        self.assertIn("Wobbly name", en, "a bare phrase key in a menu's name= is drawn as its value")
        self.assertIn("|T%s:16:16|t Wobbly name", en, "an @KEY@ embed is hashed as drawn")
        self.assertIn("Wobbly label:", en, "a label row's getter, after other quotes on its line")
        self.assertIn("Plain wobbly desc.", en)
        self.assertNotIn("Wobbly print line", en, "print is not a shown place")
        self.assertNotIn("wobbly_key", en)
        self.assertIn("Wobble", en)
        self.assertIn(code("Wobble"), R.BOX, "a button is a fixed box")
        self.assertTrue(R.check(code("Wobble"), "Wobble", "Дуже довге хитання"), "too long for its box")
        self.assertEqual(R.check(code("Wobble"), "Wobble", "Хитання"), [])

    def test_join_text(self):
        lua = 'local x = "Wobbly head:"\nx = x .. "\\nline one" --note\nx = x .. "\\nversion " .. Gizmo.Ver() .. "|r"\n'
        self.assertEqual(S.join_text(lua), "Wobbly head:\nline one\nversion %s|r")
        self.assertEqual(S.join_text('local y = "50% wobble"\ny = y .. " more"\n'), "50%% wobble more")

    def test_box_fits(self):
        self.assertTrue(R.fits("Хитке колесо", 13, 2))
        self.assertFalse(R.fits("Дуже-дуже-дуже-довге-хитання", 13, 2))

    def test_split(self):
        rows = [[code(f"wobble {i}"), f"wobble {i}", 1 + (i >= 700), [("x.lua", i)], ""] for i in range(1000)]
        sizes = {}
        for r in R.split(rows):
            sizes[r[2]] = sizes.get(r[2], 0) + 1
        self.assertEqual(sorted(sizes.values()), [232, 234, 234, 300], "equal parts; a group starts a batch")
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
    @classmethod
    def setUpClass(cls):
        cls.addon = pinned()
        cls.rows = {r[0]: r for r in S.source(cls.addon)[0]}

    def test_every_slot_sorted(self):
        """Each slot of every real template has its letter in SORTS (or is a value by its form)."""
        self.assertTrue(self.rows)
        loose = [k for k, r in self.rows.items() if None in R.sorts(k, r[1])]
        self.assertEqual(loose, [], "add their letters to pl_rules.SORTS (read each call site)")

    def test_anchors(self):
        """Each JOINS, LISTS, AREAS and TABS anchor is in the pinned code (lesson 60): a lost one stops the tool or
        moves rows, so the update reads the new lines."""
        for f, a, b, n, _ in R.JOINS:
            lines = (self.addon / f).read_text(encoding="utf-8", errors="replace").split("\n")
            self.assertNotIn(None, S.nth(lines, a, n, b), (f, a))
        for f, a in R.LISTS:
            lines = (self.addon / f).read_text(encoding="utf-8", errors="replace").split("\n")
            self.assertNotIn(None, S.anchored(lines, a, "}"), (f, a))
        for f, marks in S.AREAS.items():
            lines = (self.addon / f).read_text(encoding="utf-8", errors="replace").split("\n")
            for a, _g in marks:
                self.assertIsNotNone(S.anchored(lines, a)[0], (f, a))
        lines = (self.addon / S.TABS[0]).read_text(encoding="utf-8", errors="replace").split("\n")
        self.assertNotIn(None, S.anchored(lines, *S.TABS[1:]))

    def test_joined_glued_and_picked(self):
        """Joined and glued texts are rows with sorted slots; each PICKED hash is a row; a STAY hash is none."""
        made = [k for k, r in self.rows.items() if r[4].endswith(("joined from literals", "glued from literals"))
                or k in R.SORTS and k not in R.PICKED]
        self.assertGreaterEqual(len([k for k in self.rows if R.SORTS.get(k)]), len(R.JOINS) + len(R.GLUED) - 3)
        self.assertTrue(made)
        for k in R.PICKED:
            self.assertIn(k, self.rows, f"PICKED {k} is gone: look at the library again")
        for k in R.STAY:
            self.assertNotIn(k, self.rows)

    def test_no_hash_clash(self):
        """No two different English texts share a hash when one is in our data (not STAY): every shown Plater text,
        every literal and phrase of its loaded files, and every literal of libs/DF that DF draws. Prints the hash
        only."""
        seen = {}
        for p in S.places(self.addon):
            seen.setdefault(p[3], set()).add(p[2])
        for f in sorted((self.addon / "libs" / "DF").glob("*.lua")):
            for en, _line, _left, _ctx in LL.literals(f):
                seen.setdefault(code(en), set()).add(en)
        for k, r in self.rows.items():
            seen.setdefault(k, set()).add(r[1])
        clash = sorted(k for k in self.rows if k not in R.STAY and len(seen[k] - {""}) > 1)
        self.assertEqual(clash, [], "two English texts share these hashes: STAY them or match by exact text")

    def test_boxes(self):
        """The options window's tabs and the narrow buttons have a box; the check refuses a longer Ukrainian."""
        self.assertTrue([k for k, v in R.BOX.items() if v == R.TAB], "the tab buttons are boxes")
        k, (n, lines) = next((k, v) for k, v in R.BOX.items() if k in self.rows)
        self.assertIn("box", self.rows[k][4])
        self.assertTrue(R.check(k, self.rows[k][1], "щ" * (n * lines + 5)))


class Files(unittest.TestCase):
    def test_toc(self):
        toc = (MOD / "UADD_Plater.toc").read_text(encoding="utf-8")
        self.assertRegex(toc, r"(?m)^## OptionalDeps: UALLF, ClassicUA, Plater$")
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
