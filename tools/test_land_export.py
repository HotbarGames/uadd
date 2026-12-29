"""Tests for tools/land_export.py's own copies of the warm caches (tools/.cache/land/) and land.py's test run.

python3 -m unittest tools.test_land_export
"""
import os
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path
from unittest import mock

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import land  # noqa: E402
import land_export  # noqa: E402
from test_land import LandRepo  # noqa: E402


class Case(unittest.TestCase):
    def setUp(self):
        d = tempfile.TemporaryDirectory()
        self.addCleanup(d.cleanup)
        self.tmp = Path(d.name)
        self.root = self.tmp / "work"
        self.put(self.root, "tools/a.py", "a = 1\n")

    def put(self, base, rel, text):
        p = base / rel
        p.parent.mkdir(parents=True, exist_ok=True)
        p.write_text(text, encoding="utf-8")


class Caches(Case):
    def setUp(self):
        super().setUp()
        env = dict(os.environ, GIT_AUTHOR_NAME="t", GIT_AUTHOR_EMAIL="t@t", GIT_COMMITTER_NAME="t", GIT_COMMITTER_EMAIL="t@t")
        self.env = {k: v for k, v in env.items() if k not in ("GIT_DIR", "GIT_INDEX_FILE", "GIT_WORK_TREE")}
        for args in (["init", "-q"], ["add", "tools/a.py"]):
            subprocess.run(["git", "-C", str(self.root), *args], check=True, env=self.env)
        self.tree = subprocess.run(["git", "-C", str(self.root), "write-tree"], check=True, env=self.env,
                                   capture_output=True, text=True).stdout.strip()
        self.n = 0

    def export(self):
        self.n += 1
        w = self.tmp / f"export{self.n}" / "tree"
        w.parent.mkdir()
        land_export.export(self.root, self.tree, w, self.env)
        return w

    def cache(self, base, name, sub=""):
        p = base / "tools" / ".cache" / sub / name
        return p.read_text(encoding="utf-8") if p.is_file() else None

    def test_a_run_warms_the_next_export(self):                 # 2026-12-23: it died with the export, 130 s a landing
        self.put(self.root, "tools/.cache/coverage.json", '"checkout"')
        w = self.export()
        self.assertEqual(self.cache(w, "coverage.json"), '"checkout"')
        self.put(w, "tools/.cache/coverage.json", '"export"')
        land_export.keep(self.root, w)
        self.put(self.root, "tools/.cache/coverage.json", '"another session"')   # its tools have another key
        self.assertEqual(self.cache(self.export(), "coverage.json"), '"export"')
        self.assertEqual(self.cache(self.root, "coverage.json"), '"another session"', "the checkout's own is not ours")

    def test_half_a_file_and_unlisted_ones_are_not_kept(self):
        w = self.export()
        self.put(w, "tools/.cache/coverage.json", '{"UADD_A": {"sta')            # the run was killed while writing
        self.put(w, "tools/.cache/drift.json", "{}")
        self.put(w, "tools/.cache/width.json", "{}")
        land_export.keep(self.root, w)
        kept = self.root / "tools" / ".cache" / land_export.KEPT
        self.assertEqual([p.name for p in kept.iterdir()], ["width.json"])


class TestRun(Case):
    def test_runs_only_the_named_modules_and_fails_when_one_does(self):
        for f in ("test__parallel", "testpool", "testrecord", "slots"):
            self.put(self.root, f"tools/{f}.py", (HERE / f"{f}.py").read_text(encoding="utf-8"))
        test = "import unittest\n\n\nclass T(unittest.TestCase):\n    def test_it(self):\n        self.assertTrue(%s)\n"
        self.put(self.root, "tools/test_good.py", test % "True")
        self.put(self.root, "tools/test_bad.py", test % "False")
        env = dict(os.environ, UADD_TEST_TIMES="", UADD_SLOTS="0")
        rc, out = land.run_tests(self.root, ["test_good"], env)
        self.assertEqual(rc, 0, out)
        rc, out = land.run_tests(self.root, ["test_bad", "test_good"], env)
        self.assertEqual(rc, 1, out)
        self.assertRegex(out, r"(?m)^FAIL: test_it \(test_bad\.T")


class Quick(LandRepo):
    def test_quick_and_new_tests_join_the_precheck(self):
        files = [f"tools/{m}.py" for m in ("test_slow", "test_fast", "test_new", "test__parallel")]
        for f in files:
            self.put(f, "# a test\n")
        times = self.tmp / "times.json"
        times.write_text('{"test_slow": 9.0, "test_fast": 0.4}', encoding="utf-8")
        with mock.patch.dict(os.environ, {"UADD_TEST_TIMES": str(times)}):
            rc, out = self.land(*files)
            self.assertEqual(rc, 0, out)
            want = sorted([*land.PRECHECK, "test_fast", "test_new"])       # not the slow one: the hook runs it
            self.assertEqual(self.ran[0]["modules"], want)
            tree = self.git("rev-parse", "HEAD^{tree}").strip()
            self.assertEqual((land.PASSED / tree).read_text(encoding="utf-8").split(), want)   # the hook skips these
            times.unlink()
            self.assertEqual(land_export.quick(self.root, land.PRECHECK), land.PRECHECK)       # no record: the fixed list


if __name__ == "__main__":
    unittest.main()
