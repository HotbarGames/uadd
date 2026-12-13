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
REFILL_STEPS = 1450000
FILLS = 20
NO_PCALL = ("local ok, err = pcall(list[i], self, a, b, s)", "local ok, err = true, list[i](self, a, b, s)")
NO_PLAIN = ("a, b = Plain(a), Plain(b)", "a, b = a, b")
NO_GUARD = ("if S.on and f.depth == 0 then s = st.Turn(m) end", "if S.on then s = st.Turn(m) end")
SPLIT = ("if not f then f = Make(tip) fans[tip] = f end", "f = Make(tip)")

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
local clears = 0
U.TipStack(tip)
U.TipFan(tip, Handler("A", P, log, bad, Inner), function() clears = clears + 1 end)
U.TipFan(tip, Handler("B", P, log, bad, Inner), function() clears = clears + 1 end)
local R = {}
function R.run()
    for i = 1, #hooked do hooked[i](tip) end            -- TipStack's first: S.on for this fill (missed on)
    for _, t in ipairs({ "x", "boom", "SECRET", "nest", "x" }) do pcall(Pc, tip, t) end
    return table.concat(log, " "), table.concat(bad, "; "), table.concat(faults, "; "), #reports, clears
end
return R
"""


def bare(cut=None):
    src = shared.read("TipFan.lua")
    if cut:
        assert src.count(cut[0]) == 1, cut[0]
        src = src.replace(*cut)
    L = shared.lua51.LuaRuntime(unpack_returned_tuples=True)
    load = L.globals().loadstring
    load(shared.BARE, "@harness/bare.lua")()
    load(shared.read("TipWait.lua"), "@AddOns/UADD/TipWait.lua")()
    load(src, "@AddOns/UADD/TipFan.lua")()
    return load(SCENARIO, "@harness/scenario.lua")().run()


@unittest.skipUnless(shared.HAVE_LUPA, "lupa is not installed (pip install lupa)")
class Bare(unittest.TestCase):
    def test_1_fan(self):
        log, bad, faults, reports, clears = bare()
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


@unittest.skipUnless(shared.HAVE_LUPA, "lupa is not installed (pip install lupa)")
class Bench(unittest.TestCase):
    @staticmethod
    def run_bench(cuts=()):
        import tip_bench
        b, B = tip_bench.make(cuts)
        d = tip_bench.digest(B)
        _, same = tip_bench.stacks(b, B, False, FILLS, 5000)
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


if __name__ == "__main__":
    unittest.main()
