"""tools/wip.py and the checks that skip a module another session is still writing (WIP), on a made-up repo.

- a UADD_X folder whose UADD_X.toc git does not track is WIP; a tracked one is not; CI=true or UADD_MINE: none;
- its untracked files outside the folder count as its own when their path or text names it;
- check_repo.py passes locally with a broken WIP module (and says "skipped WIP") and fails on it under CI=true;
  a broken tracked module still fails locally;
- test_new_module's mark guard skips a register stub that names a WIP module, not one that names none.

python3 -m unittest tools.test_wip
"""
import os
import subprocess
import sys
import tempfile
import unittest
from unittest import mock

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import wip  # noqa: E402

MARK = "TODO(" + "new_module)"
B_TOC = "## Title: UADD - Bee Hive\n## OptionalDeps: UALLF, ClassicUA, Bee_Hive\n\nWords.lua\nMissing.lua\n"


class Fake(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.root = os.path.realpath(self.tmp.name)
        subprocess.run(["git", "init", "-q", self.root], check=True)
        self.write("UADD_Ant/UADD_Ant.toc", "## Title: UADD - Ant\n\nWords.lua\n", add=True)
        self.write("UADD_Ant/Words.lua", "local x = 1\n", add=True)
        self.write("UADD_BeeHive/UADD_BeeHive.toc", B_TOC)              # WIP: its TOC is untracked
        self.write("UADD_BeeHive/Words.lua", "local y = 2\n")
        self.write("tools/bh_rules.py", "# rules of UADD_BeeHive\n" + "x = 1\n" * 301)
        self.write("tools/harness/bh/Bee_Hive/Stand.lua", "x = 1\n" * 301)
        self.write("tools/mine.py", "y = 2\n")
        wip._cache.clear()
        wip._owned.clear()
        self.env = mock.patch.dict(os.environ, {"CI": "", "UADD_MINE": ""})
        self.env.start()

    def tearDown(self):
        self.env.stop()
        self.tmp.cleanup()
        wip._cache.clear()
        wip._owned.clear()

    def write(self, path, text, add=False):
        full = os.path.join(self.root, path)
        os.makedirs(os.path.dirname(full), exist_ok=True)
        with open(full, "w", encoding="utf-8", newline="\n") as f:
            f.write(text)
        if add:
            subprocess.run(["git", "add", "-f", path], cwd=self.root, check=True)

    def check_repo(self, **env):
        e = {**os.environ, "UADD_ADDONS_DIR": os.path.join(self.root, "no-addons"), **env}
        return subprocess.run([sys.executable, os.path.join(HERE, "check_repo.py")], cwd=self.root,
                              capture_output=True, text=True, env=e)

    def test_wip_set(self):
        self.assertEqual(wip.wip_modules(self.root), {"UADD_BeeHive"})
        self.assertEqual(wip.skip(["UADD_Ant", "UADD_BeeHive", "UADD_Gone"], "t", self.root), ["UADD_Ant", "UADD_Gone"])
        self.assertTrue(wip.in_wip("UADD_BeeHive/Words.lua", self.root))
        self.assertFalse(wip.in_wip("UADD_Ant/Words.lua", self.root))
        self.assertEqual(sorted(wip.owned(self.root)), ["UADD_BeeHive/UADD_BeeHive.toc", "UADD_BeeHive/Words.lua",
                                                        "tools/bh_rules.py", "tools/harness/bh/Bee_Hive/Stand.lua"])
        self.assertEqual(wip.names_wip("- Bee Hive: new module; " + MARK, self.root), ["UADD_BeeHive"])
        self.assertEqual(wip.names_wip("- Beehive Ant: " + MARK, self.root), [])
        for env in ({"CI": "true"}, {"UADD_MINE": "BeeHive"}):
            wip._cache.clear()
            with mock.patch.dict(os.environ, env):
                self.assertEqual(wip.wip_modules(self.root), frozenset(), env)

    def test_check_repo_skips_wip_locally_only(self):
        local = self.check_repo()
        self.assertEqual(local.returncode, 0, local.stdout + local.stderr)
        self.assertIn("skipped WIP (check_repo): UADD_BeeHive (and 2 untracked file(s) outside", local.stderr)
        ci = self.check_repo(CI="true")
        self.assertEqual(ci.returncode, 1)
        for line in ("UADD_BeeHive/UADD_BeeHive.toc: lists UADD_BeeHive/Missing.lua", "tools/bh_rules.py: lines",
                     "tools/harness/bh/Bee_Hive/Stand.lua: lines"):
            self.assertIn(line, ci.stdout)
        self.assertNotIn("skipped WIP", ci.stderr)

    def test_tracked_module_still_fails(self):
        self.write("UADD_Ant/UADD_Ant.toc", "## Title: UADD - Ant\n\nWords.lua\nGone.lua\n", add=True)
        self.write("tools/mine.py", "y = 2\n" * 301)                 # this session's own new file: checked
        out = self.check_repo()
        self.assertEqual(out.returncode, 1)
        self.assertIn("UADD_Ant/UADD_Ant.toc: lists UADD_Ant/Gone.lua", out.stdout)
        self.assertIn("tools/mine.py: lines (301 > 300)", out.stdout)

    def test_mark_guard(self):
        import test_new_module as T
        doc = ["# Tests", "", "### Bee Hive", "", MARK + " steps", "", "Only in the real client: " + MARK,
               "", "### Ant", "", MARK + " steps"]
        grep = "\n".join(f"docs/T.md:{n}:{doc[n - 1]}" for n in (5, 7, 11))
        with mock.patch.object(T, "ROOT", self.root), mock.patch.object(wip, "REPO", self.root):
            self.assertEqual(T.unfinished(grep, read=lambda f: doc), ["docs/T.md"])            # Ant's is not WIP
            self.assertEqual(T.unfinished("\n".join(grep.splitlines()[:2]), read=lambda f: doc), [])
            self.assertEqual(T.unfinished("UADD_BeeHive/x.lua:1:" + MARK, read=lambda f: [MARK]), [])
            with mock.patch.dict(os.environ, {"CI": "true"}):
                wip._cache.clear()
                self.assertEqual(T.unfinished("\n".join(grep.splitlines()[:2]), read=lambda f: doc), ["docs/T.md"])


if __name__ == "__main__":
    unittest.main()
