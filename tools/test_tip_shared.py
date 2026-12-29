"""One stack read per tooltip line call, shared by every module (lesson 84), and each text hashed once.

About 19 modules hook GameTooltip through U.TipLines (UADD/Lines.lua). Each hook read the stack itself
(U.CalledFrom / U.MadeBy: debugstack + a gmatch), so a new item's tooltip with /uadd missed on cost ~266 stack reads
per fill (tools/harness/tip_bench.py: 5330 for 20 fills, 17.3M VM steps). Now U.TipStack (UADD/TipWait.lua) numbers
each AddLine / AddDoubleLine / SetText call with hooks that go on before the module's own, and the call's one chain
answers every module (574 for 20 fills). Hash.lua keeps each text's hash (HK), as every module hashes the same line.

  * Bench (every module, tip_bench.py): debugstack calls per new fill (missed on) and Hash.lua's steps per new fill
    (missed off) stay under their budgets; the output (each line's text after each fill, every missed note) is the
    same as with each module reading the stack itself and no kept hashes, missed off and on. The same game with both
    cut out (the old way) breaks both budgets: the check fails without the fix.
  * Fallback (a bare Lua with TipWait.lua, hooks and debugstack as the client's): a call made inside another addon's
    hook between two modules, a numbering hook lost under another addon's wrap, and a tooltip that cannot be
    numbered: each module's shared answer is the one its own stack read gives. Mutant `fresh` (every call taken as
    numbered) gives wrong answers there.
  * Lines.lua takes its U.TipStack before it puts on its own hooks (the order the numbering relies on).

Needs lupa. python3 -m unittest tools.test_tip_shared
"""
import os
import re
import sys
import unittest

HERE = os.path.dirname(os.path.abspath(__file__))
HARNESS = os.path.join(HERE, "harness")
ROOT = os.path.dirname(HERE)
sys.path.insert(0, HERE)
sys.path.insert(0, HARNESS)

try:
    import lupa.lua51 as lua51
    HAVE_LUPA = True
except ImportError:
    HAVE_LUPA = False

# Measured 2026-12-13 (tip_bench, 20 new items): shared 574 debugstack (28.7 a fill), each module its own 5330
# (266.5); Hash.lua with missed off 1.47M steps (73k a fill) with kept hashes, about 2.35M (117k) without.
STACKS_PER_FILL = 40
# 2026-12-22: Mastercraft 2.4.7 data (+92 templates) 89.5k -> 90.9k a fill. 2026-12-29: its 2.5.4 data (+163 texts)
# 91.5k -> 93.9k; its Lua alone put back changes nothing, so data only.
HASH_STEPS_PER_FILL = 95000
FILLS = 20
# The old way, cut in at load (the files on disk stay): each module reads the stack itself, no kept hashes.
FRESH = ("fresh, m, seen[method] = now ~= seen[method], method, now",
         "fresh, m, seen[method] = false, method, now")
KEPT = ("local h, n, p = HK[s], #s, P2", "local h, n, p = nil, #s, P2")
OLD_WAY = [("UADD", "TipWait.lua") + FRESH, ("UADD", "Hash.lua") + KEPT]
# Same item refilled 20 times, missed off (2026-12-13): UADD 1.603M steps (HEAD 74ae653: 1.626M); TipWait.lua ~190
# a fill (its numbering hooks). Mutant: Turn on every line also with missed off (the +8% the review found).
TIPWAIT_REFILL_PER_FILL = 500
ALWAYS = ("if S.on and f.depth == 0 then", "if f.depth == 0 then")
WRONG = ("fresh, m, seen[method] = now ~= seen[method], method, now",       # mutant: every call taken as numbered
         "fresh, m, seen[method] = true, method, now")


# TIP_SHARED_REV=<git rev>: the files under test (tip_bench.FILES) as that rev has them, to show the check fails
# without the fix (TIP_SHARED_REV=<a commit before it> python3 -m unittest tools.test_tip_shared).
REV = os.environ.get("TIP_SHARED_REV")


def read(name):
    if REV:
        import subprocess
        return subprocess.run(["git", "-C", ROOT, "show", f"{REV}:UADD/{name}"], capture_output=True,
                              check=True).stdout.decode("utf-8")
    with open(os.path.join(ROOT, "UADD", name), encoding="utf-8") as f:
        return f.read()


def bench_run(cuts=None):
    import tip_bench
    b, B = tip_bench.make(tip_bench.base_cuts(REV) if cuts is None and REV else (cuts or ()))
    d = tip_bench.digest(B)
    off, same = tip_bench.stacks(b, B, False, FILLS, 5000)
    on, _ = tip_bench.stacks(b, B, True, FILLS, 6000)
    hash_steps = dict(off["files"]).get("UADD/Hash.lua", 0)
    return {"digest": d, "stacks": on["debugstack"] / FILLS, "hash": hash_steps / FILLS,
            "refill": dict(same["files"]).get("UADD/TipWait.lua", 0) / FILLS, "refill_all": same["uadd"] / FILLS,
            "cuts": b.cuts_made, "errors": b.c.errors()[b.load_errors:]}


