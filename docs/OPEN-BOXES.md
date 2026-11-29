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

- OPEN 2026-11-29 Dungeon Journal, PvP page, Arathi Basin rewards: the row's levels line shows boxes between
  the levels ("Рівень 28▯38▯48▯58"). The journal joins the levels with a middle dot, which UADD's Cyrillic font
  cannot draw. To see it: Dungeon Journal, the PvP icon, Arathi Basin, any reward with several levels.
  Fixed (not yet seen in the game): core UADD/Glue.lua (lesson 51), flow_dj_pvp_dots steps 1-6.
  Seen again 2026-11-29 after that fix (41ba088), on the rows of the reputation tab: the Glue path does not
  reach the way these rows are drawn. Still open.
  Cause found: these rows draw in the Cyrillic member of the journal's font family (our own file), and the
  "already Cyrillic" exit skipped U.Glue. Fixed (not yet seen in the game): Fonts.lua watches every label
  drawn in our file (lesson 54), flow_dj_pvp_member.
- OPEN 2026-11-29 Dungeon Journal, language menu: the names 한국어, 简体中文 and Français were drawn in UADD's
  font, which lacks those letters. Found by the new glyph rule in boxes.lua. To see it: Dungeon Journal, its
  language menu. Fixed (not yet seen in the game): Fonts.lua leaves them in the journal's font, flow step 9.
- OPEN 2026-11-29 Dungeon Journal, original-text key held while the journal's saved language is German: the
  German (ä) was drawn in UADD's font. Found by the glyph rule. Fixed (not yet seen in the game): held shows
  English, flow step 10.
- OPEN 2026-11-29 OpenMap: a middle dot (·) in the pin tooltip and the note and pin editor titles, drawn in
  UADD's font. Found by the glyph rule (Words.lua, Built.lua, core FontReadBack.lua). To see it: OpenMap, hover
  a pin; open a note or a pin to edit. Fixed (not yet seen in the game): ours joins with « — » (Parts.lua),
  held English through U.Glue, flow_openmap_dots.
- OPEN 2026-11-29 ForeverXP Bar: a bullet (•) drawn in UADD's font (Texts.lua). Found by the glyph rule. To see
  it: hover the XP bar. Fixed (not yet seen in the game): U.Glue, the flow's glue proof.
- OPEN 2026-11-29 OneForAll: a middle dot (·) in "level N · done", "skill · level" and a Favor cost line,
  drawn in UADD's font. Found by the glyph rule. To see it: OneForAll's quest and profession lists. Fixed (not
  yet seen in the game): core Walk.lua through U.Glue, flow_ofa step 12, flow_ofa_gather step 15.

Closed: BugSack game crash (stack overflow inside SetFontObject, on opening BugSack from the minimap icon while
it holds an error) closed 2026-11-27: fixed in e9f6b1d (lesson 47), checks `flow_bs_crash.py` and chaos
"BugSack font records", the owner saw it gone in the game.
Before that, the last five (BugSack tab on hover, Forever Quest Pins Ignore button, Dungeon Journal buttons,
LayerSwap swap button, OpenMap dungeon view) closed 2026-11-26: fixed in fec8fdf (lesson 46), checks
`flow_button.py` and the boxes.lua state rule, the owner saw them gone in the game.
