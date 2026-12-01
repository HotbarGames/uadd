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
