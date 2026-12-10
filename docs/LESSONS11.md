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

**Fixed the same day.** Hash.lua tried every template whose first piece fit, and every loose one, on each new
tooltip line and chat line; now each template has a key piece and is tried only when the text holds it
(`UADD/HashKeys.lua`, docs/HASH.md "Speed"). The CreateFrame and CreateFontString fan-out now leaves at once for
the game's busy families (U.GameMade, by name) and calls each fn under a plain pcall. Frames 969k to 420k steps,
tooltip 906k to 646k, chat 453k to 352k. Mutants `busy gate` and `key pieces` cut each out and break the budget;
`tools.test_tip_switch` test_keys_cut cuts the key test in a bare Hash.lua. Attune's module scenario stays: about
3/4 of it is the harness's own SetText (its box oracle) under Attune's Put, which the client does in C.
