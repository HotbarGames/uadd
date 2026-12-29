"""One shared tooltip hook for every module's line handler (U.TipFan, UADD/TipFan.lua; lesson 84).

About 19 modules hook GameTooltip's lines through U.TipLines (UADD/Lines.lua). Each module put on its own three
post-hooks, its own U.Plain of both texts, its own st.Turn and two U.SafeCall a line, and on most lines none of them
had work. Now one post-hook a method walks the handlers.

  * Bare Lua (hooksecurefunc and debugstack as the client's, TipWait.lua and TipFan.lua as shipped):
    - a module whose handler throws does not stop the next one; its error goes to U.ReportError and U.OnFault (the
      5-errors-off count, lesson 19), with its file in the text so the fault finds its module;
    - a secret text (lesson 35) reaches no handler: nil;
    - a handler that makes a tooltip call of its own (nested): the outer call's other handlers still get the outer
      call's answer (shared stack read == own stack read, lesson 93).
    Mutants: no pcall (B never runs), no U.Plain (B sees the secret), no nested guard (B gets the inner call's answer).
  * Bench (every module, tip_bench.py): UADD's steps for the same item refilled 20 times with missed off (every
    player's busiest case) stay under budget, and the output is the same as with one fan for each module (the old
    shape: each module its own hooks), missed off and on. That mutant breaks the budget.

Needs lupa. python3 -m unittest tools.test_tip_fan
"""
import os
import sys
import unittest

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.path.insert(0, os.path.join(HERE, "harness"))
import test_tip_shared as shared  # noqa: E402

# Measured 2026-12-13 (tip_bench, same item x20, missed off): one fan 1.278M UADD steps; each module its own hooks
# (HEAD cea53f8) 1.676M; one fan a module (mutant SPLIT) more again.
# 2026-12-15: four fitness modules since, about 9k steps each through the one fan; WoW Forever Fitness's push measured
# 1.451M. Raised to 1.55M; the SPLIT mutant must still break it (asserted below).
# 2026-12-17: Baganator and Syndicator, two more TipLines members: 1.456M without them, 1.566M with (about 55k each,
# in the core's per-line memo path). Not raised: each got a cheap first test (lesson 12): Baganator's wanted reads its
# tooltip owner once a fill (Tips.lua), Syndicator's Maybe hashes no line (Words.lua: a count text's shape or one of
# its few tooltip texts). With them 1.526M.
# 2026-12-21: Glowing Bars joins U.TipLines (floor of a member ~15k; GB 51k): 1.543M without its hook, 1.594M with.
# No owner gate: its Spell/Item ID and glow lines go on any spell or item tooltip.
# 2026-12-22: Mastercraft's lone game names (TipLone.lua, lesson 110) asked the tooltip's owner on each line: 1.626M.
# Gated (lesson 84): the owner's answer kept per fill, forgotten at each clear: 1.600M (1.595M without TipLone).
# 2026-12-27: BetterBlizzFrames: 1.600M without its hook, 1.652M with it on each line. Not raised: it asks the owner
# once a fill, at SetOwner, and joins the fan only at the first tooltip of its own (Chat.lua Owner; NO_GATE cuts it).
# 2026-12-29: counted finely (a sample per 13 steps), as lesson 84 asks near a budget: one per 50 said 1.602-1.606M for
# an exact 1.5989M (1.5962M before U.CanRead, the question a table addons may not read needs); 13 says 1.5983M in 7 s
# more a run, every step in 9 minutes more. Not raised.
REFILL_STEPS = 1601000
FILLS = 20
NO_GATE = ("UADD_BetterBlizzFrames", "Chat.lua", "    mine = false\n", "    mine = true tips.Install()\n")
NO_PCALL = ("local ok, err = pcall(list[i], self, a, b, s)", "local ok, err = true, list[i](self, a, b, s)")
NO_PLAIN = ("a, b = Plain(a), Plain(b)", "a, b = a, b")
NO_GUARD = ("if S.on and f.depth == 0 then", "if S.on then")
SPLIT = ("if not f then f = Make(tip) fans[tip] = f end", "f = Make(tip)")
# Backlog 2026-12-13 (core LOWs): the kept chain keyed on Turn's count; a tip that lacks a method; the fan's own time.
OLD_KEY = ("cN ~= seen[m] then chain, cTip, cM, cN = ReadChain(), tip, m, seen[m]",
           "cN ~= n[m] then chain, cTip, cM, cN = ReadChain(), tip, m, n[m]")
