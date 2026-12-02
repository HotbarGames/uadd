# Open cases of boxes

Owner's rule (2026-11-26), very important: **while one case of boxes instead of letters is not fixed, nothing
is released.** Any module, any window, also when it shows only for a moment (the mouse over a button).

`tools/bump_version.py` and `tools/make_zip.py` refuse while a line below starts with `- OPEN`
(`tools/open_boxes.py`).

- A case goes in at once when it is seen or found: date, addon, where, what to do to see it.
- It goes out (the line is deleted) when the fix is in and a check fails without the fix (a mutant run shows it).
  A case the owner found (a screenshot, a report) also needs the owner's look in the game: it is gone. A case
  our checks, an audit or a review found needs no look (owner, 2026-12-02).
- A case nobody can reproduce stays open until its cause is known.

## Cases

- OPEN 2026-12-01, OpenMap (owner's screenshot): world map, hover a flight master's icon. The tooltip's last
  line (Flights.lua, the "pick it, then click another flight master" hint) starts with two boxes in place of
  its first letter(s), the rest Cyrillic.
  Fixed (lesson 39 again: OpenMap's GoldKeys cut «К»/«м» in half; UADD_OpenMap/Tooltip.lua guards it, all 28
  «Клік:»-style map tooltip lines); check `flow_openmap_hold.py` "gold keys on" (mutant `goldkeys`) and
  `tools.test_openmap_strings` test_gold_keys. Waits for the owner to look in the game.

Closed: three cases found by our checks closed 2026-12-02 by the new rule (no in-game look): Dungeon Journal
PvP level rows dot (PvP.lua, Screen.lua S.Now; `flow_dj_pvp_member.py --prove` mutants `opened`, `sized`), Pawn
• and ‹ › while held (AceFont.Set calls U.Glue.Watch; `flow_pawn.py` step 4 fails with that call cut), OpenMap
launcher tooltip and its combat lines (UADD_OpenMap/Tooltip.lua; `flow_openmap_hold.py --prove` mutants
`launcher`, `launchsync`, `combat`, `combatoff`).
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
