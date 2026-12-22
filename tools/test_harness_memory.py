"""The harness gives a game's memory back, and keeps no second copy of the addons' files (docs/TEST-MEMORY.md).

A game with Questie is about 90 MB of Lua. A reference loop in the harness kept every one until Python's collector
came by, which counts Python objects, not the Lua behind them: one job of 43 games held 2.6 GB (2026-12-22).

python3 -m unittest tools.test_harness_memory
"""
import gc
import os
import sys
import tempfile
import unittest

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "harness"))
import loader  # noqa: E402
import tocfields  # noqa: E402

TOC = (b"\xef\xbb\xbf## Interface: 11508\r\n## Title: |cffLiminal|r: Passage \n##No colon here\n# a comment\n\n"
       b"## SavedVariables: ADB, BDB\n## X-Quest-5-S: first\n## X-Quest-5-S: \xd0\xaf last\nCore.lua\r\nsub\\B.xml  \n"
       b"## Notes:\n## x-lower: v")


def old_parse(data):
    """The reader before 2026-12-22: every field in a dict."""
    meta, files = {}, []
    for line in data[3:].decode("latin-1").split("\n"):
        line = line.rstrip("\r \t")
        if line.startswith("##"):
            key, sep, value = line[2:].partition(":")
            if sep:
                meta[key.strip()] = value.strip()
        elif line and not line.startswith("#"):
            files.append(line.strip())
    return meta, files


class Addon(unittest.TestCase):
    def setUp(self):
        t = tempfile.TemporaryDirectory()
        self.addCleanup(t.cleanup)
        self.folder = os.path.join(t.name, "Thing")
        os.mkdir(self.folder)
        self.write("Thing.toc", TOC)
        self.write("Core.lua", b"ThingLoaded = true")
        os.mkdir(os.path.join(self.folder, "sub"))
        self.write("sub/B.xml", b"<Ui></Ui>")

    def write(self, name, data):
        with open(os.path.join(self.folder, name), "wb") as f:
            f.write(data)

    def test_fields_as_the_dict_had_them(self):
        got = tocfields.Fields(os.path.join(self.folder, "Thing.toc"))
        meta, files = old_parse(TOC)
        self.assertEqual(got.files, files)
        for k, v in meta.items():
            self.assertEqual(got.get(k), v, k)
        self.assertEqual(got.get("X-Quest-5-S"), "\xd0\xaf last")
        self.assertEqual((got.get("title"), got.get("title", "d"), got.get("Nope")), (None, "d", None))
        self.assertEqual(got.get_any_case("title"), meta["Title"])
        self.assertEqual(got.get_any_case("X-LOWER"), "v")
        self.assertIsNone(got.get_any_case("nope"))

    def test_a_field_set_for_one_game_stays_its_own(self):
        path = os.path.join(self.folder, "Thing.toc")
        one = loader.parse_toc(path)[0]
        one["SavedVariables"] = "MyDB"
        self.assertEqual((one.get("SavedVariables"), one.get_any_case("savedvariables")), ("MyDB", "MyDB"))
        self.assertEqual(loader.parse_toc(path)[0].get("SavedVariables"), "ADB, BDB")

    def test_an_edited_toc_is_read_again(self):
        path = os.path.join(self.folder, "Thing.toc")
        self.assertEqual(loader.parse_toc(path)[0].get("Notes"), "")
        self.write("Thing.toc", b"## Notes: new\nCore.lua\n")
        fields, files = loader.parse_toc(path)
        self.assertEqual((fields.get("Notes"), files), ("new", ["Core.lua"]))

    def test_big_files_are_not_kept(self):
        big = b"-- x\n" * (loader._KEEP // 5 + 1)
        self.write("Big.lua", big)
        path = os.path.join(self.folder, "Big.lua")
        self.assertEqual(loader.read_text(path), big.decode())
        self.assertNotIn(path, loader._TEXT)

    @unittest.skipIf(loader.lua_runtime() is None, "lupa is not installed")
    def test_a_game_goes_with_its_client(self):
        """By itself: with Python's collector off, a Client's Lua state goes when it does."""
        gc.collect()
        gc.disable()
        self.addCleanup(gc.enable)
        n = loader.games()
        for _ in range(3):
            c = loader.Client([loader.Addon("Thing", self.folder, "Mainline")])
            c.start()
            self.assertEqual(c.ev("GetAddOnMetadata('Thing', 'NOTES')"), "")
            self.assertTrue(c.ev("ThingLoaded"))
            self.assertIsNotNone(c.ev("C_EncodingUtil and C_EncodingUtil.DeserializeJSON and "
                                      "C_EncodingUtil.DeserializeJSON('[1,{\"a\":2}]')[2].a or 0"))
            c = None
            self.assertEqual(loader.games(), n, "a Lua state stays in memory: what holds it?")

    @unittest.skipIf(loader.lua_runtime() is None, "lupa is not installed")
    def test_a_flows_loop_is_swept_at_the_next_game(self):
        """A Python function given to the game that holds the game: the next Client frees it."""
        def looped():
            c = loader.Client([loader.Addon("Thing", self.folder, "Mainline")])
            c.H.mine = lambda: c.H
        gc.collect()
        gc.disable()
        self.addCleanup(gc.enable)
        n = loader.games()
        looped()
        looped()
        self.assertEqual(loader.games(), n + 1, "the second game's start frees the first")
        c = loader.Client([loader.Addon("Thing", self.folder, "Mainline")])
        self.assertEqual(loader.games(), n + 1, "only the last game is left")
        del c


if __name__ == "__main__":
    unittest.main()
