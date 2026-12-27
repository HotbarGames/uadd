"""tools/coverage_bbf.py on a made-up addon with files per game edition (made-up English): a new key or game word the
Forever edition draws is a GAP; the same one only in another edition's code is not.

python3 -m unittest tools.test_coverage_bbf
"""
import sys
import tempfile
import unittest
from pathlib import Path
from unittest import mock

sys.path.insert(0, str(Path(__file__).resolve().parent))
import coverage_allow as CA  # noqa: E402
import coverage_bbf as B  # noqa: E402
import coverage_list as CL  # noqa: E402
import coverage_src as SRC  # noqa: E402
import hashtext as H  # noqa: E402

MOD = "UADD_BetterBlizzFrames"
LOCALE = ('local L = BBF.L\nL["Wobbly_Done"] = "Wobbly gizmo"\nL["Wobbly_New"] = "New wobble"\nL["Wobbly_Kept"] = "Kept wobble"\n'
          'L["Wobbly_News"] = "Wobble news"\nL["Wobbly_Built_A"] = "Built wobble"\nL["Plonk"] = "Plonked wobble"\n')
GUI = ('local L = BBF.L\nlocal function guiMisc()\n    text:SetText(L["Wobbly_Done"])\n    text:SetText(L["Wobbly_Kept"])\n%s\nend\n')
OTHER = ('local L = BBF.L\ntext:SetText(L["Wobbly_New"])\ntext:SetText(L["Plonk"])\ntext:SetText(L["Wobbly_Built_" .. x])\n'
         'text:SetText(WOBBLY_WORD)\ntext:SetText(WOBBLY_SHARED)\n')
NEWS = 'local L = BBF.L\nlocal function NewsUpdateMessage()\n    text:SetText(L["Wobbly_News"])\nend\n'
OURS = 'ns.T = { ["Code.%s"] = "Щось" }\n' % H.djb2("Wobbly gizmo")
RULES = 'STAY_ROWS = {"Code.%s": "a name"}\nSTAY_GLOBALS = {"WOBBLY_HUD": "HUD"}\n' % H.djb2("Kept wobble")


def judged(gui="", ours=OURS, news=NEWS):
    """{key: status} of the made-up addon, `gui` being lines of a file its Forever TOC loads."""
    with tempfile.TemporaryDirectory() as d:
        root = Path(d) / B.FOLDER
        for name, text in {B.TOC: "locales/enUS.lua\nforever/gui.lua\nforever/BetterBlizzFrames.lua\n",
                           "BetterBlizzFrames_Other.toc": "locales/enUS.lua\nclassics/gui.lua\n", "locales/enUS.lua": LOCALE,
                           "forever/gui.lua": GUI % gui, "forever/BetterBlizzFrames.lua": news,
                           "classics/gui.lua": OTHER}.items():
            (root / name).parent.mkdir(parents=True, exist_ok=True)
            (root / name).write_text(text, encoding="utf-8")
        have = CL.Ours({"x.lua": ours}, RULES)
        with mock.patch.object(SRC, "is_game_name", lambda w: False), mock.patch.object(SRC, "global_has", lambda w: False):
            return {r[1]: CL.judge(MOD, have, *r)[0] for r in SRC.addon_items(root)}


class Editions(unittest.TestCase):
    def test_what_only_another_edition_reads(self):
        got = judged()
        self.assertEqual(got, {"Wobbly_Done": "OURS", "Wobbly_Kept": "STAY", "Wobbly_News": "NEWS", "Wobbly_New": "UNREAD",
                               "Wobbly_Built_A": "UNREAD", "Plonk": "UNREAD"})

    def test_a_new_key_the_forever_edition_draws_is_a_gap(self):
        for line, key in (('text:SetText(L["Wobbly_New"])', "Wobbly_New"), ("text:SetText(L.Plonk)", "Plonk"),
                          ('text:SetText(L["Wobbly_Built_" .. x])', "Wobbly_Built_A"),
                          ('local k = "Wobbly_New"', "Wobbly_New"),              # a way the reader does not know
                          ('local k = "Plonk" text:SetText(L[k])', "Plonk")):
            with self.subTest(line):
                self.assertEqual(judged(line)[key], "GAP")

    def test_a_word_that_is_no_key_is_no_read(self):
        for line in ('box.Plonk = 1', 'local k = "a" .. "Plonk" .. b text:SetText(L[k])', '-- L["Plonk"]', 'f("Plonk")'):
            with self.subTest(line):
                self.assertEqual(judged(line)["Plonk"], "UNREAD")

    def test_a_news_key_drawn_elsewhere_is_a_gap(self):
        self.assertEqual(judged('text:SetText(L["Wobbly_News"])')["Wobbly_News"], "GAP")

    def test_game_words(self):
        got = judged("text:SetText(WOBBLY_SHARED)\ntext:SetText(WOBBLY_HUD)\ntext:SetText(YES)")
        self.assertEqual((got["WOBBLY_SHARED"], got["WOBBLY_HUD"], got["YES"]), ("GAP", "STAY", "GAP"))
        self.assertNotIn("WOBBLY_WORD", got)
        ours = OURS + 'ns.U = { ["Code.%s"] = "Так" }\n' % H.djb2("Yes")
        self.assertEqual(judged("text:SetText(YES)", ours)["YES"], "OURS")

    def test_no_forever_toc_is_no_pass(self):
        with tempfile.TemporaryDirectory() as d:
            (Path(d) / B.FOLDER).mkdir()
            self.assertRaises(SystemExit, SRC.addon_items, Path(d) / B.FOLDER)

    def test_the_gate_fails_on_a_new_gap(self):
        row = ["locale", "Wobbly_New", "New wobble", "x", "GAP", ""]
        bad = CA.judge({MOD: [row]}, {}, allow={}, folders={MOD: {B.FOLDER: 1, "code": 1}})[0]
        self.assertTrue(any("L#" + H.djb2("Wobbly_New") in p for p in bad), bad)
        ok = CA.judge({MOD: [row[:4] + ["UNREAD", ""]]}, {}, allow={}, folders={MOD: {B.FOLDER: 1, "code": 1}})[0]
        self.assertEqual(ok, [])


if __name__ == "__main__":
    unittest.main()
