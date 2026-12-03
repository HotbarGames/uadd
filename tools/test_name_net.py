"""The name net (UADD/NameNet.lua, NameNetText.lua) and the game bucket (UADD/Missed.lua, MissedText.lua) in Lua.

The real core files in a small Lua world with made-up names (tools/name_net_world.py; no addon's text).
Off: no timer, no read, nothing installed. On: a name in a plain cell, in a glued line ("2x A - B"), on a
button, in a tooltip line whose owner is in the window, in a half-Ukrainian line; roots from MissedModule's
`roots` (also a function giving frame names), from U.Walk and by the addon's folder name. Ukrainian lines, plain words, hidden frames and one UI
word known only to the Text route give nothing. Combat and instances defer; each step keeps its clock
budget. Lesson 73: an odd frame or text (a read that throws "stack overflow", a frame of 8000 children the client
cannot list, a field that throws) is skipped and the net goes on; a hook that calls the step again never nests a
step; an error outside one frame, or too many odd ones, turns only the net off. U.Missed keeps a name a route
knows (it used to drop it).
Mutants take each fix out (in memory) and want the check to fail. The last test prints the cost per FontString.
tools/missed.py's section and scan_addon's name sites: tools/test_name_net_tools.py.

python3 -m unittest tools.test_name_net
"""
import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from name_net_world import (LUA, SOURCES, budget_problems, combat_problems, found_problems,  # noqa: E402
                            game, odd_problems, reentry_problems, world)


def fn_roots_problems(over=None):
    """[problem] when a name under a root from a roots function (it returns frame names) is not noted."""
    L = world(over=over, screen=False)
    L.execute('Frame("FnRoot", { "Walk Gem" }) '
              'UADD.MissedModule("fn", { addon = "FnAddon", roots = function() return { "FnRoot" } end }) RUN(40)')
    return [] if "Walk Gem" in game(L, "fn") else ["a name under a roots function's frame name was not noted"]


