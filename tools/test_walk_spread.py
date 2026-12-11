"""UADD/WalkJob.lua with Walk.lua: a big window walked a slice a frame (the owner's 72 ms walk, 2026-12-10; lesson 84
again). The real files run in test_walk_shapes.py's small Lua world with made-up words: shown frames first, no slice
in combat, a frame that goes away mid-walk skipped, a walk asked for mid-walk run after it, off gives all English at
once, on gives known texts ours at once. Mutants take each piece out and want the test to fail."""
import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from test_walk_shapes import LUA, WALK_FILES, WALK_WORLD, caught, run  # noqa: E402

WALK_SPREAD = r'''
local out = {}
local function want(c, msg) if not c then out[#out + 1] = msg end end
local U = UADD
ON = true
local function Panel(n, hidden)
    local kids, texts = {}, {}
    for i = 1, n do texts[i] = FS("Hello") kids[i] = Frame("Frame", { texts[i] }) end
    local p = Frame("Frame", {}, kids)
    p.hidden = hidden
    function p:IsShown() return not self.hidden end
    return p, texts
end
local function Count(list) local n = 0 for _, fs in ipairs(list) do if fs.text == "Привіт" then n = n + 1 end end return n end
local hid, htexts = Panel(300, true)
local vis, vtexts = Panel(300, false)
local goneText = FS("Hello")
local gone = Frame("Frame", { goneText })
BigRoot = Frame("Frame", {}, { hid, vis, gone }, "BigRoot")
local W = U.Walk({ key = "big", On = function() return ON end, roots = { "BigRoot" }, Lookup = Lookup, font = true,
    perFrame = 100 })
W.Install()
local first = Count(vtexts)
want(first > 0 and first < 300, "1 one frame walks a slice, not all: " .. first)
want(Count(htexts) == 0, "2 shown frames first: hidden ones done " .. Count(htexts))
function gone:IsForbidden() error("gone") end           -- the frame went away: every question throws
INCOMBAT = true
TICK()
want(Count(vtexts) == first, "3 no slice in combat: " .. Count(vtexts) .. " of " .. first)
INCOMBAT = false
if STATS.deferred then STATS.deferred() end
local late = FS("Hello")
vis.children[1].regions[2] = late                       -- a text added under a frame the walk has passed
W.Later()                                               -- asked for while the walk goes on
for _ = 1, 40 do TICK() end
want(Count(vtexts) == 300 and Count(htexts) == 300, "4 all done: " .. Count(vtexts) .. " " .. Count(htexts))
want(goneText.text == "Hello" and STATS.faults == 0, "5 the frame gone mid-walk skipped: " .. STATS.faults)
want(late.text == "Привіт", "6 the walk asked for mid-walk ran after it")
ON = false
W.Sync()
want(Count(vtexts) == 0 and Count(htexts) == 0, "7 off: all English at once")
ON = true
W.Sync()
want(Count(vtexts) == 300 and Count(htexts) == 300, "8 on: every known text ours at once: " .. Count(vtexts))
return out
'''


# The real-time cap (WalkJob.lua U.WalkMS): a stubbed clock jumps 50 ms at one text's lookup (a slow client frame);
# the slice stops within EVERY units, another walker's walk in that frame waits, and both finish on later frames with
# every text whole English or whole ours. Units are no limit here (perFrame 100000).
WALK_CLOCK = r'''
local out = {}
local function want(c, msg) if not c then out[#out + 1] = msg end end
local U = UADD
ON, CLOCK, NOW = true, 0, 0
function debugprofilestop() return CLOCK end
function GetTime() return NOW end
local looks = 0
local function Slow(en, fs) looks = looks + 1 if looks == 10 then CLOCK = CLOCK + 50 end return Lookup(en, fs) end
local all = {}
local function Panel(name, n)
    local kids, texts = {}, {}
    for i = 1, n do texts[i] = FS("Hello") all[#all + 1] = texts[i] kids[i] = Frame("Frame", { texts[i] }) end
    _G[name] = Frame("Frame", {}, kids, name)
    return _G[name], texts
end
local function Count(list) local n = 0 for _, fs in ipairs(list) do if fs.text == "Привіт" then n = n + 1 end end return n end
local function Whole(step)
    for _, fs in ipairs(all) do
        if fs.text ~= "Hello" and fs.text ~= "Привіт" then out[#out + 1] = step .. ": a text half done: " .. tostring(fs.text) end
    end
end
local _, at = Panel("ClockA", 300)
local _, bt = Panel("ClockB", 50)
local WA = U.Walk({ key = "ca", On = function() return ON end, roots = { "ClockA" }, Lookup = Slow, font = true,
    perFrame = 100000 })
local WB = U.Walk({ key = "cb", On = function() return ON end, roots = { "ClockB" }, Lookup = Lookup, font = true,
    perFrame = 100000 })
WA.Install()
local first = Count(at)
want(first >= 9 and first < 20, "1 the clock jumped: the slice stopped within a few units: " .. first)
WB.Install()
want(Count(bt) == 0, "2 the frame's walk time is spent: another walker waits: " .. Count(bt))
Whole("frame 1")
for i = 1, 4 do NOW = NOW + 1 TICK() Whole("frame " .. (i + 1)) end
want(Count(at) == 300 and Count(bt) == 50, "3 both walks done on later frames: " .. Count(at) .. " " .. Count(bt))
return out
'''


