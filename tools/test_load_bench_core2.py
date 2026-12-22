"""The box guard's minute of play stays under its budget (docs/LESSONS11.md lesson 84; docs/LESSONS12.md, "Lesson 84
again, the box guard's tick").

tools/harness/load_bench_core2.py loads every module with the core and the stand-ins, then counts what the box guard
(UADD/BoxGuard.lua, with the UADD/BoxChars.lua it calls) costs with 3000 shown texts it watches, 20 of them changed a
second: its dearest frame in VM steps and in the client's C calls (a stutter is one frame's work), its steps and C
calls in a minute, and the fonts it sets and reads back (SetFont, GetFont: dear C work the steps do not see).

Measured 2026-12-11, before -> after (BoxGuard.lua: a tick's work spread over frames, SLICE looks and SLICE_M measures
a frame; one probe per file, size and flags; HEAD's file and the new one, each on a fresh bench): the dearest frame
102410 -> 16758 steps, 393 -> 51 C calls; a minute 5340216 -> 4470564 steps, 22722 -> 16146 C calls; fonts set or
read a minute 5970 -> 1218; timers made a minute 0 -> 420 (a C_Timer.After(0) a frame while a tick's work is left).
Budgets about x1.2.

Mutants (cut as the file loads): `one frame` (the whole tick in one frame again) breaks the dearest frame; `probe each
measure` (no probe kept per font: a SetFont and a read-back for each measure) breaks the fonts.

python3 -m unittest tools.test_load_bench_core2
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

# sweep: (result key): budget
BUDGET = {"worst": 20100, "c_worst": 62, "steps": 5400000, "c": 19400, "fonts": 1470, "timers": 510}
MUTANTS = {
    "one frame": ("worst", [("UADD", "BoxGuard.lua", "local SLICE, SLICE_M = 50, 5", "local SLICE, SLICE_M = 400, 40")]),
    "probe each measure": ("fonts", [("UADD", "BoxGuard.lua", "if tried[fk] then probes[fk] = ok and p if ok then "
                                      "tried[fk] = nil end end\n", "\n")]),
}


def over(r):
    return [f"sweep.{k}: {r[k]}, budget {b}" for k, b in sorted(BUDGET.items()) if r[k] > b]


@unittest.skipUnless(HAVE_LUPA, "needs lupa")
class Core2Bench(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        import load_bench_core2
        cls.m = load_bench_core2
        cls.bench = load_bench_core2.Core2Bench()
        cls.results = cls.bench.run(["sweep"])

    def test_every_text_watched(self):
        self.assertIn(f"sweep: {self.m.LIVE} of {self.m.LIVE} texts watched", self.bench.notes[0])

    def test_under_budget(self):
        self.assertEqual(over(self.results["sweep"]), [], "\n" + self.bench.table())

    def test_mutants_break_the_budget(self):
        for name, (key, cuts) in MUTANTS.items():
            with self.subTest(mutant=name):
                b = None      # the last mutant's game goes before the next loads (docs/TEST-MEMORY.md)
                b = self.m.Core2Bench(cuts=cuts)
                self.assertEqual(b.b.cuts_made, len(cuts), "a cut's text is gone: move the mutant with the code")
                got = b.run(["sweep"])["sweep"][key]
                self.assertGreater(got, BUDGET[key], f"mutant {name}: sweep.{key} {got}")


if __name__ == "__main__":
    unittest.main()
