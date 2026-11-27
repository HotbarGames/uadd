"""Tests for tools/check_repo.py (size ratchet, leak guard, TOC check), and the check itself on this repo.

python3 -m unittest discover -s tools
"""
import json
import os
import subprocess
import sys
import tempfile
import unittest

HERE = os.path.dirname(os.path.abspath(__file__))
SCRIPT = os.path.join(HERE, "check_repo.py")
REPO = os.path.dirname(HERE)


def run(cwd, *args, addons=None):
    """check_repo.py in cwd. addons: the AddOns folder the copy check reads (default: none installed, so the
    size / leak / TOC tests do not depend on what is installed); "real" = the installed ones."""
    env = dict(os.environ)
    if addons != "real":
        env["UADD_ADDONS_DIR"] = addons or os.path.join(cwd, "no-addons-here")
    return subprocess.run([sys.executable, SCRIPT, *args], cwd=cwd, capture_output=True, text=True, env=env)


class ThisRepo(unittest.TestCase):
    def test_this_repo_passes(self):
        out = run(REPO, addons="real")
        self.assertEqual(out.returncode, 0, out.stdout + out.stderr)


class Guard(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.root = self.tmp.name
        subprocess.run(["git", "init", "-q", self.root], check=True)

    def tearDown(self):
        self.tmp.cleanup()

    def write(self, path, text, add=True):
        full = os.path.join(self.root, path)
        os.makedirs(os.path.dirname(full), exist_ok=True)
        with open(full, "w", encoding="utf-8", newline="\n") as f:
            f.write(text)
        if add:
            subprocess.run(["git", "add", "-f", path], cwd=self.root, check=True)

    def budget(self, files, ignore=()):
        self.write("size-budget.json", json.dumps({"files": files, "ignore": list(ignore)}))

    def read_budget(self):
        with open(os.path.join(self.root, "size-budget.json"), encoding="utf-8") as f:
            return json.load(f)

    def test_301_line_new_file_fails(self):
        self.write("a.lua", "x\n" * 301)
        out = run(self.root)
        self.assertEqual(out.returncode, 1)
        self.assertIn("a.lua: lines (301 > 300)", out.stdout)
        self.assertIn("--update", out.stdout)

    def test_300_lines_ok(self):
        self.write("a.lua", "x\n" * 300)
        self.assertEqual(run(self.root).returncode, 0)

    def test_bytes_and_long_line_fail(self):
        self.write("b.md", "y" * 401 + "\n")
        self.write("c.md", ("z" * 99 + "\n") * 251)
        out = run(self.root)
        self.assertEqual(out.returncode, 1)
        self.assertIn("b.md: longest line (chars) (401 > 400)", out.stdout)
        self.assertIn("c.md: bytes (25100 > 25000)", out.stdout)

    def test_budget_file_that_grew_fails(self):
        self.write("a.lua", "x\n" * 351)
        self.budget({"a.lua": {"lines": 350}})
        out = run(self.root)
        self.assertEqual(out.returncode, 1)
        self.assertIn("a.lua: lines over its budget (351 > 350)", out.stdout)

    def test_budget_file_that_shrank_ok(self):
        self.write("a.lua", "x\n" * 340)
        self.budget({"a.lua": {"lines": 350}})
        out = run(self.root)
        self.assertEqual(out.returncode, 0)
        self.assertIn("a.lua: shrank", out.stdout)

    def test_budget_file_under_all_limits_fails_until_removed(self):
        # A stale entry would let the file grow back to its old size, so it must go (same as the Node repos).
        self.write("a.lua", "x\n" * 10)
        self.budget({"a.lua": {"lines": 350}})
        out = run(self.root)
        self.assertEqual(out.returncode, 1)
        self.assertIn("a.lua: now under all limits", out.stdout)
        self.assertEqual(run(self.root, "--update").returncode, 0)
        self.assertEqual(self.read_budget()["files"], {})

    def test_budget_entry_for_missing_file_fails(self):
        self.budget({"gone.lua": {"lines": 350}})
        out = run(self.root)
        self.assertEqual(out.returncode, 1)
        self.assertIn("gone.lua: in size-budget.json", out.stdout)

    def test_leaks_fail_at_any_level(self):
        for path in (".claude/x", ".mcp.json", "CLAUDE.local.md", "sub/.claude/settings.json", "sub/.mcp.json"):
            self.write(path, "{}\n")
        out = run(self.root)
        self.assertEqual(out.returncode, 1)
        for path in (".claude/x", ".mcp.json", "CLAUDE.local.md", "sub/.claude/settings.json", "sub/.mcp.json"):
            self.assertIn(f"{path}: claude-config file must never be committed", out.stdout)

    def test_claude_md_with_marker_blocks_ok(self):
        self.write("CLAUDE.md", "# x\n\n<!-- claude-config:demo START (managed by claude-config) -->\n"
                                "## Demo\n.claude/hooks/x.sh and .mcp.json are named here\n"
                                "<!-- claude-config:demo END -->\n")
        self.assertEqual(run(self.root).returncode, 0)

    def test_update_never_raises_or_adds(self):
        self.write("grew.lua", "x\n" * 400)
        self.write("shrank.lua", "x\n" * 320 + "y" * 410 + "\n")
        self.write("under.lua", "x\n" * 5)
        self.write("new.lua", "x\n" * 500)
        self.budget({"grew.lua": {"lines": 350}, "shrank.lua": {"lines": 350, "maxLine": 500},
                     "under.lua": {"lines": 350}, "gone.lua": {"lines": 350}})
        out = run(self.root, "--update")
        self.assertEqual(out.returncode, 1)  # grew.lua and new.lua still fail
        self.assertEqual(self.read_budget()["files"], {
            "grew.lua": {"lines": 350},
            "shrank.lua": {"lines": 321, "maxLine": 410},
        })

    def test_init_records_only_numbers_over_limits_and_runs_once(self):
        self.write("a.lua", "x\n" * 310)
        self.write("b.lua", "x\n" * 10)
        self.assertEqual(run(self.root, "--init").returncode, 0)
        self.assertEqual(self.read_budget()["files"], {"a.lua": {"lines": 310}})
        self.assertNotEqual(run(self.root, "--init").returncode, 0)

    def test_skips_lockfiles_binaries_generated_and_ignored(self):
        self.write("package-lock.json", "x\n" * 999)
        self.write("dist/out.js", "x\n" * 999)
        self.write("Libs/Ace.lua", "x\n" * 999)
        self.write("app.min.js", "x" * 999)
        self.write("pic.dat", "\0" + "x\n" * 999)
        self.write("data/big.csv", "x\n" * 999)
        self.budget({}, ignore=[{"glob": "data/*.csv", "reason": "test data"}])
        out = run(self.root)
        self.assertEqual(out.returncode, 0, out.stdout)

    def toc(self, folder, files, version="1.0.0", interface="16001, 16000"):
        head = f"## Interface: {interface}\n## Title: {folder}\n## Version: {version}\n\n"
        self.write(f"{folder}/{folder}.toc", head + "".join(f + "\n" for f in files))

    def test_toc_matching_files_ok(self):
        self.toc("A", ["Core.lua", "ui\\strings.lua"])
        self.write("A/Core.lua", "x\n")
        self.write("A/ui/strings.lua", "x\n")
        self.write("A/README.md", "x\n")
        self.toc("B", ["B.lua"])
        self.write("B/B.lua", "x\n")
        out = run(self.root)
        self.assertEqual(out.returncode, 0, out.stdout)

    def test_toc_lists_missing_file_fails(self):
        self.toc("A", ["Core.lua", "Gone.lua"])
        self.write("A/Core.lua", "x\n")
        out = run(self.root)
        self.assertEqual(out.returncode, 1)
        self.assertIn("A/A.toc: lists A/Gone.lua, which is not a tracked file", out.stdout)

    def test_toc_missing_lua_file_fails(self):
        self.toc("A", ["Core.lua"])
        self.write("A/Core.lua", "x\n")
        self.write("A/sub/Extra.lua", "x\n")
        out = run(self.root)
        self.assertEqual(out.returncode, 1)
        self.assertIn("A/A.toc: does not list A/sub/Extra.lua", out.stdout)

    def test_tocs_must_share_version_and_interface(self):
        self.toc("A", [])
        self.toc("B", [], version="1.0.1", interface="16001")
        out = run(self.root)
        self.assertEqual(out.returncode, 1)
        self.assertIn("TOCs disagree on ## Version", out.stdout)
        self.assertIn("TOCs disagree on ## Interface", out.stdout)

    # A new file is checked before its first commit (docs/LESSONS.md, lesson 10): the pre-push hook checks a
    # clean export where every file is tracked, so an untracked, not ignored file must count here too.
    def test_untracked_new_file_over_budget_fails(self):
        self.write("new/flow.py", "x\n" * 301, add=False)
        out = run(self.root)
        self.assertEqual(out.returncode, 1)
        self.assertIn("new/flow.py: lines (301 > 300)", out.stdout)

    def test_untracked_new_toc_must_share_version(self):
        self.toc("A", [])
        self.write("B/B.toc", "## Interface: 16001, 16000\n## Version: 1.0.1\n\nB.lua\n", add=False)
        self.write("B/B.lua", "x\n", add=False)
        out = run(self.root)
        self.assertEqual(out.returncode, 1)
        self.assertIn("TOCs disagree on ## Version: 1.0.0 in A/A.toc; 1.0.1 in B/B.toc", out.stdout)

    def test_ignored_files_and_untracked_claude_config_do_not_count(self):
        self.write(".gitignore", "local/\n")
        self.write("local/big.lua", "x\n" * 999, add=False)
        self.write(".claude/x", "x\n", add=False)
        self.write("CLAUDE.local.md", "x\n", add=False)
        out = run(self.root)
        self.assertEqual(out.returncode, 0, out.stdout)

    # Near the line limit: a warning while the file can still be split before it fails.
    def commit(self):
        subprocess.run(["git", "-c", "user.name=t", "-c", "user.email=t@example.invalid", "-c", "commit.gpgsign=false",
                        "-c", "core.hooksPath=" + os.path.join(self.root, "no-hooks"), "commit", "-qm", "x"],
                       cwd=self.root, check=True)

    def test_near_limit_warns_but_passes(self):
        self.write("a.lua", "x\n" * 270)
        self.write("b.lua", "x\n" * 269)
        self.write("c.lua", "x\n" * 300, add=False)
        out = run(self.root)
        self.assertEqual(out.returncode, 0, out.stdout)
        self.assertIn("near limit: a.lua 270/300 lines - put new code in a new file", out.stdout)
        self.assertIn("near limit: c.lua 300/300 lines", out.stdout)
        self.assertNotIn("b.lua", out.stdout)

    def test_near_limit_only_changed_or_new_files(self):
        self.write("old.lua", "x\n" * 280)
        self.write("edited.lua", "x\n" * 280)
        self.commit()
        self.write("edited.lua", "x\n" * 281, add=False)
        self.write("new.lua", "x\n" * 290, add=False)
        out = run(self.root)
        self.assertEqual(out.returncode, 0, out.stdout)
        self.assertIn("near limit: edited.lua 281/300", out.stdout)
        self.assertIn("near limit: new.lua 290/300", out.stdout)
        self.assertNotIn("old.lua", out.stdout)

    def test_near_limit_skips_budget_and_ignored_files_and_is_short(self):
        self.budget({"big.lua": {"lines": 400}}, ignore=[{"glob": "data/*", "reason": "made"}])
        self.write("big.lua", "x\n" * 290)
        self.write("data/t.lua", "x\n" * 290)
        for i in range(12):
            self.write(f"m{i:02}.lua", "x\n" * 275)
        out = run(self.root)
        near = [ln for ln in out.stdout.splitlines() if ln.startswith("near limit:")]
        self.assertEqual(len(near), 11, out.stdout)
        self.assertEqual(near[-1], "near limit: and 2 more")
        self.assertFalse(any("big.lua" in ln or "data/t.lua" in ln for ln in near))


if __name__ == "__main__":
    unittest.main()
