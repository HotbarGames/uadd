"""The passive watch (UADD/Watch.lua) in the name net's Lua world (tools/name_net_world.py): the real WalkFrames.lua,
Missed.lua, MissedText.lua, NameNet.lua, NameNetText.lua and Watch.lua, a made-up module window (no addon's text).
While "/uadd missed on" it notes what a player would see as broken: a box, English we have words for, a Ukrainian
text cut where its English is not, a half line. Mutants cut each rule and want a test to fail.

  python3 -m unittest tools.test_watch
"""
import sys
import unittest
from pathlib import Path

TOOLS = Path(__file__).resolve().parent
sys.path.insert(0, str(TOOLS))
import name_net_world as nw  # noqa: E402

WATCH = (nw.CORE / "Watch.lua").read_text(encoding="utf-8")

# Game parts Watch.lua asks for: the version, the box judge (a stub: the text's own `boxed` mark), the original-text
# key's listeners (KEY(show) tells them, as Original.lua's Run; the module puts its English in and back).
PRE = r'''
local U = UADD
U.version = "9.9"
function U.BoxChars(fs, t, mod) BOXASKS = (BOXASKS or 0) + 1 if fs.boxed then return 1 end return 0 end
LISTEN = {}
function U.OnOriginal(fn) LISTEN[#LISTEN + 1] = fn end
SWAP = {}
function KEY(show)
    for _, fs in ipairs(SWAP) do fs.text = show and fs.en or fs.uk end
    U.originalShown = show
    for _, fn in ipairs(LISTEN) do fn(show) end
end
'''

# The module "wm": a window of made-up texts, one of each kind, and its spec's test (the words it has).
SCREEN = r'''
local U = UADD
TEXTS = { "Сумка повна", "Sort bags", "Keep me", "Сортувати сумки", "Довга назва", "Продати junk предмети",
          "Хитка тканина", "Sort later" }
Frame("WatchRoot", TEXTS)
local R = WatchRoot.regions
R[1].boxed = true
for i = 4, 5 do                         -- drawn cut while Ukrainian; the English: not cut (4), cut too (5)
    local fs = R[i]
    fs.uk, fs.en, fs.enCut = fs.text, i == 4 and "Sort bags by type" or "Long name of it", i == 5
    SWAP[#SWAP + 1] = fs
    function fs:IsTruncated() if self.text == self.en then return self.enCut end return true end
end
do                                       -- English on the first look only: the module translates it a frame later
    local fs, get = R[8], R[8].GetText
    fs.GetText = function(self) local t = get(self) if t == "Sort later" then self.text = "Сортувати пізніше" end return t end
end
local WORDS = { ["Sort bags"] = true, ["Keep me"] = true, ["Sort bags by type"] = true, ["Sort later"] = true }
U.MissedModule("wm", { addon = "WatchAddon", roots = { "WatchRoot" },
    test = function(t) if t == "Throw" then error("odd test") end return WORDS[t] end,
    keep = function(t) return t == "Keep me" end })
'''


def game(watch=None, over=None, on=True, pre=""):
    L = nw.world(on=on, over=over, screen=False, pre=PRE + pre)
    L.execute(watch if watch is not None else WATCH)
    L.execute(SCREEN)
    return L


def notes(L):
    """{(kind, text)} from the saved record."""
    w = L.eval("UADD_DB.health and UADD_DB.health.watch")
    if w is None or w.list is None:
        return set()
    return {(e.kind, e.text) for e in w.list.values()}


def play(L):
    """Two passes and more, then the key held (its English read 0.5 s later) and let go, two passes again."""
    # held: the net waits (NameNet.lua Step); a text handed in then anyway (a direct caller) is not judged either
    L.execute("RUN(120) KEY(true) RUN(300) local fs = FS('Sort later')"
              " for _ = 1, 2 do UADD.NameNet.Watch('wm', fs, 'Sort later') end KEY(false) RUN(120)")
    return notes(L)


L_HALF = 10       # UADD.Watch.HALF