# Fairness and order with the real-time cap on (a stubbed clock, U.WalkMS 3, not the harness lift; review of
# 2026-12-11): (1) the first walker of a frame takes its 3 ms, a second one still gets its least share (EVERY units),
# and a walker's parts are not held behind its own roots walk; the frame stays under twice the cap; (2) a small part
# shown later runs before a big page's rest, in the call; (3) a page asked twice before its walk began is walked
# once; (4) a walk asked inside a visit (another addon's SetText hook) only queues: the share holds and no page is
# lost (lesson 73); (5) a clock reset mid-slice (another addon's debugprofilestart) neither gives the frame time back
# nor lets the slice run on.
WALK_FAIR = r'''
local out = {}
local function want(c, msg) if not c then out[#out + 1] = msg end end
local U = UADD
ON, CLOCK, NOW, COST, INCOMBAT = true, 0, 0, 0, false
function debugprofilestop() return CLOCK end
function GetTime() return NOW end
function InCombatLockdown() return INCOMBAT end
local function Paid(en, fs) CLOCK = CLOCK + COST return Lookup(en, fs) end
local all = {}
local function Panel(n, name)
    local kids, texts = {}, {}
    for i = 1, n do texts[i] = FS("Hello") all[#all + 1] = texts[i] kids[i] = Frame("Frame", { texts[i] }) end
    local p = Frame("Frame", {}, kids, name)
    if name then _G[name] = p end
    return p, texts
end
local function Count(list) local n = 0 for _, fs in ipairs(list) do if fs.text == "Привіт" then n = n + 1 end end return n end
local function Whole(step)
    for _, fs in ipairs(all) do
        if fs.text ~= "Hello" and fs.text ~= "Привіт" then out[#out + 1] = step .. ": a text half done: " .. tostring(fs.text) end
    end
end
local function Walker(key, roots, lookup, per)
    local W = U.Walk({ key = key, On = function() return ON end, roots = roots, Lookup = lookup or Paid, font = true,
        perFrame = per or 100000 })
    W.Install()
    return W
end
local function None() return {} end
local function Frames(n) for _ = 1, n do NOW = NOW + 1 TICK() end end

-- (1) two walkers in one frame, each text 0.25 ms
COST, NOW = 0.25, 1
local _, at = Panel(300, "FairA")
local _, bt = Panel(40, "FairB")
Walker("fa", { "FairA" })
local a1 = Count(at)
Walker("fb", { "FairB" })
want(a1 > 0 and a1 < 30, "1 the first walker stops at the frame's time: " .. a1)
want(Count(bt) > 0, "1 a second walker gets its least share the same frame: " .. Count(bt))
local c0 = CLOCK
Frames(1)
want(CLOCK - c0 < 6.5, "1 the frame stays under twice the cap: " .. (CLOCK - c0))
for i = 1, 40 do Frames(1) Whole("fair " .. i) end
want(Count(at) == 300 and Count(bt) == 40, "1 both done: " .. Count(at) .. " " .. Count(bt))
NOW = NOW + 1
local _, ct = Panel(300, "FairC")
local card, kt = Panel(3)
local WC = Walker("fc", { "FairC" })
WC.Walk(card)
Frames(1)
want(Count(kt) == 3, "1 a part not held behind its own walker's roots walk: " .. Count(kt))
for _ = 1, 40 do Frames(1) end
want(Count(ct) == 300, "1 the roots walk done: " .. Count(ct))

-- (2) a big page, then a small part in a later frame (units decide: no time spent)
COST = 0
local WD = Walker("fd", None, nil, 100)
local page, pt = Panel(300)
NOW = NOW + 1
WD.Walk(page)
local p1 = Count(pt)
want(p1 > 0 and p1 < 300, "2 a big page: a share now: " .. p1)
NOW = NOW + 1
local small, st = Panel(5)
WD.Walk(small)
want(Count(st) == 5, "2 a small part runs before the page's rest, in the call: " .. Count(st))
for _ = 1, 15 do Frames(1) end
want(Count(pt) == 300, "2 the page done: " .. Count(pt))

-- (3) asked twice before its walk began (in combat): walked once
local WE = Walker("fe", None)
local twice = Panel(10)
local visits, Kids = 0, U.Children
function U.Children(f) if f == twice then visits = visits + 1 end return Kids(f) end
INCOMBAT = true
WE.Walk(twice)
WE.Walk(twice)
INCOMBAT = false
Frames(3)
U.Children = Kids
want(visits == 1, "3 asked twice before its walk began: walked once, not " .. visits)

-- (4) a walk asked inside a visit (another addon's SetText hook calls W.Walk)
local WG
local q1, t1 = Panel(6)
local q2, t2 = Panel(20)
local fired, set = false, t1[1].SetText
t1[1].SetText = function(self, t) set(self, t) if t == "Привіт" and not fired then fired = true WG.Walk(q2) end end
WG = Walker("fg", None, nil, 20)
NOW = NOW + 1
WG.Walk(q1)
local n4 = Count(t1) + Count(t2)
want(fired and n4 <= 10, "4 a walk asked inside a visit only queues (share held): " .. n4)
for _ = 1, 10 do Frames(1) end
want(Count(t1) == 6 and Count(t2) == 20, "4 no page lost: " .. Count(t1) .. " " .. Count(t2))

-- (5) the clock reset at the 10th text of the first walker
NOW, COST = NOW + 1, 0.25
local looks = 0
local function Reset(en, fs) looks = looks + 1 if looks == 10 then CLOCK = CLOCK - 100 end return Paid(en, fs) end
local _, ht = Panel(300, "FairH")
local _, it = Panel(200, "FairI")
Walker("fh", { "FairH" }, Reset)
Walker("fi", { "FairI" })
want(Count(ht) < 40, "5 a clock reset: the slice still stops on time: " .. Count(ht))
want(Count(it) < 30, "5 a clock reset gives the frame no time back: " .. Count(it))
return out
'''