NO_SKIP = ("pcall(hooksecurefunc, tip, m, Fan(m))", "hooksecurefunc(tip, m, Fan(m))")
NO_TIME = ("t0 = U.PerfStart and U.PerfStart() ", "")
NIL_CHAIN = ("if pattern == nil then return false end", "if pattern == nil then return {} end")   # HEAD: the chain

SCENARIO = r"""
local U, P = UADD, "AddOns[/\\]BenchP[/\\]"
local reports, faults, log, bad = {}, {}, {}, {}
U.ReportError = function(e) reports[#reports + 1] = e end
U.OnFault = function(e) faults[#faults + 1] = e end
U.Plain = function(x) if type(x) ~= "string" or x == "SECRET" then return nil end return x end
local Base = {}
function Base.AddLine(self) self.n = self.n + 1 end
Base.AddDoubleLine, Base.SetText = Base.AddLine, Base.AddLine
local hooked = {}                                       -- OnTooltipCleared post-hooks, in the order they went on
function Base.HookScript(self, what, fn) if what == "OnTooltipCleared" then hooked[#hooked + 1] = fn end end
local tip = setmetatable({ n = 0 }, { __index = Base })
local Pc = loadstring("local tip, t = ... tip:AddLine(t)", "@AddOns/BenchP/F.lua")
local Inner = loadstring("return function(tip) tip:AddLine('inner') end", "@AddOns/BenchX/X.lua")()
local Handler = loadstring([[
local name, P, log, bad, Inner = ...
return function(self, a, b, s)
    if name == "A" and a == "boom" then error("boom") end
    if name == "A" and a == "nest" then Inner(self) end
    local shared, mine = s.CalledFrom(P), UADD.CalledFrom(P)
    log[#log + 1] = name .. ":" .. tostring(a) .. "=" .. tostring(shared)
    if shared ~= mine then bad[#bad + 1] = name .. ":" .. tostring(a) .. " shared " .. tostring(shared) end
end]], "@AddOns/UADD_BenchA/A.lua")
local clears, notes = 0, 0
U.PerfStart = function() return 1 end
U.PerfStop = function(key) if key == "fanMs" then notes = notes + 1 end end
U.TipStack(tip)
U.TipFan(tip, Handler("A", P, log, bad, Inner), function() clears = clears + 1 end)
U.TipFan(tip, Handler("B", P, log, bad, Inner), function() clears = clears + 1 end)
local R = {}
function R.run()
    for i = 1, #hooked do hooked[i](tip) end            -- TipStack's first: S.on for this fill (missed on)
    for _, t in ipairs({ "x", "boom", "SECRET", "nest", "x" }) do pcall(Pc, tip, t) end
    return table.concat(log, " "), table.concat(bad, "; "), table.concat(faults, "; "), #reports, clears, notes
end
return R
"""
# Two modules' own Turns on one tip (the old shape): B asks on a call nested in A's line, before A's ask. A must get
# its own call's chain (true), not B's nested one. A tooltip without SetText: both modules join one fan, each line once.
EDGES = r"""
local U, P = UADD, "AddOns[/\\]BenchP[/\\]"
U.ReportError, U.OnFault = function() end, function() end
U.Plain = function(x) return type(x) == "string" and x or nil end
local Base = {}
function Base.AddLine(self) self.n = self.n + 1 end
Base.AddDoubleLine, Base.SetText = Base.AddLine, Base.AddLine
local tip = setmetatable({ n = 0 }, { __index = Base })
local st1, st2, out = U.TipStack(tip), U.TipStack(tip), {}
local Pc = loadstring("local tip, t = ... tip:AddLine(t)", "@AddOns/BenchP/F.lua")
local Inner = loadstring("return function(tip) tip:AddLine('inner') end", "@AddOns/BenchX/X.lua")()
hooksecurefunc(tip, "AddLine", function(self, t)
    if t ~= "outer" then return end
    local s = st1.Turn("AddLine")
    Inner(self)
    out.a = s.CalledFrom(P)
end)
hooksecurefunc(tip, "AddLine", function(self, t)
    local s = st2.Turn("AddLine")
    if t == "inner" then out.b = s.CalledFrom(P) end
end)
pcall(Pc, tip, "outer")
local okNil, vNil = pcall(U.CalledFrom, nil)
local thin = { n = 0, AddLine = Base.AddLine, AddDoubleLine = Base.AddLine }   -- no SetText
local runs = 0
local okJ1 = pcall(U.TipFan, thin, function() runs = runs + 1 end)
local okJ2 = pcall(U.TipFan, thin, function() runs = runs + 1 end)
thin:AddLine("x")
return tostring(out.a), tostring(out.b), tostring(okNil) .. "," .. tostring(vNil), tostring(okJ1 and okJ2), runs
"""


