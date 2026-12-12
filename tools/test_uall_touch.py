"""The allow-list tools/uall_touch.json is current: no new addon, new file or changed file of UALL Forever or
ClassicUA names an addon we have a module for (tools/uall_touch.py; lesson 3). A missing pin is a named skip
(lesson 63). python3 -m unittest tools.test_uall_touch"""
import os
import sys
import unittest

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import addons_path  # noqa: E402
import uall_touch  # noqa: E402


def _root():
    env = os.environ.get("UADD_ADDONS_DIR")
    return env or (str(addons_path.pin_dir()) if addons_path.pin_dir() else None)


class UallTouch(unittest.TestCase):
    def test_list_is_current(self):
        root = _root()
        if not root or not os.path.isdir(os.path.join(root, "UALLF")):
            self.skipTest("NOT CHECKED: no UALLF in the pin or $UADD_ADDONS_DIR (python3 tools/pin_addons.py --only UALLF)")
        lines = uall_touch.compare(uall_touch.scan(root), uall_touch.load_list())
        self.assertEqual(lines, [], "\n" + "\n".join(lines) + "\nRead the file, make the module live with it, "
                         "then python3 tools/uall_touch.py --update --note ADDON=text")

    def test_compare_flags(self):
        """The comparison itself, on made-up data: new addon, new file, changed file, gone file."""
        known = {"A": {"note": "n", "files": {"UALLF/x.lua": "1", "UALLF/gone.lua": "2"}}}
        found = {"A": {"UALLF/x.lua": ("9", ""), "UALLF/new.lua": ("3", "")}, "B": {"UALLF/b.lua": ("4", "")}}
        out = "\n".join(uall_touch.compare(found, known))
        for word in ("NEW ADDON: B", "NEW file for A: UALLF/new.lua", "CHANGED file for A: UALLF/x.lua",
                     "GONE file for A: UALLF/gone.lua"):
            self.assertIn(word, out)
        self.assertEqual(uall_touch.compare({"A": {"UALLF/x.lua": ("1", "")}},
                                            {"A": {"note": "n", "files": {"UALLF/x.lua": "1"}}}), [])

    def test_every_entry_has_a_note(self):
        for a, v in uall_touch.load_list().items():
            self.assertTrue(v.get("note", "").strip(), a + " has no note")

    def test_label_word_is_not_a_hit(self):
        self.assertTrue(uall_touch.label_only('    ["Details"] = "Подробиці",', "Details"))
        self.assertFalse(uall_touch.label_only('label = "Questie",', "Questie"))


if __name__ == "__main__":
    unittest.main()
