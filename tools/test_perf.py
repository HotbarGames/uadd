"""UADD's CPU record: tools/perf.py on a made-up saved file, and UADD/Perf.lua in a real Lua 5.1 VM (lupa) with a
stand-in profiler. No profiler, one that is off, or one that throws: nothing saved, no error. A session under a minute
is not kept; the last 5 are; the counts and the slowest pass go with it; /uadd cpu prints UADD's sum and the top rows.
The record runs only with the missed recorder (UADD/Missed.lua loaded too): tools/test_perf_optin.py.
Alone: python3 -m unittest tools.test_perf
"""
import contextlib
import importlib.util
import io
import os
import sys
import tempfile
import unittest

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import perf  # noqa: E402


def src_of(name):
    with open(os.path.join(HERE, "..", "UADD", name), encoding="utf-8") as f:
        return f.read()


SAVED = rb"""
UADD_DB = {
	["modules"] = {},
	["perf"] = {
		{
			["d"] = "2026-12-10 20:00", ["s"] = 3600, ["v"] = "1.4.1",
			["all"] = { ["a"] = 2.0, ["r"] = 1.5, ["p"] = 40.0, },
			["app"] = { ["a"] = 16.0, ["r"] = 15.0, ["p"] = 90.0, },
			["top"] = {
				{ ["n"] = "BigAddon", ["a"] = 0.5, ["r"] = 0.4, ["p"] = 9.0, },
				{ ["n"] = "UADD", ["a"] = 0.1, ["r"] = 0.05, ["p"] = 2.0, },
			},
			["uadd"] = {
				{ ["n"] = "UADD", ["a"] = 0.1, ["r"] = 0.05, ["p"] = 2.0, },
				{ ["n"] = "UADD_Questie", ["a"] = 0.3, ["r"] = 0.25, ["p"] = 3.0, },
			},
			["cnt"] = { ["tip"] = 36000, ["chat"] = 360, ["bgMs"] = 1.25, },
		},
		{ ["s"] = "odd", ["all"] = 7, ["uadd"] = { 5, }, },
	},
}
"""


class PerfPy(unittest.TestCase):
    def run_on(self, data):
        with tempfile.TemporaryDirectory() as d:
            path = os.path.join(d, "UADD.lua")
            with open(path, "wb") as f:
                f.write(data)
            out = io.StringIO()
            with contextlib.redirect_stdout(out):
                code = perf.main([path])
        return code, out.getvalue()

    def test_report(self):
        code, out = self.run_on(SAVED)
        self.assertEqual(code, 0)
        self.assertIn("session 1 of 2", out)
        self.assertIn("UADD sum (2 folders): avg 0.400 = 20.0% of all addons", out)
        self.assertIn("all addons = 12.5% of it", out)
        self.assertLess(out.index("UADD_Questie"), out.index("    UADD   "))      # folders sorted by avg
        self.assertIn("tooltip lines (Lines.lua) 10.0", out)                     # 36000 / 3600 s
        self.assertIn("chat lines (ChatHook) 0.1", out)
        self.assertIn("slowest: BoxGuard tick 1.250 ms", out)
        self.assertIn("session 2 of 2", out)                                      # odd values: no crash
        self.assertNotIn(tempfile.gettempdir(), out)                             # no path printed
        code, out = self.run_on(SAVED.replace(b'["s"] = 3600,', b'["s"] = 3600, ["cs"] = 1800,'))
        self.assertIn("tooltip lines (Lines.lua) 20.0", out)                     # counted while on: 36000 / 1800 s

    def test_empty_and_broken(self):
        code, out = self.run_on(b"UADD_DB = { [\"modules\"] = {}, }")
        self.assertEqual(code, 1)
        self.assertIn("no CPU record yet", out)
        self.assertIn("turn on /uadd missed on", out)
        code, out = self.run_on(b"UADD_DB = { oops")
        self.assertEqual(code, 2)
        self.assertIn("cannot read", out)


