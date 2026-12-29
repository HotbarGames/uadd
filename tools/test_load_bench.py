"""The cost of one second of play stays under its budget (docs/LESSONS11.md, lesson 84).

tools/harness/load_bench.py loads every UADD module with the core and the stand-ins in one English game and counts
the Lua VM steps UADD adds to each scripted second of play (a tooltip refilled 5 times, a module's text set 1000
times, another addon's text set 1000 times, 400 frames made, 50 chat lines, an idle second with 3000 live texts,
the show-original key; a 4000-frame window walked: its dearest frame, and every word of ours done at the end; one busy
second of Auctionator: its price lines in 5 tooltips, its list scrolled, its sell prices set every frame). Steps,
not ms: the same on any PC. Each scenario has a budget about 20% above the steps
measured on 2026-12-10, so a change that makes a busy game path dearer fails here, with the table of who spent it.
The counts are fixed for a fresh bench in this order (two runs: the same, but hold and idle within 0.1%); the same
scenario run again on a warm bench costs less (the tooltip: about 2/3), so a budget holds only for a fresh one.

Mutants (cut as the file loads, the file on disk unchanged): the new-text fan-out of UADD/Widgets.lua run twice
(as a second hook on CreateFontString would), its busy-family gate cut, the kept answers of UADD/Memo.lua and
Mastercraft's tooltip cut out, and the key-piece test of UADD/Hash.lua cut out; each must break its scenario's
budget; Auctionator's three (its tooltip shown again, an empty cell's font given back, the same English looked up
again) each break one of the auction scenario's other counts (MORE: C work the steps do not see). (The fan-out's plain pcall, not U.SafeCall, saves about 70k frames steps: under the budget's slack.) The frames' "first" count (each module's ns.On and SPF's
two new-text handlers) has its own tighter budget: the locale read on each ns.On, or SpfDots' walk each time, breaks it.
Both frames budgets are set for AT modules and grow by a module's share (PER_MODULE) for each more one the bench
loads; test_one_more_module_fits checks that a fake extra module of normal cost fits that share. A
fix that makes a path cheaper lowers its budget here (new number, date), so the next rise shows; a fix that
rewrites a cut's line moves the cut with it.

Needs lupa and the installed addons whose flows read their libraries (read at test time, never kept here).
python3 -m unittest tools.test_load_bench
"""
import os
import sys
import unittest
import unittest.mock

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.path.insert(0, os.path.join(HERE, "harness"))
import load_bench_first  # noqa: E402

try:
    import lupa.lua51  # noqa: F401
    HAVE_LUPA = True
except ImportError:
    HAVE_LUPA = False

