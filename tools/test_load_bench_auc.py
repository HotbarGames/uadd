"""What UADD_Auctionator costs in a minute of play stays under its budget (docs/LESSONS11.md lesson 84,
docs/LESSONS12.md lesson 87).

tools/harness/load_bench_auc.py runs the whole bench of load_bench.py (every module, the core, the stand-ins), lets
the core's one-time jobs end (UADD/Glyphs.lua), then counts UADD_Auctionator's own Lua VM steps per minute on three
paths: the auction house closed (a bag item's tooltip refilled 60 times, 120 other tooltips, a minute of frames),
browsing (load_bench.py's busy `auction` second x60) and a Classic shopping list scrolled (20 rows of 5 columns,
price, item, owned, top and count, refilled 10 times a second, x60). Steps, not ms: the same on any PC.

Measured 2026-12-11, before -> after the list cells' cheap exit (Texts.lua `bare`, Nope; a kept "no" costs a lookup or
two, not a whole Apply): list 25.06M -> 16.19M steps (per SetText: a number 279 -> 139, an item 225 -> 144, an empty
cell 196 -> 98); texts and fonts set unchanged. Browse 22.1M -> 22.5M (noise: its cells are translated ones).
Closed minute 952756. Budgets: about x1.2.

Measured 2026-12-11, the owner's idle minute (auction house and bags closed; `hover`: a bag item's tooltip refilled 5
times a second with Auctionator's price lines, chat, prints, bag events): before -> after the tooltip's cheap exits
(Tooltip.lua: the left text first, a memo of it; Clear only after our Put; Screen.Inside kept per owner): other
tooltips 113k -> 50k steps, closed 948k -> 881k, hover 4.19M -> 4.14M (what is left there is real work: the price lines'
font on each refill, AceFont Set 440k and Stop 220k of the item path's 831k). Budget `tips` x1.1 so each exit's mutant
breaks it (no fonts flag 58k, no owner memo 71k, no left-text test 86k).

Mutants (cut as the file loads, the file on disk unchanged): `auc list exit`, the cheap exit in Texts.lua's OnText cut
out, must break the list budget; `auc tip *`, each tooltip exit cut out, the tips budget.
NetBilling: the name net's first timer is made in UADD's name, not the first module's (UADD/PerfPath.lua).

Needs lupa and the installed addons whose flows read their libraries (read at test time, never kept here).
python3 -m unittest tools.test_load_bench_auc
"""
import os
import sys
import unittest

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.path.insert(0, os.path.join(HERE, "harness"))

try:
    import lupa.lua51  # noqa: F401
    HAVE_LUPA = True
except ImportError:
    HAVE_LUPA = False

MOD = "UADD_Auctionator"
# minute (load_bench_auc.MINUTES): UADD_Auctionator steps a minute, at most.
BUDGET = {"closed": 1060000, "tips": 55000, "hover": 5000000, "browse": 27000000, "list": 19450000}
TIP = (MOD, "Tooltip.lua")
MUTANTS = {
    "auc tip maybe": ("tips", [      # every other addon's double line read back and keyed again
        TIP + ("    if a and not Maybe(a) then return end", "    if false then return end"),
    ]),
    "auc tip fonts": ("tips", [      # every clear of every tooltip gives back fonts it never had
        TIP + ("    if not t or not t.fonts then return end", "    if not t then return end"),
    ]),
    "auc tip inside": ("tips", [     # every Show of the game's tooltip walks its owner's parents again
        (MOD, "Screen.lua", "    if inside[f] ~= nil then return inside[f] end\n", ""),
    ]),
    "auc list exit": ("list", [      # every kept "no" of a scrolled list goes through a whole Apply again
        (MOD, "Texts.lua", "        if now ~= nil and bare[fs] and Nope(fs, now) then", "        if false then"),
    ]),
}


def over(bench):
    return [f"{m}: {bench.minute(m)} {MOD} steps, budget {b}" for m, b in sorted(BUDGET.items())
            if bench.minute(m) > b]


@unittest.skipUnless(HAVE_LUPA, "needs lupa")
class AucBench(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        import load_bench_auc
        cls.M = load_bench_auc
        cls.bench = load_bench_auc.AucBench()
        cls.results = cls.bench.run()

    def test_paths_ran(self):
        self.assertTrue(self.bench.ready, "the Auctionator stand-in is not loaded")
        self.assertEqual(sorted(self.results), sorted(self.M.PATHS), "\n".join(self.bench.b.notes))
        self.assertGreater(self.results["list"]["mod"], 0, "the list path counted nothing")

    def test_under_budget(self):
        self.assertEqual(over(self.bench), [], "\n" + self.bench.table())

    def test_mutants_break_the_budget(self):
        for name, (minute, cuts) in MUTANTS.items():
            with self.subTest(mutant=name):
                b = None      # the last mutant's game goes before the next loads (docs/TEST-MEMORY.md)
                b = self.M.AucBench(cuts=cuts)
                self.assertEqual(b.b.cuts_made, len(cuts), "a cut's text is gone: move the mutant with the code")
                b.run(only=list(self.M.MINUTES[minute]))
                self.assertGreater(b.minute(minute), BUDGET[minute], f"mutant {name}: {minute} {b.minute(minute)}")


WATCH_NET = r"""
local after = C_Timer.After
NET_FIRST = nil            -- the first name net timer: who made it ("UADD", or the module file on the stack)
C_Timer.After = function(s, fn, ...)
    if NET_FIRST == nil and type(fn) == "function" and debug.getinfo(fn, "S").source:find("/NameNet.lua", 1, true) then
        NET_FIRST = "UADD"
        for lvl = 2, 80 do
            local i = debug.getinfo(lvl, "S")
            if not i then break end
            if i.source:find("@AddOns/UADD_", 1, true) then NET_FIRST = i.source break end
        end
    end
    return after(s, fn, ...)
end
"""
NET_CUT = [("UADD", "PerfPath.lua", "        N.Sync = function() asked = true end\n", "")]


@unittest.skipUnless(HAVE_LUPA, "needs lupa")
class NetBilling(unittest.TestCase):
    """The name net's timer chain is UADD's, not the first module's (UADD/PerfPath.lua; lesson 86): the game bills a
    C_Timer chain to the addon whose code made its first timer. In the owner's game (2026-12-11, recorder on) it
    showed as UADD_Auctionator's whole idle row: name net 478.2 ms over 159 s = 0.0705 ms a frame, the row 0.0699 ms
    a frame; peaks 35.4 and 35.43 ms. Mutant: the wrapper's line cut, the module's ADDON_LOADED makes the timer."""

    def first_net_timer(self, cuts=()):
        import load_bench
        import session
        from loader import Addon, Client
        here = os.path.join(HERE, "harness")
        addons = [Addon("UADD", os.path.join(session.REPO, "UADD"), session.FLAVOR),
                  Addon("Auctionator", os.path.join(here, "auctionator"), session.FLAVOR),
                  Addon(MOD, os.path.join(session.REPO, MOD), session.FLAVOR)]
        c = Client(addons, {"UADD": "UADD_DB = { missed = { on = true } }"})
        made = load_bench._cut(c, list(cuts))
        c.lua.execute(WATCH_NET)
        c.start()
        c.H.pump(120)
        self.assertEqual(made(), len(cuts), "a cut's text is gone: move the mutant with the code")
        return c.lua.globals().NET_FIRST

    def test_net_is_uadds(self):
        self.assertEqual(self.first_net_timer(), "UADD")
        self.assertIn(MOD, str(self.first_net_timer(NET_CUT)), "mutant: the module made the net's first timer")


if __name__ == "__main__":
    unittest.main()
