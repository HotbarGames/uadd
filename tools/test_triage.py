"""tools/triage.py (lesson 107) on made-up saved files and a made-up git history (no owner data, no addon's text):
the narrowing, last seen against session loads, FIX DID NOT TAKE by the frame-word rule, verdicts (hidden rows, a
"fixed" row seen after its commit), --mark, --brief, the refusals and exit codes, and mutants of (b) and (d).
When a fix reached the game, and what may be marked fixed: tools/test_triage_push.py.

Run: python3 -m unittest tools.test_triage
"""
import contextlib
import io
import os
import sys
import tempfile
import types
import unittest
from unittest import mock

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import triage  # noqa: E402
import triage_fix  # noqa: E402

SRC = open(triage.__file__, encoding="utf-8").read()
FIX_SRC = open(triage_fix.__file__, encoding="utf-8").read()
ACCOUNT = "SECRETACCOUNT42"
# loads: sessions read UADD at 09:00 on 12-10 and 12-12. Rows: one seen in each; one on a shared tooltip; one old row
# (first-seen day only); a watch row.
SAVED = (
    'UADD_DB = { ["version"] = "1.0", ["missed"] = { ["loads"] = { "2026-12-10 09:00", "2026-12-12 09:00" },\n'
    '  ["mods"] = { ["gizmo"] = { ["v"] = "2.0",\n'
    '    ["texts"] = {\n'
    '      ["a"] = { t = "Wobbly sprocket", n = 4, d = "2026-12-10", v = "2.0", l = "2026-12-12 09:30", lv = "1.0",'
    ' p = "GizmoSprocketPanel.Title" },\n'
    '      ["b"] = { t = "Wobbly lever", n = 2, d = "2026-12-10", v = "2.0", l = "2026-12-10 09:30", lv = "1.0",'
    ' p = "GizmoLeverPanel.Title" },\n'
    '      ["c"] = { t = "Wobbly crank", n = 1, d = "2026-12-11", v = "2.0", p = "GizmoCrankPanel.Label" },\n'
    '    },\n'
    '    ["game"] = {\n'
    '      ["g"] = { t = "Quux Vale", n = 3, d = "2026-12-12", l = "2026-12-12 09:40", k = "zone",'
    ' p = "GameTooltipTextLeft2" },\n'
    '    } } } },\n'
    '  ["health"] = { ["watch"] = { ["v"] = "1.0", ["list"] = { ["english|gizmo|GizmoDialPanel.Text"] = {'
    ' kind = "english", mod = "gizmo", path = "GizmoDialPanel.Text", text = "Wobbly dial", n = 1,'
    ' at = "2026-12-12 11:00", l = "2026-12-12 10:00" } } } } }\n')
STAY = {"gizmo": {"keys": set(), "texts": set(), "templates": [], "patterns": [], "note": None}}
# Fix commits to UADD_Gizmo: (hash, UTC time, subject) and the words its diff names.
COMMITS = [("aaa1111", "2026-12-11 12:00", "Gizmo: sprocket and lever panels in Ukrainian"),
           ("bbb2222", "2026-12-11 13:00", "Gizmo: an unrelated word list")]
HAY = {"aaa1111": "sprocketpanel leverpanel", "bbb2222": "nothing here"}


def variant(old=None, new=None):
    """triage.py and triage_fix.py as fresh modules, with `old` replaced by `new` in the one that has it (a mutant),
    the git calls faked; the fix module is m.fix."""
    src, fsrc = SRC, FIX_SRC
    if old is not None:
        assert (old in src) != (old in fsrc), old
        src, fsrc = src.replace(old, new), fsrc.replace(old, new)
    f = types.ModuleType("triage_fix_variant")
    f.__file__ = triage_fix.__file__
    exec(compile(fsrc, triage_fix.__file__, "exec"), f.__dict__)
    f.commits = lambda folder, since: list(COMMITS) if folder == "UADD_Gizmo" else []
    f.haystack = lambda h, folder: HAY.get(h, "")
    f.commit_time = lambda h: dict((c[0], c[1]) for c in COMMITS + [("ccc3333", "2026-12-12 12:00", "")]).get(h)
    f.pushes = lambda: []
    m = types.ModuleType("triage_variant")
    m.__file__ = triage.__file__
    exec(compile(src, triage.__file__, "exec"), m.__dict__)
    m.fix = f
    return m


