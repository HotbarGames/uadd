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

- CLOSED 2026-12-04 (found by the offline render oracle; no in-game look needed, rule of 2026-12-02): OpenMap,
  World Map zone label after `/uadd openmap off`. Not a UADD bug: the harness stand-in gave the label a hand-set
  Latin file, which the real label never has (its texts are on WorldMapTextFont and SubZoneTextFont, game
  families with a Cyrillic member; OpenMap, UALL Forever and ClassicUA only set its text), so U.FontBack rightly
  gave that file back by path. The stand-in now uses the families (tools/harness/openmap/Label.lua). Check:
  `flow_openmap_hold.py --prove` step "map label after /uadd openmap off" (mutant `pathback`: font back by path).
- CLOSED 2026-12-04 by the owner's in-game check (no error in chat, BugGrabber or UADD's saved data). Was:
  2026-12-03 (owner's shot, ~19:3x local): stack overflow in core UADD/NameNet.lua (f44e475, not in 1.4.1).
  Dungeon Journal, a quest's «Показати на карті» button, then a click on the pin it puts on the World Map: chat
  shows "UADD помилка: UADD NameNet: stack overflow". To see it: open a quest in Dungeon Journal, press
  «Показати на карті», click the map pin. Fixed in UADD/NameNet.lua (lesson 73: each call on another addon's
  frame or tooltip under its own pcall, one that throws is skipped, lists counted and capped, a step never runs
  inside another), check `python3 -m unittest tools.test_name_net` (test_odd_frames, test_reentry;
  test_mutants_odd: each cut fails); waits for the owner's look.
- CLOSED 2026-12-04 by the owner's in-game check (no error in chat, BugGrabber or UADD's saved data). Was:
  2026-12-03 (owner's shots 20:02-20:09 local, saved data): Road to Sixty, stack overflow in the rts module
  (5 errors, module turned itself off at 19:43; chat "UADD помилка: stack overflow"). The shots show the owner
  hovering Road to Sixty's World Map pins (a dungeon pin, a "New mount" history pin, a player pin) just before.
  Cause: its map draws each step of a journey as one line on a layer frame (old lines kept as spares), so the
  owner's long journey put thousands of regions on one frame; the core walker listed it with U.Regions
  (`{ f:GetRegions() }`, no count), and past about 8000 values the client's list call throws a bare "stack
  overflow". Each walk of the map (on show, on each new frame, as when hovering pins) was one error. Fixed in
  UADD/Guard.lua (lesson 73 again): U.Regions and U.Children read the count first, give an empty list over 4000
  (U.MAX_KIDS) or on a throw, and list under pcall; the texts on such a frame stay English. Check
  `python3 -m unittest tools.test_walk_overflow` (mutants: old regions, old children, no count, cap edge, count
  pcall, list pcall each fail; the old lists give "rts: stack overflow") and the chaos rts recipe (a map layer of
  9000 lines); waits for the owner's look.

Closed 2026-12-03 by the owner's in-game check (Questie options page titles, no box): Questie (owner's shots
2026-12-02 14:3x local): the options window's page titles showed a box for «і» (U+0456) in the header font, e.g.
the General, Icons and Automation pages; a title with no «і» was fine. Fixed in bbc8a0f
(UADD_Questie/HeaderFont.lua; check `flow.py` late_header, mutants `noobject`, `handset`).

Closed 2026-12-03 by the owner's in-game check (Shortest Path Forever Nearby services, vendor rows show ", " and
no boxes): Shortest Path Forever 1.51.5 (owner's shots 2026-12-02 17:33 local; first filed as OpenMap): World Map,
  the "Nearby services" side panel, the vendor rows show a box for the "·" between the NPC name and the items
  (its UI/Nearby.lua Detail(), on GameFontHighlightSmall). Cause (checked 2026-12-03): the Cyrillic NPC and item
  names are ours: UADD_Questie writes them into the Questie database, and the addon reads them there and joins
  them with " · ". A line with Cyrillic is drawn by the game family's Cyrillic member, FRIZQT___CYR.TTF, which has
  no "·" (lesson 51); GetFont names the Latin file, so U.Glue did not count it as our file, and nothing watched
  the addon's texts. No ClassicUA or UALL Forever code is involved. Fixed 2026-12-03 in core (works without a
  module for the addon, lesson 70): U.Glue's family rule (UADD/Glue.lua FamilyCyr) and a watch of the addon's
  named frames (UADD/SpfDots.lua) swap the dot to ", " on its Cyrillic lines; its Latin lines keep the dot.
  Check: `flow_spfdots.py --prove` (mutants `family`, `watch`, `walk` each fail). Its map pin tooltip: closed
  below.

Closed 2026-12-03, found by our audit (no in-game look, rule of 2026-12-02): Shortest Path Forever 1.51.5, a
town-services map pin's tooltip, the line under its title showed a box for the "·" between the NPC name and its
title (UI/TownServices.lua EntryLine). Cause: the same Cyrillic name from the Questie database, joined with " · ",
on a line of GameTooltip (GameTooltipText, a game family whose Cyrillic member has no "·"). Fixed in core (lesson
70): a post-hook on GameTooltip's AddLine (UADD/SpfDots.lua) and U.Glue.Once (UADD/Glue.lua); check
`flow_spfdots.py --prove` step 6 (mutant `tip`).

Closed 2026-12-02 by the owner's in-game check (OpenMap flight-master tooltips, no boxes): OpenMap's
flight-master tooltip, last line starting with two boxes (owner's screenshot of 2026-12-01). Fixed (lesson 39
again: OpenMap's GoldKeys cut «К»/«м» in half; UADD_OpenMap/Tooltip.lua guards all 28 «Клік:»-style map
tooltip lines); check `flow_openmap_hold.py` "gold keys on" (mutant `goldkeys`) and
`tools.test_openmap_strings` test_gold_keys.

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
