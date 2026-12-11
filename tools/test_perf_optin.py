"""UADD's CPU record runs only with the missed recorder (owner, 2026-12-10): UADD/Perf.lua and UADD/Missed.lua in a
real Lua 5.1 VM (lupa), the world of tools/test_perf.py. Off: nothing saved (no perf key, old records kept), U.Timed
reads no clock, every counter line is behind `if C.on`, /uadd cpu still prints live numbers and a note. Turned on
mid-session: the session is saved, with the counts of the time it was on (cs). Each case has mutants that break it.
Alone: python3 -m unittest tools.test_perf_optin
"""
import importlib.util
import os
import re
import sys
import unittest

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import test_perf  # noqa: E402
from test_perf import src_of  # noqa: E402

COUNTED = ["Lines.lua", "TipMissed.lua", "Walk.lua", "Widgets.lua", "BoxGuard.lua"]   # the files that count (Perf.lua)


def unguarded(srcs):
    """Counter lines (C.x = (C.x or 0) + 1) not behind `if C.on` on their own line: file:line list."""
    bad = []
    for name, src in srcs.items():
        for i, line in enumerate(src.splitlines(), 1):
            if re.search(r"\bC\.\w+\s*=.*\(C\.\w+ or 0\) \+ 1", line) and not re.search(r"\bif C\.on\b", line):
                bad.append("%s:%d" % (name, i))
    return bad


@unittest.skipIf(importlib.util.find_spec("lupa") is None, "lupa is not installed")
class OptIn(unittest.TestCase):
    lua = test_perf.PerfLua.lua            # the helpers only, not PerfLua's tests
    session = test_perf.PerfLua.session

    def off_case(self, perf_src=None):
        """Recorder never on: what Timed kept and how often it read the clock, the saved key, an old record kept,
        /uadd cpu's last line."""
        L = self.lua(on=False, perf_src=perf_src)
        L.execute("Profiler('on') UADD.MissedCommand('off') CLOCKS = 0")
        L.execute("UADD.Timed('walkMs', function() RAN = true end, 'Walk')")
        got = [L.eval("UADD.PerfN.walkMs"), L.eval("UADD.PerfN.walkMsOf"), L.eval("CLOCKS"), L.eval("RAN")]
        got.append(self.session(L, "on", secs=600))                  # a long session, a working profiler
        L.execute("UADD_DB = { perf = { { s = 999 } } } NOW = NOW + 600 LOGOUT()")
        got.append((L.eval("UADD_DB.perf[1].s"), L.eval("UADD_DB.perf[2]")))
        L.execute("PRINTS = {} UADD.CpuCommand()")
        got.append(L.eval("PRINTS[#PRINTS]"))
        got.append(L.eval("#PRINTS") > 3)                            # the live numbers still print
        return got

    def test_off_nothing_saved(self):
        got = self.off_case()
        self.assertEqual(got[:6], [None, None, 0, True, None, (999, None)])
        self.assertIn("/uadd missed on", got[6])
        self.assertTrue(got[7])
        self.assertEqual(unguarded({n: src_of(n) for n in COUNTED}), [])
        src = src_of("Perf.lua")
        mutants = {
            "save always": ("if not ever then return end", "if false then return end"),
            "timed always": ("if not clock then return fn() end", "clock = Clock() if not clock then return fn() end"),
            "no note": ('U.Print("Запис сесії', 'local _ = ("Запис сесії'),
        }
        for name, (old, new) in mutants.items():
            with self.subTest(name):
                self.assertIn(old, src)
                bad = self.off_case(src.replace(old, new, 1))
                self.assertFalse(bad[:6] == got[:6] and "/uadd missed on" in (bad[6] or ""))
        with self.subTest("counter unguarded"):                     # a counter line without its flag test
            srcs = {n: src_of(n) for n in COUNTED}
            srcs["Lines.lua"] = srcs["Lines.lua"].replace("if C.on then C.tip", "if true then C.tip", 1)
            self.assertNotEqual(srcs["Lines.lua"], src_of("Lines.lua"))
            self.assertEqual(unguarded(srcs), ["Lines.lua:%d" % (1 + src_of("Lines.lua").split(
                "if C.on then C.tip")[0].count("\n"))])

    def mid_case(self, perf_src=None, missed_src=None):
        """Off 100 s (a walk: not counted), on 50 s (counted), off 30 s (a slower walk: not counted), log out."""
        L = self.lua(on=False, perf_src=perf_src, missed_src=missed_src)
        L.execute("UADD_DB = nil Profiler('on') NOW = NOW + 100")
        L.execute("UADD.Timed('walkMs', function() end, 'Before')")
        L.execute("UADD.MissedCommand('on')")
        flag = L.eval("UADD.PerfN.on")
        L.execute("NOW = NOW + 50 UADD.Timed('walkMs', function() debugprofilestop() end, 'During')")
        L.execute("UADD.MissedCommand('off')")
        L.execute("NOW = NOW + 30 UADD.Timed('walkMs', function() debugprofilestop() debugprofilestop() end, 'After')")
        L.execute("LOGOUT()")
        s = L.eval("UADD_DB.perf and UADD_DB.perf[1]")
        if s is None:
            return flag, None
        return flag, (s.s, s.cs, s.cnt.walkMs, s.cnt.walkMsOf)

    def test_on_mid_session_saved(self):
        want = (True, (180, 50, 5, "During"))
        self.assertEqual(self.mid_case(), want)
        perf_src, missed_src = src_of("Perf.lua"), src_of("Missed.lua")
        mutants = {
            "only on at logout": ("perf", "if not ever then return end", "if not C.on then return end"),
            "cs whole session": ("perf", "cs = math.floor(onSecs + (onAt and now - onAt or 0))",
                                 "cs = math.floor(now - started)"),
            "off not followed": ("perf", "    C.on = on\n", "    C.on = C.on or on\n"),
            "missed not wired": ("missed", "if U.PerfFollow then U.PerfFollow(on) end\n    wipe(sess)",
                                 "wipe(sess)"),
        }
        for name, (which, old, new) in mutants.items():
            with self.subTest(name):
                src = perf_src if which == "perf" else missed_src
                self.assertIn(old, src)
                src = src.replace(old, new, 1)
                got = self.mid_case(**{which + "_src": src})
                self.assertNotEqual(got, want)


if __name__ == "__main__":
    unittest.main()
