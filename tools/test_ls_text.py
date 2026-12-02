"""tools/make_ls_text.py, tools/ls_source.py and tools/ls_rules.py (with tools/key_text.py): which texts are rows, the
checks, the box limits, a build from made-up review lines, and what UADD_LeatrixSounds's files hold. Made-up English
only; the pin's English is read at test time and never printed."""
import re
import sys
import tempfile
import unittest
from pathlib import Path

TOOLS = Path(__file__).resolve().parent
ROOT = TOOLS.parent
sys.path.insert(0, str(TOOLS))
import drift_ls as D  # noqa: E402
import hashtext as H  # noqa: E402
import key_text as K  # noqa: E402
import make_ls_text as M  # noqa: E402
import ls_rules as R  # noqa: E402
import ls_source as S  # noqa: E402

MOD = ROOT / "UADD_LeatrixSounds"
PIN = ROOT / "local" / "addons-pinned" / S.FOLDER
LOCALE = '''local void, ns = ...
local L = setmetatable({}, {__index = function(t, k) return k end})
ns.L = L
if GameLocale == "deDE" then
	L["Wobbly gizmo"] = "Wackel"
	L["%d gizmos plonked"] = "%d Plonks"
	L["Plonk"] = "Plonk"
	L["Gizmo lost"] = "Weg"
end
if GameLocale == "frFR" then
	L["Wobbly gizmo"] = "Gizmo"
	L["Spare gizmo"] = "Gizmo"
end
'''
# Line numbers matter: they fall in ls_rules' ranges at the pin (EXCLUDE 19-45, SHOWN 4042-4054, a box at 1013).
MAIN = {1: 'local void, ns = ...', 2: 'local L = ns.L', 3: 'f.title:SetText(L["Wobbly gizmo"])',
        4: 'f.count:SetText(format(L["%d gizmos plonked"], 3))', 5: 'f.key = "wobbly_key"',
        6: 'f.other:SetText(L["Keyless gizmo"])', 30: 'print(L["Gizmo lost"])',
        1013: 'local b = CreateButton("PlonkButton", f, "Plonk", "LEFT", 0, 0, 86, 25)',
        4047: 'local roles = { soundwobbleid = "Wobble role" }'}


def code(en):
    return "Code." + H.djb2(en)


def addon(folder):
    a = Path(folder) / S.FOLDER
    main = "\n".join(MAIN.get(i, "") for i in range(1, max(MAIN) + 1)) + "\n"
    for rel, text in ((S.TOC, f"## Version: 9.9.9\n{S.LOCALE}\n{S.MAIN}\nWhatsNew.lua\n"), (S.LOCALE, LOCALE),
                      (S.MAIN, main), ("WhatsNew.lua", 'f:SetText(L["Newer wobbly gizmo"])\n')):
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
        en = [r[1] for r in self.rows]
        for x in ("Wobbly gizmo", "%d gizmos plonked", "Plonk", "Spare gizmo", "Keyless gizmo", "Wobble role"):
            self.assertIn(x, en)
        self.assertNotIn("Gizmo lost", en, "a key used only in an EXCLUDE range is left out")
        self.assertNotIn("wobbly_key", en, "a plain literal is no row")
        self.assertNotIn("Newer wobbly gizmo", en, "only the main and locale files are read")
        self.assertNotIn("Wackel", en, "locale values (other languages) are never rows")
        self.assertEqual(S.version(self.addon), "9.9.9")
        for key, text, batch, places, _ in self.rows:
            self.assertEqual(key, code(text))
            self.assertIn(batch, [n for n, _ in R.BATCHES])
            self.assertTrue(places)
        spare = next(r for r in self.rows if r[1] == "Spare gizmo")
        self.assertEqual(spare[3], [(S.LOCALE, 12)], "a key not in the code keeps its locale line")
        self.assertEqual(en[-1], "Spare gizmo", "keys not in the code come last")
        self.assertEqual([r[1] for r in D.extract(self.addon)], [r[0] for r in self.rows])

    def test_box_note(self):
        plonk = next(r for r in self.rows if r[1] == "Plonk")
        self.assertIn("box: at most 8 letters", plonk[4])
        self.assertIn(f"{S.MAIN}:1013", plonk[4])
        self.assertEqual(R.check(plonk[0], "Plonk", "Плонкнути гаджет")[-1][:20], "too long for its box")
        self.assertEqual(R.check(plonk[0], "Plonk", "Плонк"), [])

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

    def test_build_from_filled_review(self):
        from glossary import Glossary
        local = Path(self.dir.name) / "local"
        M.review(self.rows, local)
        fill = {"Wobbly gizmo": "Хиткий гаджет", "%d gizmos plonked": "%d {гаджет|гаджети|гаджетів} плонкнуто",
                "Plonk": "Плонкнути гаджет"}           # the last is too long for its 8-letter box
        for p in sorted(local.glob("review_*.txt")):
            lines, en = p.read_text(encoding="utf-8").split("\n"), None
            for i, line in enumerate(lines):
                if line.startswith("EN: "):
                    en = K.unesc(line[4:])
                elif line.startswith("UA:") and en in fill:
                    lines[i] = "UA: " + K.esc(fill[en])
            p.write_text("\n".join(lines), encoding="utf-8")
        entries, res = K.build(M, self.rows, Glossary(), local)
        self.assertEqual(res["done"], 2)
        self.assertEqual([k for k, _ in res["bad"]], [code("Plonk")])
        K.write_data(M, entries, "9.9.9", Path(self.dir.name) / "out")
        out = (Path(self.dir.name) / "out" / "text01.lua").read_text(encoding="utf-8")
        self.assertIn(f'S["{code("%d gizmos plonked")}"] = "v"', out)
        self.assertNotIn("gizmo", out.lower().replace("ns.", ""), "no English in the data")


