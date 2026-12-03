# Lessons, part 9

Lesson 73 (new lessons go here now: `LESSONS8.md` is full), then later cases of older lessons.

## 73. One odd frame turned the name net off (core name net, 2026-12-03)

With `/uadd missed on`, the owner put a Dungeon Journal quest on the World Map with its map button and clicked the
pin: chat showed "UADD NameNet: stack overflow" with no file or line, and the net was off for the session. A bare
"stack overflow" comes from a client (C) call: a method another addon hooked that calls itself or leads back into
our timer's step, or one call returning too many values (`{ f:GetChildren() }` past about 8000). The net walked all
shown frames and tooltips in one pcall, so the first such call ended the walk, turned the whole net off and said so
in chat, though only one frame was odd. The tests fed only well-made frames.
Rule: a walk over other addons' frames calls each frame, each region, a tooltip's head and each tooltip line in its
own pcall; one that throws is skipped for the session (a weak set) and the walk goes on, silent. Read the count
(GetNumChildren, GetNumRegions) before the list and never list past a cap. A timer step never runs inside another (a
busy flag): a hooked method may lead back to it. Only the net's own error, or too many odd objects, stops it,
reported once; texts stay English (lessons 19, 39).
Fix: `UADD/NameNet.lua` List/ListOf (MAX_KIDS), Skip and `odd` (MAX_ODD), the pcalls in Visit, Tip (TipHead, each
line) and Work, `busy` in Step; PathOf in `UADD/NameNetText.lua` (now also holds the text memo and N.Look). Check: `python3 -m unittest tools.test_name_net`: test_odd_frames (in the
real Lua VM of `tools/name_net_world.py`, which throws "stack overflow" past 8000 values as the client does: a frame
of 8000 children, a GetRegions that throws, texts whose GetText or IsShown throw, a tooltip whose GetOwner throws, a
table whose every key throws) and test_reentry (150 rows whose GetText calls the timer's step); test_mutants_odd cuts
the cap, the list, region, frame and tooltip pcalls and the busy flag, and each cut fails. The net of f44e475 fails
both checks with the owner's message.

## Later cases of older lessons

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

**Lesson 73 again, the core's own lists had no count (Road to Sixty, core walker, 2026-12-03).** The same day, the
owner's Road to Sixty turned itself off after five errors, each a bare "stack overflow". Its map draws each step of a
journey as one line on a layer frame and keeps old lines as spares, so a long journey put thousands of regions on one
frame. The core walker lists frames with U.Regions and U.Children (`UADD/Guard.lua`), and those were still
`{ f:GetRegions() }`: lesson 73 fixed only the name net's own list. Each walk of the map threw, the walk's one pcall
counted it as the module's error, and the fifth turned the module off. The tests fed only small frames, and the
harness's list calls never threw. Rule: list another addon's frame only through U.Regions and U.Children. They read
the count first and give an empty list over the cap (U.MAX_KIDS, 4000) or when the count or the list throws: the
texts there stay English and the walk goes on. A harness list call throws past 8000 values, as the client's does.
No module file lists a frame by itself since (the next case). Fix: `UADD/Guard.lua`
(Reader, List, U.MAX_KIDS); `tools/harness/wow_widgets.lua` (lists throw past 8000; GetNumRegions). Check:
`python3 -m unittest tools.test_walk_overflow` (the real walker with the module's Screen.lua: a layer of 9000 lines, a
small frame whose list throws, one whose count throws, 9000 child frames, the gear card's search of 9000; mutants
"old regions", "old children", "no count", "cap edge", "count pcall", "list pcall"; the old lists give the owner's
"rts: stack overflow"), and the chaos rts recipe (`tools/harness/chaos_mods2.py` `_rts`: a map layer of 9000 lines).

**Lesson 73 again, the modules still listed frames by themselves (all walking modules, 2026-12-03).** After the core
fix, 24 module files still called `{ f:GetRegions() }`, `{ f:GetChildren() }` or `f:GetChildren()` for one child.
The check counted them as TODO and let a walk pass when "Forbidden" stood within 15 lines above, but a Forbidden
test never stops a list of thousands. Any of those walks that reaches a big frame of another addon throws the same
"stack overflow". Rule: a module lists a frame only through U.Regions and U.Children; a count goes through
U.NumKids (the frame's counts, never a list); one child is `U.Children(f)[1]`. Fix: Attune, Auctionator, AutoPotion,
Bagnon, DialogueUI, DungeonJournal, ForeverXPBar, GatherMate2, LayerSwap, Mastercraft, OpenMap, Pawn, Questie,
RareScanner, Scrap, Speedy AutoLoot, TomTom, What's Training?; `UADD/Guard.lua` U.NumKids. Check:
`python3 -m unittest tools.test_shared_state` (kind "walk": any `:GetRegions(` / `:GetChildren(` call or
`pcall(f.GetChildren, f)` outside `UADD/Guard.lua` fails, no ALLOW; mutant: Mastercraft's UIParent list put back,
under its Forbidden test, fails).

**Lesson 6 again, a list of zones in one slot (What's Training?, 2026-12-03).** The owner's `/uadd missed` list held
"Sold in %s", "Starts in %s" and "Trained in %s" with two or more zones in the slot. The addon joins the zones with
", " (the trainer zones with " or "). The slot's sort asked the whole joined text as one game name, no source knew
it, and the line stayed English. Rule: a slot that holds a list of game names gets a list sort (`UADD/Words.lua`: `l`
for ", ", `o` for " or ", ours «або»). Each part is asked as a name (ClassicUA, then UALL Forever). One unknown or
empty part, the other joiner, or more than 24 parts keeps the whole line English. Fix: `UADD/Words.lua` LISTS and
List; the sorts of those three templates in `tools/wt_rules.py` and `tools/make_wt_text.py`. Check:
`flow_core_tipwait.py` step 10 (1, 2, 3 and 5 zones; an unknown zone first, in the middle, last and alone; a trailing
", "; a mixed joiner; mutant: the list asked as one name), the halves check (`halves.py` listed: made-up English as
one part of the list) and `flow_whatstraining_texts.py` (JOIN). No other module's rules feed a list into a name slot.

**Lesson 13 again, the missed list noted texts that are never ours (What's Training?, Auctionator, 2026-12-03).**
The owner's `/uadd missed` lists held two kinds of noise. What's Training? shows a spell through the game's own
tooltip fill (SetSpellByID), and each line of that fill was noted as missed. Auctionator noted people's names: the
sellers and bidder columns, the sellers' tooltip, and the info tab's author and translator credits. Each such line
costs a look in every update run and hides the real misses. Rule: what we never translate is never noted as missed
either. Know it by its source, never by its words. Tooltips: a miss that the addon's own file added (U.MadeBy: the
first file up the stack that is not UADD's) is noted at once; any other waits for the end of the frame, and the
post-hook of each game fill (SetSpellByID, SetItemByID, ...) drops what waits for that tooltip. Auctionator:
ns.People knows a name by its frame (a cell whose `columnName` is otherSellers or bidder, a frame with a
`translators` field, the sub-headings at parentKey Author and PastAuthor); those texts are hooked quiet. Fix:
`UADD/TipWait.lua` U.MadeBy; `UADD/TipMissed.lua` (FILLS, Hold, Filled; U.TipLines calls it);
`UADD_Auctionator/People.lua`, `Screen.lua` Walk, `Rows.lua` OnCell, `Tooltip.lua` Translate. Check: `flow_core_tipwait.py` step 11 (the game's fill lines and another
addon's line in that fill are no miss; the addon's own lines are, at once; its line through a library is one at the
end of the frame; 3 mutants) and `flow_auc_people.py` (in game A of `flow_auc.py`: made-up names in each place are no
miss, missing English beside them is; 6 mutants with `--prove`, run in the push by `tools/test_prove.py`).