# UADD's VM steps per scenario, measured 2026-12-10 (35 modules): hold 1655808, frames 969024, module 922964,
# tooltip 906010, chat 453348, idle 56227, plain 0. The same day, after the key pieces and kept prefixes of
# UADD/Hash.lua (HashKeys.lua) and the busy-family gate and plain pcall of Widgets.lua's fan-out: frames 420273,
# tooltip 645673, chat 352065 (the rest as before). Module: about 3/4 of it is the harness's own SetText (its box
# oracle) run under Attune's Put, which the client does in C. Budgets: about x1.2 (plain: zero, a step a set at most).
# Walk (the walker's dearest frame of a 4000-frame window's walk, 2026-12-10): 19218094 in one frame before the walk
# was spread, 682129 after (30 frames, 19678106 in all). Budget x1.2.
# Auction (one busy second of Auctionator, 2026-12-10, before -> after the fixes of docs/LESSONS11.md, lesson 84 again):
# UADD 1684522 -> 1526889 run alone on a fresh bench (1249206 after the fixes in the full run); the tooltip's Show calls 10 -> 5 for 5 fills (only Auctionator's own); fonts
# put on texts 168 -> 28; UADD_Auctionator's steps 502838 -> 370538; the sale's 120 texts alone 29k -> 9702.
# Budgets x1.2; the Show calls exact.
# Keyjudge (the key held 1.5 s, let go, 2.5 s more, with /uadd missed on; 2026-12-10, full run): UADD 2023602 (the
# hold scenario's press alone 1676045); hooks that start in KeyJudge.lua 316736 (the roots, 69k, kept 30 s after);
# KeyJudge.lua's own lines 117061 (a second look at the switch: 204526). Budgets x1.2. After the review's fixes
# (2026-12-10, keyjudge and watch run alone): UADD 1958628; judge (KeyJudge.lua and KeyJudgePress.lua) 286846; own
# (now the lines of all three KeyJudge*.lua: the tabs no longer read 200 children's shown flags) 115493, a second look
# at the switch 206976. Budgets kept.
# Keyjudge again (lesson 84 again, 2026-12-22), after landings failed judge (382053, 377349; budget 380000): no
# creep and no sampler bias, the judge grows with the module count (J.Roots asks each module's missed spec and looks
# at its shown roots). Full order, 3 seeds, sampled every 10 steps (P 5: 377504): 38 modules (e5ab1f7) judge
# 321012 .. 321669; 41 (1dc457e) 330174; 45 (c5ea5fc) 368829; 47 (3fa841a, adf4f7a, 2a803ab) 377208 .. 379125,
# UADD 2236761 .. 2242017, own 91152 .. 92421. A module adds about 3000 .. 4800 judge steps: its share is 6000 over
# AT. At the bench's P 50 the seed moves judge 376859 .. 382053 (1.4%, a 20th of the slack), so P stays 50 (P 10
# costs about 8 s more a bench). Budgets x1.2: UADD 2690000, judge 455000 (+6000 a module), own 140000 -> 110000.
# The key's switch made cheaper (lesson 84 again, 2026-12-22, docs/LESSONS11.md): each walker module's listener no
# longer walks everything again (Walk.lua W.Sync during U.originalSwitch), U.IsCyrFont and CyrObject's key kept.
# Full run before -> after: keyjudge 2296140 -> 1837696, hold 1860530 -> 1487591, idle 62367 -> 38950, the module
# scenario's walker about 1265000 -> 1227548 (frames 355707 -> 346716, judge 377251 -> 366863: kept). Budgets x1.2:
# keyjudge 2690000 -> 2205000, hold 2000000 -> 1785000, idle 68000 -> 47000, the walker 1625000 -> 1473000.
# Keyjudge 2205000 -> 2100000 (review, 2026-12-22): with W.Sync's switch return 1842204, without it 2177854, so the
# "switch walks again" mutant fails it.
# Idle 47304 (2026-12-29, over): the chat fonts' net (ChatTable.lua) 7354 of it. One guard for all its tables, a window
# looked at once, twice a second (was 4): alone 46540 -> 42463. Budget kept.
BUDGET = {"hold": 1785000, "frames": 355000, "module": 1110000, "tooltip": 775000, "chat": 425000,
          "idle": 47000, "plain": 1000, "walk": 820000, "auction": 1500000, "keyjudge": 2100000}
# A scenario's other counts (results[scenario][key]): their budgets.
MORE = {("auction", "shows"): 5, ("auction", "fonts"): 34, ("auction", "module"): 445000, ("auction", "sale"): 12000,
        ("keyjudge", "judge"): 455000, ("keyjudge", "own"): 110000}
# (scenario, cuts): (addon, file, text, its mutant); each must be found once.
FRAME_LOOP = ("    for i = 1, #onFrame do\n        local ok, err = pcall(onFrame[i], kind, name, parent)\n"
              "        if not ok then U.SafeCall(Throw, err) end\n    end\n")
FONT_LOOP = ("    for i = 1, #onFont do\n        local ok, err = pcall(onFont[i], self)\n"
             "        if not ok then U.SafeCall(Throw, err) end\n    end\n")
