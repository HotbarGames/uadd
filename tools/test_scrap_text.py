"""tools/make_scrap_text.py (with tools/key_text.py): the checks, the batches, the data files, and no English of Scrap2
in the module. Made-up English only; tests that read the pinned Scrap skip when it is missing."""
import re
import sys
import tempfile
import unittest
from pathlib import Path

TOOLS = Path(__file__).resolve().parent
ROOT = TOOLS.parent
sys.path.insert(0, str(TOOLS))
import key_text as K  # noqa: E402
import make_scrap_text as M  # noqa: E402
import scrap_rules as R  # noqa: E402
import scrap_source as S  # noqa: E402

ADDON = S.addon_dir()
INSTALLED = (ADDON / "main" / S.LOCALE).is_file()
MOD = ROOT / "UADD_Scrap"
CODE = ["Words.lua", "Tags.lua", "Bindings.lua", "Screen.lua", "Menu.lua", "Tips.lua", "Chat.lua", "Module.lua", "SelfTest.lua"]


def lua(name):
    return (MOD / name).read_text(encoding="utf-8")


def built():
    """{key: our Ukrainian} of the module's data files."""
    text = "".join(lua(f"data/text{i:02d}.lua") for i in range(1, M.FILES + 1))
    text = re.sub(r'" \.\.\n\t"', "", text)          # a long line is in parts
    return dict(re.findall(r'^T\["([^"]+)"\] = "((?:[^"\\]|\\.)*)"', text, re.M))


def write_review(folder, rows, uas):
    out = []
    for i, (key, en, *_) in enumerate(rows, 1):
        out += K.block(M.SPEC, i, key, en, uas.get(key, ""))
    (Path(folder) / "review_01.txt").write_text("\n".join(out), encoding="utf-8")


class Checks(unittest.TestCase):
    def test_trailing_space_stays(self):
        self.assertTrue(R.check("M.x", "Wobbly gizmo for ", "Хиткий гвинтик для"))
        self.assertEqual(R.check("M.x", "Wobbly gizmo for ", "Хиткий гвинтик для "), [])

    def test_colour_codes_stay(self):
        self.assertTrue(R.check("M.x", "|cffffd200Wobbly|r gizmo", "Хиткий гвинтик"))
        self.assertEqual(R.check("M.x", "|cffffd200Wobbly|r gizmo", "|cffffd200Хиткий|r гвинтик"), [])
        self.assertTrue(R.check("M.x", "|cnGREEN_FONT_COLOR:Wobbly|r gizmo", "|cnRED_FONT_COLOR:Хиткий|r гвинтик"))

    def test_value_slot_ok_unsorted_slot_not(self):
        self.assertEqual(R.check("M.Repaired", "Wobbly gizmo %s", "Хиткий гвинтик %s"), [])
        self.assertTrue(R.check("M.x", "Wobbly %s gizmo", "Хиткий %s гвинтик"))

    def test_stay_is_never_ours(self):
        for key in R.STAY:
            self.assertTrue(R.check(key, "Wobbly %s gizmo", "Хиткий %s гвинтик"), key)
            self.assertFalse(R.keep(key, "Wobbly gizmo")[0], key)
            self.assertNotIn(key, built())

    def test_marks_the_font_may_lack(self):
        for mark in "—•·":
            self.assertTrue(R.check("M.x", "Wobbly gizmo", f"Хиткий {mark} гвинтик"), mark)

    def test_plural_only_after_its_number(self):
        en = "Lost %d wobbly gizmos."
        self.assertEqual(R.check("M.Repaired", en, "Загублено %d {гвинтик|гвинтики|гвинтиків}."), [])
        self.assertTrue(R.check("M.Repaired", en, "Загублені {гвинтик|гвинтики|гвинтиків} - %d."))
        self.assertTrue(R.check("M.Repaired", en, "Загублено %d {гвинтик|гвинтики}."))

    def test_batches(self):
        self.assertEqual([R.batch_of(k) for k in ("M.x", "W.x", "C.x", "FAQ.1", "Code.0000abcd")], [1, 1, 2, 2, 2])


class Build(unittest.TestCase):
    ROWS = [("M.Wob", "Wobbly gizmo", 1, [], ""), ("W.Plain", "Plain gizmo", 1, [], ""),
            ("M.Bent", "Bent gizmo ", 1, [], "")]
    UAS = {"M.Wob": "Хиткий гвинтик", "M.Bent": "Зігнутий"}

    def test_build_keeps_good_refuses_bad(self):
        with tempfile.TemporaryDirectory() as d:
            write_review(d, self.ROWS, self.UAS)
            K.review(M.SPEC, self.ROWS, d)          # a rerun keeps the UA lines
            entries, res = K.build(M.SPEC, self.ROWS, None, d)
            text = "\n".join(entries)
            self.assertIn('T["M.Wob"] = "Хиткий гвинтик"', text)
            self.assertIn('T["M.Bent"] = "Зігнутий "', text)   # a lost edge space comes back from the key (lesson 80)
            self.assertEqual((res["done"], res["left"]), (2, 1))
            self.assertEqual(res["bad"], [])
            K.write_data(M.SPEC, entries, "0", d, files=M.FILES)
            self.assertTrue((Path(d) / f"text{M.FILES:02d}.lua").is_file())

    def test_toc_lists_every_file_in_order(self):
        toc = (MOD / "UADD_Scrap.toc").read_text(encoding="utf-8")
        lines = [ln.strip() for ln in toc.splitlines() if ln.strip() and not ln.startswith("#")]
        self.assertEqual(lines, [f"data/text{i:02d}.lua" for i in range(1, M.FILES + 1)] + CODE)
        self.assertIn("## Dependencies: UADD\n", toc)
        self.assertRegex(toc, r"## OptionalDeps: Scrap, UALLF, ClassicUA\b")


