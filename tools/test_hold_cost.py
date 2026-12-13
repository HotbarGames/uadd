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

Then the English changes between presses (backlog 158): a RareScanner and a Pawn key hidden at load (they took none
at the first pick) come back while the key is held, and a game global LiteMount asks about gets a slot; at the next
press Pawn's UI table is replaced; off, the global back, on. Each step's shown texts, locale tables and LiteMount's
answers must equal the full path's. Mutants: each cache cut out (CUTS) must break its file's budget; each
invalidation cut out (STALE) must change its module's part. The off calls (ns.Forget, W.Forget, Lc.Restore's wipe)
have no mutant: what they guard alone (our words: ns.AL, ns.UK) never changes after load; the held loops and the
table checks catch the rest, so a cut of them changes nothing (checked 2026-12-13).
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
# name -> (its module's part of the digest, cut): one invalidation of a cache cut out; the English-change probe must
# then give that part other than the full path's. Mutants of different modules share a bench (each module's part is
# its own); STALE_RUNS: the benches.
STALE = {
    "rs held": ("rs", ("UADD_RareScanner", "Module.lua", "if (EnglishOf(key, L) or false) ~= en then return false end", "")),
    "rs planL": ("rs", ("UADD_RareScanner", "Module.lua", "    if planL ~= L then return false end\n", "")),
    "pawn held": ("pawn", ("UADD_Pawn", "Swap.lua", "if (rawget(h[1], h[2]) or false) ~= h[3] then return false end", "")),
    "pawn planT": ("pawn", ("UADD_Pawn", "Swap.lua",
                            "    if L ~= planT[1] or ui ~= planT[2] or st ~= planT[3] then return false end\n", "")),
    "lm english": ("lm said", ("UADD_LiteMount", "Locale.lua", "    if m and m[1] == en then return m[2] or nil end\n",
                               "    if m then return m[2] or nil end\n")),
}
STALE_RUNS = (("rs held", "pawn held", "lm english"), ("rs planL", "pawn planT"))
MODS = ("rarescanner", "pawn", "litemount")
GLOBAL = "BRAWL_TOOLTIP_RULES"     # a game global of LiteMount's Lc.EXTRA that gets a slot between presses

# Run as the files load (before the first pick): one plain key that takes our word is taken out of RareScanner's
# and Pawn's locale tables (a key that appears after the first pick), kept to give back later.
HIDE = r"""
HOLDC = HOLDC or {}
HOLDC.late = {}
local function First(ns, ok)
  local keys = {}
  for k in pairs(ns.AL) do if type(k) == 'string' then keys[#keys+1] = k end end
  table.sort(keys)
  for _, k in ipairs(keys) do if ok(k) then return k end end
end
function HOLDC.Hide(addon)
  local ns = HARNESS.ns and HARNESS.ns[addon]
  if HOLDC.late[addon] or type(ns) ~= 'table' or type(ns.AL) ~= 'table' then return end
  local W = addon == 'UADD_Pawn' and ns.Swap
  local L = addon == 'UADD_RareScanner' and ns.Locale and ns.Usable and ns.Locale()
  if L then
    local k = First(ns, function(k) local en = rawget(L, k)
      return type(en) == 'string' and ns.Usable(k, en) and ns.Specs(en) == '' end)
    if k then HOLDC.late[addon] = { k, rawget(L, k) } rawset(L, k, nil) end
  elseif W and W.Usable then
    local k = First(ns, function(k) local t, leaf = W.Where(k) local en = t and rawget(t, leaf)
      return type(en) == 'string' and not W.DISPLAY[k] and W.Usable(k, en) and W.Specs(en) == '' end)
    if k then local t, leaf = W.Where(k) HOLDC.late[addon] = { k, rawget(t, leaf) } rawset(t, leaf, nil) end
  end
end
local runFile = HARNESS.runFile
function HARNESS.runFile(addon, path, code)
  local r = { runFile(addon, path, code) }
  HOLDC.Hide(addon)
  return unpack(r, 1, table.maxn(r))
end
-- how many hidden keys are still out (2 after load: neither was picked before it was hidden)
function HOLDC.out()
  local n, rs, pw = 0, HOLDC.late.UADD_RareScanner, HOLDC.late.UADD_Pawn
  if rs and rawget(HARNESS.ns.UADD_RareScanner.Locale(), rs[1]) == nil then n = n + 1 end
  if pw then local t, leaf = HARNESS.ns.UADD_Pawn.Swap.Where(pw[1]) if t and rawget(t, leaf) == nil then n = n + 1 end end
  return n
end
-- The changes, by step; how many were made. 1 (held): both hidden keys back, the global a slot. 2 (held): Pawn's
-- UI a new table (apart from 1: a new table alone sends Pawn down the full path). 3 (off): the global back.
function HOLDC.change(step, g)
  local n, rs, pw = 0, HOLDC.late.UADD_RareScanner, HOLDC.late.UADD_Pawn
  local P, en = rawget(_G, 'PawnLocal'), rawget(_G, g)
  if step == 1 then
    if rs then rawset(HARNESS.ns.UADD_RareScanner.Locale(), rs[1], rs[2]) n = n + 1 end
    local t, leaf
    if pw then t, leaf = HARNESS.ns.UADD_Pawn.Swap.Where(pw[1]) end
    if t then rawset(t, leaf, pw[2]) n = n + 1 end
    if type(en) == 'string' then HOLDC.en = en rawset(_G, g, en .. ' %d') n = n + 1 end
  elseif step == 2 and type(P) == 'table' and type(rawget(P, 'UI')) == 'table' then
    local copy = {}
    for k, v in pairs(P.UI) do copy[k] = v end
    rawset(P, 'UI', copy) n = n + 1
  elseif step == 3 and HOLDC.en then
    rawset(_G, g, HOLDC.en) n = n + 1
  end
  return n
end
"""
CHANGES = {1: 3, 2: 1, 3: 1}       # step -> changes it must make