MUTANTS = {
    "fan-out twice": ("frames", [
        ("UADD", "Widgets.lua", FRAME_LOOP, FRAME_LOOP * 2),
        ("UADD", "Widgets.lua", FONT_LOOP, FONT_LOOP * 2),
    ]),
    "busy gate": ("frames", [        # the game's busy families reach every module's fn again
        ("UADD", "Widgets.lua", '    if type(name) == "string" and Busy(name) then return end\n', ""),
        ("UADD", "Widgets.lua", "        if b then return end\n", ""),
    ]),
    "key pieces": ("tooltip", [      # every template tried again (UADD/HashKeys.lua's test cut out of Hash.lua)
        ("UADD", "Hash.lua", "    if rec.kL and not Has(S, SN, rec.kL, rec.kH, POW) then return false end\n", ""),
    ]),
    "one frame": ("walk", [          # the whole walk in one frame again (UADD/WalkJob.lua's per-frame budget cut)
        ("UADD", "WalkJob.lua", "local STEP = Room()", "local STEP = math.huge"),
    ]),
    "kept answers": ("tooltip", [
        ("UADD", "Memo.lua", "        local v = memo.Get(s)\n        if v ~= nil then return v end\n", ""),
        ("UADD_Mastercraft", "Tooltip.lua", "    local v = memo.Get(s)\n    if v ~= nil then return v end\n", ""),
    ]),
    # Auctionator (scenario.count: one of MORE): its tooltip shown again a frame later after its own Show
    "auc layout": ("auction.shows", [
        ("UADD_Auctionator", "Tooltip.lua", "if not t.dirty or not tip:IsVisible() then return end",
         "if not tip:IsVisible() then return end"),
    ]),
    "key judge, one look": ("keyjudge.own", [     # the look before the switch made again at the switch
        ("UADD", "KeyJudgePress.lua", "        if not Fresh() then", "        if true then"),
    ]),
    "switch walks again": ("keyjudge", [     # each walker's W.Sync walks again in the key's switch (lesson 84 again)
        ("UADD", "Walk.lua", "        if origHook and U.originalSwitch then return end\n", ""),
    ]),
    "auc empty cell": ("auction.fonts", [     # an empty pooled cell gives its font back, the next fill ours again
        ("UADD_Auctionator", "Texts.lua", '                if orig[fs] ~= "" then\n', "                if true then\n"),
    ]),
    "watch every look": ("watch.own", [      # the passive watch judges each look, not once per text and text
        ("UADD", "Watch.lua", "    if seen[fs] == t then return end\n", ""),
        ("UADD", "Watch.lua", "    if pend[fs] ~= t then pend[fs] = t return end\n", ""),
    ]),
    "auc same English": ("auction.sale", [    # the same English again looked up, its font given back again
        ("UADD_Auctionator", "Texts.lua", "    if (p ~= nil or bare[fs]) and not U.originalShown then",
         "    if false then"),
    ]),
}


# Watch (10 s with /uadd missed on, a 150-text window and a lent popup, per second; 2026-12-10): UADD 714361 (the
# name net's step 623696), Watch.lua's own lines 20114; 3593 looks, 757 judged. Budgets x1.2.
BUDGET["watch"] = 860000
MORE[("watch", "own")] = 24200
# Plates (a fight's second of EllesmereUI enemy plates: 20 plates x 50 name writes, 40 plates swapped, 15 of 20 ours;
# 2026-12-10, run alone): UADD 361963, most of it the harness's own SetText (its box oracle on a Cyrillic text) run
# under Plates.lua's pcall, which the client does in C. Without the per-plate last text 495341; before the per-plate
# font verdict and the locale read once 392294. Budget x1.2.
BUDGET["plates"] = 435000
MUTANTS["plate last text"] = ("plates", [     # each write asks the names core again (no per-plate last English)
    ("UADD_EllesmereUI", "Plates.lua", "    if lastEn[fs] == name then", "    if false then"),
])
# Tipclear (the bag tooltip filled 5 times, a frame after each; 2026-12-11, run alone): UADD 643909; the guard's passes
# over 4 tooltips' lines (hooks that start in UADD/Guard.lua) 84084 -> 7350: a hooked line with no pinned file leaves
# at the first look, before U.Locked (in the owner's minute 5.22M -> 0.43M steps). Budgets x1.2.
BUDGET["tipclear"] = 775000
MORE[("tipclear", "guard")] = 8800
MUTANTS["guard locked first"] = ("tipclear.guard", [   # U.Locked asked first again, for each line of each clear
    ("UADD", "Guard.lua", "local function Line(fs, kind)\n    if not hookedLine[fs] then\n",
     "local function Line(fs, kind)\n    if type(fs) ~= \"table\" or U.Locked(fs) or not fs.SetFont then return end\n"
     "    if not hookedLine[fs] then\n"),
])
# Frames' "first" (ns.On, SPF's new-text handlers): its budget and its two mutants, tools/load_bench_first.py.
load_bench_first.add(MORE, MUTANTS, HAVE_LUPA)


