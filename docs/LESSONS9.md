# Lessons, part 9

Later cases of older lessons (new lessons start here once `LESSONS8.md` is full).

**Lesson 22 again, a name reader that branched on an odd line (core names, 2026-12-03).** U.NameText reads a line
all or nothing: at each part it tries two count patterns, then the whole part, then each joiner. On an odd line
("1x 1x 1x .. Nope (Thing) .. x1 x1 x1") both count patterns match at every level, and a part the gate refuses
("(Thing)") asks no route, so the ask budget never ran out: the paths grew 2^n, a freeze where a module's text is
set. Rule: a reader that tries more than one way per part has a step budget per line (parts read) and one stop flag
that every level checks; past it, or on a wait or an error, the line stays English at once. Count a budget per name
asked, never per route tried, or a list with several kinds goes English. Fix: `UADD/Names.lua` Core (MAXSTEP,
`st.stop`), Spend. Check: `python3 -m unittest tools.test_names_core` (an odd line under 20000 VM steps; mutants
"step budget", "ask budget").

**Lesson 7 again, a rules filter hid every line with a game name (Shortest Path Forever, 2026-12-03).** The ride
titles ("Boat to <zone>", "Journey to <zone>", "Click to show <zone>") stayed English in every check, and nothing
listed them: `tools/spf_rules.py` keep() dropped each template with an `n` slot as "a game name in a slot", so no
Ukrainian was ever asked for and the halves check never saw them. Rule: never drop a template only because a slot
holds a game name. Name slots go through Shapes `names={...}` (U.NameText: every name known, or the whole line
English); the Ukrainian puts the name after a colon, in the sources' own case («Корабель до: %s», lesson 50). Keep
such templates in a named set (spf_rules `NAMED`), so a new one shows up as a missing text. Fix: `tools/spf_rules.py`
NAMED, `UADD_ShortestPathForever/Words.lua` (Shapes names, Places, Name, Named). Check: `flow_spf.py` step 19, mutants
`shapesnames`, `tipslot`, `places`, `capital`, `dotgate` fail.

**Lesson 20 again, a harness step got an answer from the step before (Road to Sixty, Shortest Path Forever
harness, 2026-12-03).** The names core keeps answers and misses by text (U.TextMemo), so a stand-in route that
changes its answer between steps was never asked again; and a TipWait re-ask from an earlier step could run against
a later step's stand-in. Flows passed or failed by step order, not by the code. Rule: each harness step that changes a
stand-in route uses its own made-up names and calls `U.NameForget()` when it resets (with the module's own forget,
W.Forget). Fix: the resets in `flow_rts_mod3.lua`, `flow_spf2.lua` Show, `flow_spf4.lua`. Check: `flow_rts_mod.py`
and `flow_spf.py --prove` pass in any step order they run.

**Lesson 63 again, a detector read nothing and said nothing (name net, 2026-12-03).** Ten modules give
`roots = function() ... return ROOT_NAMES end`, a list of global frame names; `U.WalkFrames.Roots` hands a
function's list back as is. The name net kept only tables from it, so for those ten modules it walked no frame and
noted no name, and every test passed, since each gave roots as a table. Rule: a reader of a shared spec takes every
form the modules really use (a table of frames, a table of names, a function returning either); a test feeds each
form, taken from a real module. Fix: `UADD/NameNet.lua` Each (a name resolves by `rawget(_G, name)`). Check:
`python3 -m unittest tools.test_name_net` (the function-form case; mutant: drop the name lookup).

**Lesson 34 again, a "not now" that never ends (names core, Shortest Path Forever chaos, 2026-12-03).** With neither
ClassicUA nor UALL Forever on, every name route says "not now" for good. The names core passed that on as a wait, so
the module never kept its miss and asked again on each walk of its window (chaos: Translate calls while idle). Rule: a
wait counts only while a name source exists; with none, logged in, it is a plain miss, not kept (a source may still
be turned on). Fix: `UADD/Names.lua` NoSource. Check: `python3 -m unittest tools.test_names_core` ("no source"
lines; mutant `no source`), and the chaos idle step of each module that asks for names.
