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


def spread(srcs=None):
    return run(WALK_WORLD, WALK_FILES, WALK_SPREAD, srcs)


@unittest.skipIf(LUA is None, "lupa is not installed")
class Spread(unittest.TestCase):
    def test_spread(self):
        self.assertEqual(spread(), [])

    def test_spread_mutants_fail(self):
        mutants = {
            "one frame": ("WalkJob.lua", "if not J.Work(j, STEP) then", "if not J.Work(j, math.huge) then"),
            "shown first": ("WalkJob.lua", "hid or not J.Shows(kids[i])", "false"),
            "combat": ("WalkJob.lua", "if U.AfterCombat(Next) then return end", ""),
            "again": ("WalkJob.lua", "if j.again then o.Again() end", ""),
            "known": ("Walk.lua", "        for fs in pairs(hooked) do Apply(fs) end\n    end)",
                      "    end)"),
        }
        for name, (file, old, new) in mutants.items():
            with self.subTest(name):
                self.assertIsNone(caught(spread, file, old, new), name)


if __name__ == "__main__":
    unittest.main()
