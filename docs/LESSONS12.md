# Lessons, part 12

**Lesson 31 again, a name slot that holds the addon's own word (Mastercraft 2.3.9, 2026-12-10).** Its item
tooltip shows where to get an item as "<who> - <zone>, <money>". For an NPC its data has no name for, it writes its
own word for the NPC's kind (vendor, trainer) where the name goes; the same tooltip lists the professions that use
the item, joined with ", ". No reader knew either shape, and the tooltip's cheap gate let neither in, so the owner
saw both in English. Rule: when a slot is filled from data that may lack a name, read the addon's code for what it
puts there instead (its own word: ours; a name: the routes) and let the gate in that shape too; each part is ours,
a game name or money as it is, or the whole row stays English. Fix: `UADD_Mastercraft/Where.lua` (Source, Profs,
Could, called from Rows.lua). Check: `tools/harness/flow_mc_missed.py` cases "a vendor's kind, a zone" to "a
profession list with English" and their tooltip twins; mutants `source row`, `source gate`, `source zone`, `source
money`, `source tail`, `source npc`, `professions`, `profession part`.

**Lesson 42 again, a page left out by a guess, and a library line glued around a name (Details, 2026-12-10).**
Details' tools window has a Spell List page with a button in its sidebar. We had marked its file "developer window"
and the walker skipped it, so every head and button stayed English. Its status bar, drawn by a library helper,
glues a literal around the author's name in white and puts a label before a link box; the extractor left out the
whole library as "not shown by Details", so both stayed English too. Rule: leave a page out only after opening it
the way a player can (a sidebar button counts); a file or library left out as a whole gets its shown call sites
read one by one. A line the code builds around a literal is a row of its own, keyed by the whole line with its
slot sorts (`GLUED` in `tools/dt_rules.py`; `dt_source.glued`). Fix: `UADD_Details/Screen.lua` (Skip, PREFIX),
`tools/dt_source.py`, `tools/dt_rules.py`. Check: `python3 -m unittest tools.test_dt_text` (`Real.test_glued_lines`,
`Real.test_spell_list_fits`: every head and button a row with ours, each within its real column width);
`tools/harness/flow_dt.py` step 15, mutants `forge`, `forge_page`.

**Lesson 56 again, game names in a meter's rows (Details, 2026-12-10).** Details draws spell and NPC names in its
bar tooltip, its breakdown window and its segments menu. The module had no route to the names, so the owner saw
them all in English. A name alone can't say what it is: a spell, a mob and a player can share one. Rule: know each
name by the row that holds it, never by its words: the row's data and the list it sits in (a spell list, a
targets list with the game's own "is a mob" flag, a session list from the client), then ask that one route
through U.NameText. A player's or a pet's name stays as typed; a shape the reader does not know stays English;
a "not now" answer is never kept. Fix: `UADD_Details/Names.lua` (Row, Session), called from Screen.lua and
Cooltip.lua. Check: `tools/harness/flow_dt.py` step 16 (`flow_dt_names.lua`; stand-in rows `dt/Details/Rows.lua`);
mutants `names_row`, `names_session`, `names_kind`, `names_mob`, `names_tail`, `names_wait`; `test_uall_routes`
(SHOWS), `test_game_names` (reader `details`, `tools/game_names_allow_dt.py`).

**Lesson 84 again, a walk cheap in a second, all of it in one frame (core walker, 2026-12-10).** The owner's 90 minutes
(`tools/perf.py`): UADD at 7.2% of all addon CPU, but its slowest walk pass took 72 ms, a visible stutter. A walk
from the roots (a window's OnShow, a new frame of the addon, "on") visited up to 4000 frames in one frame; the bench
counted it per second, so it looked cheap. The core folder's 653 ms peak is most likely the load (no play path
comes near it; all addons' peak 6024 ms is the loading screen), but the record could not tell, nor whose walk. Rule: a walk from the roots does at most 400 units a
frame (a frame visited, a text hooked), shown frames first, the rest on the next frame, never in combat; one asked
for mid-walk runs after it; off drops it; "on" gives each known text ours at once first (as the key's release), so
only new texts wait. The record names the slowest pass's walker ("(first 30 s)" at load) and the core folder's peak
30 s after login. Fix: `UADD/WalkJob.lua` (new: the frame side, Visit, Work, Slice), `UADD/Walk.lua` (Known), `UADD/Perf.lua` (U.Timed `what`, Peak30),
`tools/perf.py`. Check: `tools/test_load_bench.py` "walk" (a 4000-frame window: the walker's dearest frame, 19.2M
steps before, 0.68M after; every word done at the end), mutant `one frame`; `tools/test_walk_spread.py`
(mutants `one frame`, `shown first`, `combat`, `again`, `known`); `tools/test_perf.py` test_slowest_named (mutants
`no name`, `no early mark`, `no peak30`, `strings not saved`); `flow_ofa.py` step 16 now adds a text made while
off on the open page, so `onwalk` still fails without OpenPages.

**Lesson 84 again (2026-12-10).** UADD's CPU record runs only with `/uadd missed on`: `tools/test_perf_optin.py`.

**Lesson 75 again, a second detector without the tie rule, a cut without the English (selftest, 2026-12-10).** The
selftest (`/uadd test`) flagged 13 OneForAll texts as boxes at «Ч», which the font draws: it read Glyphs.lua's raw
`rec.boxes`, where the width ties (# Ç Ч ы) still stand. It flagged 13 trainer rows as cut, but their English is cut
in the same cell too, so the cell is the addon's. And 94 texts failed the hold as "English not in UADD's font",
most of them never in UADD's font before the key (a game family's Cyrillic member drew them). Rule: a box verdict
comes only from U.BoxChars (or BoxGuard), never from a glyph list read again; a cut is ours only when the English in
the same place is not cut, or ours is clearly wider (4 px); the hold fails a text only when UADD's font was on it
before the key, and each failed sample names the font file and object before and after. Fix:
`UADD/SelfTestWalk.lua` (Look, Found), `UADD/SelfTestKey.lua` (Before, CutJudge, Face). Check:
`tools/harness/flow_selftest.py --prove` step 2, mutants `tie rule`, `BoxChars`, `cut English`, `cut wider`,
`hold before`, `hold font`.

**Lesson 84 again, a selftest that runs only when asked (core passive watch, 2026-12-10).** `/uadd test` looked
only when the owner ran it, so a box, an English text we have words for, or a Ukrainian text cut in a window shown
once in normal play reached nobody's list. Rule: while `/uadd missed on` (opt-in, owner 2026-12-10), the name net's
2-second pass hands each text it reads to the watch (`UADD/Watch.lua`): a box (U.BoxChars, the one judge), English
the module's own test translates (its keep texts left out), a Ukrainian text cut whose English on the same string is
not cut (read 0.5 s after the original-text key goes down), and a lower-case English word in Ukrainian (maybe, its
own cap of 10). A text is judged once, on its 2nd look with the same text, never while the key is held; at most 60
places kept; `/uadd missed clear` wipes them; 5 own errors turn only the watch off. It only reads.
`tools/health_watch.py` prints it with «перевірив». Check: `python3 -m unittest tools.test_watch
tools.test_health_watch` (mutants hook, second look, English cut too, held, keep, shared cap, clear);
`tools/test_load_bench.py` "watch" (budget, the lent popup read; mutant `watch every look`); chaos `watch`
(`tools/harness/chaos_watch.py`: odd texts, key, off/on, clear; a mutant without the watch's own pcall fails it).

**Lesson 67 again, hold faults that reached the game unseen (core key judge, 2026-12-10).** 7 of 64 in-game finds
were hold faults the selftest never saw: a text left Ukrainian while the key was held, English drawn in a Latin
file, English left after the release, a tab that jumped (Pawn). Rule: while `/uadd missed on`, the key judge
(`UADD/KeyJudge.lua`, `KeyJudgePress.lua`, `KeyJudgeLook.lua`) judges every real press over module windows and their
tooltips, by text (held: the same English in UADD's font; back: the same Ukrainian; the open tab kept), skips taps,
typing, clicks during the press and combat, keeps a text only when a module has words for it (never chat or unit
frames), and records `health.keyjudge` (`/uadd missed clear` wipes it). Check: `tools/harness/flow_keyjudge.py
--prove` (kj 1-12, 23 cuts), chaos `key judge`, load_bench `keyjudge` (mutant `key judge, one look`).

**Lesson 63 again, a selftest that checked 1 module of 37 (core selftest, 2026-12-10).** `/uadd selftest` ran only
modules with a recipe (OneForAll); the other 36 were listed "no recipe", a skip nobody reads, and the selftest
caught 5 of 64 real bugs. Rule: a module with no recipe is swept: what it shows now, under its walker or name-net
roots and the lists and popups it opened (lent roots), shown windows only; a hidden one is "not shown", and the
module is never turned off for it. The same judges as a recipe (boxes by U.BoxChars, cut only when wider than its
English, English the module has words for, the key, off/on). A text still Ukrainian while the module is off fails
only when the module's test knows its held English; else it is another's (a sibling addon's window found by name,
UALL Forever's) and is counted, not failed. The name net (so the watch) waits while a run goes, or the off phase
would be noted as missed English. Opt-in: the record is saved only with `/uadd missed on` (its samples may hold a
whisper); without it the saved file holds only a mark (what a /reload needs to put back), gone at the end and at
login, also after a run cut short with nothing off. A module whose "on" throws is tried once more, else named in
chat («не ввімкнувся») and kept for the next login. It runs only on the command, sliced, never in combat: no busy
path, so no load_bench budget. Fix: `UADD/SelfTestSweep.lua` (new), `UADD/SelfTest.lua` (NextModule, Finish,
Recover, SelfTestLast), `UADD/SelfTestKey.lua` (heldEn, Judge `mine`), `UADD/NameNet.lua` (Work waits),
`tools/health_report.py` ("(swept)"). Check: `tools/harness/flow_selftest.py --prove` steps 8-10 (mutants `sweep`,
`sweep lent`, `sweep shown roots`, `sweep by name`, `sweep mine`, `sweep held English`, `opt-in`, `opt-in at login`,
`net waits`, `off kept`, `on retry`, `not on named`, `mark only`, `cut-short drop`); chaos `selftest sweep`;
`tools/test_health_report.py` test_swept_module.

**Lesson 34 again, in Waypoint UI's objectives (2026-12-10).** Over a quest, Waypoint UI's pinpoint lists the tracked
quest's unfinished objectives, one a line ("1/2 <NPC> slain"), all English (the owner's shot). It joins the quest API's
objective texts (`C_QuestLog.GetQuestObjectives`) with line breaks, so no locale table held them and only the title had
a route. UALL Forever translates objective lines only in its own windows; ClassicUA on Forever walks its tracker after
the layout, with no hook we can call. Rule: an objective line is a game text: tell the list by its source (each line is
an objective text of the tracked quest) and ask each line through `UADD.UALL.Objective` (`UADD/uall_obj.lua`): it
calls the SetText hook UALL Forever puts on its tracker lines, on a hidden string of ours whose parent's id is 0 (no
quest, so never a quest's summary), and keeps only a whole Cyrillic answer with no Latin letter, memoized by text,
never a "wait". UALL Forever off, its `quests.tracker` or `quests.objectives` off: English. With ClassicUA active an
item line ("1/8 <item>") comes from the Item route first (ClassicUA's word); a kill line only from UALL Forever. One
line with no answer keeps the whole pinpoint English. Only a quest block's objective line lends its hook (a number id
on a near parent, never a header: no other hook is called on our string). A "wait" is asked again 10 times; a new text
or quest starts the tries again, and in a fight the next try waits for its end (U.AfterCombat). Check: `python3
tools/harness/flow_wp_obj.py --prove` (obj 1-12, 11 cuts: the look, half lines, a half answer, off, held, UALLF off,
its setting, not loaded, memo, wait kept, decoy); `flow_wp_obj2.py --prove` (obj 13 a 40 s fight, 14 tries again,
15 headers; 4 cuts); chaos `objective route`; `tools.test_uall_routes` (WaypointUI asks Objective). Manual, in the game: that UALL Forever has
pinned a tracker line (a quest in the tracker) and answers through it.
