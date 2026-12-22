"""A second of game-name lookups by ClassicUA's API and by the probe stays under its budget (docs/LESSONS11.md
lesson 84, lesson 103).

tools/harness/load_bench_cua.py: 40 rounds of 7 names (3 zones by English, an NPC, an item, a spell and a quest by
id) through UADD.UALL's routes, once with ClassicUA_API on and once with an old ClassicUA (the probe, its cache
filled). Steps, not ms. Measured 2026-12-17: api 180320 (with the option and cover checks), probe 169295 (144354 before cua_api.lua's Expected(),
which every probe call now asks through api.On); budgets about x1.2. Both ways give the same
Ukrainian for every name.

Mutants (cut as the file loads): the API asked twice for each name (cua_api.lua Word) breaks the api budget; the
probe's kept answers cut (uall_cua.lua Cua) break the probe budget.

python3 -m unittest tools.test_load_bench_cua
"""
import os
import sys
import unittest

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.path.insert(0, os.path.join(HERE, "harness"))

try:
    import lupa  # noqa: F401
    HAVE_LUPA = True
except ImportError:
    HAVE_LUPA = False

BUDGET = {"api": 205000, "probe": 203000}
MUTANTS = {
    "API asked twice": ("api", [("cua_api.lua", "    local ok, ua = pcall(Call, kind, f, en, id)\n",
                                 "    pcall(Call, kind, f, en, id)\n    local ok, ua = pcall(Call, kind, f, en, id)\n")]),
    "probe keeps nothing": ("probe", [("uall_cua.lua", "    local hit = cache[en]\n", "    local hit = nil\n")]),
}


def _have():
    if not HAVE_LUPA:
        return False
    import flow_classicua
    return not flow_classicua.missing()


@unittest.skipUnless(_have(), "needs lupa, ClassicUA and UALL Forever")
class CuaBench(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        import load_bench_cua
        cls.M = load_bench_cua
        cls.b = load_bench_cua.CuaBench()

    def test_under_budget(self):
        over = [f"{w}: {r['uadd']}, budget {BUDGET[w]}" for w, r in self.b.results.items() if r["uadd"] > BUDGET[w]]
        self.assertEqual(over, [], "\n" + self.b.table())

    def test_both_ways_answer_alike(self):
        r, a = self.b.results, self.b.answers
        self.assertTrue(r["api"]["api_on"])
        self.assertFalse(r["probe"]["api_on"])
        self.assertEqual(a["api"], a["probe"])
        self.assertTrue(all(v and any("Ѐ" <= ch <= "ӿ" for ch in v) for v in a["api"].values()), a)
        self.assertEqual([r["api"]["errors"], r["probe"]["errors"]], [0, 0])

    def test_mutants_break_the_budget(self):
        for name, (way, cuts) in MUTANTS.items():
            with self.subTest(mutant=name):
                b = None      # the last mutant's game goes before the next loads (docs/TEST-MEMORY.md)
                b = self.M.CuaBench(cuts=cuts)
                self.assertEqual(b.made[way], len(cuts), "a cut's text is gone: move the mutant with the code")
                self.assertGreater(b.results[way]["uadd"], BUDGET[way], f"mutant {name}: {b.table()}")


if __name__ == "__main__":
    unittest.main()