WANT = {("box", "Сумка повна"), ("english", "Sort bags"), ("cut", "Сортувати сумки"),
        ("half", "Продати junk предмети")}


def problems(watch=None, over=None):
    L = game(watch, over)
    got, out = play(L), []
    for n in sorted(WANT - got):
        out.append("not noted: %s %s" % n)
    for n in sorted(got - WANT):
        out.append("noted, but must not be: %s %s" % n)
    g = L.globals()
    if g.STATS.errors or g.UADD.Watch.State()[0] or g.UADD.NameNet.State()[1]:
        out.append("turned off: %s %s" % (g.STATS.err, g.UADD.Watch.State()[1]))
    return out


def cut(src, old, new=""):
    assert src.count(old) == 1, old
    return src.replace(old, new)


NNT = nw.SOURCES["NameNetText.lua"]
MUTANTS = {
    # the net's look hook gone: nothing is judged
    "hook": (None, {"NameNetText.lua": cut(NNT, "if N.Watch then N.Watch(key, fs, t) end")}),
    # judged on the first look: a text the module translates a frame later is noted English
    "second look": (cut(WATCH, "if pend[fs] ~= t then pend[fs] = t return end"), None),
    # the English cut too is noted: the addon's own size blamed on us
    "English cut too": (cut(WATCH, "if okT and cut == false then", "if okT then"), None),
    # judged while the key is held: its English on purpose noted
    "held": (cut(WATCH, "if U.originalShown then return end"), None),
    # the keep texts noted
    "keep": (cut(WATCH, "if okK and kept then v = false end"), None),
}


