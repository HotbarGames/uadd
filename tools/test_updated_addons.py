"""tools/updated_addons.py and the TOC lines of tools/lua_literals.py (lesson 117).

python3 -m unittest tools.test_updated_addons
"""
import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import lua_literals as LL  # noqa: E402
import updated_addons as UA  # noqa: E402


class Updated(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.dir = Path(self.tmp.name)

    def addon(self, name, version):
        (self.dir / name).mkdir()
        (self.dir / name / (name + ".toc")).write_text("## Version: %s\n" % version, encoding="utf-8")

    def test_newer_same_and_missing(self):
        self.addon("One", "1.1")
        self.addon("Two", "2.0")
        mods = {"UADD_One": {"addon": "One", "version": "1.0"}, "UADD_Two": {"addon": "Two", "version": "2.0"},
                "UADD_Gone": {"addon": "Gone", "version": "3"}}
        self.assertEqual(UA.updated(self.dir, mods), [("One", "1.0", "1.1")])

    def test_bagnon_reads_the_folder_with_a_version(self):
        self.addon("Bagnon", "12")
        (self.dir / "BagBrother").mkdir()
        self.assertEqual(UA.updated(self.dir, {"UADD_Bagnon": {"addon": "BagBrother", "version": "11"}}),
                         [("BagBrother", "11", "12")])


class TocLines(unittest.TestCase):
    """A file line of a TOC may carry load conditions after the name (Shortest Path Forever 1.62)."""

    def test_conditions(self):
        for line, want in (
                ("Core/A.lua", "Core/A.lua"),
                ("Core\\A.lua [AllowLoadGameType camelot]", "Core/A.lua"),
                ("A.xml [AllowLoadGameType mainline, camelot]", "A.xml"),
                ("A.lua [AllowLoadGameType mainline]", None),
                ("A.lua [ExcludeLoadGameType camelot]", None),
                ("A.lua [ExcludeLoadGameType mainline]", "A.lua"),
                ("L.lua [AllowLoadTextLocale deDE]", None),
                ("L.lua [AllowLoadTextLocale enUS, enGB]", "L.lua"),
                ("## Title: x.lua", None), ("# A.lua", None), ("", None)):
            with self.subTest(line=line):
                self.assertEqual(LL.toc_line(line) or None, want)


if __name__ == "__main__":
    unittest.main()
