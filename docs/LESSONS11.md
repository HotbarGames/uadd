# Lessons, part 11

## 84. Each call was cheap, the game made them all the time (all modules, 2026-12-10)

**What went wrong.** The owner's game showed addons at 13% CPU on average and 88% at peak. Our checks timed one call
of one module at a time (clock.py, lesson 22) and every call was cheap, so all passed. But the game makes some calls
many times a second: a tooltip fills again on each hover, nameplates make frames, chat lines arrive, texts get the
same English again every frame. And on such a path every module's hook runs, one after another, all under a pcall.
No check counted how often a path runs, nor all the hooks on it together. A one-second count showed it: a bag
item's tooltip refilled 5 times cost UADD about 900,000 Lua steps (most in Hash.lua and Mastercraft's tooltip hook),
400 new frames about 970,000 (the CreateFrame and CreateFontString fan-out in Widgets.lua), one module's text set
1000 times about 920,000 (a hook with no exit for the same text).

**Rule.** Judge a hook by its cost per second of play, not per call: how often the game makes that call, times all
the hooks of UADD on that path together. A hook on a busy path (tooltips, frame making, SetText, chat, OnUpdate,
tickers) leaves at once when it has nothing to do (another addon's object, the same text as last time), and a
change that adds work there shows its cost in the bench before it lands.

**Check.** `tools/harness/load_bench.py` loads every module with the core and the stand-ins in one game and counts
the VM steps UADD adds to scripted seconds of play (tooltip, module text, plain text, frames, chat, idle, the
original-text key), ranked by file, hook and module. `tools/test_load_bench.py` holds a budget per scenario (about
20% over the 2026-12-10 counts); mutants `fan-out twice` (Widgets.lua's fan-out run twice) and `kept answers`
(Memo.lua and Mastercraft's memo cut out) break it. A fix that makes a path cheaper lowers its budget there.
