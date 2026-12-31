# Lessons, part 17

## Later cases of older lessons

**Lesson 104 again, a record that kept one run, and a kill switch read as live (all modules, 2026-12-21).** The owner
ran `/uadd audit bgt shots`, then rts, then mastercraft, in one session. The audit's slot (`health.audit`, lesson 104
again of 2026-12-20) held one whole run, so each audit replaced the one before: bgt's and rts's findings were lost and
`health_report.py --audit bgt` printed nothing. In the same gather `triage.py` shouted "DEAD OR OFF: mastercraft OFF
since 2026-12-20 15:26 ... TipTitle.lua:30" and exited 3, though c01d1a5 had fixed that error and the fixed build was
in the game: the check called an OFF live while its last error's UADD version was the installed one, and a fix inside
one version does not move it. Rule: a record that a run per module fills keeps one entry per module (its own time and
version), and a run that skipped a module leaves that module's earlier entry. A saved error counts against the
installed build only while the installed code can still throw it: the failing line of the game copy still holds the
name the error names, and no commit after the error changed that file into what the game has. Fix:
`UADD/SelfTestTold.lua` (`T.KeepAudit`: `UADD_DB.health.audits[key]`; the old slot moves in once), `UADD/SelfTest.lua`,
`tools/health_audit.py` (`newest`: each module's newest run, a skip only when no real one); `tools/health_dead.py`
(`fixed_since`, `game_dir`), `tools/triage.py` and `tools/missed.py` (pass the game folder; a fixed OFF is one quiet
line, not counted). Check: `python3 tools/harness/flow_selftest.py --prove` st 15 (mutants `audit per module`, `audit
skip keeps`, `audit old slot`, `audit run head`), `python3 -m unittest tools.test_health_audit`
(`test_each_modules_newest_run`), `python3 -m unittest tools.test_health_dead tools.test_triage` (`FixedSince`: a
changed line, a commit after the error installed, the error repeated from the installed line stays loud, `--` inside
a string; `test_off_fixed_since_is_quiet`).

**Lesson 41 again, a cache nobody kept (2026-12-23).** `tools/land.py`'s precheck took 6 min for 200 tests. Its files
ran one after another, and its check caches were cold at almost every landing: the export's own writes were deleted
with it, and the checkout's caches had another key whenever another session had a new extractor there
(`test_check_repo` 130 s instead of 13). Rule: a throwaway copy hands its content-keyed caches on to the next one, apart
from the checkout's. Fix: `tools/land_export.py` `keep` (`tools/.cache/land/`), `land.py` `run_tests` through the hook's
own pool, and the text tests that had failed pushes joined the precheck (375 s before, about 110 s after).
Check: `python3 -m unittest tools.test_land_export`.

**Lesson 67 again, a rebuilt window under its old name (Questie 12.22, 2026-12-23).** Questie rebuilt its Journey. The
function we hook was still there, so `tools/drift_hooks.py` was green, but the window was now the global itself, not
its `.frame`: the hold key and off reached none of it. Its new hints are the game's `HelpTip` frames, which Questie
finds again only by their text: after a language change the old hint could never be hidden. A zone's name, kept in the
language of its first use, made half a line. Rule: after an update that rebuilds a window, the flow opens the addon's
real pinned window and presses the key on it. A text that is also the key to find its frame (`HelpTip:Hide(parent,
text)`) goes away before the other language comes. A name the addon caches is put in our language where it is drawn.
Fix: `UADD_Questie/OriginalJourney.lua`. Check: `python3 tools/harness/flow_questie_journey.py --prove`.

**Lesson 6 again, a slot another player fills (GearQuest Forever 1.5.7, 2026-12-23).** Its new score line holds a spec
name that comes from the other player's addon, so one with no word of ours made a half line. Rule: such a line is
built in English first, its words are looked up, and only when all have ours is it built again in Ukrainian; what is
sent out stays the addon's English. Fix: `UADD_GearQuestForever/Score.lua`. Check: `python3
tools/harness/flow_gq_score.py --prove` (runs the addon's own file).

**Lesson 60 again, a row lost with its old shape (Mastercraft 2.4.8, 2026-12-23).** Mastercraft put a mark in front of
its disenchant rows, so the shape we know (`tools/mc_rules.py` `IN_CODE`) had another hash: the build moved our row to
"gone" and the tooltip line would have been English again. Only one flow step noticed, for the one row it uses. Rule:
"gone" for a text built in code means "look for its new shape" first. Check: `python3 -m unittest
tools.test_mc_slots` (`test_code_texts_are_there`: each `IN_CODE` key is in the pinned addon), `flow_mc_code.py` (the
row with the mark and without).

**Lesson 70 again, a new window in the game's own fonts (Questie 12.22's Journey, 2026-12-23).** The Journey draws our
words on GameFontNormal and GameFontHighlight, and `boxes.lua` called them boxes. The first try told `boxes.lua` that
both are families: it went blind for the box guard and the button flows, whose bad examples use the same two fonts.
Rule: do not widen `FAMILY` to pass a window. The window's labels get our font from birth
(`UADD_Questie/JourneyFont.lua`: labels, template texts, buttons), and it stays after an off, because Questie keeps
our names on new labels until /reload. Only a game frame whose font we never touch (HelpTip) is excused, by its own
mark. Check: `flow_questie_journey.py --prove` (cuts "birth", "button", "off").

**Lesson 70 again, a look that holds only for the font it was made in (UADD_OpenMap, 2026-12-28).** UADD's own record
(`health.boxchars`): the middle dot of Shortest Path Forever's town service tooltip on the World Map, a box again. With
ClassicUA's font on the tooltip the line needs no swap when it is added (that file has the dot), so U.Glue.Once left
it; then UADD_OpenMap put OUR font on every Cyrillic line of a map tooltip and did not look at the characters. Rule:
whoever puts our font on a line it did not write asks U.Glue right after, there and then; an earlier look, made in
another font, proves nothing. A player's own text is known by what it shows after the swap too. Fixed in
`UADD_OpenMap/Tooltip.lua` (Take, in combat too) and `Popup.lua` (the notes in the shared-pins question). Check:
`flow_openmap_nodes.py --prove` steps 13-16, mutants `dot`, `dotfight`; `flow_openmap_popup.py`.

**Lesson 5 again, a button that measures itself only in its own setter (UADD_OneForAll, 2026-12-28).** The owner's
shot: «Інструменти» past the right edge of a tool's back button. OneForAll's GoldButton puts its icon and its words in
the middle by the words' width, and grows for longer ones, but only at its making and in its own SetLabel; ours comes by
SetText, so the place stayed the English one. No rule saw it: Fit.lua knew only the labels it lists, and the client cuts
nothing there. Rule: where an addon's own function lays a label out, our text on it needs that same function after it,
and after its font. Fixed for every GoldButton in `UADD_OneForAll/ButtonRoom.lua`. Our first fix ran only in the test: the
stand-in button had a field (`_place`) that the real one lacks (lesson 60; a review found it). So the flow now runs the
pinned GoldButton itself (`flow_ofa_shapes.py` `gold_code`). Check: `flow_ofa.py --prove` step 31, mutants `gold*`.

**Lessons 56 and 108 again, a reader that answers "not mine" for a known frame (UADD_OneForAll, 2026-12-28).** Each
looted item's name in the loot feed was English since the module began: its reader knew only the feed's skill lines and
gave nil for the rest, with no U.Lost, and a line lives 4.5 seconds, so no log ever held it. Rule: once a reader knows the
frame, every line of it it leaves English says why; a name lost its id on the way: take it from the message the addon
read (the chat link). Fixed in `Feed.lua`. Check: `flow_ofa.py --prove` step 31, mutants `feed*`.

**Lesson 98 again, a table addons may not read (TellMeWhen, 2026-12-28).** UADD_TellMeWhen was off for a session in the
owner's game (1.6.4) after 5 times "attempted to index a table that cannot be accessed while tainted" at its climb over
a new frame's parents. The client keeps some frames from addons: `type()` says "table", yet any index, call, rawget or
loop on one throws, and U.Secret need not say yes to it. Every CreateFrame of the game reaches our handlers, so any
module that looks at a parent could go the same way; 39 more folders read such an answer after a type test only. Rule: a
frame the game gives us (a parent, a tooltip's owner, a hook's argument, a child in a list) is asked with `U.CanRead`
before its first index, or taken with `U.ParentOf` / `U.OwnerOf` (a readable one or nil), never by `type(x) == "table"`
alone. No answer means "not ours": the text stays English. By reference (`==`, as a table's key) it is safe. The core
keeps such a parent from every U.OnNewFrame and U.OnNewFontString handler (`UADD/Widgets.lua`) and leaves it out of
U.Children and U.Regions (`UADD/Guard.lua`). Fix: `UADD/Access.lua` and each place. Check: `python3 -m unittest
tools.test_frame_access` (the source: an answer read, never asked) and `tools/harness/chaos_blocked.py --prove` (in the
chaos test: every module meets one each way the game gives it, 6 times).

**Lesson 6 again, a colour code with a name (UADD_LootTriage, 2026-12-28).** A tooltip line with an item link stayed
English 239 times in one evening, though we had its words. The game's own item links start with a named colour
(`|cnIQ0:`, the item's quality), not with `|c` and 8 hex digits; our reader took 10 characters for the code, ate the
start of the link, and found no link. The harness fed only links with hex digits, so every test passed. Rule: a colour
code ends after 8 hex digits, or at the ":" of `|cn<name>:`; a reader of links or coloured text takes both
(`ColourEnd` in `UADD/CodeText.lua`). A stand-in's item link has the named colour, as the game's. Check:
`python3 tools/harness/flow_lt.py --prove` (step m1, mutant "named").

**Lessons 2 and 64 again, a window that lost its name (UADD_LayerSwap, 2026-12-29).** LayerSwap 1.14.92 makes its panel
without a name (`Layer.frameName` gives nil). Our walk looked for `LayerSwapPanel` in _G, so the whole panel, its main
window, was English again, with no error and no drift: the string is still in its code, so `drift_hooks.py` found it.
Rule: a name in the addon's code is no proof that a frame has it. A main window is known by its name or by its own fields
(its buttons), looked for among UIParent's children once, and later as its parts are made. Fixed in `Screen.lua`
(Panel, Adopt, OnCreate). The stand-in's panel is nameless too. Check: `flow_lsw.py --prove`, mutants `birth`, `search`,
`any frame`.

## 116. A route that borrowed from a drawn line was the only source (core, 2026-12-29)

**What went wrong.** The owner reported quest objective lines in English ("0/4 <NPC> slain") many times. The core's route
for them (`UADD/uall_obj.lua`) had one way to a kill line: UALL Forever's own hook, borrowed from a line the game's quest
tracker had drawn. The owner's tracker is Questie's, so the game's draws none; the answer was "not now" for ever, and
no check said so: each flow drew that tracker first. Both sources knew the names all the time.

**Rule.** A route that needs something drawn (a tracker line, a hook on it) is a bonus, never the only source. Order: an
API by id, then the item route, then the borrowed hook, then our own line from the names' routes, which answers at once
while the hook is "not now". A kept line may change once, to the better source's, never back. Hand the id on: a caller
that knows the quest passes it. A "not now" has an end: tries are counted, then the text is left.

**The same day, the same lines elsewhere.** Waypoint UI showed a title another addon gave it (no quest was tracked), and
the client's `MAP_PIN` for a pin with no name. Shortest Path Forever drew the quest lines under its arrow, bare names on
its map pins' tooltips (the gate let in only our own words: lesson 110 again; asked now by the tooltip's owner), and its
tracker section after our start (1.62 runs its files late): a hook put in at install only never came.

**Fix.** `UADD/uall_obj.lua`, `UADD/cua_api.lua` (`QuestLine`), `UADD_WaypointUI/Words.lua` (`Goal`), `UADD_Questie/TooltipLines.lua`
(the id), `UADD_ShortestPathForever/` `Objectives.lua`, `Chat.lua` (`Pin`), `Docks.lua` (`DockLine`), `Screen.lua` (`Roots`).

**Check.** `python3 tools/harness/flow_wp_obj3.py --prove` (obj 16-24: no tracker line, each source alone, none, combat, the
key held); `flow_spf.py --prove` steps 23-26; `flow_questie_tips.py` step 12.

## 117. The addon updated itself, and the owner found the English (2026-12-29)

**What went wrong.** The owner asked why half of the addons were English again and whether we broke something. UADD in
the game was the same as main. Eleven addons had updated in the game an hour before, one of them rewritten from the
start (Scrap), so their new and moved texts had no Ukrainian yet. Nothing told us: `drift.py` compares the pinned
copies, and it runs only inside an update run.

**Rule.** An addon that is newer in the game than our translation is our news, not the owner's. The lead learns it by
itself, at the start of a session and at each of the owner's messages, and starts the update run or says plainly
"these updated, their new texts are English until then".

**Fix and check.** `tools/updated_addons.py` compares the TOC versions in the game with `tools/addon_versions.json`
(about a second); the lead's hooks show its `--brief` line. `python3 -m unittest tools.test_updated_addons`.

**Lesson 6 again, an old line with a new tail (Leatrix Plus 1.60.50, 2026-12-29).** Its durability line after a death was
ours and tested. The update put the worn slots after it ("... durability. Head: 7%, Main Hand: Broken."), so with low
gear the whole line was English again, and the slots in its tooltip were never ours. Drift showed new code, no new
text: the words were old and the slot names are the game's. Rule: when an updated file glues one of our old lines, read
the new code to the end of the line and give the flow that whole shape. Fix: `UADD_LeatrixPlus/Slots.lua`. Check:
`python3 tools/harness/flow_lp.py --prove`, step 13 (worn slots, a slot or word not ours, the tooltip).

**Lesson 117 again, rewritten under the same name (Scrap 12.1.14 -> 1.0, 2026-12-29).** The folder and the title stayed;
the tables, the global, the library (Sushi 3.3), the saved data and the load-on-demand part were all new, so our module
loaded without an error and turned nothing. Rule: a version that jumps back or a TOC with other files and dependencies
means a new addon: map it again from its TOCs (`tools/scan_addon.py`), do not patch the old module. On the way: a silent
AceLocale table shows a missing key's own name; a pooled Sushi frame is ours only after an owner test; off also gives
label fonts back (`U.Glue.Restore`). Check: `python3 tools/harness/flow_scrap.py --prove` runs the real pinned files.

**Lesson 22 again, a "not now" kept as a "no" (OneForAll's trainer rows, 2026-12-29).** Spell names both sources have
stayed English in the owner's game: a route's second value ("not now") was dropped by our readers, the walker kept the
miss, and the addon sets such a text once. Rule: every reader hands the "not now" on; such a miss is never kept; the
label is asked again, with a cap, never in combat. Fix: `UADD_OneForAll/Later.lua`. Check: `flow_ofa.py --prove`.

**Lesson 110 again, a word that is not a name in a name's slot, and one word with two jobs (Shortest Path Forever,
2026-12-29).** The owner's journey panel had two English lines. "Walk to <place>" takes a game name, but while you are a
ghost the place is the addon's own words for your body: ours, yet the name slot asks the sources only. And a pier is
read by its last word: "tower" is a landing alone ("<town> tower") and the end of "<town> <way> tower"; the reader took
the first job, found no town and stopped. The flow had only the pier, whose two words differ. Rule: list what the
addon itself puts in a name slot (its fallback and special cases) and let those keys in; a reader that fails on one
reading tries the next; a flow has each word of such a set, not one of them. The same steps show with no colour in the
goal pin's tooltip, so the reader sits where every window asks (Words.lua's Look), not in the tracker's. Check:
`python3 tools/harness/flow_spf.py --prove` (docktower, corpse, docked, stepwait) and `tools.test_spf_text`
(test_place_words: the addon's own place words are in Docks.lua's OWN).

**Lesson 107 again, a fix marked done by a commit that never touched the addon, and judged by commit time (triage,
2026-12-29).** 19 rows were marked `fixed <hash>` with a commit that changed nothing in their modules, so nobody looked
at them again: the race and the class in WhatTheWhisper's profile panel stayed English (only the labels beside them were
ours). And a fix was judged from its commit, while the game gets it only at the push: rows of a session on the old build
read as "did not take". Rule: a row is fixed only by a commit that changed its module or, said out loud, the core; a fix
counts from the moment it reached the game. Fix: `tools/triage_fix.py` (`reached`: the time origin/main moved to it, from
the reflog, else the commit time; `cannot_fix`: `--mark ... fixed` refuses and names the rows, `--core` when only the
core changed), `UADD_WhatTheWhisper/Gaps.lua` (Values). A label turned is half a row: look at the value beside it too.
The same day "name-no-source" hid rows too: 2 of our 6 had a name in the sources, and in a blind test every full run
hid all 19. `--mark ... name-no-source` now looks the name up and refuses (`named`): 18 of 19 right in 3 runs of 3; a
line in the skill's text changed nothing. A verdict that closes a row is checked by the tool, not trusted.
Check: `tools.test_triage_push`, `python3 tools/harness/flow_wtw.py --prove` (people*).

**Lesson 34 again, a pin's title is told by who gave it (TomTom's arrow, Waypoint UI, 2026-12-31).** Object and quest
names stayed English on both, seen again and again: TomTom's module turned only its own titles and map names, Waypoint
UI's only one addon's goals. Many addons set such pins. Rule: read the source, never the words (lesson 13): TomTom keeps
the giver in the waypoint's `from`, Waypoint UI in the pin's `flags`. An addon's title goes through the core
(`U.PinTitle`: whole quest, creature, object, item, zone names); typed, sent, a note or unknown: as it is. An addon that
follows the player's own waypoint repeats a typed title: it stays too. The text's cache holds the giver in its key, and
each waypoint has its own tries. Check: `flow_tomtom_place.py --prove` (place 8), `flow_wp_obj3.py --prove` (obj 24, 25).

**Lesson 50 again, a line the addon capitalises in code (Shortest Path Forever's dock status, 2026-12-31).** Our words
had it in small letters, and the capital form was read only inside a line joined with a dot. Rule: for each `:upper()`
on a first letter in the addon's code, the whole line is a form too, for every word of that kind; only on the addon's
own info pins. Check: `python3 tools/harness/flow_spf.py --prove` (capgate, capline).

**Lesson 25 again, "<town>, <zone>" (2026-12-31).** UALL Forever has such pairs as one entry, ClassicUA only the parts,
so the pair showed another word than the zone alone. Rule: with both sources a pair is made of its parts, each by the
usual order (`U.TownZone`); a part nobody knows: the whole entry or English. A new order needs a new `U.RULES`, or saved
names keep the old word. Check: `python3 tools/harness/flow_cua_api.py --prove` (town).
