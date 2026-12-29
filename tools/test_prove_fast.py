"""tools/prove_fast.py on small made-up flows: the answers of the flow's own run, and no way to pass by saying nothing."""
import contextlib
import importlib
import io
import os
import sys
import tempfile
import unittest

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import prove_fast  # noqa: E402

# A flow in small: a step passes unless its word is cut; a cut is good when its step fails with it.
MUTANTS_FLOW = '''
class Check:
    def __init__(self, name, ok, detail=""):
        self.name, self.ok, self.detail = name, ok, detail

STEPS = {"hold": "abc", "off": "xyz"}
MUTANTS = {%s}

def step(name, cut=""):
    return cut not in STEPS[name] if cut else True

def run_checks():
    return [Check(n, step(n)) for n in STEPS], []

def mutants(check):
    for name, (cut, where) in MUTANTS.items():
        if cut == "throw":
            raise ValueError("boom")
        if cut != "silent":
            check(f"cut {name} breaks {where}", not step(where, cut), "still passes")
'''
PROVE_FLOW = MUTANTS_FLOW.replace("def mutants(check):", "def prove():\n    bad = 0").replace(
    "check(f\"cut {name} breaks {where}\", not step(where, cut), \"still passes\")",
    "ok = not step(where, cut); bad += not ok; print(name, ok)") + "    return %s\n"
GOOD = ", ".join(f'"cut{i}": ("{c}", "{w}")' for i, (c, w) in enumerate(
    [("a", "hold"), ("b", "hold"), ("c", "hold"), ("ab", "hold"), ("bc", "hold"), ("x", "off"), ("y", "off")]))


class ProveFast(unittest.TestCase):
    def setUp(self):
        d = tempfile.TemporaryDirectory()
        self.addCleanup(d.cleanup)
        self.dir = d.name
        sys.path.insert(0, d.name)
        self.addCleanup(sys.path.remove, d.name)

    def flow(self, name, text):
        with open(os.path.join(self.dir, name + ".py"), "w", encoding="utf-8") as f:
            f.write(text)
        importlib.invalidate_caches()
        self.addCleanup(sys.modules.pop, name, None)
        return name

    def go(self, *args):
        out = io.StringIO()
        with contextlib.redirect_stdout(out):
            rc = prove_fast.main(list(args))
        return rc, out.getvalue()

    def test_same_answers_as_the_flows_own_run(self):
        name = self.flow("flow_t_same", MUTANTS_FLOW % (GOOD + ', "rotten": ("q", "off")'))
        own, m = [], importlib.import_module(name)
        m.mutants(lambda n, ok, detail="": own.append((n, bool(ok), detail)))
        got, count = prove_fast.run(name, steps=False)
        self.assertEqual((sorted(got), count), (sorted(own), 8))
        self.assertEqual([n for n, ok, _ in got if not ok], ["cut rotten breaks off"])

    def test_good_flow_passes_and_a_rotten_cut_fails(self):
        rc, out = self.go(self.flow("flow_t_good", MUTANTS_FLOW % GOOD))
        self.assertEqual((rc, out), (0, "flow_t_good: 7 cuts, 9/9 ok\n"))
        rc, out = self.go(self.flow("flow_t_rot", MUTANTS_FLOW % (GOOD + ', "rotten": ("q", "off")')))
        self.assertEqual(rc, 1)
        self.assertIn("FAIL  cut rotten breaks off  [still passes]", out)

    def test_a_cut_that_says_nothing_or_throws_fails(self):
        rc, out = self.go(self.flow("flow_t_quiet", MUTANTS_FLOW % (GOOD + ', "mute": ("silent", "off")')))
        self.assertEqual(rc, 1)
        self.assertIn("FAIL  flow_t_quiet: cut mute  [no answer about it]", out)
        rc, out = self.go(self.flow("flow_t_throw", MUTANTS_FLOW % (GOOD + ', "loud": ("throw", "off")')))
        self.assertEqual(rc, 1)
        self.assertIn("threw ValueError: boom", out)

    def test_a_step_that_fails_with_no_cut_fails(self):
        rc, out = self.go(self.flow("flow_t_step", (MUTANTS_FLOW % GOOD).replace("else True", "else name != 'off'")))
        self.assertEqual(rc, 1)
        self.assertIn("FAIL  off", out)

    def test_prove_that_returns_a_count_or_a_yes(self):
        for ret in ("bad", "not bad"):
            tag = "n" if ret == "bad" else "y"
            self.assertEqual(self.go(self.flow("flow_t_pg" + tag, PROVE_FLOW % (GOOD, ret)))[0], 0, ret)
            rc, out = self.go(self.flow("flow_t_pr" + tag, PROVE_FLOW % (GOOD + ', "rotten": ("q", "off")', ret)))
            self.assertEqual(rc, 1, ret)
            self.assertIn("rotten False", out)

    def test_step_plays_only_its_cuts_and_an_unknown_one_stops(self):
        name = self.flow("flow_t_pick", MUTANTS_FLOW % GOOD)
        self.assertEqual(self.go(name, "--step", "off"), (0, "flow_t_pick: 2 cuts, 2/2 ok\n"))
        with self.assertRaises(SystemExit):
            self.go(name, "--step", "nowhere")

    def test_a_flow_with_no_table_is_refused(self):
        with self.assertRaises(SystemExit):
            self.go(self.flow("flow_t_none", "def prove():\n    return True\n"))


if __name__ == "__main__":
    unittest.main()