@unittest.skipUnless(HAVE_LUPA, "lupa is not installed (pip install lupa)")
class Bench(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.new = bench_run()
        cls.old = bench_run(OLD_WAY)
        cls.always = bench_run([("UADD", "TipFan.lua") + ALWAYS])

    def test_1_stack_reads_per_fill(self):
        self.assertLessEqual(self.new["stacks"], STACKS_PER_FILL, "debugstack calls per new tooltip fill")

    def test_2_hash_steps_per_fill(self):
        self.assertLessEqual(self.new["hash"], HASH_STEPS_PER_FILL, "Hash.lua steps per new tooltip fill")

    def test_3_same_output(self):
        self.assertEqual(self.old["cuts"], 2, "a cut's text is not in the file any more")
        for on in (False, True):
            self.assertEqual(self.new["digest"][on], self.old["digest"][on], f"output differs, missed {on}")
        self.assertEqual(self.new["errors"], [])

    def test_4_old_way_breaks_both(self):
        self.assertGreater(self.old["stacks"], STACKS_PER_FILL)
        self.assertGreater(self.old["hash"], HASH_STEPS_PER_FILL)

    def test_5_refill_missed_off(self):
        # every player: a refilled item with missed off pays the numbering hooks only, never Turn (S.on is false)
        self.assertLessEqual(self.new["refill"], TIPWAIT_REFILL_PER_FILL, "TipWait.lua steps per refill, missed off")
        self.assertEqual(self.always["cuts"], 1, "the mutant's text is not in TipFan.lua any more")
        self.assertGreater(self.always["refill"], TIPWAIT_REFILL_PER_FILL, "Turn on every line must break it")


# A bare client: post-hooks run in the order they went on (hooksecurefunc), debugstack as the client's (level 1 is
# its caller, a file's code by its path). Askers are UADD's hooks; callers are chunks named as addon files.
BARE = r"""
function hooksecurefunc(t, name, hook)
    local orig = t[name]
    if type(orig) ~= "function" then error(tostring(name) .. " is not a function") end
    t[name] = function(...) local r = orig(...) hook(...) return r end
end
DS = 0
function debugstack(start, top)
    DS = DS + 1
    local out = {}
    for level = start + 1, start + top do
        local info = debug.getinfo(level, "Sl")
        if not info then break end
        local src = info.source or ""
        src = src:sub(1, 1) == "@" and src:sub(2) or (info.what == "C" and "[C]" or info.short_src)
        out[#out + 1] = src .. ":" .. tostring(info.currentline or 0) .. ": in function"
    end
    return table.concat(out, "\n") .. "\n"
end
MISSED = true
UADD = { MissedOn = function() return MISSED end, SourceMemo = function() local t = {} return { Get = function(k) return t[k] end,
    Put = function(k, v) t[k] = v end } end }
"""
SCENARIO = r"""
local U, P = UADD, "AddOns[/\\]BenchP[/\\]"
local Base = {}
function Base.AddLine(self) self.n = self.n + 1 end
Base.AddDoubleLine, Base.SetText = Base.AddLine, Base.AddLine
function Base.HookScript(self, what, fn) if what == "OnTooltipCleared" then rawset(self, "clear", fn) end end
local function Tip(base) return setmetatable({ n = 0 }, { __index = base }) end
local function Clear(t) if rawget(t, "clear") then t.clear(t) end end
local function Caller(folder) return loadstring("local tip, t = ... tip:AddLine(t)", "@AddOns/" .. folder .. "/F.lua") end
local Pc, Qc = Caller("BenchP"), Caller("BenchQ")
local Gc = loadstring("local tip, t = ... tip:AddLine(t)", "@Interface/FrameXML/GameFill.lua")
local log, bad, own = {}, {}, true
-- A module's hook: its shared answer and (own) the one its own stack read gives, on this call.
local Asker = loadstring([[
local st, S, name, P, log, bad, Own = ...
return function(self, text)
    local s = S.on and st.Turn("AddLine") or UADD          -- as Lines.lua's hook
    local shared = s.CalledFrom(P)
    local mine = Own() and UADD.CalledFrom(P)
    log[#log + 1] = name .. ":" .. text .. "=" .. tostring(shared)
    if Own() and shared ~= mine then bad[#bad + 1] = name .. ":" .. text .. " shared " .. tostring(shared) end
end]], "@AddOns/UADD/BenchAsker.lua")
local function Own() return own end
local function Hook(tip, name)
    local st, S = U.TipStack(tip)
    hooksecurefunc(tip, "AddLine", Asker(st, S, name, P, log, bad, Own))
end
-- Another addon's hook between modules A and B that adds a line of its own inside the call.
local X = loadstring([[
local busy = false
return function(self, text) if text == "nest" and not busy then busy = true self:AddLine("inner") busy = false end end
]], "@AddOns/BenchX/X.lua")()
local tip = Tip(Base)
Hook(tip, "A")
hooksecurefunc(tip, "AddLine", X)
Hook(tip, "B")
local R = {}
function R.calls(withOwn)
    own = withOwn
    for k in pairs(log) do log[k] = nil end
    Clear(tip)
    DS = 0
    Pc(tip, "x") Qc(tip, "x") Gc(tip, "x") Pc(tip, "x") Pc(tip, "nest") Qc(tip, "x")
    return DS
end
-- missed off for a fill (no sharing: each module reads), then on again: the counts skipped meanwhile are not "fresh"
function R.toggle()
    own = false
    MISSED = false Clear(tip)
    DS = 0
    Pc(tip, "x") Qc(tip, "x") Pc(tip, "nest")             -- 4 calls (nest makes inner), 2 modules
    local off = DS
    own = true
    MISSED = true Clear(tip)
    Qc(tip, "x") Pc(tip, "x") Gc(tip, "x")
    return off
end
-- The numbering lost: another addon puts the bare method back (its earlier hooks go too); module C hooks after.
function R.lost()
    own = true
    rawset(tip, "AddLine", nil)
    Hook(tip, "C")
    Pc(tip, "x") Qc(tip, "x") Pc(tip, "x")
end
-- A tooltip that cannot be numbered (no AddDoubleLine): module D reads the stack itself.
function R.unnumbered()
    own = true
    local Bare = { AddLine = Base.AddLine, SetText = Base.AddLine }
    local t = Tip(Bare)
    Hook(t, "D")
    Pc(t, "x") Qc(t, "x") Pc(t, "x")
end
function R.log() return table.concat(log, " ") end
function R.bad() return table.concat(bad, "; ") end
return R
"""


def bare(cut=None):
    src = read("TipWait.lua")
    if cut:
        assert src.count(cut[0]) == 1, cut[0]
        src = src.replace(*cut)
    L = lua51.LuaRuntime(unpack_returned_tuples=True)
    load = L.globals().loadstring
    load(BARE, "@harness/bare.lua")()
    load(src, "@AddOns/UADD/TipWait.lua")()
    return load(SCENARIO, "@harness/scenario.lua")()


@unittest.skipUnless(HAVE_LUPA, "lupa is not installed (pip install lupa)")
class Fallback(unittest.TestCase):
    def test_1_shared_answers_are_own_answers(self):
        R = bare()
        reads = R.calls(False)
        log = R.log()
        # B, on the outer "nest" call (after the inner call X made): BenchP's own call, not X's
        self.assertIn("B:nest=true", log)
        self.assertIn("B:inner=false", log)
        R.calls(True)
        self.assertEqual(R.bad(), "")
        # one read a call (A's), B reuses it; the outer call after the inner one reads again: 7 calls, 8 reads
        self.assertLessEqual(reads, 8, log)
        self.assertEqual(R.toggle(), 4 * 2, "missed off: no sharing, each module (A, B) reads its own")
        self.assertEqual(R.bad(), "")
        R.lost()
        R.unnumbered()
        self.assertEqual(R.bad(), "")

    def test_2_mutant_fresh(self):
        R = bare(WRONG)
        R.calls(True)
        R.lost()
        bad = R.bad()
        self.assertIn("B:nest shared false", bad)        # the inner call's chain answered the outer call
        self.assertIn("C:x shared false", bad)           # a lost numbering kept the last numbered call's chain

    def test_3_lines_takes_its_stack_first(self):
        # Lines.lua hooks through the fan (UADD/TipFan.lua), which takes its U.TipStack before its own hooks
        hook = re.search(r"local function HookTip\(tip, mine\)(.*?)\n    end\n", read("Lines.lua"), re.S).group(1)
        self.assertIn("U.TipFan(tip, function(self, a, b, s)", hook)
        self.assertNotIn("hooksecurefunc", hook)
        make = re.search(r"local function Make\(tip\)(.*?)\nend\n", read("TipFan.lua"), re.S).group(1)
        self.assertLess(make.index("U.TipStack(tip)"), make.index("pcall(hooksecurefunc, tip, m, Fan(m))"))
        self.assertIn("if S.on and f.depth == 0 then t0 = U.PerfStart and U.PerfStart() s = st.Turn(m) end", make)


if __name__ == "__main__":
    unittest.main()