LUA = r"""
HOLDC = HOLDC or {}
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
  local Lc, said = HARNESS.ns and HARNESS.ns.UADD_LiteMount and HARNESS.ns.UADD_LiteMount.Locale, {}
  for g in pairs(Lc and Lc.EXTRA or {}) do said[g] = select(2, Lc.Global(g, true)) or false end
  return Dump(ace and ace.apps and ace.apps.RareScanner),
         Dump(rawget(_G, 'PawnLocal'), 1),
         Dump(type(lm) == 'table' and type(lm.LM) == 'table' and lm.LM.L),
         Dump(type(wtw) == 'table' and type(wtw.LocaleData) == 'table' and wtw.LocaleData.enUS),
         Dump(said)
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
NAMES = ("rs", "pawn", "lm", "wtw", "lm said")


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


def press(cuts=(), count=True):
    """A fresh bench: down, up, down, up, then the English-change probe. Returns (steps per module on the 2nd up,
    [digest after each step], cuts made, new Lua errors)."""
    import load_bench
    cwd, cut = os.getcwd(), load_bench._cut
    os.chdir(os.path.join(ROOT, "tools", "harness"))
    load_bench._cut = lambda c, cl: (c.lua.execute(HIDE), cut(c, cl))[1]
    try:
        b = load_bench.Bench(cuts=cuts)
    finally:
        os.chdir(cwd)
        load_bench._cut = cut
    c = b.c
    install(c.lua)
    c.lua.execute("HOLDC.set = function(v) UADD.OriginalSet(v) end")
    G = c.lua.globals()
    seen, steps = [("hidden", int(G.HOLDC.out()))], {}
    for rnd in range(2):
        for v in (True, False):
            c.H.pump(5)
            if not count:
                G.HOLDC.set(v)
                seen.append(digest(c.lua))
                continue
            r = b.count(f"{v}{rnd}", G.HOLDC.set, v)
            seen.append(digest(c.lua))
            if rnd == 1 and not v:
                rows = dict(r["mods"])
                rows.update(dict(r["files"]))
                steps = {m: rows.get(m, 0) for m in BUDGET}
    for step in ("down", 1, "up", "down", 2, "up", "off", 3, "on"):
        if step in ("down", "up"):
            G.HOLDC.set(step == "down")
        elif step in ("off", "on"):
            for m in MODS:
                c.slash(f"{m} {step}")
        else:
            seen.append(("change", step, int(G.HOLDC.change(step, GLOBAL))))
            continue
        c.H.pump(5)
        seen.append(digest(c.lua))
    return steps, seen, b.cuts_made, len(c.errors()) - b.load_errors


_RUNS = {}


def run(name):
    """press() once per test run: "base" on the files as they are, "full" with every cache cut out."""
    if name not in _RUNS:
        _RUNS[name] = press([c for cl in CUTS.values() for c in cl] if name == "full" else ())
    return _RUNS[name]


@unittest.skipUnless(HAVE_LUPA, "needs lupa")
class HoldCost(unittest.TestCase):
    def test_budget_and_same_result(self):
        steps, seen, _, errs = run("base")
        print("\nsteps on release:", steps)
        print("shown after each step:", seen)
        self.assertEqual(errs, 0, "Lua errors after load")
        self.assertEqual(seen[0], ("hidden", 2), "both keys hidden before the first pick")
        made = [s for s in seen if s[0] == "change"]
        self.assertEqual(made, [("change", k, n) for k, n in CHANGES.items()], "each change made")
        over = {m: (n, BUDGET[m]) for m, n in steps.items() if n > BUDGET[m]}
        self.assertEqual(over, {}, "over budget (steps, budget)")
        fsteps, fseen, made, ferrs = run("full")
        print("full path steps:", fsteps)
        self.assertEqual(made, sum(len(cl) for cl in CUTS.values()), "each cut found once")
        self.assertEqual(seen, fseen, "shown texts, locale tables and answers differ from the full path")

    def test_mutants(self):
        # Every cache cut is in the full path's bench; each file's count is its own, so each cut is judged there.
        if os.environ.get("UADD_HOLD_ROOT"):
            self.skipTest("another checkout")
        steps = run("full")[0]
        for mod in CUTS:
            f = FILE_OF[mod]
            print(f"\nmutant {mod}: {mod} {steps[mod]}, {f} {steps[f]}")
            self.assertGreater(steps[f], BUDGET[f], f"mutant {mod}: its file still under budget")

    def test_stale_mutants(self):
        if os.environ.get("UADD_HOLD_ROOT"):
            self.skipTest("another checkout")
        seen = run("base")[1]
        for names in STALE_RUNS:
            _, mseen, made, errs = press([STALE[n][1] for n in names], count=False)
            self.assertEqual((made, errs), (len(names), 0), names)
            for n in names:
                part = STALE[n][0]
                diff = [i for i, (a, b) in enumerate(zip(seen, mseen)) if len(a) == 4 and a[3][part] != b[3][part]]
                print(f"\nmutant {n}: steps where {part} differs {diff}")
                self.assertTrue(diff, f"mutant {n}: same result as the full path")


if __name__ == "__main__":
    unittest.main()