class NameNet(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        if LUA is None:
            raise unittest.SkipTest("lupa (Lua 5.1) is not installed")

    def test_off_installs_nothing(self):
        L = world(on=False)
        L.execute("RUN(20)")
        g = L.globals()
        self.assertEqual(g.PENDING(), 0)               # no timer
        self.assertEqual(g.STATS.gets, 0)              # no text read
        self.assertEqual(g.STATS.frames, 0)            # no frame made
        self.assertEqual(g.WALK_RESULT.walked, "walked")   # U.Walk works as before
        self.assertFalse(g.UADD.NameNet.State()[0])
        L.execute("UADD.MissedCommand('off') RUN(5)")
        self.assertEqual((g.PENDING(), g.STATS.gets), (0, 0))

    def test_on_finds(self):
        self.assertEqual(found_problems(), [])
        L = world()
        L.execute("RUN(40) GameTooltip.shown = true RUN(10)")
        got = game(L)
        self.assertEqual(got["Wobbly Cloth"][:2], ("item", "FakeRoot.FontString"))
        self.assertEqual(got["Quux Vale"][0], "zone")
        self.assertEqual(got["Quux Vale"][2], "2x Shiny Gizmo - Quux Vale")     # the whole line kept
        self.assertEqual(got["Zork the Tall"][0], "npc")
        self.assertIn("FakeRoot.btn", got["Zork the Tall"][1])                 # the frame path, by parentKey
        self.assertEqual(got["The Wobbly Hunt"][0], "text")
        self.assertIn("GameTooltip", got["The Wobbly Hunt"][1])                # a tooltip line, with its owner
        self.assertIn("FakeRoot.btn", got["The Wobbly Hunt"][1])

    def test_on_toggle(self):
        L = world()
        L.execute("UADD.MissedCommand('off') RUN(5)")
        self.assertEqual(L.globals().PENDING(), 0)     # off: the timer stops
        L.execute("UADD.MissedCommand('on') RUN(40)")
        self.assertIn("Wobbly Cloth", game(L))

    def test_wait_asks_again(self):
        L = world()
        L.execute("WAIT = true RUN(40)")
        self.assertEqual(game(L), {})
        L.execute("WAIT = false RUN(40)")
        self.assertIn("Wobbly Cloth", game(L))         # a "wait" was not kept as "no name"

    def test_once_a_session(self):
        L = world()
        L.execute("RUN(40)")
        asks = L.globals().STATS.asks
        L.execute("RUN(200)")
        self.assertEqual(L.globals().STATS.asks, asks)  # the same texts: no new asks

    def test_combat(self):
        self.assertEqual(combat_problems(), [])

    def test_budget(self):
        self.assertEqual(budget_problems(), [])

    def test_odd_text_is_skipped(self):
        L = world()
        L.execute("FakeRoot.regions[1].boom = true RUN(40)")
        g = L.globals()
        running, broken = g.UADD.NameNet.State()[:2]
        self.assertEqual((running, broken, g.STATS.errors, g.PENDING()), (True, False, 0, 1))
        self.assertEqual(g.UADD.NameNet.stats.odd, 1)
        got = game(L)
        self.assertNotIn("Wobbly Cloth", got)          # its read threw: unread
        self.assertIn("Quux Vale", got)                # its neighbours: read

    def test_odd_frames(self):
        """Lesson 73: odd frames and texts beside plain ones; the client-like list limit."""
        self.assertEqual(odd_problems(), [])

    def test_reentry(self):
        """Lesson 73 chaos: a hook that calls the net's step again from inside a step."""
        self.assertEqual(reentry_problems(), [])

    def test_error_turns_only_the_net_off(self):
        for setup in ("UADD.MissedSpecs = function() error('odd specs') end",   # an error outside one frame
                      "UADD.NameNet.MAX_ODD = 2 for i = 1, 3 do FakeRoot.regions[i].boom = true end"):  # too many odd
            L = world()
            L.execute(setup + " RUN(40)")
            g = L.globals()
            running, broken = g.UADD.NameNet.State()[:2]
            self.assertTrue(broken)
            self.assertFalse(running)
            self.assertEqual(g.STATS.errors, 1)
            self.assertIn("UADD NameNet: ", g.STATS.err)
            self.assertEqual(g.PENDING(), 0)
            self.assertTrue(g.UADD.MissedOn())
            L.execute("UADD.Missed('fake', 'Sort the rows now')")      # the modules' miss path goes on
            texts = g.UADD_DB.missed.mods.fake.texts
            self.assertEqual([e.t for e in texts.values()], ["Sort the rows now"])

    def test_missed_keeps_known_names(self):
        L = world(screen=False)
        L.execute("UADD.MissedModule('m', { addon = 'M' }) "
                  "UADD.Missed('m', 'Wobbly Cloth') UADD.Missed('m', 'Gizmo Unknown') UADD.Missed('m', 'Close')")
        self.assertEqual(game(L, "m"), {"Wobbly Cloth": ("item", None, None)})
        names = L.globals().UADD_DB.missed.mods.m.names
        self.assertEqual(sorted(e.t for e in names.values()), ["Close", "Gizmo Unknown"])

    def test_function_roots(self):
        """MissedModule's roots as a function that returns global frame NAMES (as modules give U.Walk)."""
        self.assertEqual(fn_roots_problems(), [])

    def test_parts(self):
        L = world(screen=False)
        parts = L.eval("function(t) return table.concat(UADD.NameNet.Parts(t), '|') end")
        self.assertEqual(parts("2x Shiny Gizmo - Quux Vale"), "Shiny Gizmo - Quux Vale|Shiny Gizmo|Quux Vale")
        self.assertEqual(parts("Loot: Wobbly Cloth x20"), "Loot: Wobbly Cloth|Loot|Wobbly Cloth")
        self.assertEqual(parts("[Wobbly Cloth], [Shiny Gizmo]"), "Wobbly Cloth|Shiny Gizmo")
        self.assertEqual(parts("0/6 Zork the Tall slain"), "Zork the Tall slain")

    def test_saved_stays_readable(self):
        """The game bucket is one more field: the old fields keep their shape."""
        L = world()
        L.execute("RUN(40)")
        mod = L.globals().UADD_DB.missed.mods.fake
        for field in ("texts", "names", "game"):
            self.assertEqual(L.eval("type")(mod[field]), "table")

    # ── Mutants: each fix taken out must fail its check ──
    def mutant(self, old, new, src="NameNet.lua"):
        """{src: its source with `old` taken out}, for world(over=...)."""
        text = SOURCES[src]
        self.assertIn(old, text)
        return {src: text.replace(old, new, 1)}

    def test_mutants(self):
        net = self.mutant("if InCombatLockdown and InCombatLockdown() then return N.WAIT end", "")
        self.assertNotEqual(combat_problems(net), [])
        net = self.mutant("while qn > 0 and debugprofilestop() < stop do", "while qn > 0 do")
        self.assertNotEqual(budget_problems(net), [])
        net = self.mutant('local JOIN = { "\\n", " - "', 'local JOIN = { "\\n", " -- "', "NameNetText.lua")
        self.assertIn("not noted: Quux Vale", found_problems(net))
        net = self.mutant("    Tip()\n", "\n")
        self.assertIn("not noted: The Wobbly Hunt", found_problems(net))
        net = self.mutant("if f.AddLine or F.Kind(f) == \"EditBox\" then return end", "")
        gate = "F.Forbidden(f) or not Visible(f) or F.Protected(f) then return end"
        self.assertIn(gate, net["NameNet.lua"])
        net["NameNet.lua"] = net["NameNet.lua"].replace(gate, "F.Forbidden(f) or F.Protected(f) then return end", 1)
        self.assertIn("noted, but must not be: Hidden Thing", found_problems(net))
        net = self.mutant("if type(spec) == \"table\" and type(spec.key) == \"string\" then walks[spec.key] = spec end",
                          "")
        self.assertIn("a root given to U.Walk was not read", found_problems(net))
        net = self.mutant('if type(f) == "string" then f = rawget(_G, f) end', "")
        self.assertNotEqual(fn_roots_problems(net), [])
        old = self.mutant("if kind then return GameEntry(key, spec, plain, { k = kind, p = PathOf(fs) }) end",
                          "if kind then return false end", "Missed.lua")
        L = world(screen=False, over=old)
        L.execute("UADD.MissedModule('m', { addon = 'M' }) UADD.Missed('m', 'Wobbly Cloth')")
        self.assertEqual(game(L, "m"), {})             # the old drop: the check above would fail

    def test_mutants_odd(self):
        """Lesson 73: each guard cut must fail its check (odd_problems, reentry_problems)."""
        cuts = (
            ('if type(n) == "number" and n > N.MAX_KIDS then return nil end', "", "asked the client"),
            ("local ok, list = pcall(ListOf, f, count, read)", "local ok, list = true, ListOf(f, count, read)",
             "not noted beside an odd frame: Bork the Small"),
            ("local ok, err = pcall(Region, key, r)", "local ok, err = true, Region(key, r)",
             "not noted beside an odd frame: Zork the Tall"),
            ("local ok, err = pcall(Visit, f, key, d)", "local ok, err = true, Visit(f, key, d)",
             "an odd frame turned the net off"),
            ("local ok, key, owner, n = pcall(TipHead, tip)", "local ok, key, owner, n = true, TipHead(tip)",
             "an odd frame turned the net off"),
        )
        for old, new, want in cuts:
            got = odd_problems(self.mutant(old, new))
            self.assertTrue(any(p.startswith(want) for p in got), (old, got))
        got = reentry_problems(self.mutant("if busy then return end", ""))
        self.assertTrue(any(p.startswith("a step ran inside a step") for p in got), got)

    def test_cost(self):
        """Prints the cost per FontString: a new text (split and asked) and one unchanged since the last pass."""
        L = world(screen=False)
        L.execute(r'''
            debugprofilestop = function() return os.clock() * 1000 end
            UADD.NameNet.BUDGET_MS = 1e9
            local kids = {}
            for i = 1, 2000 do kids[i] = Frame(nil, { "Wobbly Cloth - Row " .. i .. " of Quux" }) end
            Frame("CostRoot", {}, kids)
            UADD.MissedModule("cost", { addon = "CostAddon", roots = { "CostRoot" } })
            local n = 0
            debug.sethook(function() n = n + 1 end, "", 100)
            local t0 = os.clock()
            RUN(1)
            FIRST, FIRSTVM = os.clock() - t0, n * 100
            n = 0
            t0 = os.clock()
            NOW = NOW + 5 RUN(1)
            AGAIN, AGAINVM = os.clock() - t0, n * 100
            debug.sethook()
        ''')
        g = L.globals()
        first, again = g.FIRST / 2000 * 1e6, g.AGAIN / 2000 * 1e6
        print("\nname net cost per FontString: new text %.1f us (%d VM), unchanged %.1f us (%d VM)" % (
            first, g.FIRSTVM // 2000, again, g.AGAINVM // 2000))
        self.assertLess(again, first)


if __name__ == "__main__":
    unittest.main()