def bare(cut=None, scenario=None, missed=True):
    srcs = {f: shared.read(f) for f in ("TipWait.lua", "TipFan.lua")}
    if cut:
        assert sum(s.count(cut[0]) for s in srcs.values()) == 1, cut[0]
        srcs = {f: s.replace(*cut) for f, s in srcs.items()}
    L = shared.lua51.LuaRuntime(unpack_returned_tuples=True)
    load = L.globals().loadstring
    load(shared.BARE, "@harness/bare.lua")()
    L.globals().MISSED = missed
    load(srcs["TipWait.lua"], "@AddOns/UADD/TipWait.lua")()
    load(srcs["TipFan.lua"], "@AddOns/UADD/TipFan.lua")()
    if scenario:
        return load(scenario, "@harness/edges.lua")()
    return load(SCENARIO, "@harness/scenario.lua")().run()


@unittest.skipUnless(shared.HAVE_LUPA, "lupa is not installed (pip install lupa)")
class Bare(unittest.TestCase):
    def test_1_fan(self):
        log, bad, faults, reports, clears, notes = bare()
        self.assertEqual(notes, 5, "missed on: each outer line's whole fan timed once (fanMs), a throwing one too")
        self.assertEqual(bare(missed=False)[5], 0, "missed off: no fan clock")
        self.assertIn("B:boom=true", log, "A's error stopped B")
        self.assertNotIn("A:boom", log)
        self.assertIn("UADD_BenchA", faults, "the fault must name the module's file")
        self.assertEqual(reports, 1)
        self.assertIn("B:nil=true", log, "secret text reaches a handler")
        self.assertNotIn("SECRET", log)
        self.assertIn("B:nest=true", log)
        self.assertIn("A:inner=false", log)
        self.assertEqual(bad, "")
        self.assertEqual(clears, 2)
        self.assertIn("B:x=true", log)

    def test_2_mutants(self):
        self.assertNotIn("B:boom", bare(NO_PCALL)[0])
        self.assertIn("SECRET", bare(NO_PLAIN)[0])
        self.assertIn("B:nest shared false", bare(NO_GUARD)[1])
        self.assertEqual(bare(NO_TIME)[5], 0)

    def test_3_edges(self):
        a, b, nil_ask, joined, runs = bare(scenario=EDGES)
        self.assertEqual((a, b), ("true", "false"), "the outer call got the nested call's kept chain")
        self.assertEqual(nil_ask, "true,false", "U.CalledFrom(nil): false, no table")
        self.assertEqual((joined, runs), ("true", 2), "a tooltip without SetText: one fan, each handler once")
        self.assertEqual(bare(OLD_KEY, EDGES)[0], "false")
        self.assertNotEqual(bare(NIL_CHAIN, EDGES)[2], "true,false")
        self.assertNotEqual(bare(NO_SKIP, EDGES)[3:], ("true", 2))


@unittest.skipUnless(shared.HAVE_LUPA, "lupa is not installed (pip install lupa)")
class Bench(unittest.TestCase):
    @staticmethod
    def run_bench(cuts=()):
        import tip_bench
        b, B = tip_bench.make(cuts)
        d = tip_bench.digest(B)
        _, same = tip_bench.stacks(b, B, False, FILLS, 5000, p=13)     # finely: the count is near its budget
        return {"digest": d, "refill": same["uadd"], "cuts": b.cuts_made, "errors": b.c.errors()[b.load_errors:]}

    def test_refill_budget_and_same_output(self):
        new = self.run_bench()
        split = self.run_bench([("UADD", "TipFan.lua") + SPLIT])
        self.assertEqual(split["cuts"], 1, "the mutant's text is not in TipFan.lua any more")
        self.assertEqual(new["errors"], [])
        for on in (False, True):
            self.assertEqual(new["digest"][on], split["digest"][on], f"output differs, missed {on}")
        self.assertLessEqual(new["refill"], REFILL_STEPS, "UADD steps, same item x20, missed off")
        self.assertGreater(split["refill"], REFILL_STEPS, "a fan for each module must break the budget")
        gate = self.run_bench([NO_GATE])
        self.assertEqual((gate["cuts"], gate["digest"]), (1, new["digest"]), "its owner test: in Chat.lua, same output")
        self.assertGreater(gate["refill"], REFILL_STEPS, "BetterBlizzFrames without its owner test must break the budget")


if __name__ == "__main__":
    unittest.main()
