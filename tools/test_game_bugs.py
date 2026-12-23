"""Tests for tools/game_bugs.py. python3 -m unittest tools.test_game_bugs"""
import datetime
import os
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import game_bugs  # noqa: E402

TODAY = datetime.date(2026, 12, 23)


class Found(unittest.TestCase):
    def test_real_wordings(self):
        for m in ("The owner's check (2026-12-21): the tab", "fixes from the owner's first in-game check.", "The owner saw the button",
                  "owner-check fixes; plain words", "(owner's shot 2026-12-17)", "The owner's /uadd audit rts showed",
                  "From the owner's\nin-game check"):
            self.assertTrue(game_bugs.found(m), m)
        for m in ("closed by the owner's in-game check", "caught before the owner's check", "waits for the owner's look",
                  "open until the owner sees it gone", "Terms are universal (owner, 2026-12-05)", "the tooltip owner climb",
                  "Add a module"):
            self.assertFalse(game_bugs.found(m), m)


class Count(unittest.TestCase):
    def test_module_commits_by_week(self):
        with tempfile.TemporaryDirectory() as d:
            env = {k: v for k, v in os.environ.items() if not k.startswith("GIT_")}
            env.update(GIT_AUTHOR_NAME="t", GIT_AUTHOR_EMAIL="t@t", GIT_COMMITTER_NAME="t", GIT_COMMITTER_EMAIL="t@t")

            def commit(rel, date, message):
                p = Path(d) / rel
                p.parent.mkdir(exist_ok=True)
                p.write_text(message, encoding="utf-8")
                e = dict(env, GIT_AUTHOR_DATE=f"{date}T12:00:00Z", GIT_COMMITTER_DATE=f"{date}T12:00:00Z")
                subprocess.run(["git", "-C", d, "add", rel], check=True, env=e)
                subprocess.run(["git", "-C", d, "-c", "core.hooksPath=/dev/null", "commit", "-qm", message], check=True, env=e)

            subprocess.run(["git", "init", "-q", d], check=True, env=env)
            commit("UADD_A/a.lua", "2026-12-01", "A: the owner's shot")            # too old
            commit("UADD_A/a.lua", "2026-12-12", "A: words. From the owner's check")
            commit("UADD_A/b.lua", "2026-12-20", "A: the owner saw English")
            commit("UADD/Core.lua", "2026-12-21", "Core: faster")                   # nobody saw it
            commit("tools/x.py", "2026-12-22", "Tool: the owner's check")           # no module
            line = game_bugs.line(d, 2, TODAY)
        self.assertTrue(line.endswith("oldest first: 1 1; most: UADD_A 2"), line)


if __name__ == "__main__":
    unittest.main()
