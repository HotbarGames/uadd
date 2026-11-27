"""Tests for tools/drift_plan.py with made-up drift JSON (fake modules, fake counts, no addon text).

python3 -m unittest tools.test_drift_plan
"""
import contextlib
import io
import json
import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import drift_plan as P  # noqa: E402

ROW = ["L", None, "made-up text", "x.lua"]


def mod(new=0, changed=0, gone=0, files=(), exact=True, details=None):
    return {"addon": "Fake", "old": "1", "new": "2", "newTexts": [ROW] * new,
            "changedTexts": [[ROW, ROW, 0.9]] * changed, "goneTexts": [], "goneCount": gone, "exact": exact,
            "newFiles": list(files), "goneFiles": [], **({"details": details} if details else {})}


def run(report=None, code=1, stdout=None, stderr=""):
    """(exit code, stdout, stderr) of drift_plan.main over a fake drift run."""
    if stdout is None:
        stdout = json.dumps({"drift": True, "incomplete": [], "notes": [], "modules": {}, **(report or {})})
    out, err = io.StringIO(), io.StringIO()
    with contextlib.redirect_stdout(out), contextlib.redirect_stderr(err):
        rc = P.main([], runner=lambda argv: (code, stdout, stderr))
    return rc, out.getvalue(), err.getvalue()


class Plan(unittest.TestCase):
    def test_words_only_one_sonnet_agent(self):
        rc, out, _ = run({"modules": {"UADD_Foo": mod(new=37, changed=4, details="local/drift/UADD_Foo.txt")}})
        self.assertEqual(rc, 0)
        self.assertEqual(out.strip(), "UADD_Foo: words, 37 new, 4 changed -> 1 sonnet agent (local/drift/UADD_Foo.txt)")

    def test_code_gets_opus_and_words_sonnet(self):
        rc, out, _ = run({"modules": {"UADD_Bar": mod(new=100, changed=20, files=["a.lua", "b.xml"])}})
        self.assertEqual(rc, 0)
        self.assertEqual(out.strip(), "UADD_Bar: code (2 new code file(s)) + 120 texts -> opus agent for code, "
                                      "1 sonnet agent for words")

    def test_code_without_texts_only_opus(self):
        _, out, _ = run({"modules": {"UADD_Bar": mod(files=["a.lua"])}})
        self.assertEqual(out.strip(), "UADD_Bar: code (1 new code file(s)) + 0 texts -> opus agent for code")

    def test_over_150_texts_split_in_batches(self):
        _, out, _ = run({"modules": {"UADD_Big": mod(new=300, changed=1), "UADD_Even": mod(new=150)}})
        lines = out.strip().splitlines()
        self.assertEqual(lines[0], "UADD_Big: words, 300 new, 1 changed -> 3 sonnet agents (at most 150 texts each)")
        self.assertEqual(lines[1], "UADD_Even: words, 150 new, 0 changed -> 1 sonnet agent")
        _, out, _ = run({"modules": {"UADD_Bar": mod(new=200, files=["a.lua"])}})
        self.assertIn("opus agent for code, 2 sonnet agents (at most 150 texts each) for words", out)

    def test_gone_only_needs_nothing(self):
        rc, out, _ = run({"modules": {"UADD_Old": mod(gone=12)}})
        self.assertEqual((rc, out.strip()), (0, "UADD_Old: nothing (gone only)"))

    def test_no_drift(self):
        rc, out, _ = run({"drift": False}, code=0)
        self.assertEqual((rc, out.strip()), (0, "no drift: no agents needed"))

    def test_not_exact_is_flagged(self):
        _, out, _ = run({"modules": {"UADD_Foo": mod(new=5, exact=False)}})
        self.assertIn("no base.json", out)

    def test_incomplete_passes_failure_with_its_note(self):
        rc, out, _ = run({"incomplete": ["UADD_Foo"], "notes": ["UADD_Foo: extractor failed", "UADD_Ok: fine"],
                          "modules": {"UADD_Ok": mod(new=3)}})
        self.assertEqual(rc, 1)
        self.assertIn("UADD_Ok: words, 3 new", out)
        self.assertIn("! UADD_Foo: extractor failed", out)
        self.assertNotIn("UADD_Ok: fine", out)

    def test_crash_passes_exit_code_and_output(self):
        rc, _, err = run(code=2, stdout="", stderr="usage: drift.py\nerror: unknown module: UADD_Nope")
        self.assertEqual(rc, 2)
        self.assertIn("! drift.py failed (exit 2)", err)
        self.assertIn("unknown module: UADD_Nope", err)

    def test_bad_json_is_a_failure(self):
        rc, _, err = run(code=1, stdout="Traceback (most recent call last): boom")
        self.assertNotEqual(rc, 0)
        self.assertIn("boom", err)

    def test_extractor_notes_before_the_json_are_skipped(self):
        report = json.dumps({"incomplete": [], "notes": [], "modules": {"UADD_Foo": mod(new=2)}}, indent=1)
        rc, out, _ = run(stdout="note: made-up key is not a plain string\nnote: {odd}\n" + report)
        self.assertEqual(rc, 0)
        self.assertEqual(out.strip(), "UADD_Foo: words, 2 new, 0 changed -> 1 sonnet agent")

    def test_options_passed_to_drift(self):
        seen = []
        with contextlib.redirect_stdout(io.StringIO()):
            P.main(["--module", "Foo"], runner=lambda argv: (seen.append(argv), (0, '{"modules": {}}', ""))[1])
        self.assertEqual(seen, [["--module", "Foo"]])


if __name__ == "__main__":
    unittest.main()
