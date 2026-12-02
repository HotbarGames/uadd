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

**Lesson 54 again, a new row waited for the timed look (Dungeon Journal, 2026-12-02).** The DJ flow failed in
about 1 run of 12: «Рівень 20 ▯ 40» on the PvP rewards page. The journal makes a row the first time a draw needs
it and writes its level line at once; its font family draws that in its Cyrillic member, which has no middle dot.
Only Screen.lua's timed look watched the row's glue, and it comes up to MIN_GAP (0.1 s) after the last look: a
page opened in that window showed boxes for a frame or more (in the game, at least one frame on every new row).
Rule: a page that makes rows while it draws is looked over in the frame it draws, not by a timer: hook the call
that opens it and the redraw's own last step (here the scroll child's SetHeight), and put fonts and glue there.
Fix: UADD_DungeonJournal/PvP.lua Drawn (hooks FDJ.OpenPvPRewards and the page's content SetHeight); Screen.lua
S.Now. Check: `flow_dj_pvp_member.py --prove` steps 7-8, a fresh page drawn while the look waits; mutants
`opened`, `sized`.
