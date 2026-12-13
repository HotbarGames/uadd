"""The name net's step budget inside a frame (UADD/NameNet.lua Visit, UADD/NameNetText.lua Check): a step stops after
any text, and after any part of a text, once its 2 ms are spent, and the next step goes on there. Before, the budget
was read only between frames: one frame of 60 new texts, or one text of 8 new parts, took its whole cost in one
step (58 ms measured at 100 us a route probe). Only testers pay it ("/uadd missed on").

The clock is made up, so the PC's load cannot move it (lesson 22): each uncached route answer costs PROBE ms, as the
SetText hook chain that ClassicUA's and UALL Forever's routes run on a new English (asked once per English, cached
after). Checks: the slowest step stays near the budget; the same names are noted as by one unsliced step; the watch
is handed each text once a pass; a cut text asks the routes no more than unsliced (no part asked again); a list that
changes between steps (a hidden row put first) still gives each text once. Mutants: each part of the fix cut out must fail.
Alone: python3 -m unittest tools.test_namenet_slice
"""
import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from name_net_world import SOURCES, game, world  # noqa: E402

PROBE = 0.1          # ms a probe
SLACK = 1.0          # ms over the budget a step may take: the last part asked (at most 1 + 5 probes = 0.6 ms)
FRAMES = 400         # game frames run: the first pass and the next ones

SCREEN = r'''
local U = UADD
PROBES = 0
local function ABC(i)
    local s = ""
    repeat s = s .. string.char(97 + i % 26) i = math.floor(i / 26) until i == 0
    return s
end
-- Routes as uall.lua and uall_cua.lua shape them: ClassicUA asked once per English, UALL Forever once per kind and
-- English (their caches); each uncached answer is one probe of PROBE ms on the clock.
local KNOWN = {}
for i = 0, 299 do
    if i % 3 == 0 then
        local kind = ({ "Item", "Npc", "Zone", "Spell" })[i % 4 + 1]
        KNOWN[kind] = KNOWN[kind] or {}
        KNOWN[kind]["Gizmo" .. ABC(i) .. " Thing"] = "Ґаджет " .. i
    end
end
local cua, uf = {}, {}
local function Probe() PROBES = PROBES + 1 CLOCK = CLOCK + PROBE end
U.UALL = {}
for _, kind in ipairs({ "Item", "Npc", "Zone", "Spell", "Text" }) do
    uf[kind] = {}
    U.UALL[kind] = function(en)
        if cua[en] == nil then Probe() cua[en] = false end
        local c = uf[kind][en]
        if c == nil then Probe() c = (KNOWN[kind] or {})[en] or false uf[kind][en] = c end
        return c or nil
    end
end
-- One flat frame of 60 new texts (no row frames), three parts each.
local flat = Frame("SliceFlat", {})
for i = 1, 60 do
    flat.regions[i] = FS("Gizmo" .. ABC(i * 7 % 300) .. " Thing: Bork" .. ABC(i) .. " Hall - Zork" .. ABC(i) .. " Vale", flat)
end
-- A frame of 4 long texts, 8 new parts each (a whole text costs about 5 ms).
local long = Frame("SliceLong", {})
for i = 1, 4 do
    local parts = {}
    for k = 1, 8 do parts[k] = (k % 2 == 0 and "Gizmo" or "Quux") .. ABC((i * 8 + k) * 3 % 300) .. " Thing" end
    long.regions[i] = FS(table.concat(parts, ", "), long)
end
UIParent = Frame("UIParent", {}, {})
GameTooltip = Frame("GameTooltip", {})
GameTooltip.AddLine = function() end
GameTooltip.shown = false
U.MissedModule("flat", { addon = "SliceFlatAddon", roots = { "SliceFlat" } })
U.MissedModule("long", { addon = "SliceLongAddon", roots = { "SliceLong" } })
-- The passive watch (Watch.lua): each text handed to it, with the pass it came in.
WATCHED = {}
U.NameNet.Watch = function(key, fs, t)
    local k = UADD.NameNet.stats.passes .. "|" .. key .. "|" .. t
    WATCHED[k] = (WATCHED[k] or 0) + 1
end
STEPS = {}
for _ = 1, FRAMES do
    local c = CLOCK
    RUN(1)
    STEPS[#STEPS + 1] = CLOCK - c
    if SHIFT then                       -- the list changes between steps: a hidden row put before the others
        for _, f in ipairs({ flat, long }) do
            local h = FS("Hidden row", f)
            h.shown = false
            table.insert(f.regions, 1, h)
        end
    end
end
'''


