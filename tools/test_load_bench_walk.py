"""Budgets for the core walker's dearest frame (tools/harness/load_bench_walk.py; docs/LESSONS12.md, "Lesson 84
again, a module's own walk of one page"). Counts of 2026-12-11, about 20% over: a walk from the roots, a module's own
walk of a page (W.Walk: 19.5M steps in one frame before), 8 pages walked in one frame, an options page, a cooltip,
a card; and the walkers' OnNewFrame handlers on 1000 frames another addon makes. Each walk ends with every text of
ours on; a cooltip and a card are done in the call. Mutants cut each fix and want a budget broken."""
import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent / "harness"))

try:
    import lupa  # noqa: F401
    import load_bench_walk as LBW
except ImportError:            # no lupa: the test skips
    LBW = None

WORST = {"roots": 410000, "part": 410000, "pages": 410000, "page": 410000, "cool": 355000, "card": 145000}
FAN = 160000                   # Walk.lua's steps on 1000 new frames (every walker's OnNewFrame), 137,200 with BigWigs's two
AT_ONCE = ("cool", "card")     # done in the call (the cooltip draws now)

MUTANTS = {
    # name: (file, old, new, walk the cut must break)
    "part whole": ("UADD/WalkJob.lua", "local room = Room()", "local room = math.huge", "part"),
    "no shared share": ("UADD/WalkJob.lua", "if now == nil or now ~= at then", "if true then", "pages"),
    "roots one frame": ("UADD/WalkJob.lua", "local STEP = Room()", "local STEP = math.huge", "roots"),
    "on first": ("UADD/Walk.lua", "        name = name ~= nil and U.Plain(name) or nil",
                 "        if not On() then return end\n        name = name ~= nil and U.Plain(name) or nil", "fan"),
}


def broken(r):
    """The budgets a result breaks, as short strings."""
    out = []
    for name, rr in r.items():
        if name == "fan":
            if rr["walk_steps"] > FAN:
                out.append(f"fan {rr['walk_steps']} > {FAN}")
            continue
        if rr["worst"] > WORST[name]:
            out.append(f"{name} worst {rr['worst']} > {WORST[name]}")
        if rr["end"][0] != rr["end"][1]:
            out.append(f"{name} not done: {rr['end']}")
        if name in AT_ONCE and rr["at_once"][0] != rr["at_once"][1]:
            out.append(f"{name} not done in the call: {rr['at_once']}")
        if name not in AT_ONCE and name != "roots" and rr["at_once"][0] == 0:
            out.append(f"{name}: nothing done in the call")
    return out


@unittest.skipIf(LBW is None, "lupa is not installed")
class WalkBench(unittest.TestCase):
    def test_under_budget(self):
        r = LBW.WalkBench().run()
        self.assertEqual(set(r), set(WORST) | {"fan"})
        self.assertEqual(broken(r), [])

    def test_mutants_break_a_budget(self):
        for name, (path, old, new, walk) in MUTANTS.items():
            with self.subTest(name):
                addon, file = path.split("/", 1)
                b = LBW.WalkBench(cuts=[(addon, file, old, new)])
                self.assertEqual(b.b.cuts_made, 1, f"{name}: the cut did not apply")
                self.assertNotEqual(broken(b.run([walk])), [], name)


if __name__ == "__main__":
    unittest.main()