def spread(srcs=None):
    return run(WALK_WORLD, WALK_FILES, WALK_SPREAD, srcs)


def clock(srcs=None):
    return run(WALK_WORLD, WALK_FILES, WALK_CLOCK, srcs)


def fair(srcs=None):
    return run(WALK_WORLD, WALK_FILES, WALK_FAIR, srcs)


@unittest.skipIf(LUA is None, "lupa is not installed")
class Spread(unittest.TestCase):
    def test_spread(self):
        self.assertEqual(spread(), [])

    def test_spread_mutants_fail(self):
        mutants = {
            "one frame": ("WalkJob.lua", "local STEP = Room()", "local STEP = math.huge"),
            "shown first": ("WalkJob.lua", "hid or not J.Shows(kids[i])", "false"),
            "combat": ("WalkJob.lua", "if U.AfterCombat(Next) then return end", ""),
            "again": ("WalkJob.lua", "if j.again then o.Again() end", ""),
            "known": ("Walk.lua", "        for fs in pairs(hooked) do Apply(fs) end\n    end)",
                      "    end)"),
        }
        for name, (file, old, new) in mutants.items():
            with self.subTest(name):
                self.assertIsNone(caught(spread, file, old, new), name)

    def test_time_cap(self):
        self.assertEqual(clock(), [])

    def test_time_cap_mutants_fail(self):
        mutants = {
            "no time check": ("WalkJob.lua", "if now and now - t0 >= room then break end", ""),
            "time per walker": ("WalkJob.lua", "if MsLeft() <= 0 then return 0 end", ""),
            "least past twice": ("WalkJob.lua", "if MsLeft() <= -(tonumber(U.WalkMS) or 3) then return room end", ""),
        }
        for name, (file, old, new) in mutants.items():
            with self.subTest(name):
                self.assertIsNone(caught(clock, file, old, new), name)

    def test_fair(self):
        self.assertEqual(fair(), [])

    def test_fair_mutants_fail(self):
        mutants = {
            "no least share": ("WalkJob.lua", "    return EVERY - spent", "    return room"),
            "one least for roots and parts": ("WalkJob.lua", "room = Least(room, pu)", "room = Least(room, used)"),
            "first in first out": ("WalkJob.lua", "if n <= bn then best, bn = i, n end", ""),
            "again before start": ("WalkJob.lua", "if j.began then j.again = true end", "j.again = true"),
            "nested walks": ("WalkJob.lua", "if busy or (type(", "if (type("),
            "clock back added": ("WalkJob.lua", "if now and now > t0 then", "if now then"),
            "clock back runs on": ("WalkJob.lua", "if now and now < t0 then t0 = now end", ""),
        }
        for name, (file, old, new) in mutants.items():
            with self.subTest(name):
                self.assertIsNone(caught(fair, file, old, new), name)


if __name__ == "__main__":
    unittest.main()
