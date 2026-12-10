"""The cost of one second of play stays under its budget (docs/LESSONS11.md, lesson 84).

tools/harness/load_bench.py loads every UADD module with the core and the stand-ins in one English game and counts
the Lua VM steps UADD adds to each scripted second of play (a tooltip refilled 5 times, a module's text set 1000
times, another addon's text set 1000 times, 400 frames made, 50 chat lines, an idle second with 3000 live texts,
the show-original key). Steps, not ms: the same on any PC. Each scenario has a budget about 20% above the steps
measured on 2026-12-10, so a change that makes a busy game path dearer fails here, with the table of who spent it.
The counts are fixed for a fresh bench in this order (two runs: the same, but hold and idle within 0.1%); the same
scenario run again on a warm bench costs less (the tooltip: about 2/3), so a budget holds only for a fresh one.

Mutants (cut as the file loads, the file on disk unchanged): the new-text fan-out of UADD/Widgets.lua run twice
(as a second hook on CreateFontString would), and the kept answers of UADD/Memo.lua and Mastercraft's tooltip cut
out; each must break its scenario's budget. A fix that makes a path cheaper lowers its budget here (new number,
date), so the next rise shows; a fix that rewrites a cut's line moves the cut with it.

Needs lupa and the installed addons whose flows read their libraries (read at test time, never kept here).
python3 -m unittest tools.test_load_bench
"""
import os
import sys
import unittest

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.path.insert(0, os.path.join(HERE, "harness"))

try:
    import lupa.lua51  # noqa: F401
    HAVE_LUPA = True
except ImportError:
    HAVE_LUPA = False

# UADD's VM steps per scenario, measured 2026-12-10 (35 modules): hold 1655808, frames 969024, module 922964,
# tooltip 906010, chat 453348, idle 56227, plain 0. Budgets: about x1.2 (plain: zero today, a step a set at most).
BUDGET = {"hold": 2000000, "frames": 1170000, "module": 1110000, "tooltip": 1090000, "chat": 545000,
          "idle": 68000, "plain": 1000}
# (scenario, cuts): (addon, file, text, its mutant); each must be found once.
MUTANTS = {
    "fan-out twice": ("frames", [
        ("UADD", "Widgets.lua", "    for i = 1, #onFrame do U.SafeCall(onFrame[i], kind, name, parent) end\n",
         "    for i = 1, #onFrame do U.SafeCall(onFrame[i], kind, name, parent) end\n"
         "    for i = 1, #onFrame do U.SafeCall(onFrame[i], kind, name, parent) end\n"),
        ("UADD", "Widgets.lua", "    for i = 1, #onFont do U.SafeCall(onFont[i], self) end\n",
         "    for i = 1, #onFont do U.SafeCall(onFont[i], self) end\n"
         "    for i = 1, #onFont do U.SafeCall(onFont[i], self) end\n"),
    ]),
    "kept answers": ("tooltip", [
        ("UADD", "Memo.lua", "        local v = memo.Get(s)\n        if v ~= nil then return v end\n", ""),
        ("UADD_Mastercraft", "Tooltip.lua", "    local v = memo.Get(s)\n    if v ~= nil then return v end\n", ""),
    ]),
}


def over(results):
    """The scenarios over budget, as strings."""
    return [f"{n}: {r['uadd']} UADD steps, budget {BUDGET[n]}" for n, r in sorted(results.items())
            if r["uadd"] > BUDGET[n]]


@unittest.skipUnless(HAVE_LUPA, "needs lupa")
class LoadBench(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        import load_bench
        cls.lb = load_bench
        cls.bench = load_bench.Bench()
        cls.results = dict(cls.bench.run())

    def test_every_scenario_ran(self):
        b = self.bench
        self.assertEqual(sorted(self.results), sorted(self.lb.SCENARIOS), "\n".join(b.notes))
        self.assertEqual(sorted(BUDGET), sorted(self.lb.SCENARIOS))
        self.assertGreaterEqual(len(b.mods), 30, "the bench loads the modules")
        self.assertIn(f"idle: {self.lb.LIVE} of {self.lb.LIVE} live texts watched by the box guard", b.notes)

    def test_under_budget(self):
        self.assertEqual(over(self.results), [], "\n" + self.bench.table(5) + "\n" + "\n".join(self.bench.notes))

    def test_mutants_break_the_budget(self):
        for name, (scenario, cuts) in MUTANTS.items():
            with self.subTest(mutant=name):
                b = self.lb.Bench(cuts=cuts)
                self.assertEqual(b.cuts_made, len(cuts), "a cut's text is gone: move the mutant with the code")
                got = b.run(only=[scenario])[scenario]["uadd"]
                self.assertGreater(got, BUDGET[scenario], f"mutant {name}: {scenario} {got} steps")


if __name__ == "__main__":
    unittest.main()
