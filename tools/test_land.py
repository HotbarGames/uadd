"""tools/land.py: landing refuses what would carry or break another session's work, and never leaves a commit unpushed.

Each test builds a throwaway repo and a bare 'origin' in a temp folder (its own empty hooks folder, so the real
pre-push hook never runs). Lesson 65.

python3 -m unittest tools.test_land
"""
import contextlib
import io
import os
import subprocess
import sys
import tempfile
import threading
import time
import unittest
from pathlib import Path

TOOLS = Path(__file__).resolve().parent
sys.path.insert(0, str(TOOLS))
import land  # noqa: E402
import land_lock  # noqa: E402

FILES = {"install.bat": '@echo off\r\nset "MODS=UADD UADD_A"\r\nset "MODS=%MODS% UADD_C"\r\n',
         "tools/drift_sources.py": 'MODULES = {\n    "UADD_A": 1,\n    "UADD_C": 2,\n}\n',
         "tools/make_zip.py": 'FOLDERS = ["UADD", "UADD_A",\n           "UADD_C"]\n',
         "UADD/core.lua": "-- core\n", "UADD_A/a.lua": "-- a\n", "UADD_C/c.lua": "-- c\n"}


class LandRepo(unittest.TestCase):
    """The throwaway repo, origin and faked precheck run; no tests of its own (tools/test_land_split.py uses it)."""

    def setUp(self):
        d = tempfile.TemporaryDirectory()
        self.addCleanup(d.cleanup)
        self.tmp = Path(d.name)
        self.root, self.hooks = self.tmp / "work", self.tmp / "hooks"
        self.hooks.mkdir()
        self.hook("exit 0")                    # land.py refuses when the pre-push hook is missing or not executable
        self.run_git(self.tmp, "init", "-q", "--bare", "-b", "main", "origin.git")
        self.run_git(self.tmp, "init", "-q", "-b", "main", "work")
        for k, v in (("user.name", "T"), ("user.email", "t@t"), ("core.hooksPath", str(self.hooks)),
                     ("commit.gpgsign", "false")):
            self.git("config", k, v)
        for rel, text in FILES.items():
            self.put(rel, text)
        self.git("add", "--", *FILES)
        self.git("commit", "-q", "-m", "start")
        self.git("remote", "add", "origin", str(self.tmp / "origin.git"))
        self.git("push", "-q", "origin", "main")
        self.start = self.head()
        self.msg = self.tmp / "msg.txt"
        self.msg.write_text("land it\n", encoding="utf-8")
        # the precheck's export runs for real; its test run is replaced (the throwaway repo has no tools/test_*.py)
        self.ran = []
        self.precheck_result = (0, "Ran 3 tests\n\nOK\n")
        real = land.run_tests

        def fake(cwd, modules, env):
            self.ran.append({"modules": list(modules), "ci": env.get("CI"), "cwd": str(cwd),
                             "files": {str(p.relative_to(cwd)).replace("\\", "/"): p.read_text(encoding="utf-8")
                                       for p in Path(cwd).rglob("*") if p.is_file() and ".git" not in p.parts},
                             "ls": subprocess.run(["git", "-C", str(cwd), "ls-files"], capture_output=True,
                                                  text=True, check=False).stdout.split()})
            if (Path(cwd) / "tools" / ".cache").is_dir():                 # a test run writes its cache there
                (Path(cwd) / "tools" / ".cache" / "copy_check.json").write_text("written in the export\n")
            return self.precheck_result
        land.run_tests = fake
        self.addCleanup(setattr, land, "run_tests", real)
        self.addCleanup(setattr, land, "PASSED", land.PASSED)       # never the real record of passed trees
        land.PASSED = self.tmp / "prechecked"

    def run_git(self, where, *args):
        r = subprocess.run(["git", "-C", str(where), *args], capture_output=True, text=True, check=False)
        self.assertEqual(r.returncode, 0, r.stderr)
        return r.stdout

    def git(self, *args):
        return self.run_git(self.root, *args)

    def put(self, rel, text):
        p = self.root / rel
        p.parent.mkdir(parents=True, exist_ok=True)
        p.write_bytes(text.encode("utf-8"))

    def head(self, ref="HEAD"):
        return self.git("rev-parse", ref).strip()

    def hook(self, body):
        p = self.hooks / "pre-push"
        p.write_text("#!/bin/sh\n" + body + "\n", encoding="utf-8")
        os.chmod(p, 0o755)

    def land(self, *paths):
        out = io.StringIO()
        with contextlib.redirect_stdout(out):
            rc = land.main(["--root", str(self.root), "-F", str(self.msg), *paths])
        return rc, out.getvalue()

    def assert_refused(self, rc, out, *words):
        self.assertEqual(rc, 2, out)
        for w in words:
            self.assertIn(w, out)
        self.assertEqual(self.head(), self.start)
        self.assertEqual(self.head("origin/main"), self.start)
        self.assertEqual(self.git("diff", "--cached", "--name-only"), "", "the real index was touched")


