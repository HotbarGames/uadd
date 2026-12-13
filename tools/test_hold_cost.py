"""The original-text key's release stays cheap per module (docs/LESSONS*.md, "a key-up listener caches what never
changes between presses").

On key up (UADD/Original.lua Run) every module's listener runs in the same frame. RareScanner, Pawn, LiteMount and
WhatTheWhisper each rebuilt, on every release, what never changes between presses (which of their locale keys take
our word: format specs read again for every key). Now each keeps that pick and reuses it while the addon's English
is unchanged. This test loads the full load_bench game (every module, the core, the stand-ins), presses and lets go
the key twice, and counts the Lua VM steps billed to each of these modules on the second release (steps, not ms:
the same on any PC). Each must stay under its BUDGET. It also checks the result is the one of the full path: after
the press and after the release, the shown texts and each module's locale table equal those of the same game with
every cache cut out (CUTS: the cut is made as the file loads; the file on disk stays).

Mutants: each cache cut out (CUTS) must break its module's budget.
UADD_HOLD_ROOT=<repo root> runs the same test on another checkout (the files before the fix: it must fail there).

python3 -m unittest tools.test_hold_cost
"""
import hashlib
import os
import sys
import unittest

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.environ.get("UADD_HOLD_ROOT") or os.path.dirname(HERE)
sys.path.insert(0, os.path.join(ROOT, "tools", "harness"))

try:
    import lupa.lua51  # noqa: F401
    HAVE_LUPA = True
except ImportError:
    HAVE_LUPA = False

# Steps on the second release, 2026-12-13 (40 modules), before -> after the caches. Billed to each module (its
# listener, with the core it calls): RareScanner 124215 -> 33614, Pawn 196833 -> 147000, LiteMount 232113 -> 208446,
# WhatTheWhisper 217413 (unchanged: most of it is its own redraw, Options.Apply, which must run). In the cache's own
# file (the innermost UADD file): RareScanner Module.lua 120050 -> 29792, Pawn Swap.lua 82124 -> 33271, LiteMount
# Locale.lua 37142 -> 12397. Budgets about x1.2. LiteMount's cut stays under its module budget (the walk of its
# panels is most of it), so each cut is judged by its file's budget.
BUDGET = {"UADD_RareScanner": 40000, "UADD_Pawn": 176000, "UADD_LiteMount": 250000, "UADD_WhatTheWhisper": 260000,
          "UADD_RareScanner/Module.lua": 36000, "UADD_Pawn/Swap.lua": 40000, "UADD_LiteMount/Locale.lua": 15000}
FILE_OF = {"UADD_RareScanner": "UADD_RareScanner/Module.lua", "UADD_Pawn": "UADD_Pawn/Swap.lua",
           "UADD_LiteMount": "UADD_LiteMount/Locale.lua"}
# module -> [(addon, file, text, its replacement)]: the cache cut out, the full path back.
CUTS = {
    "UADD_RareScanner": [("UADD_RareScanner", "Module.lua", "    if Reuse(L) then return end\n", "")],
    "UADD_Pawn": [("UADD_Pawn", "Swap.lua", "    if not Reuse() then Full() end\n", "    Full()\n")],
    "UADD_LiteMount": [("UADD_LiteMount", "Locale.lua", "    if m and m[1] == en then return m[2] or nil end\n", "")],
}