class Watch(unittest.TestCase):
    def test_notes(self):
        self.assertEqual(problems(), [])

    def test_one_judge_per_text(self):
        L = game()
        play(L)
        L.execute("RUN(200)")
        w = L.eval("UADD_DB.health.watch")
        self.assertTrue(all(e.n == 1 for e in w.list.values()), "a text noted again with no change")
        self.assertGreater(w.looks, 0)
        self.assertEqual(w.v, "9.9")

    def test_off_records_nothing(self):
        L = game(on=False)
        L.execute("RUN(120) local fs = WatchRoot.regions[2] for _ = 1, 3 do UADD.NameNet.Watch('wm', fs, 'Sort bags') end")
        self.assertIsNone(L.eval("UADD_DB.health and UADD_DB.health.watch"))
        self.assertEqual(L.eval("BOXASKS"), None)

    def test_cap(self):
        L = game()
        # one place, one entry (kind, module, path): 150 named frames are 150 places
        L.execute("local k = {} for i = 1, 150 do k[i] = Frame('Many' .. i, { 'Сумка ' .. i }) k[i].regions[1].boxed = true end"
                  " Frame('ManyRoot', {}, k)"
                  " UADD.MissedModule('many', { addon = 'ManyAddon', roots = { 'ManyRoot' } }) RUN(400)")
        w = L.eval("UADD_DB.health.watch")
        self.assertEqual(w.n - (w.halves or 0), L.eval("UADD.Watch.MAX"))     # halves have their own cap
        self.assertGreater(w.more, 0)

    def test_new_version_starts_again(self):
        L = game()
        play(L)
        L.execute("UADD.version = '10.0' UADD.NameNet.Reset() RUN(200)")
        w = L.eval("UADD_DB.health.watch")
        self.assertEqual(w.v, "10.0")
        self.assertIn(("box", "Сумка повна"), notes(L))

    def test_chaos(self):
        """Odd objects and a throwing test: never the net off, never the game's error handler; 5 own errors turn only
        the watch off, quietly but reported once."""
        L = game()
        L.execute(r'''
            local function Throw() error("stack overflow", 0) end
            local f = Frame("OddWatch", { "Throw", "Сумка дивна", "Сумка ще", "Sort bags", "" })
            local R = f.regions
            R[2].GetFont, R[2].IsTruncated, R[2].boxed = Throw, Throw, true
            R[3].IsTruncated = function() return "yes" end
            R[4].text = { "a table" }
            UADD.MissedModule("odd", { addon = "OddAddon", roots = { "OddWatch" }, test = function() error("x") end })
        ''')
        got = play(L)
        self.assertIn(("box", "Сумка дивна"), got)
        g = L.globals()
        self.assertFalse(g.UADD.NameNet.State()[1], "the net turned off")
        self.assertFalse(g.STATS.errors, g.STATS.err)
        # its own errors: BoxChars throws for every text (a stub; the real one never throws)
        L.execute("UADD.BoxChars = function() error('judge broke') end UADD.NameNet.Reset()"
                  " local f = Frame('Many2', { 'Сума 1', 'Сума 2', 'Сума 3', 'Сума 4', 'Сума 5', 'Сума 6', 'Сума 7' })"
                  " UADD.MissedModule('m2', { addon = 'M2', roots = { 'Many2' } }) RUN(300)")
        off, why = g.UADD.Watch.State()
        self.assertTrue(off)
        self.assertIn("judge broke", why)
        self.assertEqual(g.STATS.errors, 1, "reported once")
        self.assertFalse(g.UADD.NameNet.State()[1], "only the watch turns off, not the net")

    @staticmethod
    def halves_then_boxes(watch=None):
        """80 half lines noted first, then 5 boxes: how many boxes are kept, and how many halves."""
        L = game(watch)
        L.execute("local k = {} for i = 1, 80 do k[i] = Frame('Half' .. i, { 'Продати junk ' .. i }) end"
                  " Frame('HalfRoot', {}, k)"
                  " UADD.MissedModule('half', { addon = 'HalfAddon', roots = { 'HalfRoot' } }) RUN(400)"
                  " local b = {} for i = 1, 5 do b[i] = Frame('Bx' .. i, { 'Сумка б' .. i }) b[i].regions[1].boxed = true end"
                  " Frame('BxRoot', {}, b)"
                  " UADD.MissedModule('bx', { addon = 'BxAddon', roots = { 'BxRoot' } }) RUN(400)")
        w = L.eval("UADD_DB.health.watch")
        boxes = sum(1 for e in w.list.values() if e.kind == "box" and e.mod == "bx")
        halves = sum(1 for e in w.list.values() if e.kind == "half")
        return boxes, halves, w

    def test_half_own_cap(self):
        """Half lines (report only) have their own small cap: they never take the room of a box."""
        boxes, halves, w = self.halves_then_boxes()
        self.assertEqual(boxes, 5)
        self.assertEqual(halves, L_HALF)
        self.assertEqual(w.halves, L_HALF)
        self.assertGreater(w.more, 0)
        # mutant: one cap for all kinds (the review's find): the halves fill it, the boxes are lost
        shared = cut(WATCH, "if (half and halves >= W.HALF) or (not half and (tonumber(w.n) or 0) - halves >= W.MAX) then",
                     "if (tonumber(w.n) or 0) >= W.MAX then")
        self.assertLess(self.halves_then_boxes(shared)[0], 5, "mutant shared cap: no test failed")

    @staticmethod
    def cleared(watch=None):
        L = game(watch)
        play(L)
        assert L.eval("UADD_DB.health.watch") is not None
        L.execute("UADD.MissedCommand('clear other')")
        kept = L.eval("UADD_DB.health.watch") is not None and len(notes(L)) == len(WANT)
        L.execute("UADD.MissedCommand('clear')")
        return kept, L.eval("UADD_DB.health.watch")

    def test_clear(self):
        """`/uadd missed clear` wipes the watch's record too; `clear <module>` only that module's entries."""
        kept, w = self.cleared()
        self.assertTrue(kept, "clear of another module took this one's entries")
        self.assertIsNone(w)
        mutant = cut(WATCH, 'if which == nil or which == "" then db.health.watch = nil return end',
                     'if which == nil or which == "" then return end')
        self.assertIsNotNone(self.cleared(mutant)[1], "mutant clear: no test failed")

    def test_mutants(self):
        for name, (watch, over) in MUTANTS.items():
            with self.subTest(mutant=name):
                self.assertTrue(problems(watch, over), "mutant %s: no test failed" % name)


if __name__ == "__main__":
    unittest.main()
