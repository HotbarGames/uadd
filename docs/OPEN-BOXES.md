# Open cases of boxes

Owner's rule (2026-11-26), very important: **while one case of boxes instead of letters is not fixed, nothing
is released.** Any module, any window, also when it shows only for a moment (the mouse over a button).

`tools/bump_version.py` and `tools/make_zip.py` refuse while a line below starts with `- OPEN`
(`tools/open_boxes.py`).

- A case goes in at once when it is seen or found: date, addon, where, what to do to see it.
- It goes out (the line is deleted) only when all three hold: the fix is in; a check fails without the fix;
  the owner looked in the game and it is gone.
- A case nobody can reproduce stays open until its cause is known.

## Cases

- OPEN 2026-12-02, Dungeon Journal (found by the harness: the push check failed once; about 1 run in 12 of the
  DJ flow; not seen in the game yet): open the PvP rewards list. Its «Рівень NN · …» rows sometimes draw the
  middle dot (·) as a box: the row's font is the family's Cyrillic member (FRIZQT___CYR through
  ForeverDJ_GameFontHighlightSmall), and the · swap of lesson 54 does not always happen.
  Fixed (lesson 54 again: a new row waited up to 0.1 s for the timed look; the page is now looked over in the
  frame it is drawn, UADD_DungeonJournal/PvP.lua, Screen.lua S.Now); check `flow_dj_pvp_member.py --prove` steps
  7-8 (mutants `opened`, `sized`). Waits for the owner to look in the game.
- OPEN 2026-12-01, Pawn (found by an audit, shown in the harness): hold the original-text key with the Pawn
  window open. The "Getting started" page's • lines and the compare tab's swap button (‹ ›) draw as boxes.
  Fixed (lesson 54 again: AceFont.Set now calls U.Glue.Watch; ‹ › in Glue SWAPS); check `flow_pawn.py` step 4
  "no mark UADD's file lacks". Waits for the owner to look in the game.
- OPEN 2026-12-01, OpenMap (owner's screenshot): world map, hover a flight master's icon. The tooltip's last
  line (Flights.lua, the "pick it, then click another flight master" hint) starts with two boxes in place of
  its first letter(s), the rest Cyrillic.
  Fixed (lesson 39 again: OpenMap's GoldKeys cut «К»/«м» in half; UADD_OpenMap/Tooltip.lua guards it, all 28
  «Клік:»-style map tooltip lines); check `flow_openmap_hold.py` "gold keys on" (mutant `goldkeys`) and
  `tools.test_openmap_strings` test_gold_keys. Waits for the owner to look in the game.
- OPEN 2026-12-01, OpenMap (found by an audit, not seen in the game yet): hover OpenMap's minimap button (off by
  default) or its addon compartment entry. The launcher tooltip's «Клік: …» lines are ours, but that tooltip is
  not one of the module's frames, so it never gets UADD's font: і and ї may draw as boxes.
  Fixed (lesson 32 again: UADD_OpenMap/Tooltip.lua knows the launcher tooltip by its title line, gives its lines
  UADD's font object and redraws them on hold, release and off); check `flow_openmap_hold.py` "launcher ..."
  (mutants `launcher`, `launchsync`). In combat (a review of that fix) the launcher's and the map pins' tooltips
  also showed our lines in the game's font: the module left every tooltip alone in combat, while L still held our
  words. Fixed (lesson 45 again, docs/LESSONS8.md: in combat each line of ours goes back to its English, whole; a note gets UADD's font;
  off in combat redraws the launcher in English); check `flow_openmap_hold.py` "combat ..." (mutants `combat`,
  `combatoff`). Waits for the owner to look in the game.

Closed: the six cases of 2026-11-29 (Dungeon Journal PvP and reputation levels dots, its language menu names,
its German while the original-text key is held, OpenMap middle dot, ForeverXP Bar bullet, OneForAll middle
dot) closed 2026-11-30: fixed (lessons 51, 54; U.Glue, Fonts.lua), checks flow_dj_pvp_dots, flow_dj_pvp_member,
DJ flow steps 9-10, flow_openmap_dots, the FXPB glue proof, flow_ofa step 12 and flow_ofa_gather step 15; the
owner looked in the game and they are gone.
Closed: BugSack game crash (stack overflow inside SetFontObject, on opening BugSack from the minimap icon while
it holds an error) closed 2026-11-27: fixed in e9f6b1d (lesson 47), checks `flow_bs_crash.py` and chaos
"BugSack font records", the owner saw it gone in the game.
Before that, the last five (BugSack tab on hover, Forever Quest Pins Ignore button, Dungeon Journal buttons,
LayerSwap swap button, OpenMap dungeon view) closed 2026-11-26: fixed in fec8fdf (lesson 46), checks
`flow_button.py` and the boxes.lua state rule, the owner saw them gone in the game.
