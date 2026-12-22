"""tools/health_dead.py, the DEAD OR OFF MODULES block of tools/missed.py (docs/LESSONS16.md, "Lesson 104 again", the
gather's block), on a made-up saved file shaped like the owner's of 2026-12-20 (no real data), and a scan of the
module code: every key a module saves in its settings is a plain setting (SETTINGS) or a known sign (SIGNS).

Run: python3 -m unittest tools.test_health_dead
"""
import contextlib
import glob
import io
import os
import sys
import tempfile
import unittest
from unittest import mock

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.dirname(HERE)
sys.path.insert(0, HERE)
import health_dead  # noqa: E402
import luatok  # noqa: E402
import missed  # noqa: E402

# Today's shapes, made-up values: a module with a refuse note, one turned off in this build, one in an old build,
# one turned off before errorsLast existed, and modules with only plain settings.
SAVED = rb"""
UADD_DB = {
	["version"] = "9.9.9",
	["modules"] = {
		["alpha"] = { ["enabled"] = true, },
		["beta"] = { ["enabled"] = true, ["choice"] = "uk", ["codes"] = "de,en", },
		["gamma"] = { ["enabled"] = true, ["collectedOnce"] = true, ["cache"] = { ["zones"] = { ["Foo"] = "Bar", }, }, },
		["waypointui"] = { ["enabled"] = true, ["fontNote"] = "fonts\\frizqt__.ttf", },
		["zeta"] = { ["enabled"] = false, ["gaveUp"] = 1, },
	},
	["missed"] = { ["mods"] = {}, },
	["health"] = {
		["off"] = {
			["delta"] = { ["why"] = "5 \208\191\208\190\208\188\208\184\208\187\208\190\208\186", ["when"] = "2026-12-20 12:02",
				["err"] = "Interface/AddOns/UADD_Delta/TipTitle.lua:30: attempt to perform arithmetic on a nil value", },
			["eps"] = { ["why"] = "\208\191\208\190\208\188\208\184\208\187\208\186\208\176 \208\191\209\150\208\180 \209\135\208\176\209\129 \208\183\208\176\208\191\209\131\209\129\208\186\209\131",
				["when"] = "2026-12-04 14:45", ["err"] = "Interface/AddOns/UADD_Eps/Screen.lua:62: oops", },
			["omega"] = { ["why"] = "5 \208\191\208\190\208\188\208\184\208\187\208\190\208\186", ["when"] = "2026-12-03 19:43", ["err"] = "stack overflow", },
		},
		["errors"] = { ["delta"] = 31, ["eps"] = 3, ["omega"] = 6, ["core"] = 6, },
		["errorsLast"] = {
			["delta"] = { ["at"] = 1797765735, ["version"] = "9.9.9", ["sample"] = "x", },
			["omega"] = { ["at"] = 1797000000, ["version"] = "9.9.8", ["sample"] = "y", },
			["core"] = { ["at"] = 1797424882, ["version"] = "9.9.9", ["sample"] = "z", },
		},
	},
}
"""


def run(saved, current=None):
    out = io.StringIO()
    with contextlib.redirect_stdout(out):
        n = health_dead.report([saved], current)
    return n, out.getvalue()


