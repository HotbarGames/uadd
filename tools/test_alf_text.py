"""tools/make_alf_text.py, tools/alf_source.py and tools/alf_rules.py (with tools/key_text.py): which texts are rows,
which stay English or are game names, the checks, a build from made-up review lines, and what UADD_AtlasLoot's files
hold. Made-up English only; tests that read the pinned AtlasLoot skip when it is missing."""
import re
import sys
import tempfile
import unittest
from pathlib import Path

TOOLS = Path(__file__).resolve().parent
ROOT = TOOLS.parent
sys.path.insert(0, str(TOOLS))
import alf_rules as R  # noqa: E402
import alf_source as S  # noqa: E402
import drift_alf as D  # noqa: E402
import hashtext as H  # noqa: E402
import key_text as K  # noqa: E402
import make_alf_text as M  # noqa: E402

MOD = ROOT / "UADD_AtlasLoot"
CORE = '''local AL = AtlasLoot.Locales
f.title:SetText(AL["Wobbly gizmo"])
f.count:SetText(format(AL["%d gizmos for %s"], 3, name))
f.key:SetText(AL["Forever"])
'''
DATA = '''local AL = AtlasLoot.Locales
data["X"] = { name = AL["Gizmo the Plonker"], { 1, 2 }, { 3, "", AL["Plonk Hall"] } }
'''


def code(en):
    return "Code." + H.djb2(en)


def fake(folder):
    root = Path(folder)
    for sub, toc, files in ((S.FOLDER, S.TOC, {"Core.lua": CORE}),
                            ("AtlasLootClassic_DungeonsAndRaids", "AtlasLootClassic_DungeonsAndRaids.toc",
                             {"data.lua": DATA})):
        (root / sub).mkdir(parents=True, exist_ok=True)
        (root / sub / toc).write_text("## Version: 9.9.9\n" + "\n".join(files) + "\n", encoding="utf-8")
        for n, t in files.items():
            (root / sub / n).write_text(t, encoding="utf-8")
    return root / S.FOLDER


def find_addon():
    try:
        a = S.addon_dir()
    except Exception:
        return None
    return a if (Path(a) / S.TOC).is_file() else None


ADDON = find_addon()


class Checks(unittest.TestCase):
    def test_edge_spaces_stay(self):
        self.assertTrue(M.check(code("Wobbly gizmo "), "Wobbly gizmo ", "Хиткий гвинтик"))
        self.assertEqual(M.check(code("Wobbly gizmo "), "Wobbly gizmo ", "Хиткий гвинтик "), [])
        self.assertTrue(M.check(code(" Wobbly gizmo"), " Wobbly gizmo", "Хиткий гвинтик"))

    def test_colour_codes_and_slots(self):
        en = "|cff33ff99Wobbly|r %d gizmo"
        self.assertTrue(M.check(code(en), en, "Хиткий %d гвинтик"))
        self.assertTrue(M.check(code(en), en, "|cff33ff99Хиткий|r гвинтик"))
        self.assertEqual(M.check(code(en), en, "|cff33ff99Хиткий|r %d гвинтик"), [])

    def test_stay_and_stay_literals_are_not_rows(self):
        for key in R.STAY:
            self.assertFalse(R.keep(key)[0] and not R.classify(key, [("AtlasLootClassic", "o")])[0] == "stay", key)
        self.assertEqual(R.classify("Forever", [("AtlasLootClassic", "o")])[0], "stay")
        self.assertEqual(R.classify("Wobbly gizmo", [("AtlasLootClassic", "o")])[0], "own")

    def test_game_by_where_it_sits(self):
        d = "AtlasLootClassic_DungeonsAndRaids"
        self.assertEqual(R.classify("Gizmo the Plonker", [(d, "N")])[0], "game")
        self.assertEqual(R.classify("Gizmo the Plonker", [("AtlasLootClassic", "o")])[0], "own")

    def test_game_kinds_map_to_name_kinds(self):
        self.assertTrue(set(R.GAME_NAME.values()) <= {"npc", "zone", "item", "text"})

    def test_sorts_are_real_slot_counts(self):
        for en, letters in R.SORTS.items():
            slots = [m for m in K.SLOT.finditer(en) if m.group(0) != "%%"]
            self.assertEqual(len(letters), len(slots), en)
            self.assertTrue(set(letters) <= set("vfntu"), en)


