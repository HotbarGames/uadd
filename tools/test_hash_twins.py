"""tools/hash_twins.py: no module's data key is hit by two texts of its pinned addon, and the check sees a twin
(lesson 92, "Two texts, one hash key"). Reads the pin (tools/addons_path.py); a module whose addon is not there is a
named skip."""
import sys
import tempfile
import unittest
from pathlib import Path

TOOLS = Path(__file__).resolve().parent
sys.path.insert(0, str(TOOLS))
import hashtext  # noqa: E402
import hash_twins  # noqa: E402


class HashTwinsTest(unittest.TestCase):
    def test_no_data_key_behind_two_texts(self):
        found, skips, _ = hash_twins.cached()
        for s in skips:
            print("skip", s)
        for c in found:
            if hash_twins.is_split(c):
                print("note %s %s (%s): %s" % c)
        self.assertEqual([], ["%s %s (%s): %s" % c for c in found if not hash_twins.is_split(c)])

    def fake(self, tmp, data, addons):
        root = Path(tmp)
        (root / "UADD_X").mkdir(exist_ok=True)
        (root / "UADD_X" / "a.lua").write_text(data, encoding="utf-8")
        for name, src in addons.items():
            (root / "pin" / name).mkdir(parents=True, exist_ok=True)
            (root / "pin" / name / "a.lua").write_text(src, encoding="utf-8")
        return root

    def test_reads_fields_and_lists(self):
        # DialogueUI's e = / u = fields and ForeverXPBar's known list hold "<len>:<hash>" strings, not table keys
        raw = hashtext.djb2_piece("No")
        data = 'H = { ["K"] = { e = "2:%s", x = true } }\nK = { "2:%s", "3:%s" }\n' % (raw, raw, "0b87db35")
        with tempfile.TemporaryDirectory() as tmp:
            root = self.fake(tmp, data, {"Fake": 'a = "No"\nb = "ON"\n'})
            keys = hash_twins.data_keys(root, "UADD_X")
            self.assertEqual(2, len(keys[raw]))
            found, _ = hash_twins.clashes(root, root / "pin", hashtext.djb2_piece, {"UADD_X": ("Fake",)}, frozenset())
            self.assertEqual(2, len(found))
            was = hash_twins.LEN_STR                     # mutant: table keys only (the old reader)
            hash_twins.LEN_STR = hash_twins.re.compile(r"(?!)()()()")
            try:
                self.assertEqual([], hash_twins.clashes(root, root / "pin", hashtext.djb2_piece,
                                                        {"UADD_X": ("Fake",)}, frozenset())[0])
            finally:
                hash_twins.LEN_STR = was

    def test_sees_a_pair_split_over_two_addons(self):
        data = 'T["Code.%s"] = "x"\n' % hashtext.djb2_piece("No")
        with tempfile.TemporaryDirectory() as tmp:
            root = self.fake(tmp, data, {"Fake": 'a = "No"\n', "Other": 'b = "ON"\n'})
            mods = {"UADD_X": ("Fake",), "UADD_Y": ("Other",)}
            found, _ = hash_twins.clashes(root, root / "pin", hashtext.djb2_piece, mods, frozenset())
            self.assertEqual(1, len(found))
            self.assertTrue(hash_twins.is_split(found[0]), found[0])
            self.assertIn("'ON'", found[0][3])
            # mutant: Other is no module's addon (the per-module reader alone): the pair is not seen
            self.assertEqual([], hash_twins.clashes(root, root / "pin", hashtext.djb2_piece, {"UADD_X": ("Fake",)},
                                                    frozenset())[0])

    def test_cache_follows_its_inputs(self):
        data = 'T["Code.%s"] = "x"\n' % hashtext.djb2_piece("No")
        with tempfile.TemporaryDirectory() as tmp:
            root = self.fake(tmp, data, {"Fake": 'a = "No"\n'})
            pin, mods, cache = root / "pin", {"UADD_X": ("Fake",)}, str(root / "c" / "t.json")
            fresh = hash_twins.clashes(root, pin, modules=mods)
            first = hash_twins.cached(root, pin, mods, cache)
            self.assertEqual((list(fresh[0]), fresh[1], False), first)
            self.assertEqual(first[:2] + (True,), hash_twins.cached(root, pin, mods, cache))
            (root / "UADD_X" / "a.lua").write_text('T["Code.%s"] = "x"\n' % hashtext.djb2("No"), encoding="utf-8")
            again = hash_twins.cached(root, pin, mods, cache)            # our data changed: read again
            self.assertEqual(([], [], False), again)
            (pin / "Fake" / "a.lua").write_text('a = "No"\nb = "ON"\n', encoding="utf-8")
            self.assertFalse(hash_twins.cached(root, pin, mods, cache)[2])   # the addon changed: read again

    def test_twins_listed_by_their_raw_hash(self):
        self.assertEqual(hashtext.djb2_piece("No"), hashtext.djb2_piece("ON"))      # djb2 by construction
        self.assertIn(int(hashtext.djb2_piece("No"), 16), hashtext.TWINS)
        self.assertNotEqual(hashtext.djb2("No"), hashtext.djb2("ON"))
        self.assertEqual(hashtext.djb2("Buy"), hashtext.djb2_piece("Buy"))         # any other text: plain djb2

    def test_the_check_sees_a_twin(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            (root / "UADD_X").mkdir()
            (root / "pin" / "Fake").mkdir(parents=True)
            raw = hashtext.djb2_piece("No")
            (root / "UADD_X" / "a.lua").write_text('T["Code.%s"] = "x"\n' % raw, encoding="utf-8")
            (root / "pin" / "Fake" / "a.lua").write_text('a = "No"\nb = "ON"\n', encoding="utf-8")
            mods = {"UADD_X": ("Fake",)}
            old, _ = hash_twins.clashes(root, root / "pin", hashtext.djb2_piece, mods, frozenset())
            self.assertEqual(1, len(old))
            self.assertIn("2 texts", old[0][3])
            stale, _ = hash_twins.clashes(root, root / "pin", hashtext.djb2, mods)
            self.assertEqual(1, len(stale))
            self.assertIn("U.HashAlt", stale[0][3])
            new = 'T["Code.%s"] = "x"\n' % hashtext.djb2("ON")
            (root / "UADD_X" / "a.lua").write_text(new, encoding="utf-8")
            self.assertEqual(([], []), hash_twins.clashes(root, root / "pin", hashtext.djb2, mods))

    def test_build_refuses_a_raw_twin_review_key(self):
        # a review file made before the twin list keys "ON" by its raw hash: a build would leave it English unseen
        import key_text
        import text_lib
        raw, new = "Code." + hashtext.djb2_piece("ON"), "Code." + hashtext.djb2("ON")
        with self.assertRaises(SystemExit) as e:
            key_text.read_review("#1 exact  [%s]\nEN: ON\nUA: x\n" % raw)
        self.assertIn("[%s]" % new, str(e.exception))
        self.assertEqual({new: ("ON", "x")}, key_text.read_review("#1 exact  [%s]\nEN: ON\nUA: x\n" % new))
        with self.assertRaises(SystemExit):
            text_lib.read_review("#1 exact  [2:%s]\nEN: ON\nUA: x\n" % hashtext.djb2_piece("ON"))
        self.assertIn(hashtext.key("ON"), text_lib.read_review("#1 exact  [%s]\nEN: ON\nUA: x\n" % hashtext.key("ON")))


if __name__ == "__main__":
    unittest.main()