class Base(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        sv = os.path.join(self.tmp.name, "WTF", "Account", ACCOUNT, "SavedVariables")
        os.makedirs(sv)
        self.file = os.path.join(sv, "UADD.lua")
        with open(self.file, "w", encoding="utf-8") as f:
            f.write(SAVED)
        self.local = os.path.join(self.tmp.name, "local")
        self.game = None                     # the game's AddOns folder (health_dead.game_dir); none unless a test makes one

    def world(self, m):
        m.VERDICTS, m.STATE = os.path.join(self.local, "triage.tsv"), os.path.join(self.local, "triage.last")
        m.fix.folders = lambda: {"gizmo": "UADD_Gizmo"}
        for obj, name, value in ((m.missed, "stay_sets", lambda: STAY), (m.health_dead, "installed", lambda: "1.0"),
                                 (m.health_dead, "game_dir", lambda: self.game), (m.health_dead, "_git", lambda *a: "")):
            p = mock.patch.object(obj, name, value)
            p.start()
            self.addCleanup(p.stop)
        return m

    def rows(self, m):
        mods, parsed, _ = m.load([("file 1", self.file)])
        return m.rows_of(mods, m.watch_rows(parsed), STAY), m.loads_of(parsed)

    def main(self, m, *args):
        buf = io.StringIO()
        with contextlib.redirect_stdout(buf):
            code = m.main([self.file, *args] if not any(a == "--brief" for a in args) else [*args, self.file])
        return code, buf.getvalue()


def fixed_flags(m, rows, loads, verdicts):
    return {r["text"] for _, _, _, _, rs in m.fix.not_taken(rows, verdicts, loads, {"gizmo": "UADD_Gizmo"},
                                                          now=1797000000) for r in rs}


class Rows(Base):
    def test_narrow_and_ids(self):
        m = self.world(variant())
        rows, loads = self.rows(m)
        self.assertEqual(loads, ["2026-12-10 09:00", "2026-12-12 09:00"])
        texts = sorted(r["text"] for r in rows)
        self.assertEqual(texts, ["Wobbly crank", "Wobbly dial", "Wobbly lever", "Wobbly sprocket"])  # no shared tip
        ids = {r["text"]: r["id"] for r in rows}
        self.assertEqual(ids, {r["text"]: r["id"] for r in self.rows(m)[0]})                       # stable
        self.assertEqual(len(set(ids.values())), 4)

    def test_words(self):
        self.assertEqual(triage_fix.words("GizmoSprocketPanel.Title", "UADD_Gizmo"), ["Sprocket"])
        self.assertEqual(triage_fix.words("Parent < WUIPinpointFrame.Foreground", "UADD_WaypointUI"), ["Pinpoint"])
        self.assertEqual(triage_fix.words("Frame.Frame.Button", ""), [])

    def test_after(self):
        r = {"l": "2026-12-12 09:30", "d": "2026-12-10"}
        self.assertTrue(triage_fix.after(r, "2026-12-11 12:00", ["2026-12-12 09:00"]))
        # seen after the commit but in a session loaded before it: the old code drew it
        self.assertFalse(triage_fix.after(r, "2026-12-12 09:10", ["2026-12-12 09:00"]))
        old = {"l": "", "d": "2026-12-11"}
        self.assertTrue(triage_fix.after(old, "2026-12-10 23:00", [], "2026-12-10"))
        self.assertFalse(triage_fix.after(old, "2026-12-09 23:00", [], "2026-12-10"))   # before the record began


class FixDidNotTake(Base):
    def test_frame_word_and_session(self):
        m = self.world(variant())
        rows, loads = self.rows(m)
        # sprocket: named by aaa1111, seen in a session loaded after it. lever: named, but seen only on 12-10.
        # crank: an old row, first seen 12-11 (the commit's day, not after). dial: named by no commit.
        self.assertEqual(fixed_flags(m, rows, loads, {}), {"Wobbly sprocket"})

    def test_verdict_after_commit_quiets(self):
        m = self.world(variant())
        rows, loads = self.rows(m)
        rid = {r["text"]: r["id"] for r in rows}["Wobbly sprocket"]
        self.assertEqual(fixed_flags(m, rows, loads, {rid: ("ours-fix", "2026-12-12 20:00")}), set())
        self.assertEqual(fixed_flags(m, rows, loads, {rid: ("ours-fix", "2026-12-11 08:00")}), {"Wobbly sprocket"})

    def test_fixed_seen_after(self):
        m = self.world(variant())
        rows, loads = self.rows(m)
        rid = {r["text"]: r["id"] for r in rows}
        v = {rid["Wobbly lever"]: ("fixed aaa1111", "2026-12-11 12:05"),
             rid["Wobbly dial"]: ("fixed ccc3333", "2026-12-12 12:05")}
        # lever: seen only before aaa1111: quiet. dial: seen 12-12 10:00, before ccc3333 (12:00): quiet.
        self.assertEqual(fixed_flags(m, rows, loads, v) - {"Wobbly sprocket"}, set())
        v[rid["Wobbly dial"]] = ("fixed aaa1111", "2026-12-11 12:05")
        self.assertIn("Wobbly dial", fixed_flags(m, rows, loads, v))     # seen in a session after aaa1111

    def test_mutants(self):
        """Each mutant of (b) or (d) makes a check above fail (a check that cannot fail checks nothing)."""
        mutants = {
            "no frame-word rule": ("if any(w.lower() in hay for w in words(r[\"path\"], folder)):", "if True:"),
            "no session load": ("return (begun or r[\"l\"]) > when", "return r[\"l\"] > when"),
            "verdicts ignored": ("return [r for r in rows if r[\"id\"] not in verdicts]", "return list(rows)"),
            "fixed never re-raised": ("if when and after(r, when, loads, start):", "if False:"),
            "verdict never quiets": ("return bool(v) and (v[0].startswith(\"fixed \") or v[1] > when)",
                                     "return False"),
        }
        for name, (old, new) in mutants.items():
            with self.subTest(mutant=name):
                self.assertFalse(self.healthy(variant(old, new)), "mutant %s: no check failed" % name)
        self.assertTrue(self.healthy(variant()))

    def healthy(self, m):
        m = self.world(m)
        rows, loads = self.rows(m)
        rid = {r["text"]: r["id"] for r in rows}
        ok = fixed_flags(m, rows, loads, {}) == {"Wobbly sprocket"}
        ok = ok and fixed_flags(m, rows, loads, {rid["Wobbly sprocket"]: ("ours-fix", "2026-12-12 20:00")}) == set()
        ok = ok and "Wobbly dial" in fixed_flags(m, rows, loads, {rid["Wobbly dial"]: ("fixed aaa1111", "x")})
        ok = ok and [r["text"] for r in m.new_rows(rows, {rid["Wobbly dial"]: ("not-ours", "x")})
                     if r["text"] == "Wobbly dial"] == []
        ok = ok and not m.fix.after({"l": "2026-12-12 09:30", "d": "2026-12-12"}, "2026-12-12 09:10", ["2026-12-12 09:00"])
        return ok


class Main(Base):
    def test_report_mark_and_exit(self):
        m = self.world(variant())
        code, out = self.main(m)
        self.assertEqual(code, 1)
        self.assertNotIn(ACCOUNT, out)
        self.assertIn("FIX DID NOT TAKE: 1", out)
        self.assertIn("gizmo  aaa1111", out)
        self.assertIn("NEW ROWS: 4 without a verdict in 1 modules (4 new since the last triage: none before)", out)
        self.assertNotIn("Quux Vale", out)
        code, out = self.main(m, "--mark", "gizmo", "not-ours")
        self.assertEqual((code, out.strip()), (0, "marked 4 rows: not-ours"))
        code, out = self.main(m)
        self.assertEqual(code, 0, out)                   # all judged; the verdict came after the fix commit
        self.assertIn("NEW ROWS: 0 without a verdict", out)
        with open(m.VERDICTS, encoding="utf-8") as f:
            self.assertEqual(f.readline(), "id\tverdict\tdate\n")

    def test_mark_fixed_and_refusals(self):
        m = self.world(variant())
        m.fix.git = lambda *a: "aaa1111\n" if a[0] == "rev-parse" and a[3].startswith("aaa1111") else ""
        m.fix.touched = lambda h: {"UADD_Gizmo"}
        rows, _ = self.rows(m)
        rid = {r["text"]: r["id"] for r in rows}
        self.assertEqual(self.main(m, "--mark", rid["Wobbly dial"], "fixed", "aaa1111")[0], 0)
        self.assertEqual(m.read_verdicts()[rid["Wobbly dial"]][0], "fixed aaa1111")
        self.assertEqual(self.main(m, "--mark", rid["Wobbly dial"], "fixed", "zzz")[0], 2)       # no such commit
        self.assertEqual(self.main(m, "--mark", "deadbeef", "not-ours")[0], 2)                   # no such row
        self.assertEqual(self.main(m, "--mark", rid["Wobbly dial"], "maybe")[0], 2)              # no such verdict
        self.assertEqual(self.main(m, "--fast")[0], 2)                                           # lesson 69
        self.assertEqual(self.main(m, "--brief", "--module", "gizmo")[0], 2)

    def test_brief(self):
        m = self.world(variant())
        code, out = self.main(m, "--brief")
        self.assertEqual((code, out.strip()), (1, "UADD.lua newer than last triage: 4 new rows (python3 tools/triage.py)"))
        self.main(m)                                     # a full run: the file is triaged
        code, out = self.main(m, "--brief")
        self.assertEqual((code, out), (0, ""))

    def test_dead_first(self):
        m = self.world(variant())
        saved = SAVED.replace('["version"] = "1.0",', '["version"] = "1.0", ["modules"] = { gizmo = {'
                                                       ' fontNote = "x" } },')
        with open(self.file, "w", encoding="utf-8") as f:
            f.write(saved)
        code, out = self.main(m)
        self.assertEqual(code, 3)
        self.assertTrue(out.splitlines()[1].startswith("!!! DEAD OR OFF MODULES (1)"), out)

    def test_off_fixed_since_is_quiet(self):
        """2026-12-21: an OFF whose error the installed UADD can no longer throw (its failing line changed, the fix
        installed) was DEAD, exit 3. Now one quiet line, not counted; the same error from the installed line is loud."""
        m = self.world(variant())
        err = "Interface/AddOns/UADD_Gizmo/Tip.lua:2: attempt to perform arithmetic on local 'r' (a secret number value)"
        off = ('["health"] = { ["off"] = { gizmo = { why = "x", when = "2026-12-20 15:26", err = "%s" } },'
               ' ["errorsLast"] = { gizmo = { at = 1797773194, version = "1.0", sample = "%s" } },' % (err, err))
        with open(self.file, "w", encoding="utf-8") as f:
            f.write(SAVED.replace('["health"] = {', off, 1))
        self.game = os.path.join(self.tmp.name, "AddOns")
        os.makedirs(os.path.join(self.game, "UADD_Gizmo"))
        tip = os.path.join(self.game, "UADD_Gizmo", "Tip.lua")
        with open(tip, "w", encoding="utf-8") as f:
            f.write("local U = UADD\n-- a secret 'r' threw here once\nreturn U\n")
        code, out = self.main(m)
        self.assertEqual(code, 1, out)
        self.assertIn("(gizmo: fixed since the error (line 2 of the game copy's UADD_Gizmo/Tip.lua", out)
        self.assertIn("DEAD OR OFF MODULES: none", out)
        with open(tip, "w", encoding="utf-8") as f:
            f.write("local U = UADD\nreturn math.abs(r - 1)\n")
        code, out = self.main(m)
        self.assertEqual(code, 3, out)
        self.assertIn("!!! DEAD OR OFF MODULES (1)", out)


if __name__ == "__main__":
    unittest.main()
