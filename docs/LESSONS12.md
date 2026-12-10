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
