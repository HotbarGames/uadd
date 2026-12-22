"""Budgets for the core walker's dearest frame (tools/harness/load_bench_walk.py; docs/LESSONS12.md, "Lesson 84
again, a module's own walk of one page"). Counts of 2026-12-11, about 20% over: a walk from the roots, a module's own
walk of a page (W.Walk: 19.5M steps in one frame before), 8 pages walked in one frame, an options page, a cooltip,
a card; and the walkers' shared new-frame handler (Walk.lua Fan) on 1000 frames another addon makes, nameless (the
bench's rows) and named (a name no walker's prefix starts with). Each walk ends with every text of ours on; a cooltip
and a card are done in the call. Mutants cut each fix and want a budget broken.

The fan budgets (2026-12-13, docs/LESSONS13.md lesson 89): one handler for all walkers, not one each. Before it, every
walker ran its own name and parent test on each frame: 171,500 steps on 1000 nameless frames with 15 walkers (+10,780
per walker); after, 16,170, and a new walker adds none. The old per-walker code breaks both fan budgets."""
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
FAN = 19500                    # Walk.lua's steps on 1000 nameless new frames: 16,170 (171,500 per walker, before)
NAMED = 23000                  # Walk.lua's steps on 1000 frames named "Quix..." (no walker's prefix starts with Q): 19,061
AT_ONCE = ("cool", "card")     # done in the call (the cooltip draws now)

MUTANTS = {
    # name: (file, old, new, walk the cut must break)
    "part whole": ("UADD/WalkJob.lua", "local room = Room()", "local room = math.huge", "part"),
    "no shared share": ("UADD/WalkJob.lua", "if now == nil or now ~= at then", "if true then", "pages"),
    "roots one frame": ("UADD/WalkJob.lua", "local STEP = Room()", "local STEP = math.huge", "roots"),
    # the shared fan's tests cut: every walker asked for each nameless frame, or for each named one
    "fan known": ("UADD/WalkFan.lua", "elseif anyKnown[parent] then", 'elseif type(parent) == "table" then', "fan"),
    "fan byte": ("UADD/WalkFan.lua", "local list = fanByByte[byte(pn, 1) or -1]", "local list = fanAll", "named"),
}

NAMED_CHUNK = """return function(n)
    for i = 1, n do CreateFrame("Frame", "QuixNamedBench" .. i, UIParent) end
end"""


def named(w):
    """Walk.lua's steps on 1000 named frames of another addon (a name no walker's prefix starts with)."""
    fn = w.b.c.lua.execute(NAMED_CHUNK)
    r = w.b.count("named", fn, 1000)
    files = dict(r["files"])   # the fan in WalkFan.lua, each walker's test in Walk.lua (split 2026-12-22)
    return {"walk_steps": files.get("UADD/Walk.lua", 0) + files.get("UADD/WalkFan.lua", 0), "uadd": r["uadd"]}


def results(w, only=None):
    """The walk bench's results (all, or `only`), with "named" added."""
    rest = [k for k in only or () if k != "named"]
    r = dict(w.run(rest or None)) if rest or not only else {}
    if not only or "named" in only:
        r["named"] = named(w)
    return r


def broken(r):
    """The budgets a result breaks, as short strings."""
    out = []
    for name, rr in r.items():
        if name in ("fan", "named"):
            cap = FAN if name == "fan" else NAMED
            if rr["walk_steps"] > cap:
                out.append(f"{name} {rr['walk_steps']} > {cap}")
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
        r = results(LBW.WalkBench())
        self.assertEqual(set(r), set(WORST) | {"fan", "named"})
        self.assertEqual(broken(r), [])

    def test_mutants_break_a_budget(self):
        for name, (path, old, new, walk) in MUTANTS.items():
            with self.subTest(name):
                addon, file = path.split("/", 1)
                b = None      # the last mutant's game goes before the next loads (docs/TEST-MEMORY.md)
                b = LBW.WalkBench(cuts=[(addon, file, old, new)])
                self.assertEqual(b.b.cuts_made, 1, f"{name}: the cut did not apply")
                self.assertNotEqual(broken(results(b, [walk])), [], name)


if __name__ == "__main__":
    unittest.main()