class Block(unittest.TestCase):
    def setUp(self):
        self.saved = missed.parse(SAVED)

    def test_loud_signs(self):
        n, out = run(self.saved)
        self.assertEqual(n, 3, out)
        self.assertIn("!!! DEAD OR OFF MODULES (3)", out)
        loud = [ln for ln in out.splitlines() if not ln.strip().startswith("(")]
        joined = "\n".join(loud)
        self.assertRegex(joined, r"waypointui +NOTE fontNote = fonts\\frizqt__\.ttf: its font check")
        self.assertRegex(joined, r"zeta +NOTE gaveUp = 1: a key no check knows")
        self.assertRegex(joined, r"delta +OFF since 2026-12-20 12:02, after 5 errors in one session \(31 in all\), "
                                 r"at UADD_Delta/TipTitle\.lua:30")
        for k in ("alpha", "beta", "gamma", "eps", "omega"):         # plain settings; old kill switches
            self.assertNotRegex(joined, r"\b%s\b" % k)

    def test_old_kill_switch_quiet(self):
        _, out = run(self.saved)
        quiet = "\n".join(ln for ln in out.splitlines() if ln.strip().startswith("("))
        self.assertIn("omega: old kill switch, last error in UADD 9.9.8", quiet)
        self.assertIn("eps: old kill switch, last error in UADD ? (no record)", quiet)
        self.assertIn("an error while it set up", quiet)

    def test_installed_version_wins(self):
        """Lesson 68: the installed UADD (live folder) decides, not the saved file's version."""
        n, out = run(self.saved, current="9.9.8")
        self.assertRegex(out, r"  omega +OFF")
        self.assertNotRegex(out, r"  delta +OFF")
        self.assertEqual(n, 3)
        with tempfile.TemporaryDirectory() as live:
            os.makedirs(os.path.join(live, "UADD"))
            with open(os.path.join(live, "UADD", "UADD.toc"), "w", encoding="utf-8") as f:
                f.write("## Version: 9.9.8\n")
            with mock.patch.dict(os.environ, {"UADD_ADDONS_DIR": live}):
                self.assertEqual(health_dead.installed(), "9.9.8")

    def test_clean_and_odd_data(self):
        self.assertEqual(run(missed.parse(b'UADD_DB = { ["modules"] = { ["a"] = { ["enabled"] = true } } }')), (0, ""))
        for odd in ({}, {"UADD_DB": 5}, {"UADD_DB": {"modules": 3, "health": {"off": {"x": 7}}}}, None):
            run(odd)                                                # never throws

    def test_missed_exit_and_block_first_and_last(self):
        with tempfile.TemporaryDirectory() as d:
            path = os.path.join(d, "UADD.lua")
            with open(path, "wb") as f:
                f.write(SAVED)
            out = io.StringIO()
            with mock.patch.object(missed, "OUT", os.path.join(d, "out")), \
                    mock.patch.object(health_dead, "installed", lambda: None), \
                    mock.patch.object(missed.health_report, "game_health", lambda parsed: 0), \
                    contextlib.redirect_stdout(out):
                code = missed.main([path])
        lines = out.getvalue().splitlines()
        self.assertEqual(code, 3, out.getvalue())
        self.assertTrue(lines[1].startswith("!!! DEAD OR OFF MODULES"), lines[:3])
        self.assertIn("DEAD OR OFF MODULES", "\n".join(lines[-4:]))


