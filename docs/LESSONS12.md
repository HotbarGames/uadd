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
