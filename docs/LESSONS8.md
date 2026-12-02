# Lessons, part 8

Lessons 68 and up, and later cases of older lessons. The rules for this list and "Before a new addon" are in
`docs/LESSONS.md`.

**Lesson 45 again, a combat gate over text that is already ours (OpenMap, 2026-12-01).** A review found that
OpenMap's tooltip hook returned at once in combat (lesson 36 read as "touch nothing"), but L keeps our words in
combat (Locale.Sync waits), so the launcher's and the map pins' tooltips drew our lines in the game's font: boxes.
"Off" in combat redrew the launcher from L, so it put our words back too, then gave the game's font. Rule: a
combat gate may skip look-ups and walks, never the font: a shown line of ours goes back to its English, whole (no
font work); a Cyrillic line not ours (a note) gets our font object; a redraw while off uses the English key when L
is still ours. Fix: UADD_OpenMap/Tooltip.lua Fight, T.Sync. Check: `flow_openmap_hold.py --prove` "combat ..."
(`tools/harness/openmap_combat.py`); mutants `combat`, `combatoff`.

**Lesson 32 again, a shown tooltip did not follow the hold key (Mastercraft, 2026-12-02).** The owner held Shift
over Mastercraft's step tooltip and it stayed Ukrainian. Its tooltip hook changed a line only when the line was
added; the hold listener redrew the screen texts, never a tooltip already shown, and "off" left a line that still
showed ours in Ukrainian. Rule: a module that puts words on tooltip lines keeps each line's English and Ukrainian
and switches the shown lines from its hold listener: held, the English in our font; let go, ours again only while
our font is still on the line; a line added while held gets ours on the release; off, the English first, then
the line's own font. A row of two sides (pickpocket) switches whole or not at all. Text and the tooltip's Show
only, so safe in combat. Fix: UADD_Mastercraft/TooltipHold.lua T.Sync, T.Restore, Settle; Tooltip.lua pending,
mate; Module.lua's hold listener. Check: `flow_mc_hold.py --prove`; mutants `sync`, `pending`, `offenglish`,
`addheld`, `ours`, `pendclear`, `mate`.

**Lesson 6 again, new joiners in an update (Mastercraft 2.3.2, 2026-12-02).** `/uadd missed` caught 2.3.2's guide
modes joined with " / " on one tooltip line, a guide tip with this session's pace glued on in grey after three
spaces, and a trainer line "<teacher> - <zone>" built in code. No shape split them, so each line stayed English;
the tooltip's cheap gate (Tooltip.lua Maybe) also let no " / " line through, so a split in Glue.lua alone did
nothing on the tooltip. Rule: after an update, look for new joiners in the code around L's words; each gets a
shape that asks every part alone (all or none, by plain find, capped), and the same split in the tooltip gate. A
part of a bare list is asked only as a whole text of ours, never as a name (players may be named as NPCs, lesson
13). A text built in code goes into IN_CODE with its slots. Fix: UADD_Mastercraft/Glue.lua Slash, Gap; Words.lua
Ours; Tooltip.lua Maybe; tools/mc_rules.py IN_CODE. Check: `flow_mc_glue.py --prove`; mutants `slash`,
`slashhalf`, `slashname`, `gap`, `slashtip`.
