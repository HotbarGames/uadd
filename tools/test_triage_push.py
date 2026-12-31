"""tools/triage.py on a real little git repo (lesson 107 again, 2026-12-29): a fix is judged by its push, which installs
it, not by its commit; and "fixed <hash>" is refused for a row whose module the commit never changed. Mutants of both.

Run: python3 -m unittest tools.test_triage_push
"""
import os
import subprocess
import sys
import types
import unittest

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import test_triage as T  # noqa: E402

# Commits (the clock of 2026-12-11, UTC; the one file each adds). The first is pushed at once, the next three at 13:00,
# the last never.
COMMITS = (("11:00", "README.md"), ("12:00", "UADD_Gizmo/Dial.lua"), ("12:10", "UADD/Core.lua"),
           ("12:20", "UADD_Gizmo/UADD_Gizmo.toc"), ("12:30", "UADD_Gizmo/Late.lua"))
PUSHED = {"11:00": "11:00", "12:20": "13:00"}
MUTANTS = {
    "judged by the commit": ("return when\n    return made", "return made\n    return made"),
    "any later push": ('git("merge-base", h, tip).strip() == git("rev-parse", h + "^{commit}").strip()', "True"),
    "a TOC is a fix": ('(".toc", ".md", ".txt")', '(".md", ".txt")'),
    "the core is enough": ("if out and not core:", "if False:"),
    "nothing refused": ("fmap.get(r[\"mod\"]) not in got]", "False]"),
}


class Push(T.Base):
    def setUp(self):
        super().setUp()
        self.tips, tip = {}, ""
        self.git("11:00", "init", "-q")
        for clock, path in COMMITS:
            full = os.path.join(self.tmp.name, path)
            os.makedirs(os.path.dirname(full), exist_ok=True)
            with open(full, "w", encoding="utf-8") as f:
                f.write(clock)
            self.git(clock, "add", path)
            tree = self.git(clock, "write-tree")
            tip = self.tips[clock] = self.git(clock, "commit-tree", tree, "-m", path, *(["-p", tip] if tip else []))
            self.git(clock, "update-ref", "HEAD", tip)
            if clock in PUSHED:
                self.git(PUSHED[clock], "update-ref", "--create-reflog", "-m", "update by push",
                         "refs/remotes/origin/main", tip)

    def git(self, clock, *args):
        when = "2026-12-11T%s:00Z" % clock
        env = dict(os.environ, GIT_AUTHOR_DATE=when, GIT_COMMITTER_DATE=when)
        for who in ("AUTHOR", "COMMITTER"):
            env.update({"GIT_%s_NAME" % who: "t", "GIT_%s_EMAIL" % who: "t@example.invalid"})
        return subprocess.run(["git", *args], cwd=self.tmp.name, check=True, env=env, capture_output=True,
                              text=True).stdout.strip()

    def tool(self, old=None, new=None):
        """triage.py whose fix module reads the little repo, with one mutation."""
        src = T.FIX_SRC
        if old is not None:
            assert src.count(old) == 1, old
            src = src.replace(old, new)
        m, f = T.variant(), types.ModuleType("triage_fix_push")
        f.__file__ = T.triage_fix.__file__
        exec(compile(src, f.__file__, "exec"), f.__dict__)
        f.REPO, m.fix = self.tmp.name, f
        return self.world(m)

    def reached(self, m):
        return {c: (m.fix.reached(self.tips[c]) or "")[11:] for c, _ in COMMITS}

    def raised(self, m, load, seen):
        """Is a row marked fixed by the 12:00 commit listed, when seen at `seen` in a session loaded at `load`?"""
        row = {"id": "x1", "mod": "gizmo", "path": "", "text": "x", "d": "2026-12-11", "l": "2026-12-11 " + seen}
        return bool(m.fix.not_taken([row], {"x1": ("fixed " + self.tips["12:00"], "x")}, ["2026-12-11 " + load], {}))

    def marks(self, m):
        """[exit code] of --mark for one gizmo row: a commit of its module, of the core, of a TOC only."""
        rid = self.rows(m)[0][0]["id"]
        out = []
        for clock, *flag in (("12:00",), ("12:10",), ("12:10", "--core"), ("12:20",), ("12:20", "--core"), ("12:00", "--core")):
            code, said = self.main(m, "--mark", rid, "fixed", self.tips[clock], *flag)
            self.assertTrue(code == 0 or rid in said or "not needed" in said, said)       # a refusal names the row
            out.append(code)
        return out

    def healthy(self, m):
        return (self.reached(m) == {"11:00": "11:00", "12:00": "13:00", "12:10": "13:00", "12:20": "13:00", "12:30": "12:30"}
                and not self.raised(m, "12:40", "14:00") and self.raised(m, "13:10", "14:00")
                and self.marks(m) == [0, 2, 0, 2, 2, 2])

    def test_reached_the_game(self):
        m = self.tool()
        self.assertEqual(self.reached(m), {"11:00": "11:00", "12:00": "13:00", "12:10": "13:00", "12:20": "13:00",
                                           "12:30": "12:30"})      # 12:30: no push has it, its commit time
        self.assertFalse(self.raised(m, "12:40", "14:00"))         # loaded between commit and push: the old build
        self.assertTrue(self.raised(m, "13:10", "14:00"))
        self.git("13:00", "update-ref", "-d", "refs/remotes/origin/main")
        self.assertEqual(self.reached(m)["12:00"], "12:00")        # no reflog

    def test_commits_give_the_push_time(self):
        m = self.tool()
        got = [(w[11:], s) for _, w, s in m.fix.commits("UADD_Gizmo", "2026-12-11 00:00")]
        self.assertEqual(got, [("13:00", "UADD_Gizmo/Dial.lua"), ("12:30", "UADD_Gizmo/Late.lua")])

    def test_mark_refuses(self):
        m = self.tool()
        self.assertEqual(self.marks(m), [0, 2, 0, 2, 2, 2])
        with open(m.VERDICTS, encoding="utf-8") as f:
            self.assertEqual(len(f.readlines()), 3)                # the head and the two that were allowed
        rid = self.rows(m)[0][0]["id"]
        self.assertEqual(self.main(m, "--mark", rid, "not-ours", "--core")[0], 2)       # --core is for a fix only

    def test_name_with_a_source(self):
        """name-no-source is refused for a name UALL Forever or ClassicUA has, whole mark or nothing written."""
        def codes(m):
            m.fix.source_has = lambda w: w == "Wobbly dial"
            rid = {r["text"]: r["id"] for r in self.rows(m)[0]}
            dial, lever = rid["Wobbly dial"], rid["Wobbly lever"]
            out = [self.main(m, "--mark", *ids, verdict)[0] for ids, verdict in (
                ((dial,), "name-no-source"), ((lever, dial), "name-no-source"), ((lever,), "name-no-source"),
                ((dial,), "ours-fix"))]
            return out, m.read_verdicts().get(dial, ("",))[0]
        self.assertEqual(codes(self.tool()), ([2, 2, 0, 0], "ours-fix"))
        self.assertNotEqual(codes(self.tool('if source_has(r["text"])]', "if False]")), ([2, 2, 0, 0], "ours-fix"))

    def test_mutants(self):
        for name, (old, new) in MUTANTS.items():
            with self.subTest(mutant=name):
                self.assertFalse(self.healthy(self.tool(old, new)), "mutant %s: no check failed" % name)
        self.assertTrue(self.healthy(self.tool()))


if __name__ == "__main__":
    unittest.main()