LUA = r"""
HOLDC = {}
local function Flat(t, out, pre, depth)
  for k, v in pairs(t) do
    if type(v) == 'table' and depth > 0 then Flat(v, out, pre .. tostring(k) .. '.', depth - 1)
    elseif type(v) ~= 'table' and type(v) ~= 'function' then out[#out+1] = pre .. tostring(k) .. '=' .. tostring(v) end
  end
end
local function Dump(t, depth)
  if type(t) ~= 'table' then return 'none' end
  local out = {}
  Flat(t, out, '', depth or 0)
  table.sort(out)
  return table.concat(out, '\1')
end
function HOLDC.tables()
  local ace = LibStub and LibStub('AceLocale-3.0', true)
  local lm = rawget(_G, 'LiteMount')
  local wtw = rawget(_G, 'WhatTheWhisper')
  return Dump(ace and ace.apps and ace.apps.RareScanner),
         Dump(rawget(_G, 'PawnLocal'), 1),
         Dump(type(lm) == 'table' and type(lm.LM) == 'table' and lm.LM.L),
         Dump(type(wtw) == 'table' and type(wtw.LocaleData) == 'table' and wtw.LocaleData.enUS)
end
-- the texts of every font string ever set that is visible now, sorted (what the player sees)
function HOLDC.shown()
  local seen, out, cyr = {}, {}, 0
  for _, e in ipairs(HARNESS.textLog) do
    local fs = e[1] or e.fs
    if type(fs) == 'table' and not seen[fs] then
      seen[fs] = true
      local ok, vis = pcall(function() return fs:IsVisible() end)
      if ok and vis then
        local t = fs:GetText() or ''
        local f = fs.GetFont and fs:GetFont() or ''
        out[#out+1] = t .. '\2' .. tostring(f)
        if t:find('[\208\209]') then cyr = cyr + 1 end
      end
    end
  end
  table.sort(out)
  return table.concat(out, '\1'), #out, cyr
end
"""
NAMES = ("rs", "pawn", "lm", "wtw")


def install(lua):
    lua.execute(LUA)


def digest(lua):
    """(shown texts md5, visible, Cyrillic, {module: its locale table's md5})."""
    from loader import txt
    G = lua.globals()
    s, n, cyr = G.HOLDC.shown()
    tabs = G.HOLDC.tables()
    md = lambda x: hashlib.md5(txt(x).encode()).hexdigest()[:10]
    return md(s), int(n), int(cyr), {k: md(v) for k, v in zip(NAMES, tabs)}


def press(cuts=()):
    """A fresh bench: down, up, down, up. Returns (steps per module on the 2nd up, [digest after each])."""
    import load_bench
    cwd = os.getcwd()
    os.chdir(os.path.join(ROOT, "tools", "harness"))
    try:
        b = load_bench.Bench(cuts=cuts)
    finally:
        os.chdir(cwd)
    c = b.c
    install(c.lua)
    c.lua.execute("HOLDC.set = function(v) UADD.OriginalSet(v) end")
    G = c.lua.globals()
    seen, steps = [], {}
    for rnd in range(2):
        for v in (True, False):
            c.H.pump(5)
            r = b.count(f"{v}{rnd}", G.HOLDC.set, v)
            seen.append(digest(c.lua))
            if rnd == 1 and not v:
                rows = dict(r["mods"])
                rows.update(dict(r["files"]))
                steps = {m: rows.get(m, 0) for m in BUDGET}
    return steps, seen, b.cuts_made, len(c.errors()) - b.load_errors


@unittest.skipUnless(HAVE_LUPA, "needs lupa")
class HoldCost(unittest.TestCase):
    def test_budget_and_same_result(self):
        steps, seen, _, errs = press()
        print("\nsteps on release:", steps)
        print("shown after down/up:", seen)
        self.assertEqual(errs, 0, "Lua errors after load")
        over = {m: (n, BUDGET[m]) for m, n in steps.items() if n > BUDGET[m]}
        self.assertEqual(over, {}, "over budget (steps, budget)")
        if not CUTS:
            return
        cuts = [c for cl in CUTS.values() for c in cl]
        fsteps, fseen, made, ferrs = press(cuts)
        print("full path steps:", fsteps)
        self.assertEqual(made, len(cuts), "each cut found once")
        self.assertEqual(seen, fseen, "shown texts and locale tables differ from the full path")

    def test_mutants(self):
        if not CUTS or os.environ.get("UADD_HOLD_ROOT"):
            self.skipTest("no cuts, or another checkout")
        for mod, cl in CUTS.items():
            steps, _, made, _ = press(cl)
            self.assertEqual(made, len(cl), mod)
            f = FILE_OF[mod]
            print(f"\nmutant {mod}: {mod} {steps[mod]}, {f} {steps[f]}")
            self.assertGreater(steps[f], BUDGET[f], f"mutant {mod}: its file still under budget")


if __name__ == "__main__":
    unittest.main()