def run(over=None, budget=None, shift=False):
    """(slowest step ms, {key: names}, {pass|key|text: times watched}, passes, route asks)."""
    L = world(over=over, screen=False)
    g = L.globals()
    if budget is not None:
        g.UADD.NameNet.BUDGET_MS = budget
    L.execute("PROBE = %r FRAMES = %d SHIFT = %s" % (PROBE, FRAMES, "true" if shift else "false"))
    L.execute(SCREEN)
    steps = list(g.STEPS.values())
    names = {key: game(L, key) for key in ("flat", "long")}
    watched = dict(g.WATCHED.items())
    stats = g.UADD.NameNet.stats
    return max(steps), names, watched, stats.passes, stats.asks


def slice_problems(over=None, shift=False):
    out = []
    slow, names, watched, passes, asks = run(over, shift=shift)
    _, whole, watched1, _, asks1 = run(over, budget=1e9, shift=shift)   # one step reads the whole pass: nothing sliced
    budget = 2
    if slow > budget + SLACK:
        out.append("slowest step %.1f ms (budget %d ms + %.1f)" % (slow, budget, SLACK))
    if asks != asks1:                   # a text cut and asked on re-asks no part ("wait" answers are never cached)
        out.append("route asks differ from one unsliced step: %d vs %d" % (asks, asks1))
    if not whole["flat"] or not whole["long"]:
        out.append("the unsliced run noted no names: the check proves nothing")
    if names != whole:
        out.append("names noted differ from one unsliced step: %d/%d vs %d/%d" % (
            len(names["flat"]), len(names["long"]), len(whole["flat"]), len(whole["long"])))
    if passes < 2:
        out.append("the first pass never ended in %d frames" % FRAMES)
    once = {k: v for k, v in watched.items() if k.startswith("1|")}
    if any(v != 1 for v in once.values()):
        out.append("the watch was handed a text more than once a pass: %d" % sum(v > 1 for v in once.values()))
    if set(once) != {k for k in watched1 if k.startswith("1|")}:
        out.append("the watch saw other texts than one unsliced step")
    return out


class NameNetSlice(unittest.TestCase):
    def test_budget_inside_a_frame(self):
        self.assertEqual(slice_problems(), [])

    def test_list_changes_between_steps(self):
        self.assertEqual(slice_problems(shift=True), [])

    def mutant(self, src, old, new):
        self.assertEqual(SOURCES[src].count(old), 1, old)
        return {src: SOURCES[src].replace(old, new, 1)}

    def test_mutants(self):
        cuts = (
            ("NameNet.lua", "local go = N.Cut(r) and i or i < #regions and debugprofilestop() >= N.stopAt and i + 1",
             "local go = N.Cut(r) and i", "slowest step", False),                # the budget only between frames
            ("NameNetText.lua", "if i < n and N.stopAt ~= math.huge and debugprofilestop() >= N.stopAt",
             "if false", "slowest step", False),                                 # a text's parts all in one go
            ("NameNetText.lua", "    if floor == 0 then\n        if N.Watch then", "    if true then\n        if N.Watch then",
             "the watch was handed", False),
            ("NameNetText.lua", "for i = floor + 1, n do", "for i = 1, n do",
             "route asks differ", False),                                        # a cut text asks its first parts again
            ("NameNetText.lua", "if r == nil or regions[at] == r then return at end", "do return at end",
             "the watch was handed", True),                                      # resume by index alone
        )
        for src, old, new, want, shift in cuts:
            with self.subTest(old):
                got = slice_problems(self.mutant(src, old, new), shift=shift)
                self.assertTrue(any(p.startswith(want) for p in got), got)


class NetShare(unittest.TestCase):
    """tools/perf.py also shows UADD's sum without the name net (testers only, billed to the UADD folder)."""

    def test_without_net(self):
        from test_perf import SAVED, PerfPy
        run_on = PerfPy.run_on
        code, out = run_on(self, SAVED)
        self.assertNotIn("without the name net", out)                           # no net steps recorded: no line
        # 4500 ms of steps over 3600 s of 16 ms frames (225000 frames) = 0.020 ms a frame; 0.400 - 0.020 of 2.0
        code, out = run_on(self, SAVED.replace(b'["bgMs"] = 1.25,', b'["bgMs"] = 1.25, ["netMsT"] = 4500.0,'))
        self.assertEqual(code, 0)
        self.assertIn("UADD sum (2 folders): avg 0.400 = 20.0% of all addons", out)
        self.assertIn("UADD sum without the name net (tester only, billed to the UADD folder): avg 0.380 = 19.0% of "
                      "all addons (the net 0.020 ms a frame)", out)
        code, out = run_on(self, SAVED.replace(b'["bgMs"] = 1.25,', b'["bgMs"] = 1.25, ["netMsT"] = 1e9,'))
        self.assertIn("without the name net (tester only, billed to the UADD folder): avg 0.000 = 0.0%", out)


if __name__ == "__main__":
    unittest.main()