WORLD = r"""
NOW, EVENTS, PRINTS = 1000, {}, {}
GetTime = function() return NOW end
date = function() return "2026-12-10 21:00" end
local clockv = 0
CLOCKS = 0
debugprofilestop = function() CLOCKS = CLOCKS + 1 clockv = clockv + 2.5 return clockv end
wipe = function(t) for k in pairs(t) do t[k] = nil end return t end
CreateFrame = function()
    return { RegisterEvent = function(_, e) EVENTS[e] = true end, SetScript = function(self, _, fn) LOGOUT = fn end }
end
local LIST = { "BigAddon", "UADD", "UADD_Questie", "Small", "Off" }
C_AddOns = {
    GetNumAddOns = function() return #LIST end,
    GetAddOnInfo = function(i) return LIST[i] end,
    IsAddOnLoaded = function(n) return n ~= "Off", n ~= "Off" end,
}
local VAL = { BigAddon = 0.5, UADD = 0.1, UADD_Questie = 0.3, Small = 0.01 }
Enum = { AddOnProfilerMetric = { SessionAverageTime = 1, RecentAverageTime = 2, PeakTime = 3, EncounterAverageTime = 4 } }
function Profiler(mode)
    if mode == "none" then C_AddOnProfiler = nil return end
    C_AddOnProfiler = {
        IsEnabled = function() return mode ~= "off" end,
        GetOverallMetric = function(id) if mode == "throw" then error("x") end return id * 1.0 end,
        GetApplicationMetric = function(id) return id * 8.0 end,
        GetAddOnMetric = function(name, id)
            if mode == "throw" then error("boom") end
            if mode == "odd" then return ({ "x", 0/0, -1, 1/0 })[id] end
            return VAL[name] * id
        end,
    }
end
UADD = { version = "t" }
local U = UADD
function U.DB() if type(UADD_DB) ~= "table" then UADD_DB = { modules = {} } end return UADD_DB end
function U.Plain(v) return type(v) == "string" and v or nil end
function U.Print(m) PRINTS[#PRINTS + 1] = m end
"""


