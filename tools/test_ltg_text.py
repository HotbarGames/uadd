"""tools/ltg_source.py and what UADD_LastTarget holds: the same keys and %s as Last Target's own English, no banned word,
no half-English line. The reader is tried on made-up tables too. Without the addon the real-text tests are skipped."""
import re
import sys
import tempfile
import unittest
from pathlib import Path

TOOLS = Path(__file__).resolve().parent
ROOT = TOOLS.parent
sys.path.insert(0, str(TOOLS))
import drift_ltg as D  # noqa: E402
import ltg_source as S  # noqa: E402
import test_banned_words as B  # noqa: E402

MOD = ROOT / "UADD_LastTarget"
# Latin words that stay as they are in a Ukrainian line: the example's mob, the addon's own name, a key of the keyboard.
# A slash command stays too.
LATIN = {"Hogger", "Last", "Target", "Ctrl"}
COMMAND = re.compile(r"/lasttarget show|/macro")
LOCALE = 'local _, LT = ...\nLT.texts = {}\nLT.texts.enUS = {\n    one = "Wobbly \\"%s\\"", -- a note\n    two = "Plonk",\n}\n'


def english():
    a = S.addon_dir()
    return S.english(a) if a and (Path(a) / S.TOC).is_file() else None


def latin(text):
    return [w for w in re.findall(r"[A-Za-z]{2,}", COMMAND.sub("", text.replace("%s", ""))) if w not in LATIN]


class Reader(unittest.TestCase):
    def read(self, text):
        with tempfile.TemporaryDirectory() as d:
            p = Path(d) / S.LOCALE
            p.parent.mkdir(parents=True)
            p.write_text(text, encoding="utf-8")
            return S.english(d), D.extract(d)

    def test_table(self):
        en, rows = self.read(LOCALE)
        self.assertEqual(en, {"one": 'Wobbly "%s"', "two": "Plonk"})
        self.assertEqual(rows, [("C", "one", 'Wobbly "%s"', S.LOCALE), ("C", "two", "Plonk", S.LOCALE)])

    def test_an_unknown_shape_is_an_error(self):
        for bad in ('two = "Plonk" .. x,', 'two = Plonk,', 'two = "Plonk", two = "Plonk",'):
            with self.assertRaises(ValueError):
                self.read(LOCALE.replace('two = "Plonk",', bad))
        with self.assertRaises(ValueError):
            self.read(LOCALE.replace("enUS", "deDE"))

    def test_problems_are_caught(self):
        en = {"a": "Plonk %s", "b": "Zorp"}
        self.assertEqual(S.problems(en, {"a": "Плонк %s", "b": "Зорп"}), [])
        for uk in ({"a": "Плонк %s"}, {"a": "Плонк", "b": "Зорп"}, {"a": "Плонк %s", "b": "Зорп %s"},
                   {"a": "Плонк %s", "b": "Зорп", "c": "Зайве"}, {"a": "Плонк %s", "b": " "},
                   {"a": "Плонк %s", "b": "Зорп 5%"}):
            self.assertTrue(S.problems(en, uk), uk)
        self.assertEqual(latin("Плонк gizmo %s"), ["gizmo"])


class Files(unittest.TestCase):
    def test_toc(self):
        toc = (MOD / "UADD_LastTarget.toc").read_text(encoding="utf-8")
        self.assertRegex(toc, r"(?m)^## OptionalDeps: UALLF, ClassicUA, LastTarget$")
        listed = [x.strip() for x in toc.split("\n") if x.strip().endswith(".lua")]
        self.assertEqual(listed, ["data/texts.lua", "Module.lua", "SelfTest.lua"])

    def test_the_same_keys_and_slots(self):
        en = english()
        if en is None:
            self.skipTest("Last Target is not there")
        self.assertGreater(len(en), 50)
        self.assertEqual(S.problems(en, S.ours()), [])

    def test_no_half_lines(self):
        self.assertEqual({k: latin(v) for k, v in S.ours().items() if latin(v)}, {})

    def test_banned_words(self):
        path = "UADD_LastTarget/data/texts.lua"
        self.assertIn(path, B.lua_files())
        text = (ROOT / path).read_text(encoding="utf-8")
        self.assertEqual(B.hits_in_text(path, text), [])
        self.assertTrue(B.hits_in_text(path, text.replace("Збережена ціль", "Збережена торба")), "a ban is caught there")


if __name__ == "__main__":
    unittest.main()