class Build(unittest.TestCase):
    ROWS = [(code("Wobbly gizmo "), "Wobbly gizmo ", 1, [], "A"), (code("Plain gizmo"), "Plain gizmo", 1, [], "B"),
            (code("Bent gizmo "), "Bent gizmo ", 1, [], "C")]
    UAS = {code("Wobbly gizmo "): "Хиткий гвинтик ", code("Bent gizmo "): "Зігнутий"}

    def test_build_keeps_good_and_is_stable(self):
        with tempfile.TemporaryDirectory() as d:
            out = []
            for i, (key, en, *_) in enumerate(self.ROWS, 1):
                out += K.block(M.SPEC, i, key, en, self.UAS.get(key, ""))
            (Path(d) / "review_01.txt").write_text("\n".join(out), encoding="utf-8")
            K.review(M.SPEC, [(k, en, b, [("by key", 0)], n) for k, en, b, _, n in self.ROWS], d)
            entries, res = K.build(M.SPEC, self.ROWS, None, d)
            text = "\n".join(entries)
            self.assertIn(f'T["{code("Wobbly gizmo ")}"] = "Хиткий гвинтик "', text)
            self.assertIn(f'T["{code("Bent gizmo ")}"] = "Зігнутий "', text)   # an edge space comes back (lesson 80)
            self.assertEqual(res["left"], 1)
            K.write_data(M.SPEC, entries, "0", Path(d) / "a", files=2)
            entries2, _ = K.build(M.SPEC, self.ROWS, None, d)
            K.write_data(M.SPEC, entries2, "0", Path(d) / "b", files=2)
            for n in ("text01.lua", "text02.lua"):
                self.assertEqual((Path(d) / "a" / n).read_bytes(), (Path(d) / "b" / n).read_bytes())
            self.assertIn("ns.ALF", (Path(d) / "a" / "text01.lua").read_text(encoding="utf-8"))


class Extract(unittest.TestCase):
    def setUp(self):
        self.dir = tempfile.TemporaryDirectory()
        self.addCleanup(self.dir.cleanup)
        self.addon = fake(self.dir.name)

    def test_keys_found_with_context(self):
        uses = S.al_uses(self.addon)
        for k in ("Wobbly gizmo", "%d gizmos for %s", "Forever", "Gizmo the Plonker", "Plonk Hall"):
            self.assertIn(k, uses)
        kinds = {u[3] for u in uses["Gizmo the Plonker"]}
        self.assertEqual(kinds, {"N"})

    def test_classes_rows_and_game_table(self):
        cls = S.classes(self.addon)
        self.assertEqual(cls["Forever"][0], "stay")
        self.assertEqual(cls["Gizmo the Plonker"][0], "game")
        self.assertEqual(cls["Wobbly gizmo"][0], "own")
        rows, _ = S.source(self.addon)
        ens = {r[1] for r in rows}
        self.assertIn("Wobbly gizmo", ens)
        self.assertNotIn("Forever", ens)
        self.assertNotIn("Gizmo the Plonker", ens, "a game name is no row to translate (lesson 9)")
        for key, en, *_ in rows:
            self.assertEqual(key, code(en))
        game = M.game_lua(self.addon, "9.9.9")
        self.assertIn(f'"{code("Gizmo the Plonker")[5:]}"', game)
        self.assertNotIn("Gizmo", game, "no English in the game table")
        self.assertNotRegex(game, r"[А-Яа-яІіЇїЄє]", "no Ukrainian game name either")

    def test_drift_extract_shape(self):
        rows = D.extract(self.addon)
        self.assertTrue(rows)
        for kind, key, en, where in rows:
            self.assertEqual(kind, "C")     # drift tags are one capital letter (test_drift.test_hashes_only)
            self.assertRegex(key, r"^Code\.[0-9a-f]{8}$")
            self.assertTrue(en and where)