class FixedSince(unittest.TestCase):
    """Triage of 2026-12-21: Mastercraft OFF at TipTitle.lua:30 shouted DEAD (exit 3) though c01d1a5 fixed that error and
    the fixed build was installed; the version had not moved. An error the installed UADD can no longer throw is one
    quiet line; one that repeats after the fix stays loud. Made-up module, file and names."""
    ERR = "Interface/AddOns/UADD_Delta/Tip.lua:3: attempt to perform arithmetic on local 'r' (a secret number value)"

    def game(self, d, body):
        os.makedirs(os.path.join(d, "UADD_Delta"), exist_ok=True)
        if body is not None:
            with open(os.path.join(d, "UADD_Delta", "Tip.lua"), "w", encoding="utf-8") as f:
                f.write(body)
        return d

    def saved(self, err=ERR, at=1797773194):
        db = missed.parse(SAVED)
        h = db["UADD_DB"]["health"]
        h["off"] = {"delta": {"why": "5 \u043f\u043e\u043c\u0438\u043b\u043e\u043a", "when": "2026-12-20 15:26", "err": err}}
        h["errorsLast"] = {"delta": {"at": at, "version": "9.9.9", "sample": err}}
        db["UADD_DB"]["modules"] = {}
        return db

    def block(self, game, saved=None):
        out = io.StringIO()
        with contextlib.redirect_stdout(out), mock.patch.object(health_dead, "_git", lambda *a: ""):
            n = health_dead.report([saved or self.saved()], "9.9.9", quiet_too=False, game=game, stale_too=True)
        return n, out.getvalue()

    def test_line_changed_since(self):
        with tempfile.TemporaryDirectory() as d:
            fixed = "local U = UADD\nlocal function Gold(c)\n    -- a secret colour: arithmetic on local 'r' threw here\n"
            n, out = self.block(self.game(d, fixed))
            self.assertEqual(n, 0, out)
            self.assertIn("(delta: fixed since the error (line 3 of the game copy's UADD_Delta/Tip.lua no longer "
                          "holds 'r'", out)
            self.assertNotIn("!!!", out)

    def test_error_repeats_after_the_fix(self):
        with tempfile.TemporaryDirectory() as d:
            n, out = self.block(self.game(d, "local U = UADD\n-- fixed?\n    return math.abs(r - 1) < 0.005 -- x\n"))
            self.assertEqual(n, 1, out)
            self.assertIn("!!! DEAD OR OFF MODULES (1)", out)
            n, out = self.block(self.game(d, 'local U = UADD\n\nlocal s = "--" .. r\n'))   # "--" in a string
            self.assertEqual(n, 1, out)

    def test_moved_line_stays_loud(self):
        """Review of 16e1b18: Tip.lua:3 threw on 'r', then an unrelated commit added 5 lines above, so line 3 no longer
        holds 'r' though the bug is live: still loud. The name far from line N (or a file shorter than N with no 'r'
        near its end) is still a fix."""
        live = "local U = UADD\nlocal function Gold(c)\n    return math.abs(r - 1) < 0.005\nend\n"
        with tempfile.TemporaryDirectory() as d:
            n, out = self.block(self.game(d, "-- one\n-- two\nlocal A = 1\nlocal B = 2\nlocal C = 3\n" + live))
            self.assertEqual(n, 1, out)
            self.assertIn("!!! DEAD OR OFF MODULES (1)", out)
            n, out = self.block(self.game(d, "local U = UADD\n"))             # lines dropped above: line 3 gone
            self.assertEqual(n, 0, out)
            self.assertIn("has no line 3 now, and no 'r' near it", out)
            n, out = self.block(self.game(d, "local x = 1\n" * 30 + "return r\n"))   # 'r' only 28 lines below
            self.assertEqual(n, 0, out)
            self.assertIn("no longer holds 'r', nor any line within 15 of it", out)

    def test_unknown_stays_loud(self):
        with tempfile.TemporaryDirectory() as d:
            self.assertEqual(self.block(None)[0], 1)                       # no game folder
            self.assertEqual(self.block(d)[0], 1)                          # the module not installed there
            self.assertEqual(self.block(self.game(d, "a\nb\nc\n"), self.saved(
                err="Interface/AddOns/UADD_Delta/Tip.lua:3: attempt to index a nil value"))[0], 1)   # no name
        with tempfile.TemporaryDirectory() as d:
            n, out = self.block(self.game(d, None))                        # the file gone from an installed folder
            self.assertEqual(n, 0, out)
            self.assertIn("UADD_Delta/Tip.lua is gone from the game copy", out)

    def test_commit_after_the_error_installed(self):
        with tempfile.TemporaryDirectory() as d:
            body = b"a\nb\nreturn r + 1\n"                                  # the line still names 'r'
            self.game(d, body.decode())
            import hashlib
            blob = hashlib.sha1(b"blob %d\0" % len(body) + body).hexdigest()

            def git(*a):
                if a[0] == "log":
                    return "fff0000 1797780000\neee0000 1797700000\n"     # newest first: after, then before the error
                return blob + "\n" if a[1] == "fff0000:UADD_Delta/Tip.lua" else "other\n"
            with mock.patch.object(health_dead, "_git", git):
                gone = health_dead.fixed_since(self.ERR, d, 1797773194)
                self.assertEqual(gone, "UADD_Delta/Tip.lua changed by fff0000 after the error, and the game has it")
                self.assertIsNone(health_dead.fixed_since(self.ERR, d, 1797790000))   # the error came after it
                self.assertIsNone(health_dead.fixed_since(self.ERR, d, None))         # no time: the line rules


# ── Module code: every key a module saves in its own settings is known ──────────────────────────────────────────────

