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

Known: over 500 shown texts losing one font in one call (made up; the real addon has 273): the rest in a few frames.
A closed window's texts get ours in that call too, 300 of them (a real click: 87); more wait a frame or two, and
a window with those shown again in the same call: boxes for one frame (made up).

Known, and no action of a player leads to them (our tests changed the font): an addon's own hook on a text that sets its
Latin file back after ours inside the same call, or a file set in the very frame our font went on: boxes for one frame
(the second on 4 Plater texts). And Ukrainian texts our font never went on and nobody noted (U.OwnCyr), drawn by the
addon itself in its own Cyrillic font: a Latin file set on them would stay, with boxes: Dungeon Journal's options, Wuber,
Questie's options, one EllesmereUI menu row.

Closed 2026-12-28 (found by UADD's own record in the owner's game, no in-game look), in 1.6.3 too: with ClassicUA's font
on, the middle dot of Shortest Path Forever's town service tooltip on the World Map. UADD_OpenMap put our font, which has
no dot, on that line and did not swap it. Fixed: UADD_OpenMap/Tooltip.lua (a fight too) and Popup.lua (players' notes in
the shared-pins question), lesson 70. Check: `python3 tools/harness/flow_openmap_nodes.py --prove` (`dot`, `dotfight`).

Closed 2026-12-28 (found by our own run, no in-game look), in 1.6.3 too: the game's Options, the list on the left: our
names of addons' pages had no font of ours on their rows, boxes without ClassicUA: Forever Quest Pins, Shortest Path
Forever, GTFO, GatherMate2, LiteMount, RareScanner, Scrap. Fixed once for all in the core, UADD/TreeRows.lua (drawn,
hovered, picked, a fight, off, a row used again), lesson 30; BetterBlizzFrames (new) uses it too. Check: `python3
tools/harness/flow_tree_rows.py --prove` (a cut per module), `flow_bbf_real.py` steps `tree`, `treefight`.

