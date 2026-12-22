"""What five modules cost in a minute of play stays under its budget (docs/LESSONS11.md, lesson 84).

tools/harness/load_bench_mods.py runs the whole bench of load_bench.py, then a minute of normal play with the
modules' windows closed (frames, other tooltips, a bag item's tooltip) and each window open for a while, and
counts per module the Lua VM steps and the client's C calls (fonts set and read, texts set and read, timers,
walks of regions or children, EnumerateFrames). Steps, not ms: the same on any PC.

Measured 2026-12-11, before -> after:
  ForeverXP Bar, its options window open (10 s x6): 453348 -> 306348 steps, GetFont 396 -> 0, GetText 900 -> 108
    (each tick's walk looked at every text again; now a text that shows ours in our font and was not set since
    is skipped: Texts.lua `settled`). Closed (bar only): 143766 -> 107310 steps, GetFont 96 -> 0, GetText 240 -> 48.
  OpenMap, 120 other tooltips: 118041 -> 67424 steps, walks of the World Map's children 120 -> 0 (Screen.lua
    RootSet ran Collect on every GameTooltip:Show of the game).
  Mastercraft, 120 other tooltips, neither name source (UALL Forever and ClassicUA listed, switched off): 1351861 ->
    840497 steps, addon-loaded tests 3840 -> 1920 (UADD/uall.lua said "not now" for a source that never comes, so
    Mastercraft kept no miss and asked the routes again on each "Level <n> <word>" line; now a plain miss after
    login: Absent). With UALL Forever, ClassicUA or both: unchanged (918505, 825748, 1010331), names still answer.
  All of UADD, 120 other tooltips, a name source on: 9.1-9.98M -> 4.41-4.56M (4.42M with neither). Not a
    tooltip cost: Attune's one-time name collection (UADD/Collector.lua, about 5M steps once per saved signature;
    at login in the bench, which saves nothing) was billed to the first path; now the bench lets it end first
    (LB.modSettle, lesson 87). Warm (a second minute): 2.80M neither, 2.82M both.
  Mastercraft "loaded" 1920 -> 2400 (neither): uall.lua Absent asks whether ClassicUA is loaded too (one that is
    off may turn on live: "not now", tools/test_uall_absent.py).
Budgets: steps about x1.2; the C calls a fix took out: a small slack. BOTH: the owner's setup, both sources on.

Mutants (cut as the file loads, the file on disk unchanged): `fxpb settled` (every tick's walk looks at every text
again), `openmap tip walk` (the World Map's children walked on every tooltip), `uall absent` (a source that never
comes is "not now" again), `kept answers both` (Memo.lua's and Mastercraft's kept answers cut, both sources on);
each must break its budget. test_one_time_jobs_ended: no name collection is billed to the tooltips. test_sources_answer: in each setup (UALL Forever, ClassicUA,
both: stand-ins in load_bench_mods.lua) a made-up zone gets its Ukrainian; with neither, a plain miss, no "wait".

Needs lupa and the installed addons whose flows read their libraries (read at test time, never kept here).
python3 -m unittest tools.test_load_bench_mods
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

FX, OM, MC = "UADD_ForeverXPBar", "UADD_OpenMap", "UADD_Mastercraft"
ALL = "UADD (all)"      # load_bench_mods.ALL: all of UADD on a path
# (path, module, count): budget. count: "steps" or a C call kind of load_bench_mods.KINDS.
BUDGET = {
    ("idle", FX, "steps"): 129000, ("idle", FX, "getfont"): 5, ("idle", FX, "gettext"): 60,
    ("open " + FX, FX, "steps"): 368000, ("open " + FX, FX, "getfont"): 10, ("open " + FX, FX, "gettext"): 130,
    ("tips", OM, "steps"): 81000, ("tips", OM, "walk"): 0,
    ("item", OM, "walk"): 0,
    ("tips", MC, "steps"): 1010000, ("tips", MC, "loaded"): 2900,
}
# With both name sources on (the owner's and most players' setup), after the one-time jobs ended.
# 2026-12-22 Glowing Bars joins U.TipLines (member floor ~15k; GB 21.8k: its wanted 6.5k, Words.lua 5.6k, the rest
# the core's per-line path for one more member): 5470654 .. 5478886 measured, HEAD alone 5383091.
BOTH = {
    ("tips", ALL, "steps"): 5480000, ("tips", MC, "steps"): 1210000,
}
# name: ((path, module, count), cuts, sources)
MUTANTS = {
    "fxpb settled": (("open " + FX, FX, "getfont"), [
        (FX, "Screen.lua", "if not ns.Texts.Settled(g) and g:IsVisible() then", "if g:IsVisible() then"),
    ]),
    "openmap tip walk": (("tips", OM, "walk"), [
        (OM, "Screen.lua", "function S.RootSet()\n    wipe(tipSet)", "function S.RootSet()\n    Collect()\n    wipe(tipSet)"),
    ]),
    "uall absent": (("tips", MC, "steps"), [
        ("UADD", "uall.lua", "return nil, not (ok and gone) or nil end", "return nil, true end"),
    ]),
    "kept answers both": (("tips", ALL, "steps"), [
        ("UADD", "Memo.lua", "        local v = memo.Get(s)\n        if v ~= nil then return v end\n", ""),
        ("UADD_Mastercraft", "Tooltip.lua", "    local v = memo.Get(s)\n    if v ~= nil then return v end\n", ""),
    ], "both"),
}


def over(results, budget=None):
    out = []
    for (path, mod, kind), b in sorted((budget or BUDGET).items()):
        n = results.get(path, {}).get(mod, {}).get(kind, 0)
        if n > b:
            out.append(f"{path} {mod} {kind}: {n}, budget {b}")
    return out


@unittest.skipUnless(HAVE_LUPA, "needs lupa")
class ModsBench(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        import load_bench_mods
        cls.M = load_bench_mods
        cls.bench = load_bench_mods.ModsBench()
        cls.results = cls.bench.run()
        cls.both = load_bench_mods.ModsBench(sources="both")
        cls.both_results = cls.both.run(only=["tips"])

    def test_paths_ran(self):
        for path, mod, _ in BUDGET:
            self.assertIn(mod, self.results.get(path, {}), f"{path}: {mod} not counted\n" + self.bench.table())
        for path, mod, _ in BOTH:
            self.assertIn(mod, self.both_results.get(path, {}), f"both: {path}: {mod} not counted")

    def test_under_budget(self):
        self.assertEqual(over(self.results), [], "\n" + self.bench.table())
        self.assertEqual(over(self.both_results, BOTH), [], "\nboth:\n" + self.both.table())

    def test_one_time_jobs_ended(self):
        # Attune's name collection (lesson 87) ends before any path is counted; it ran only with a source on.
        self.assertTrue(self.both.settled[1], f"a one-time job still ran after {self.both.settled[0]} s")
        coll = [k for k, _ in self.both.b.results["tips"]["hooks"] if k.startswith("UADD/Collector.lua")]
        self.assertEqual(coll, [], "both: a name collection billed to the tooltips")

    def test_sources_answer(self):
        want = {"none": (False, False), "uallf": (True, False), "cua": (True, False), "both": (True, False)}
        for src, (ua, wait) in want.items():
            with self.subTest(sources=src):
                got = {"none": self.bench, "both": self.both}.get(src) or self.M.ModsBench(sources=src)
                name, waited = got.LB.modName()
                self.assertEqual((bool(name), bool(waited)), (ua, wait), f"{src}: {name!r} {waited!r}")
                if ua:
                    self.assertEqual(name, got.LB.SRC_NAMES["Wobbly Gizmo Vale"])

    def test_mutants_break_budget(self):
        for name, (key, cuts, *src) in MUTANTS.items():
            with self.subTest(mutant=name):
                sources = src[0] if src else "none"
                b = None      # the last mutant's game goes before the next loads (docs/TEST-MEMORY.md)
                b = self.M.ModsBench(cuts=cuts, sources=sources)
                self.assertEqual(b.b.cuts_made, len(cuts), f"{name}: a cut was not found")
                path, mod, kind = key
                got = b.run(only=[path])
                n = got.get(path, {}).get(mod, {}).get(kind, 0)
                budget = (BOTH if sources == "both" else BUDGET)[key]
                self.assertGreater(n, budget, f"{name}: {path} {mod} {kind} {n} within budget")


if __name__ == "__main__":
    unittest.main()
