"""What UADD_Auctionator costs in a minute of play stays under its budget (docs/LESSONS11.md lesson 84,
docs/LESSONS12.md lesson 87).

tools/harness/load_bench_auc.py runs the whole bench of load_bench.py (every module, the core, the stand-ins), lets
the core's one-time jobs end (UADD/Glyphs.lua), then counts UADD_Auctionator's own Lua VM steps per minute on three
paths: the auction house closed (a bag item's tooltip refilled 60 times, 120 other tooltips, a minute of frames),
browsing (load_bench.py's busy `auction` second x60) and a Classic shopping list scrolled (20 rows of 5 columns,
price, item, owned, top and count, refilled 10 times a second, x60). Steps, not ms: the same on any PC.

Measured 2026-12-11, before -> after the list cells' cheap exit (Texts.lua `bare`, Nope; a kept "no" costs a lookup or
two, not a whole Apply): list 25.06M -> 16.19M steps (per SetText: a number 279 -> 139, an item 225 -> 144, an empty
cell 196 -> 98); texts and fonts set unchanged. Browse 22.1M -> 22.5M (noise: its cells are translated ones).
Closed minute 952756. Budgets: about x1.2.

Mutant (cut as the file loads, the file on disk unchanged): `auc list exit`, the cheap exit in Texts.lua's OnText cut
out; it must break the list budget.

Needs lupa and the installed addons whose flows read their libraries (read at test time, never kept here).
python3 -m unittest tools.test_load_bench_auc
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

MOD = "UADD_Auctionator"
# minute (load_bench_auc.MINUTES): UADD_Auctionator steps a minute, at most.
BUDGET = {"closed": 1145000, "browse": 27000000, "list": 19450000}
MUTANTS = {
    "auc list exit": ("list", [      # every kept "no" of a scrolled list goes through a whole Apply again
        (MOD, "Texts.lua", "        if now ~= nil and bare[fs] and Nope(fs, now) then", "        if false then"),
    ]),
}


def over(bench):
    return [f"{m}: {bench.minute(m)} {MOD} steps, budget {b}" for m, b in sorted(BUDGET.items())
            if bench.minute(m) > b]


@unittest.skipUnless(HAVE_LUPA, "needs lupa")
class AucBench(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        import load_bench_auc
        cls.M = load_bench_auc
        cls.bench = load_bench_auc.AucBench()
        cls.results = cls.bench.run()

    def test_paths_ran(self):
        self.assertTrue(self.bench.ready, "the Auctionator stand-in is not loaded")
        self.assertEqual(sorted(self.results), sorted(self.M.PATHS), "\n".join(self.bench.b.notes))
        self.assertGreater(self.results["list"]["mod"], 0, "the list path counted nothing")

    def test_under_budget(self):
        self.assertEqual(over(self.bench), [], "\n" + self.bench.table())

    def test_mutants_break_the_budget(self):
        for name, (minute, cuts) in MUTANTS.items():
            with self.subTest(mutant=name):
                b = self.M.AucBench(cuts=cuts)
                self.assertEqual(b.b.cuts_made, len(cuts), "a cut's text is gone: move the mutant with the code")
                b.run(only=list(self.M.MINUTES[minute]))
                self.assertGreater(b.minute(minute), BUDGET[minute], f"mutant {name}: {minute} {b.minute(minute)}")


if __name__ == "__main__":
    unittest.main()