class Files(unittest.TestCase):
    def test_data_files_hold_hashes_only(self):
        for p in (MOD / "data").glob("text*.lua"):
            for line in p.read_text(encoding="utf-8").split("\n"):
                if re.match(r"[TS]\[", line):
                    self.assertRegex(line, r'^[TS]\["Code\.[0-9a-f]{8}"\] = ')

    def test_game_file_holds_hashes_only(self):
        p = MOD / "data" / "game.lua"
        if not p.is_file():
            self.skipTest("game.lua is not built yet")
        for line in p.read_text(encoding="utf-8").split("\n"):
            if line.startswith("Add("):
                self.assertRegex(line, r'^Add\("(npc|zone|item|text)", \{("[0-9a-f]{8}", )*"[0-9a-f]{8}"\}\)$')

    def test_all_data_files_exist_and_are_in_the_toc(self):
        toc = next(iter(MOD.glob("*.toc")), None)
        text = toc.read_text(encoding="utf-8") if toc else ""
        built = sorted((MOD / "data").glob("text*.lua"))
        self.assertTrue(built)
        for p in built:
            if toc:
                self.assertIn(f"data/{p.name}", text)
        if toc and (MOD / "data" / "game.lua").is_file():
            self.assertIn("data/game.lua", text)


@unittest.skipUnless(ADDON, "AtlasLoot Forever is not pinned")
class Installed(unittest.TestCase):
    classes = S.classes(ADDON) if ADDON else {}
    rows, why = S.source(ADDON) if ADDON else ([], {})

    def test_known_keys_are_found(self):
        self.assertGreater(len(self.classes), 500)
        self.assertEqual(self.classes["Forever"][0], "stay")

    def test_game_rows_have_no_ukrainian_and_no_row(self):
        row_keys = {r[0] for r in self.rows}
        game = [k for k, (c, *_) in self.classes.items() if c == "game"]
        self.assertTrue(game)
        for k in game:
            self.assertNotIn(code(k), row_keys, k)
        text = M.game_lua(ADDON, "x")
        self.assertNotRegex(text, r"[А-Яа-яІіЇїЄє]")
        for k in game[:200]:
            if len(k) > 8:
                self.assertNotIn(k, text)

    def test_sorts_cover_every_slotted_key(self):
        for key, en, *_ in self.rows:
            if any(m.group(0)[-1] == "s" for m in K.SLOT.finditer(en) if m.group(0) != "%%"):
                self.assertNotIn(None, R.sorts(key, en), en)

    def test_sorts_keys_are_real(self):
        ens = {en for _, en, *_ in self.rows} | set(self.classes)
        for en in R.SORTS:
            self.assertIn(en, ens, en)

    def test_literals_are_still_in_the_pin(self):
        self.assertEqual([en for en, _, ok in S.literal_places(ADDON) if not ok], [])

    def test_no_new_shown_literal(self):
        self.assertEqual(list(S.unlisted(ADDON)), [])

    def test_stay_keys_are_no_rows(self):
        stay = {k for k, (c, *_) in self.classes.items() if c == "stay"}
        self.assertFalse(stay & {r[1] for r in self.rows})

    def test_keys_are_unique(self):
        keys = [r[0] for r in self.rows]
        self.assertEqual(len(keys), len(set(keys)))

    def test_module_has_no_english_of_atlasloot(self):
        ens = {en for _, en, *_ in self.rows if len(en) > 14}
        for p in sorted(MOD.rglob("*.lua")):
            for m in re.finditer(r'"((?:[^"\\]|\\.)*)"', p.read_text(encoding="utf-8")):
                self.assertNotIn(m.group(1), ens, f"{p.name}: AtlasLoot's English")


if __name__ == "__main__":
    unittest.main()