class LuaRules(unittest.TestCase):
    def test_saved_names_are_never_written(self):
        """Lesson 14: Scrap2 saves its tags' names. The module only reads them; its self-test may put back one number."""
        write = re.compile(r"(?:\.name|(?<!\bns)\.(?:tags|lists|Tags|Filters)\b[\w.\[\]]*)\s*=[^=]|rawset\(")
        for name in CODE:
            for n, line in enumerate(lua(name).splitlines(), 1):
                self.assertIsNone(write.search(line.split("--")[0]), f"{name}:{n}")
            if name != "SelfTest.lua":
                self.assertNotRegex(re.sub(r"--.*", "", lua(name)), r"Scrap2(?:Account|Character)", name)

    def test_locale_tables_are_never_written(self):
        code = re.sub(r"--.*", "", "".join(lua(n) for n in CODE))
        self.assertNotIn("NewLocale", code)

    def test_glossary_ids_are_real(self):
        from glossary import Glossary
        ids = re.findall(r'"((?:ui|gear|bag|vendor|npc|game)\.\w+)"', lua("Words.lua") + lua("Tags.lua"))
        self.assertGreater(len(ids), 20)
        known = "".join(p.read_text(encoding="utf-8") for p in (ROOT / "UADD" / "glossary").glob("*.lua"))
        self.assertTrue(Glossary())
        for i in ids:
            self.assertIn(f'"{i}"', known, i)


@unittest.skipUnless(INSTALLED, "Scrap is not installed")
class Installed(unittest.TestCase):
    rows, why = S.source(ADDON) if INSTALLED else ([], {})

    def test_module_has_no_english_of_scrap(self):
        ens = {en for _, en, *_ in self.rows if len(en) > 3 and " " in en}
        files = [MOD / n for n in CODE] + sorted((MOD / "data").glob("*.lua")) + sorted(TOOLS.glob("scrap_*.py")) \
            + [TOOLS / "make_scrap_text.py"]
        for p in files:
            for m in re.finditer(r'"((?:[^"\\]|\\.)*)"', p.read_text(encoding="utf-8")):
                self.assertNotIn(m.group(1), ens, f"{p.name}: Scrap's English")

    def test_rule_keys_are_real(self):
        """Every key in scrap_rules is a key of one of Scrap2's tables, or one its code asks for."""
        keys = set()
        for prefix, folder in S.PARTS.items():
            keys |= {k for k, *_ in S.read_locale(ADDON / folder / S.LOCALE, prefix)}
            keys |= {f"{prefix}.{k}" for k in S.code_uses(ADDON, prefix)}
        for k in list(R.STAY) + list(R.SORTS) + list(R.NOTES):
            self.assertIn(k, keys, k)

    def test_every_text_is_ours_and_none_is_left_over(self):
        keys, ours = {k for k, *_ in self.rows}, set(built())
        self.assertEqual(sorted(keys - ours), [], "texts with no Ukrainian")
        self.assertEqual(sorted(ours - keys), [], "Ukrainian for texts Scrap2 has no more: build again")

    def test_every_text_passes_the_checks(self):
        ours = built()
        for key, en, *_ in self.rows:
            ua = ours[key].replace("\\n", "\n").replace('\\"', '"').replace("\\\\", "\\")
            self.assertEqual(R.check(key, en, ua), [], key)

    def test_one_english_one_ukrainian(self):
        """The module finds ours by the shown English: two keys with one English must say the same."""
        ours, seen = built(), {}
        for key, en, *_ in self.rows:
            other = seen.setdefault(en, key)
            self.assertEqual(ours[key], ours[other], f"{key} and {other} have the same English")

    def test_every_slot_sorted(self):
        for key, en, *_ in self.rows:
            self.assertNotIn(None, R.sorts(key, en), key)

    def test_batches_fit(self):
        sizes = {}
        for _, _, b, *_ in self.rows:
            sizes[b] = sizes.get(b, 0) + 1
        self.assertTrue(all(n <= 150 for n in sizes.values()), sizes)
        self.assertEqual([k for k, *_ in self.rows if R.stay(k)], [])


if __name__ == "__main__":
    unittest.main()