class Rules(unittest.TestCase):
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
        for a, b, letters, plus, what in R.BOXES:
            self.assertTrue(a <= b and what and (letters > 0 or plus >= 0), (a, b))
        for a, b, text in R.LINE_NOTES + [(a, b, w) for a, b, w in R.SHOWN]:
            self.assertTrue(a <= b and text, (a, b))

    def test_tables(self):
        for table in (R.STAY, R.SORTS):
            for key in table:
                self.assertRegex(key, r"^Code\.[0-9a-f]{8}$")
        self.assertRegex(R.INNER, r"^Code\.[0-9a-f]{8}$")
        self.assertTrue(all(R.STAY.values()), "each STAY key says why")
        self.assertFalse(set(R.STAY) & set(R.SORTS))
        for letters in R.SORTS.values():
            self.assertRegex(letters, r"^[vfntu]+$")

    def test_keep(self):
        self.assertTrue(R.keep(code("No"), "No", "L")[0], "a two-letter locale key is shown")
        self.assertTrue(R.keep(code("%d of %d"), "%d of %d", "L")[0])
        self.assertEqual(R.keep(code("Ab"), "Ab")[1], "format piece")
        stay = next(iter(R.STAY))
        self.assertEqual(R.keep(stay, "Gizmo", "L"), (False, "stays English"))

    def test_box(self):
        self.assertEqual(R.box_of("Plonk", [1013])[0], 8)
        self.assertEqual(R.box_of("Plonk", [891])[0], 5, "letters 0: the English length")
        self.assertEqual(R.box_of("Plonk", [2813])[0], 6, "a tab: English + 1")
        self.assertEqual(R.box_of("Plonk", [1013, 891])[0], 5, "the narrowest use wins")
        self.assertIsNone(R.box_of("Plonk", [1]))


class Pin(unittest.TestCase):
    """The pinned Leatrix Sounds (read at test time; nothing of it is printed)."""

    def setUp(self):
        if not (PIN / S.TOC).is_file():
            self.skipTest("no pinned Leatrix Sounds (tools/pin_addons.py --only Leatrix_Sounds)")
        self.rows, self.why = S.source(PIN)

    def test_version(self):
        self.assertEqual(S.version(PIN), R.PIN, "Leatrix Sounds moved: check ls_rules EXCLUDE, SHOWN, AREAS, BOXES, "
                                                "LINE_NOTES and STAY again, then set PIN")

    def test_rows(self):
        keys = S.locale_keys(PIN / S.LOCALE)
        got = {r[0] for r in self.rows}
        cands = {"Code." + H.djb2(en) for en, *_ in S.candidates(PIN)}
        self.assertFalse(set(R.STAY) - cands, "a STAY key no longer in the addon")
        self.assertFalse(set(R.SORTS) - got, "a SORTS key is no row")
        self.assertIn(R.INNER, got)
        self.assertFalse([r for r in self.rows if r[1] not in keys], "each row is a key of some language block "
                                                                     "(the keyless role label: of the later ones)")
        self.assertEqual(len(self.rows), 214)   # 213 + the help title on Forever (line 25)
        self.assertEqual(sorted({r[2] for r in self.rows}), [1, 2])
        for r in self.rows:
            self.assertIn(S.MAIN, r[4], "each key is found in the code")
            limit = R.LONG.get(r[0])
            if limit:
                self.assertLessEqual(len(re.sub(r"%[sd]", "", r[1])), limit, "the English fits its own box")


class Files(unittest.TestCase):
    def test_toc(self):
        toc = (MOD / "UADD_LeatrixSounds.toc").read_text(encoding="utf-8")
        self.assertRegex(toc, r"(?m)^## OptionalDeps: UALLF, ClassicUA, Leatrix_Sounds$")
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