class Land(LandRepo):

    def test_lands_named_paths_only(self):
        self.hook('[ "$UADD_LAND_LOCK_HELD" = 1 ] || exit 1')     # land.py tells the hook it holds the lock
        self.put("UADD_A/a.lua", "-- a2\n")
        self.put("UADD_C/c.lua", "-- c2, another session's\n")
        rc, out = self.land("UADD_A")
        self.assertEqual(rc, 0, out)
        self.assertEqual(self.head("origin/main"), self.head())
        self.assertEqual(self.git("show", "--name-only", "--format=", "HEAD").split(), ["UADD_A/a.lua"])
        self.assertIn("UADD_C/c.lua", self.git("status", "--short"))

    def test_refuses_pre_push_hook_git_would_skip(self):         # 2026-12-20: hook lost its x bit, git only hinted
        self.put("UADD_A/a.lua", "-- a2\n")
        hook = self.hooks / "pre-push"
        os.chmod(hook, 0o644)
        rc, out = self.land("UADD_A")
        self.assert_refused(rc, out, "not executable", "chmod +x " + str(hook))
        hook.unlink()
        rc, out = self.land("UADD_A")
        self.assert_refused(rc, out, "is missing")
        self.hook("exit 0")
        self.assertEqual(land.hook_problem(self.root), "")
        rc, out = self.land("UADD_A")
        self.assertEqual(rc, 0, out)

    def test_refuses_unpushed_commit(self):
        self.put("UADD_C/c.lua", "-- c2\n")
        self.git("commit", "-q", "-m", "left behind", "--", "UADD_C/c.lua")
        behind = self.head()
        self.put("UADD_A/a.lua", "-- a2\n")
        rc, out = self.land("UADD_A")
        self.assertEqual(rc, 2, out)
        self.assertIn("origin/main lacks", out)
        self.assertIn("left behind", out)
        self.assertEqual((self.head(), self.head("origin/main")), (behind, self.start))

    def test_refuses_other_untracked_module(self):
        self.put("UADD_B/b.lua", "-- b\n")
        self.put("UADD_A/a.lua", "-- a2\n")
        rc, out = self.land(".")
        self.assert_refused(rc, out, "UADD_B/ is another module's folder HEAD lacks")

    def test_refuses_other_staged_module(self):                  # a failed push's reset --soft, a session's git add
        self.put("UADD_B/b.lua", "-- b\n")
        self.git("add", "--", "UADD_B")
        self.put("UADD_A/a.lua", "-- a2\n")
        rc, out = self.land(".")
        self.assertEqual(rc, 2, out)
        self.assertIn("UADD_B/ is another module's folder HEAD lacks", out)
        self.assertEqual((self.head(), self.head("origin/main")), (self.start, self.start))

    def test_refuses_a_named_path_with_no_change(self):         # lesson 69
        self.put("UADD_A/a.lua", "-- a2\n")
        self.assert_refused(*self.land("UADD_A", "UADD_C"), "UADD_C: nothing of it lands")

    def test_refuses_glob(self):
        self.assert_refused(*self.land("UADD_*"), "no glob")

    def test_mods_line_without_its_folder(self):
        self.put("UADD_B/b.lua", "-- b\n")
        self.put("install.bat", FILES["install.bat"].replace("UADD_C", "UADD_C UADD_B"))
        rc, out = self.land("install.bat")                   # UADD_B is another session's: its item is split off
        self.assert_refused(rc, out, "split: install.bat: lines of UADD_B stay",
                            "install.bat: nothing of it lands")
        rc, out = self.land("install.bat", "UADD_B")         # with its folder it lands
        self.assertEqual(rc, 0, out)
        self.assertEqual(self.head("origin/main"), self.head())

    def test_folders_line_without_its_folder(self):
        self.put("tools/make_zip.py", FILES["tools/make_zip.py"].replace('"UADD_C"', '"UADD_C", "UADD_D"'))
        self.assert_refused(*self.land("tools/make_zip.py"), "make_zip.py FOLDERS names UADD_D")

    def test_skeleton_mark(self):
        self.put("UADD_A/a.lua", "-- " + land.MARK + " words\n")
        self.assert_refused(*self.land("UADD_A"), "UADD_A/a.lua holds")

    def test_failed_push_leaves_no_commit(self):
        self.hook("exit 1")
        self.put("UADD_A/a.lua", "-- a2\n")
        rc, out = self.land("UADD_A")
        self.assertEqual(rc, 1, out)
        self.assertIn("undone", out)
        self.assertEqual(self.head(), self.start)
        self.assertEqual(self.head("origin/main"), self.start)
        self.assertEqual(self.git("diff", "--cached", "--name-only").split(), ["UADD_A/a.lua"])

    def test_retry_after_failed_push_lands_staged_deletion(self):
        self.put("UADD_A/b.lua", "-- b\n")
        self.git("add", "--", "UADD_A/b.lua")
        self.git("commit", "-q", "-m", "more")
        self.git("push", "-q", "origin", "main")
        start = self.head()
        os.remove(self.root / "UADD_A" / "b.lua")
        self.put("UADD_A/a.lua", "-- a2\n")
        self.hook("exit 1")
        rc, out = self.land("UADD_A/a.lua", "UADD_A/b.lua")
        self.assertEqual(rc, 1, out)
        self.assertEqual(self.head(), start)
        self.assertIn("UADD_A/b.lua", self.git("diff", "--cached", "--name-only"))   # a staged deletion now
        self.hook('[ "$UADD_LAND_LOCK_HELD" = 1 ] || exit 1')
        rc, out = self.land("UADD_A/a.lua", "UADD_A/b.lua")
        self.assertEqual(rc, 0, out)
        self.assertEqual(self.head("origin/main"), self.head())
        self.assertIn("D\tUADD_A/b.lua", self.git("show", "--name-status", "--format=", "HEAD"))
        self.assertEqual(self.git("ls-tree", "-r", "--name-only", "HEAD", "--", "UADD_A/b.lua"), "")

    def test_precheck_runs_on_the_would_be_tree(self):
        self.hook('[ "$UADD_LAND_LOCK_HELD" = 1 ] || exit 1')
        self.put("UADD_A/a.lua", "-- a2\n")
        self.put("UADD_C/c.lua", "-- c2, another session's\n")
        self.put("UADD_B/b.lua", "-- b, another session's untracked\n")
        self.put("tools/harness/x/Old/Old.toc", "## stale stand-in, untracked\n")   # load_bench globs these
        rc, out = self.land("UADD_A")
        self.assertEqual(rc, 0, out)
        self.assertIn(f"precheck: 3 tests ({len(land.PRECHECK)} modules)", out)
        self.assertEqual(len(self.ran), 1)
        got = self.ran[0]
        self.assertEqual(got["modules"], land.PRECHECK)
        self.assertEqual(got["ci"], "true")
        self.assertEqual(got["files"]["UADD_A/a.lua"], "-- a2\n")       # ours, from the working tree
        self.assertEqual(got["files"]["UADD_C/c.lua"], "-- c\n")        # theirs, as HEAD has it
        self.assertNotIn("UADD_B/b.lua", got["files"])
        self.assertNotIn("tools/harness/x/Old/Old.toc", got["files"])
        self.assertNotEqual(Path(got["cwd"]).resolve(), self.root.resolve())
        self.assertIn("UADD_A/a.lua", got["ls"])                          # its index is the tree (repo guards)

    def test_precheck_export_gets_only_the_content_keyed_caches(self):
        self.put("UADD_A/a.lua", "-- a2\n")
        for name in ("copy_check.json", "coverage.json", "width.json", "drift.json", "drift_hooks.json", "scratch.py"):
            self.put(f"tools/.cache/{name}", f"real {name}\n")
        rc, out = self.land("UADD_A")
        self.assertEqual(rc, 0, out)
        cache = {k[len("tools/.cache/"):]: v for k, v in self.ran[0]["files"].items() if k.startswith("tools/.cache/")}
        self.assertEqual(cache, {"copy_check.json": "real copy_check.json\n",    # land_export.WARM, nothing else
                                 "coverage.json": "real coverage.json\n", "width.json": "real width.json\n"})
        self.assertEqual(land.land_export.WARM, ["copy_check.json", "coverage.json", "width.json", "hash_twins.json"])
        self.assertEqual((self.root / "tools/.cache/copy_check.json").read_text(encoding="utf-8"),
                         "real copy_check.json\n")                               # the export's write stays there

    def test_failed_precheck_refuses_before_any_commit(self):
        self.hook("exit 1")
        self.precheck_result = (1, "FAIL: test_index_matches_the_lessons (tools.test_lessons_index.LessonsIndex)\n"
                                   "AssertionError: the index has 9001 characters\n\nFAILED (failures=1)\n")
        self.put("UADD_A/a.lua", "-- a2\n")
        rc, out = self.land("UADD_A")
        self.assert_refused(rc, out, "precheck failed", "FAIL: test_index_matches_the_lessons",
                            "the index has 9001 characters")
        self.assertIn("UADD_A/a.lua", self.git("status", "--short"))     # the change stays, unstaged
        self.assertFalse(land.PASSED.exists() and any(land.PASSED.iterdir()), "a failed precheck left a record")

    def test_passed_precheck_records_the_landed_tree(self):
        self.put("UADD_A/a.lua", "-- a2\n")
        rc, out = self.land("UADD_A")
        self.assertEqual(rc, 0, out)
        tree = self.git("rev-parse", "HEAD^{tree}").strip()
        self.assertEqual([p.name for p in land.PASSED.iterdir()], [tree])   # the hook skips these on this tree only
        self.assertEqual((land.PASSED / tree).read_text(encoding="utf-8").split(), land.PRECHECK)

    def test_precheck_names_real_tests_in_hook_order(self):
        for m in land.PRECHECK:
            self.assertTrue((TOOLS / (m + ".py")).is_file(), f"PRECHECK names {m}, but tools/{m}.py is missing")
        self.assertEqual(land.PRECHECK, sorted(land.PRECHECK), "the hook runs them sorted (unittest discover)")
        self.assertEqual(len(land.PRECHECK), len(set(land.PRECHECK)))

    def test_typo_still_refused(self):
        self.assert_refused(*self.land("UADD_A/nope.lua"), "matches nothing")

    def test_second_lander_waits_and_says_for_whom(self):
        said, done = [], []

        def second():
            with land_lock.held(self.root, "second", say=said.append):
                done.append(time.monotonic())

        with land_lock.held(self.root, "first lander"):
            t = threading.Thread(target=second)
            t.start()
            time.sleep(0.3)
            self.assertEqual(done, [], "the second got the lock while the first held it")
        t.join(5)
        self.assertEqual(len(done), 1)
        self.assertTrue(said and "waiting for" in said[0] and "first lander" in said[0], said)


if __name__ == "__main__":
    unittest.main()