Closed 2026-12-28 (found by our own runs with the real addons' code, no in-game look), in 1.6.3 too (there longer): boxes
for a moment after a player changes a font live. (a) BetterBlizzFrames, "one font for all text", "Arial Narrow" saved,
then one without Cyrillic: 134 shown texts for one frame, now 0. Fixed: UADD/OwnFont.lua gives up to 500 shown texts our
font in that call, and a window opened a frame later comes first. The two picked seconds apart (review): 194 shown for
7 s, in a fight to its end, GTFO's too, now 0: an old record passed its Arial for ours (`U.FontStale`; `turnwalk`). (b) Dialogue UI, Font "Morpheus"
(the client's MORPHEUS_CYR.TTF) saved, then "Default": 26 texts for 5 frames, now 0. Nobody measured that file's
letters, so ours goes over it (`unmeasured`); its own Trajan file: the font objects are watched. Check: `python3
tools/harness/flow_font_sweep.py --prove` (mutants `objburst`, `ownvisible`), `python3 tools/harness/flow_dialogueui.py
--prove` (`unknown`, `fight`).

Closed 2026-12-28 (found by our own run with the real addon's code, no in-game look), in 1.6.3 too: WhatTheWhisper,
boxes that stayed. Its Font setting on "Friz Quadrata", "Morpheus" or "Skurri", picked or saved: 39 shown and 23
hidden texts were boxes at once, 62 still after 6 s. Our words go in through its own word table onto its 12 own font
objects, and nobody noted those texts. Fixed: UADD_WhatTheWhisper/Fonts.lua puts our file on those objects in the same
call its font is set, a fight too, and its own file back at off or in another language. All 14 fonts of its list and a
login with one saved: 0 boxes. After off about 10 hidden texts keep Cyrillic letters (its pooled rows, two buttons):
it writes them anew before it shows them (step `left`). Check: `python3 tools/harness/flow_wtw_fonts.py --prove`.

Closed 2026-12-28 (found by a review, no in-game look), in 1.6.3 too: an addon changes only its OWN font object, which
had Cyrillic, to a Latin file: boxes up to a second (1.47 s in a made-up run with 3000 texts), as we looked once a second.
To see it: Dialogue UI, Font "Arial Narrow", then System or Default: 26 texts for 5 frames, now 0. Fixed: UADD/OwnFont.lua
hooks each object a noted text follows; its shown texts get our font in the same call. And FRIZQT__.TTF on an
addon's own object passed as a game font family, which draws Cyrillic (only the box guard mended it, in about 3 s):
UADD/Glue.lua asks the object's name now. Check: `python3 tools/harness/flow_font_sweep.py --prove` steps 28, 29.

Closed 2026-12-28 (found by a review, no in-game look), in 1.6.3 too: an addon printed our Ukrainian from its OWN word
table while the chat's font had no Cyrillic. Fixed: the printed keys (each module's ChatKeys.lua) give the addon's
English then (UADD/ChatTable.lua, asked in the same call when a chat window or the font object it follows changes);
EllesmereUI, Dungeon Journal and Wuber ask at each call; TomTom's own waypoint titles stay English, saved ones go back
once. Check: `python3 tools/harness/flow_chat_table.py --prove`, `python3 -m unittest tools.test_chat_keys`.

Closed 2026-12-28, found by our own experiment with the real addons' code (no in-game look, rule of 2026-12-02), in 1.6.3
too, every module, on each text the core knows (the rest: "Known" above): an addon sets a font file BY HAND
(SetFont) on a text that shows our Ukrainian. Four holes, all in the core hook (UADD/Hooks.lua). (1) A file our glyph
table does not know (a player's SharedMedia font) passed as good: boxes. (2) FRIZQT__.TTF by hand on a text that has a game
font object passed as that object's family. (3) After 8 fonts in a text's whole life we gave up on it, so a size slider left it
for good without our font. (4) A font set in the frame between our font and our hook was never looked at (a Plater prompt: «Ні»
is too short for the box guard, so boxes for good). Fixed: any file by hand that we do not surely know to have
Cyrillic gets ours in the same call; tries are counted per frame, not per life; a text is looked at once when its
hook goes on; the texts left on the addon's own font (UADD/OwnFont.lua U.OwnCyr) have the hook too. When an addon's own
hook fights back inside one call and wins, the text goes English for the session, or, when no English of it is
known, gets ours a frame later. Off gives the player's file back. In a fight a secure frame's text
cannot be changed: it waits for the fight's end. Check: `python3 tools/harness/flow_font_sweep.py --prove` steps 23-27
(mutants `handunknown`, `handfamily`, `handframe`, `handlook`, `handshared`, `handcap` and more), `python3 -m unittest tools.test_hooks`.

Closed 2026-12-27, found while fixing the font objects' case below (no in-game look, rule of 2026-12-02), in 1.6.3 too:
the chat, when an addon set a font with no Cyrillic on it. UADD's own messages, the lines our modules translate and what
Questie prints from its l10n table were boxes. Fixed: before each line UADD asks whether that window's font draws it
(UADD/Print.lua U.ChatDraws); only when it surely does not, a translated line goes out in English as the addon wrote it,
UADD's own in Latin letters (U.ChatLatin), Questie's in English at the source (UADD_Questie/ChatWords.lua). The chat's
font and lines others print are never touched, nor what Questie sends to the group. FRIZQT__.TTF set by hand on the chat
and its object counts as Latin; only the client's own ARIALN.TTF is let through. A line printed before the font changed
cannot change: not a case of its own. Check: `python3 tools/harness/flow_font_chat.py --prove` (mutants
`chathook`, `family`, `printed`, `own`, `questie`, `inside`, `sent` and more),
`python3 -m unittest tools.test_questie_chat` (a new key that Questie prints).

Closed 2026-12-27, found by the review of the font objects' case below (no in-game look, rule of 2026-12-02), in 1.6.3
too: a text of ours on the ADDON'S own font object, which had Cyrillic, so ours was not put on it, after a sweep gave
that object a Latin file: boxes till a fight's end, or up to 10 minutes after many changes in a row. Fixed: such texts
are noted (UADD/OwnFont.lua U.OwnCyr, asked by the core and the modules where they leave a font on) and get our font, at
most 60 a frame, the shown ones first, then the hidden ones: from the frame after a sweep on, in a fight or not, else
from the next look, once a second (U.OwnFonts). A secure button's text waits for the fight's end. A text with a file or
size set by hand over its object is looked at by itself, also with the object's own file and size. The font changed again
while a text's own goes back: no text stays in boxes (before: 589 of 3000 for good). The box guard's repair of such a text
keeps its own font too, so it comes back with the English. How long boxes may still show: "Known" above. Check:
`python3 tools/harness/flow_font_sweep.py --prove` steps 14-22 (mutants `own`, `ownframe`, `owntick`, `owneach`,
`ownlater`, `ownopened`, `ownguard`, `ownsame`, `ownanew`, `owndraws`, `ownslow`, `ownhidden`, `ownfirst` and more).

Closed 2026-12-27, found by a review (a probe; no in-game look, rule of 2026-12-02), in 1.6.3 too, every module: an
addon that puts one font on all of the game's text (BetterBlizzFrames, EllesmereUI) sets its file on every font object
of GetFonts(), ours too (UADD_CyrFont*, UADD_CyrFontB*, UADD_AltFont*). With a file that has no Cyrillic our Ukrainian
on screen turned into boxes, and the kept objects went on new texts unread. Fixed (the chat and the addon's own objects: above):
UADD/FontObject.lua U.KeepFont (a post-hook on each object of ours puts our file back in the same call), U.FontTick
(every object of ours read once a second and put back, a fight too, so it holds also where such a hook does not run:
boxes for a second at most), U.KeptFont (read back before it is used again; Font.lua, ButtonFont.lua, CharFix.lua), one
more draw for texts on the addon's own object, after a fight (docs/LESSONS18.md lesson 114). Check: `python3
tools/harness/flow_font_sweep.py --prove` (texts shown, off, at login, the font set again and again, a fight, the hook
dead, a real module; mutants `hook`, `loginhook`, `button`, `alt`, `redraw`, `readback`, `tick`, `lost`, `adopt`,
`deadtick`, `deadfirst` and more).

Closed 2026-12-27, found by our checks (test_harness "no boxes on screen: qgame"; no in-game look, rule of 2026-12-02),
in 1.6.3 too: Questie 12.22, the text of its own yes/no questions (Modules/Libs/AddonDialog: delete a note, hide a
quest, reset, a profile, the language, reload). The text is ours from Questie's l10n table, the font was the game's:
only the two buttons got ours. Fixed: UADD_Questie/GameMenus.lua Popup calls ControlFont.Label on it. Check:
`python3 tools/harness/flow_questie_gamewords.py --prove`, step "every question of Questie's" (all of them, held, after
off; mutant `asktext`); run alone, that flow now counts boxes on the whole screen too.

Closed 2026-12-24, found by our checks before the module was ever installed (harness flow_wub.py, boxes.lua; no in-game
look, rule of 2026-12-02): Wuber, after `/uadd wub off`: an English line with a Cyrillic player name and a " · "
("+50s from <name>. Tonight: 5g · 2 riders"). Such a line needs our file (Wuber's Inter is Latin only), and our file has
no "·". Fixed: UADD_Wuber/Net.lua Font calls core U.Glue.Watch on it (lesson 51), Labels.lua TextOf reads through
U.Glue.Real. Check: `flow_wub.py --prove` step "names" (mutant "a dot our font lacks beside a name").

Closed 2026-12-22, found by our checks (the /uadd audit self-test of 2026-12-21 20:37, UADD 1.6.2, and harness
flow_mc_shot1221.py "dot"; no in-game look, rule of 2026-12-02): Mastercraft, a tooltip line of ours with a character
our Cyrillic file lacks: " · " (U+00B7, as in its time and how long ago, GameTooltipTextLeft2), also ʼ or another mark
in a name from UALL Forever or ClassicUA. UADD_Mastercraft/Tooltip.lua Put gave the line our font but never ran CharFix,
so the mark drew as a box. Fixed: UADD_Mastercraft/TipChar.lua ns.TipChar, called from Tooltip.lua Put once our font
took: core U.TipFix (a look-alike in the file drawn, else the mark dropped, no font switch), read again; a letter no
font of ours draws keeps the whole line English. `said` holds the text really shown, so the hold key, off and Back
still match it. Held, the same hole: the English stays in our font (owner, 2026-11-27), and its player line
("Mastercraft · <profession> <skill>", Glue.lua NetTip) or a time with " · " drew the dot as a box, also when the
tooltip was filled again while held. Fixed: UADD_Mastercraft/TooltipHold.lua Want/HeldText put that English through
ns.TipChar too, kept as the line's English (Settle, off); a letter our file lacks there: its own font back, forced
(lesson 76 again). Check: `python3 tools/harness/flow_mc_shot1221.py --prove` steps "dot: ..." (boxes.lua's glyph
check before, while held, filled again while held, after release); mutants `dot` (Put without TipChar), `dotheld`
(held English not through CharFix) and `dotrefill` (a refill while held no longer knows that English) fail them.

Closed 2026-12-22, found by our checks (harness flow_gq.py "window 7b"; no in-game look, rule of 2026-12-02):
GearQuest Forever, its new Filter window (GearQuestFilterWindow, opened from the main window): labels with no font
call of their own (GameFontNormalSmall and the like: «Усі», «Лише», play-style names, side rows, button labels) got
our Ukrainian from Locale.lua but kept the Latin file, since the module put our font only where GearQuest calls its
own font helpers. Fixed: UADD_GearQuestForever/Filter.lua, post-hooks on its window's build and refresh and a pass in
Module.lua's on/held/off steps: each text there that shows Cyrillic gets our font through the core (U.CyrOnLocked,
else U.CyrOnOwn, read back; a button's label in every state), its own font back when it does not; a Cyrillic text no
font took gets its English (lesson 32 again). Check: `flow_gq_window.py --prove` step "window 7b" (mutants
`filterfont` cuts the pass, `filterrefresh` the refresh hook).

Closed 2026-12-16, found by our checks (harness boxes.lua, run.py "no boxes on screen: ql" and "qctl"; no in-game
look, rule of 2026-12-02): Questie, any options tab opened for the first time (Settings > AddOns > Questie, or its
own window), in or out of a fight: Questie builds the tab in a hidden scroll box and shows it when done; our look came
up to 0.1 s later, till then our Ukrainian showed in Questie's own fonts. Boxes: titles with a size set by hand
(SetFontHeight pins the Latin file, lesson 44) and button labels (lesson 46); 50 texts. Fixed, for plain GameFont*
labels too: UADD_Questie/HeaderBorn.lua hooks that scroll box's OnShow at its birth and runs the look at once
(HeaderWait.lua H.LookNow). Check: `flow_controls.py --prove` step
"boxes: options tabs" (mutant `lookshow`).

Closed 2026-12-16, found by our checks (harness boxes.lua, "no boxes on screen: pll" and "chaos UADD_Plater"; no
in-game look, rule of 2026-12-02): Plater, its options window's language list: «Українська» picked again in a fight
after another language showed «Українська» in its Latin file until the fight ended. Its dropdown's Selected sets the
language's font by hand when the language changed since the label's last pick (the pinned framework's dropdown.lua
does the same), and our font fix ran only in our redraw, which waits for combat. Fixed: UADD_Plater/Language.lua
Fix, a post-hook on that dropdown's Selected: our name in our file at once (U.CyrOnLocked, then U.CyrOnOwn, read
back; else "Ukrainian"), in combat too (lesson 36 again). Check: `flow_pl_lang.py --prove` step "pll 7 ours picked
again in the fight" (its mutant cuts the hook).

Closed 2026-12-16, found by our checks (harness boxes.lua; no in-game look, rule of 2026-12-02): Questie, its
options (Settings > AddOns > Questie, or its own window) opened for the first time during a fight: every tab built
then showed our Ukrainian titles, descriptions, slider texts and buttons in Questie's own fonts (GameFontNormal,
GameFontNormalMed1, GameFontNormalSmall2, GameFontHighlight) until the fight ended (8 of 295 texts in ours):
UADD_Questie/ControlFont.lua and HeaderButtons.lua did nothing in combat. Fixed: in combat a Ukrainian text gets our
font at once (one FontString of an options window, no secure frame); only a give-back and the full look again wait
for the fight's end. Check: `flow_controls.py --prove` step "combat: options tabs" (mutants `combatwalk`,
`combatset`, `combatbutton`).

Closed 2026-12-15, found by our checks (no in-game look, rule of 2026-12-02): GearQuest Forever, its Orders page, a
header «Замовник: <name>» whose name, as the player typed it, held a mark our Cyrillic file lacks (· ʼ −) drew a box:
Rows.lua Label put our font on it, nothing swapped the mark. Fixed (lesson 51): Label calls core U.Glue.Watch on a
header that took our font (the exact text back when its font goes back); Screen.lua's walk reads through
U.Glue.Real. Check: `flow_gqf_marks.py --prove` (mutant `glue`).

Closed 2026-12-15, found by our checks (no in-game look, rule of 2026-12-02): GearQuest Forever, a game name from
the sources with a mark our Cyrillic file lacks (ʼ U+02BC, ClassicUA's apostrophe; · U+00B7; − U+2212) drew a box:
its Orders rows (an item name, UADD.UALL.Item), its profession filter rows and its context line's spec word
(UADD.UALL.Text). The module set them by its own SetText (Glued.lua SetRaw), which no core hook sees, with no
U.CharFix. Fixed: Glued.lua Drawable (core U.CharFix.Fix; a letter it lacks: English), used by Rows.lua, Window.lua
ProfWord and Specs.lua Word. Check: `flow_gqf_marks.py --prove` (mutant `charfix` fails box_cases and "no boxes on
screen").

Not a case, 2026-12-13 (cause known, a harness artifact): 2 LiteMount texts («Новий профіль» on a protected button of
LiteMountProfilesPanel, «Квікс-дрейф» on a Falling row) flagged after a dropped flow change opened the hidden panels at
each read. Both are test objects of the `sgiveup` step (flow_litemount_shots.lua shotGiveUp), flagged only in its mutant
game, which cuts the English put-back of UADD_LiteMount/Fonts.lua (Fixed) on purpose. Without the cut: no hit.
Notes: local/perf-hold/NOTES.md.

Not a case, 2026-12-10 (cause known, a false alarm): the selftest (`/uadd test` → «Самоперевірка вікон») flagged
13 OneForAll texts as boxes at «Ч» (U+0427). The font draws «Ч» (run 172.27 vs runbox 184.00; fontTools:
afii10041.001). Cause: UADD/SelfTestWalk.lua T.Glyphs takes Glyphs.lua's raw `rec.boxes`, width ties included,
instead of the run-settled set (UADD/BoxChars.lua Real()). Fixed with the selftest redesign.

Closed 2026-12-09, found by UADD's box detector (no in-game look, rule of 2026-12-02): Details! Damage Meter,
the title of its options preview window (DetailsAttributeStringInstance90, «Завдана шкода») drawn in its own
Accidental Presidency.ttf, which has no Cyrillic. Cause: the addon sets its font file by hand (SetFont) after its
text, and again a second later; the walker hooked only SetFontObject, and the core's font hook skips a file the
glyph table does not know. Fixed in UADD_Details/Screen.lua (a SetFont post-hook on each text we answered, as its
Cooltip has; detached windows 90-120 are roots); check `flow_dt.py --prove` step 4 (mutant `setfont`).

Closed 2026-12-04: OpenMap World Map zone label after `/uadd openmap off` (a harness stand-in fault, found by
the render oracle; check `flow_openmap_hold.py --prove`, mutant `pathback`), and both stack overflows of
2026-12-03, closed by the owner's in-game check (233cdca): core NameNet on a Dungeon Journal map pin (lesson 73;
`tools.test_name_net`) and Road to Sixty's map with thousands of regions (UADD/Guard.lua U.Regions/U.Children
count first, cap 4000; `tools.test_walk_overflow` and the chaos rts recipe).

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
