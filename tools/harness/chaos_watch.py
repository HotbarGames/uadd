"""Chaos for the passive watch (UADD/Watch.lua), in the name net's Lua world (tools/test_watch.py, the real
WalkFrames, Missed, NameNet, NameNetLent, NameNetText and Watch files; made-up texts, no addon's text).

120 seeded odd texts (GetFont, IsTruncated or GetText that throw, an odd IsTruncated, a table text, a box, a module
test that throws) under a module's root, then 60 random rounds of passes, the original-text key held and let go,
/uadd missed off/on and clear. Must hold: no error reaches the game (5 own errors turn only the watch off, reported
once), the name net stays on, the record stays bounded, each noted text is a whole string, the key is let go.
chaos_more.py runs it as the case "watch".
"""
import os
import sys

TOOLS = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
if TOOLS not in sys.path:
    sys.path.insert(0, TOOLS)

ROUNDS = r'''
math.randomseed(SEED)
local function Throw() error("stack overflow", 0) end
local KINDS = { "Сумка повна", "Sort bags", "", "Продати junk предмети", "Keep me", "Throw", "Сумка дивна" }
local kids = {}
THROWN = 0
for i = 1, 120 do
    local f = Frame(nil, { KINDS[math.random(#KINDS)] })
    local r, roll = f.regions[1], math.random(8)
    if roll == 1 then r.GetFont = Throw
    elseif roll == 2 then r.IsTruncated = Throw
    elseif roll == 3 then r.IsTruncated = function() return "yes" end
    elseif roll == 4 then r.text = { "a table" }
    elseif roll == 5 then r.boxed = true
    elseif roll == 6 then r.GetText, THROWN = Throw, THROWN + 1 end      -- the net itself skips these
    kids[i] = f
end
Frame("ChaosWatch", {}, kids)
UADD.MissedModule("cw", { addon = "ChaosWatchAddon", roots = { "ChaosWatch" },
    test = function(t) if t == "Throw" then error("odd test") end return t == "Sort bags" end })
local BOX = UADD.BoxChars
for _ = 1, 60 do
    local r = math.random(7)
    if r == 7 then UADD.BoxChars = math.random(2) == 1 and function() error("judge broke") end or BOX
    elseif r == 1 then KEY(true) RUN(2) KEY(false)
    elseif r == 2 then UADD.MissedCommand("off") RUN(1) UADD.MissedCommand("on")
    elseif r == 3 then UADD.MissedCommand("clear")
    else RUN(3) end
end
RUN(5)
'''


def shake(check, seed):
    import test_watch as tw
    L = tw.game()
    L.globals().SEED = seed
    try:
        L.execute(ROUNDS)
        err = ""
    except Exception as e:  # a Lua error out of the watch or the net reaches the game
        err = str(e)[:160]
    g = L.globals()
    check("chaos: watch, 120 odd texts and 60 rounds of key / off / on / clear: no error out", not err,
          f"{err} | seed {seed}")
    off = g.UADD.Watch.State()[0]
    errors = int(g.STATS.errors or 0)
    check("chaos: watch: no error reaches the game (own errors: the watch off, reported once)",
          errors == 0 or (errors == 1 and off), f"{errors} errors: {g.STATS.err} | seed {seed}")
    check("chaos: watch: the name net stays on", not g.UADD.NameNet.State()[1], f"seed {seed}")
    odd = int(g.UADD.NameNet.stats.odd or 0)
    check("chaos: watch: its own errors skip none of the net's texts", odd <= int(g.THROWN),
          f"{odd} skipped | seed {seed}")
    w = L.eval("UADD_DB.health and UADD_DB.health.watch")
    entries = list(w.list.values()) if w is not None and w.list is not None else []
    check("chaos: watch: the record stays bounded", len(entries) <= 70, f"{len(entries)} entries | seed {seed}")
    bad = [e.text for e in entries if not isinstance(e.text, str)]
    check("chaos: watch: each noted text is a whole string", not bad, f"{bad[:2]} | seed {seed}")
    check("chaos: watch: the key is let go", not g.UADD.originalShown, f"seed {seed}")