# The module scenario measures the first walked text that shows Ukrainian, else any module's hooked text, so its
# subject is whatever the game folder has installed (lesson 84 again, 2026-12-12): Attune's hook until Forever UwU
# was installed, then the core walker's. Each subject has its own budget (x1.2); a new subject fails until it has one.
# The walker on Forever UwU's text, 2026-12-12: 1354017 (UADD/Walk.lua 746074, Font.lua 231182, Glue.lua 112014).
MODULE_BY = {"@AddOns/UADD_Attune/Texts.lua": BUDGET["module"], "@AddOns/UADD/Walk.lua": 1473000}

# Frames: each module with a new-frame or new-text handler adds its share there, so both frames budgets are for AT
# modules and grow by a share per more one (lesson 84 again, 2026-12-22). On adf4f7a (47 modules, P_FRAMES 10): frames
# 317871, first 48249 (exact 318257, 48200; 2026-12-12, 38 modules: 320117, no creep); budgets kept (x1.12, x1.08).
# One module's handlers registered twice (a fake extra module) cost frames +6264 .. +12753 (LayerSwap 7605, Details
# 6831, TellMeWhen 12159, DBM 12753), first +0 .. +1566: a share is 8000 and 2000. A dearer one has only the slack.
AT = 47
PER_MODULE = {("frames", ""): 8000, ("frames", "first"): 2000, ("keyjudge", "judge"): 6000}
# test_one_more_module_fits's fake extra module: LayerSwap's handlers twice on both fan-outs of UADD/Widgets.lua.
FAKE_MOD = "UADD_LayerSwap"
FAKE_LINE = '    if debug.getinfo(fn, "S").source:find("^@AddOns/' + FAKE_MOD + '/") then {} end\n'
FAKE_MODULE = [
    ("UADD", "Widgets.lua", "    onFrame[#onFrame + 1] = fn\n",
     "    onFrame[#onFrame + 1] = fn\n" + FAKE_LINE.format("onFrame[#onFrame + 1] = fn")),
    ("UADD", "Widgets.lua", "    onFont[#onFont + 1] = fn\n",
     "    onFont[#onFont + 1] = fn\n" + FAKE_LINE.format("onFont[#onFont + 1] = fn")),
]


def scaled(results, n, more, b):
    """Budget b of results[n] (more: one of its other counts, else ""), with a share per module over AT."""
    per = PER_MODULE.get((n, more))
    return b + per * (results[n]["n"] - AT) if per else b


def budget(results, n):
    return MODULE_BY.get(results[n].get("src"), 0) if n == "module" else scaled(results, n, "", BUDGET[n])


def value(results, key):
    """A scenario's UADD steps ("auction") or one of its other counts ("auction.shows"), and its budget."""
    n, _, more = key.partition(".")
    return ((results[n][more], scaled(results, n, more, MORE[(n, more)])) if more
            else (results[n]["uadd"], budget(results, n)))


def over(results):
    """The scenarios (and their other counts) over budget, as strings."""
    out = [f"{n}: {r['uadd']} UADD steps, budget {budget(results, n)} ({r.get('src', '')})"
           for n, r in sorted(results.items()) if r["uadd"] > budget(results, n)]
    out += [f"{n}.{k}: {results[n][k]}, budget {scaled(results, n, k, b)}" for (n, k), b in sorted(MORE.items())
            if n in results and results[n][k] > scaled(results, n, k, b)]
    return out