def saved_keys(text):
    """{key: first line} of non-nil writes into a module's settings (`db.key = v`, `ns.db.key = v`, `db["key"] = v`,
    `db.a, db.b = v, w`; db: `db` or a local made from ns.db or UADD_DB.modules[...]). Another addon's db
    (`Addon.db.x`, `self.db.x`) is not ours."""
    toks = list(luatok.tokens(text))
    names = {"db"}
    for i in range(len(toks) - 3):
        src = [t[1] for t in toks[i + 3:i + 6]]
        if toks[i][1] == "local" and toks[i + 2][1] == "=" and src in (["ns", ".", "db"], ["UADD_DB", ".", "modules"]):
            names.add(toks[i + 1][1])
    found = {}

    def target(i):
        """(key, next index) for a settings slot starting at token i, else None."""
        k, v = toks[i][0], toks[i][1]
        if k != luatok.NAME or v not in names:
            return None
        if i >= 1 and toks[i - 1][1] in (".", ":") and not (v == "db" and i >= 2 and toks[i - 2][1] == "ns"):
            return None
        if i + 2 < len(toks) and toks[i + 1][1] == "." and toks[i + 2][0] == luatok.NAME:
            return toks[i + 2][1], i + 3
        if i + 3 < len(toks) and toks[i + 1][1] == "[" and toks[i + 2][0] == luatok.STR and toks[i + 3][1] == "]":
            return toks[i + 2][1], i + 4
        return None

    i = 0
    while i < len(toks):
        t = target(i)
        if not t:
            i += 1
            continue
        keys, j = [(t[0], toks[i][2])], t[1]
        while j + 1 < len(toks) and toks[j][1] == "," and target(j + 1):
            t2 = target(j + 1)
            keys.append((t2[0], toks[j + 1][2]))
            j = t2[1]
        if j + 1 < len(toks) and toks[j][1] == "=" and toks[j + 1][1] != "=":
            rhs, k = [], j + 1                       # the values: nil writes (a clean-up) are not saves
            while k < len(toks) and len(rhs) < len(keys):
                rhs.append(toks[k][1])
                k += 1
                if k < len(toks) and toks[k][1] == ",":
                    k += 1
                else:
                    break
            for n, (key, line) in enumerate(keys):
                if not (n < len(rhs) and rhs[n] == "nil"):
                    found.setdefault(key, line)
        i = j
    return found


class ModuleCode(unittest.TestCase):
    def test_scanner(self):
        src = ('local db = ns.db or {}\n db.fontNote = p\n ns.db.codes = x\n db["gaveUp"] = 1\n'
               ' db.fontBackup, db.fontHint = nil, nil\n if db.enabled == nil then db.enabled = true end\n'
               ' local d = UADD_DB.modules[key]\n d.other = 2\n Questie.db.profile.x = 1\n self.db.y = 2\n'
               ' db.a, db.b = nil, 3\n')
        self.assertEqual(sorted(saved_keys(src)), ["b", "codes", "enabled", "fontNote", "gaveUp", "other"])

    def test_every_saved_key_known(self):
        """A key a module saves (a refuse or give-up note above all) must be in SIGNS, so the gather shows it, or in
        SETTINGS with what it is; else a future module's silent refuse goes unseen again (Waypoint UI, 4 weeks)."""
        known = set(health_dead.SETTINGS) | set(health_dead.SIGNS)
        files = glob.glob(os.path.join(REPO, "UADD_*", "**", "*.lua"), recursive=True)
        self.assertGreater(len(files), 100)
        unknown, seen = [], set()
        for path in files:
            for key, line in saved_keys(luatok.read(path)).items():
                seen.add(key)
                if key not in known:
                    unknown.append("%s:%d saves %s" % (os.path.relpath(path, REPO), line, key))
        self.assertEqual(unknown, [], "add each key to SIGNS (a refuse note: what it means for the player) or "
                                      "SETTINGS (a plain setting) in tools/health_dead.py")
        self.assertIn("fontNote", seen)              # the scan still finds Waypoint UI's note
        self.assertTrue(set(health_dead.SIGNS) <= seen, "a SIGNS key no module saves any more: drop it")


if __name__ == "__main__":
    unittest.main()
