"""The game's own words an addon draws (tools/coverage_globals.py, lesson 1 again).

The mutants are the owner's case of 2026-12-27: Questie's OVERVIEW taken out of our module, and the same word parked in
its coverage_todo, where the old gate only counted it.
Run: python3 -m unittest tools.test_coverage_globals
"""
import re
import sys
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))
import coverage_allow as CA  # noqa: E402
import coverage_globals as CG  # noqa: E402


class Parked(unittest.TestCase):
    def dir_with(self, **files):
        d = tempfile.TemporaryDirectory()
        self.addCleanup(d.cleanup)
        for mod, keys in files.items():
            CA.write_todo(mod, set(keys), Path(d.name))
        return d.name

    def test_repo(self):
        problems, _ = CG.gate(str(ROOT))
        self.assertEqual(problems, [])

    def test_questie_has_none(self):
        self.assertNotIn("UADD_Questie", CG.OLD)
        self.assertNotIn("UADD_Questie", CG.OLD_BUILT)

    def test_parked_word_fails(self):
        d = self.dir_with(UADD_Questie=CA.todo("UADD_Questie") | {"G.OVERVIEW"})
        got = CG.todo_problems(d, {})
        self.assertEqual(len(got), 1)
        self.assertIn("UADD_Questie: 1 game words parked", got[0])
        self.assertIn("G.OVERVIEW", got[0])

    def test_only_down(self):
        d = self.dir_with(UADD_A=["G.X", "G.Y", "#0002b5c5"])
        self.assertEqual(CG.todo_problems(d, {"UADD_A": 2}), [])
        self.assertIn("2 game words parked in", CG.todo_problems(d, {"UADD_A": 1})[0])
        self.assertIn("lower OLD", CG.todo_problems(d, {"UADD_A": 3})[0])
        self.assertIn("lower OLD", CG.todo_problems(d, {"UADD_A": 2, "UADD_GONE": 1})[0])


class Built(unittest.TestCase):
    def setUp(self):
        d = tempfile.TemporaryDirectory()
        self.addCleanup(d.cleanup)
        self.root = Path(d.name)
        self.addon, self.mod = self.root / "Addon", self.root / "UADD_A"
        (self.addon / "Libs").mkdir(parents=True)
        self.mod.mkdir()
        self.write(self.addon / "a.lua", 'local s = GetText("FACTION_STANDING_LABEL" .. id)\n'
                   'tip.buttonStyle = HelpTip.ButtonStyle.GotIt\n-- x = _G["ITEM_QUALITY" .. q]\n'
                   '_G["SLASH_" .. n] = "/x"\n')
        self.write(self.addon / "Libs" / "b.lua", 'x = _G["RAID_TARGET_" .. i]\n')
        self.write(self.mod / "w.lua", "local x = 1\n")

    def write(self, path, text):
        path.write_text(text, encoding="utf-8")

    def ask(self, old=None, done=None):
        return CG.built_problems({"UADD_A": [self.addon]}, self.root, old or {}, done or {})

    def test_found(self):
        self.assertEqual(CG.built_in(self.addon), {"FACTION_STANDING_LABEL": "a.lua:1", "HELP_TIP_BUTTON_GOT_IT": "a.lua:2"})
        self.assertEqual(len(self.ask()), 2)

    def test_ways_out(self):
        self.write(self.mod / "w.lua", 'local g = _G["FACTION_STANDING_LABEL" .. n]\n')
        self.assertEqual(self.ask(done={"UADD_A": {"HELP_TIP_BUTTON_GOT_IT": "there"}}), [])
        self.assertEqual(self.ask(old={"UADD_A": ["HELP_TIP_BUTTON_GOT_IT"]}), [])

    def test_stale(self):
        self.write(self.addon / "a.lua", "\n")
        self.assertIn("remove it from OLD_BUILT", self.ask(old={"UADD_A": ["CHAT_"]})[0])
        self.assertIn("remove it from DONE", self.ask(done={"UADD_A": {"CHAT_": "x"}})[0])


class Mutant(unittest.TestCase):
    def test_word_gone_from_the_module(self):
        """Our Questie module without its OVERVIEW rows: the coverage gate names the word (it is parked nowhere)."""
        import coverage_list as CL
        import coverage_src as SRC
        mod = "UADD_Questie"
        root = SRC.addons_root() / SRC.module_addons()[mod][0]
        if not root.is_dir():
            self.skipTest("NOT CHECKED: %s is not there" % root)
        rows = [r for r in SRC.addon_items(root) if r[0] == "global"]
        self.assertIn("OVERVIEW", {r[1] for r in rows})
        files, rules = CL.our_files(mod), CL.rules_text(mod)
        for cut, want in ((False, []), (True, ["G.OVERVIEW"])):
            code = {n: t.replace("OVERVIEW", "OTHER") if cut else t for n, t in files.items()}
            ours = CL.Ours(code, rules)
            judged = [[*r, *CL.judge(mod, ours, *r)] for r in rows]
            allow = {mod: {k: v for k, v in CA.ALLOW[mod].items() if k.startswith("G.")}}
            with tempfile.TemporaryDirectory() as empty:       # no to-do list at all: each game word is ours or allowed
                problems, _ = CA.judge({mod: judged}, {}, allow, Path(empty))
            self.assertEqual([re.search(r"new GAP global (\S+)", p).group(1) for p in problems], want, problems)


if __name__ == "__main__":
    unittest.main()
