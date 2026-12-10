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