@unittest.skipIf(importlib.util.find_spec("lupa") is None, "lupa is not installed")
class PerfLua(unittest.TestCase):
    def lua(self, on=True, perf_src=None, missed_src=None):
        """Perf.lua, then Missed.lua (as in the TOC); `on`: "/uadd missed on" typed. *_src: a mutant's text."""
        from lupa import lua51
        L = lua51.LuaRuntime(unpack_returned_tuples=True)
        L.execute(WORLD)
        L.execute(perf_src if perf_src is not None else src_of("Perf.lua"))
        L.execute(missed_src if missed_src is not None else src_of("Missed.lua"))
        if on:
            L.execute("UADD.MissedCommand('on')")
        return L

    def session(self, L, mode, secs=120):
        L.execute("UADD_DB = nil Profiler(%r) NOW = NOW + %d" % (mode, secs))
        L.execute("LOGOUT()")
        return L.eval("UADD_DB and UADD_DB.perf")

    def test_no_profiler_saves_nothing(self):
        L = self.lua()
        for mode in ("none", "off", "throw"):
            self.assertIsNone(self.session(L, mode), mode)
        L.execute("Profiler('none') SlashCpu = UADD.CpuCommand()")
        self.assertIn("недоступний", L.eval("PRINTS[#PRINTS]"))

    def test_session_saved(self):
        L = self.lua()
        L.execute("local C = UADD.PerfN C.tip = 240 C.chat = 12 C.junk = 'x'")
        L.execute("UADD.Timed('bgMs', function() end) UADD.Timed('bgMs', function() end)")
        self.assertIsNotNone(self.session(L, "on"))
        s = L.eval("UADD_DB.perf[1]")
        self.assertEqual(s.s, 120)
        self.assertEqual(s.d, "2026-12-10 21:00")
        self.assertEqual((s.all.a, s.all.r, s.all.p, s.all.e), (1, 2, 3, 4))
        self.assertEqual(s.app.a, 8)
        self.assertEqual([s.top[i].n for i in range(1, 5)], ["BigAddon", "UADD_Questie", "UADD", "Small"])
        self.assertIsNone(s.top[5])                                  # "Off" is not loaded
        self.assertEqual(sorted(s.uadd[i].n for i in range(1, 3)), ["UADD", "UADD_Questie"])
        self.assertIsNone(s.uadd[3])
        self.assertAlmostEqual(s.uadd[1].p, 0.9)                     # UADD_Questie first by avg: 0.3 * 3
        self.assertEqual((s.cnt.tip, s.cnt.chat, s.cnt.junk), (240, 12, None))
        self.assertEqual(s.cnt.bgMs, 2.5)

    def test_odd_values_and_errors_in_fn(self):
        L = self.lua()
        self.session(L, "odd")
        s = L.eval("UADD_DB.perf[1]")
        self.assertEqual((s.top[1].a, s.top[1].r, s.top[1].p, s.top[1].e), (None, None, None, None))
        ok = L.eval("(pcall(UADD.Timed, 'walkMs', function() error('inner') end))")
        self.assertFalse(ok)                                          # an error goes on up, as before

    def slowest_of(self, src=None):
        """Whose walk was the slowest, and the UADD folder's peak 30 s after login, as saved (Perf.lua `what`,
        Peak30). `src`: Perf.lua's text to load instead (a mutant)."""
        from lupa import lua51
        L = lua51.LuaRuntime(unpack_returned_tuples=True)
        L.execute(WORLD + "\nC_Timer = { After = function(_, fn) LATER = fn end }")
        L.execute(src_of("Perf.lua") if src is None else src)
        L.execute("UADD_DB = { missed = { on = true } } LOGOUT(nil, 'ADDON_LOADED', 'Other')")   # not ours: no read
        L.execute("UADD.Timed('walkMs', function() end, 'Not ours')")
        L.execute("LOGOUT(nil, 'ADDON_LOADED', 'UADD')")             # the saved switch, read at load
        L.execute("Profiler('on') LOGOUT(nil, 'PLAYER_LOGIN') LATER()")
        L.execute("UADD.Timed('walkMs', function() end, 'Login walk')")
        first = L.eval("UADD.PerfN.walkMsOf")
        L.execute("NOW = NOW + 600 UADD.Timed('walkMs', function() end, 'Quick walk')")   # 2.5 ms: not the slowest
        L.execute("UADD.Timed('walkMs', function() debugprofilestop() end, 'Play walk')")  # 5 ms, 10 min in
        if self.session(L, "on") is None:
            return None                                              # nothing saved
        s = L.eval("UADD_DB.perf[1]")
        return s.cnt.walkMs, s.cnt.walkMsOf, s.cnt.peak30, first

    def test_slowest_named(self):
        want = (5, "Play walk", 0.3, "Login walk (first 30 s)")              # peak: UADD 0.1 x PeakTime id 3
        self.assertEqual(self.slowest_of(), want)
        with open(os.path.join(HERE, "..", "UADD", "Perf.lua"), encoding="utf-8") as f:
            src = f.read()
        mutants = {
            "no name": ('if what then C[key .. "Of"]', 'if false then C[key .. "Of"]'),
            "no early mark": ('Now() - started < 30 and', 'false and'),
            "no peak30": ("C.peak30 = Num(", "C.peak31 = Num("),
            "strings not saved": ('k:sub(-2) == "Of" then', 'false then'),
            "load switch not read": ('if name == "UADD" then', 'if false then'),
            "any addon's load": ('if name == "UADD" then', 'if true then'),
        }
        for name, (old, new) in mutants.items():
            with self.subTest(name):
                self.assertIn(old, src)
                self.assertNotEqual(self.slowest_of(src.replace(old, new, 1)), want)

    def test_report_names_the_walk(self):
        data = SAVED.replace(b'["bgMs"] = 1.25,', b'["bgMs"] = 1.25, ["walkMs"] = 72.45, '
                             b'["walkMsOf"] = "OneForAll", ["peak30"] = 2.0,')
        code, out = PerfPy.run_on(self, data)
        self.assertIn("Walk pass 72.450 ms (OneForAll)", out)
        self.assertIn("UADD folder peak 30 s after login: 2.000 ms = the session's: load or login work", out)
        code, out = PerfPy.run_on(self, data.replace(b'["peak30"] = 2.0', b'["peak30"] = 1.0'))
        self.assertIn("(session 2.000: the peak came later, in play)", out)

    def test_short_and_keep(self):
        L = self.lua()
        self.assertIsNone(self.session(L, "on", secs=30))            # a quick /reload: not kept
        L.execute("UADD_DB = nil Profiler('on')")
        for i in range(7):
            L.execute("NOW = NOW + 100 + %d LOGOUT()" % i)
        n = L.eval("#UADD_DB.perf")
        self.assertEqual(n, 5)
        # sessions of 130, 231, 333, 436, 540, 645, 751 s: the newest 5 kept, oldest first
        self.assertEqual([L.eval("UADD_DB.perf[%d].s" % i) for i in range(1, 6)], [333, 436, 540, 645, 751])

    def test_cpu_command(self):
        L = self.lua()
        L.execute("Profiler('on') PRINTS = {} UADD.CpuCommand()")
        prints = [L.eval("PRINTS[%d]" % i) for i in range(1, L.eval("#PRINTS") + 1)]
        text = "\n".join(prints)
        self.assertIn("UADD (2 папок): 0.800 / 1.200 — 40.0% від усіх аддонів", text)
        self.assertIn("1. BigAddon: 1.000 / 1.500", text)
        self.assertIn("Виклики UADD за секунду", text)
        self.assertNotIn("/uadd missed on", prints[-1])
        self.assertTrue(L.eval("EVENTS.PLAYER_LOGOUT"))


if __name__ == "__main__":
    unittest.main()