@unittest.skipUnless(HAVE_LUPA, "needs lupa")
class LoadBench(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        import load_bench
        cls.lb = load_bench
        cls.bench = load_bench.Bench()
        cls.results = dict(cls.bench.run())

    def test_every_scenario_ran(self):
        b = self.bench
        self.assertEqual(sorted(self.results), sorted(self.lb.SCENARIOS), "\n".join(b.notes))
        self.assertEqual(sorted(BUDGET), sorted(self.lb.SCENARIOS))
        self.assertGreaterEqual(len(b.mods), 30, "the bench loads the modules")
        self.assertIn(f"idle: {self.lb.LIVE} of {self.lb.LIVE} live texts watched by the box guard", b.notes)

    def test_under_budget(self):
        # The over-budget lines again at the end: the push hook shows only the log's last lines (tail -n 40), and
        # the list printed above the long table was cut off there (2026-12-22).
        bad = over(self.results)
        self.assertEqual(bad, [], "\n" + self.bench.table(5) + "\n" + "\n".join(self.bench.notes)
                         + "\nOVER BUDGET:\n" + "\n".join(bad))

    def test_watch_reads_the_lent_popup(self):
        self.assertTrue(self.results["watch"]["popup"], "the net did not read the module's popup (a lent root)")

    def test_walk_finishes(self):
        done, want = self.bench.walk_done          # spread over frames, the walk still gives every word of ours
        self.assertGreater(want, 0)
        self.assertEqual(done, want)

    def test_sampler_not_in_step(self):
        # Many alike calls in a row: a short UADD function, then other work. A fixed gap can fall in step with
        # them and bill the function 0 or all of the samples (frames.first: 1960 or 9751, lesson 84 again,
        # 2026-12-12). Its sampled share must stay near its exact share (P = 1) for each length of the other work.
        lua = self.bench.c.lua
        ours = lua.execute('return loadstring("local s = 0 for i = 1, 3 do s = s + i end return s", '
                           '"@AddOns/UADD/StepProbe.lua")')
        run = lua.eval("function(f, pad) return function() for _ = 1, 4000 do f() "
                       "for _ = 1, pad do local _ = _ end end end end")
        LB, P0 = self.bench.LB, self.bench.LB.P

        def off_share():
            bad = []
            for pad in range(0, 16):
                fn = run(ours, pad)
                LB.P = 1
                s, o = LB.count(fn)[:2]
                exact = o / s
                LB.P = P0
                s, o = LB.count(fn)[:2]
                if abs(o / s - exact) > 0.25 * exact:
                    bad.append(f"pad {pad}: sampled {o / s:.3f}, exact {exact:.3f}")
            return bad
        try:
            self.assertEqual(off_share(), [], "the sampler falls in step with alike calls")
            LB.FIXED = True             # the mutant: a fixed gap, as before; this probe must catch it
            self.assertNotEqual(off_share(), [], "a fixed gap passed: the probe proves nothing")
        finally:
            LB.P, LB.FIXED = P0, None

    def test_one_more_module_fits(self):
        # A module of normal cost adds no more than the share it brings to the frames budgets (PER_MODULE); the
        # doubled fan-out (mutant "fan-out twice": every module's handlers twice) still breaks the budget. Every step is
        # counted here, not a sample: LayerSwap's "first" is exactly its share (200 frames of 10 steps), and the same
        # code sampled gave 1341 .. 2826 by the seed alone (2026-12-28), so any change of the harness could fail it.
        def frames(cuts=()):
            b = self.lb.Bench(cuts=cuts)
            with unittest.mock.patch.object(self.lb, "P_FRAMES", 1):
                b.run(only=["frames"])
            return b.cuts_made, b.results["frames"]
        _, base = frames()
        made, fake = frames(FAKE_MODULE)
        self.assertEqual(made, len(FAKE_MODULE), "a cut's text is gone: move the fake module with the code")
        self.assertGreater(fake["uadd"] - base["uadd"], PER_MODULE[("frames", "")] // 2,
                           f"{FAKE_MOD} twice added next to nothing: the check proves nothing")
        for more in ("", "first"):
            got = fake[more or "uadd"] - base[more or "uadd"]
            with self.subTest(count="frames" + (more and "." + more)):
                self.assertLessEqual(got, PER_MODULE[("frames", more)], f"{FAKE_MOD} again is over a module's share")

    def test_mutants_break_the_budget(self):
        for name, (scenario, cuts) in MUTANTS.items():
            with self.subTest(mutant=name):
                b = None      # the last mutant's game goes before the next loads (docs/TEST-MEMORY.md)
                b = self.lb.Bench(cuts=cuts)
                self.assertEqual(b.cuts_made, len(cuts), "a cut's text is gone: move the mutant with the code")
                got, budget = value(b.run(only=[scenario.partition(".")[0]]), scenario)
                self.assertGreater(got, budget, f"mutant {name}: {scenario} {got}")


if __name__ == "__main__":
    unittest.main()
