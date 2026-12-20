# Lessons, part 16

## 106. An icon placed once after the English's width sat on our letters (BigWigs, 2026-12-20)

**What went wrong.** The owner's look at the /bw window: one ability row read «Вогняна», an icon, then «ул». BigWigs
puts a row's role icons after its label once, at the English's width + 5 (`check.text:GetStringWidth()`), and never
again; our wider word ran under them. The same look found more English on the same page, each from a known kind:
a row's label glued as "<spell> (|c...<short name>|r)" was asked whole, so it never matched (lesson 6); the boss
tabs' list header, the server's name, went to the routes and came back as UALL Forever's adverb «довіку.» (lesson 9);
the zone labels were never routed; the options page's slash commands and GitHub line were never rows, because our
scanner took `"\n" .. L.key` (Lua's `..`, two dots) for a field read `x.L` (lesson 42).

**Rule.** When an addon places something after a text by the text's width, measured once, re-place it each time the
text or its font changes (ours drawn, our font on; the English back, its font back), as the addon placed it.
A locale scanner tells `..` (a concatenation) from `.` (a field) before it skips a read.

**Fix.** `UADD_BigWigs/Rows.lua` (asked by `Gui.lua`): `Place`/`Watch` (hooks the CheckBox label's SetText, SetFont,
SetFontObject), `Tagged`/`Part`, `NO_WORD`, the "zone" kind; `UADD_BigWigs/Words.lua` `Peel` (edge spaces, atlas
icons); `tools/bw_locale.py` `uses` (`concat`); `tools/bw_rules.py` keeps the server's name English.

**Check.** `python3 tools/harness/flow_bw.py --prove`, step 15 (ability rows, role icons on, held and off, the list
header, a zone, the glued lines; `tools/harness/flow_bw6.lua`), its mutants "gui: role icons left at the English's
width", "gui: icons placed before the font changes", "gui: an ability row's parts never asked", "gui: the server's
name sent to the routes", "gui: a zone label asks no zone route", "words: spaces before a text not peeled";
`python3 -m unittest tools.test_bw_text` (a read glued after `..` is a row, a field is not).

## Later cases of older lessons

**Lesson 104 again, a stand-in's font model hid a dead module (Waypoint UI, 2026-12-20).** The owner reported the
in-world waypoint's quest title and objectives English on 2026-11-21; the objectives fix (e3059de) passed the flow,
and on 2026-12-20 the beam's title ("<quest>") and "140 yds" were still English, ClassicUA on, while the map pin's
tooltip showed the quest in Ukrainian. Not one Waypoint UI text on its waypoint or pinpoint was ever ours with
ClassicUA: Waypoint UI saves the file its "Game Font" had at its first run (`fontPath` = Fonts\FRIZQT__.TTF) and
finds it again in LibSharedMedia's list ("Friz Quadrata TT"), while ClassicUA's override re-fonts GameFontNormal.
Our Fonts.lua took any file other than GameFontNormal's for a font the player picked, so it kept the English and
said so once in chat (saved `fontNote`, never again). The stand-in modelled the choice by hand ("nil: the game
font") and the flow never ran ClassicUA's font, so both always matched. The saved data showed it all along:
`fontNote`, the missed record "english" on `WUIWaypointFrame.Footer.DistanceText` in FRIZQT__.TTF, the name net's
English quest titles and objective lines there since 2026-12-03. Rule: a gate that keeps English for the player's
choice runs on the addon's real code for that choice and with the game font as ClassicUA leaves it; the client's
own game file counts as the game font. A "kept English" note in saved data is read as a dead module, not as noise.
Fix: `UADD_WaypointUI/Fonts.lua` (`GameFile`). Check: `python3 tools/harness/flow_wp.py` step 18 (`flow_wp_font.py`:
the pinned customFont.lua, enum.lua and Preload.lua's UpdateFonts run at login under the installed ClassicUA's game
font), mutant `gamefile`.

**Lesson 5 again, a room the addon keeps for a column that is empty (OneForAll flight bar, 2026-12-20).** The
owner's shot: the bar's zone line said "Eastern Plaguelands" under «Каплиця Надії С…». OneForAll gives its place line
and the line below the room its time column leaves, set each second after the texts. ClassicUA's zone (about 101 px at
size 10) was wider than that room (about 98) and more than 5% wider than its English (86), so our fit kept the English.
But under the clock stands only the next stop's time, empty on this line. Rule: before a game name stays English for
want of room, look at what the addon keeps beside it; a column that is empty on that line is room. Take it only while
ours shows and the column is empty, put it back each time the addon sets its width again, and give the addon's own
room back when ours leaves (held, off). The place line is cut with "..." in English too (OneForAll's room, the clock
beside it on the same row): the addon's cut, not ours (lesson 75 again); its full name is in the bar's tooltip.
Fix: `UADD_OneForAll/FlightRoom.lua` (new), `Cards.lua` W.FlightNext. Check: `python3 tools/harness/flow_ofa.py
--prove` step 24 "flight zone:" (`flow_ofa_flight.lua`: the bar built and painted as Flights.lua does), mutants
`flightzone`, `flightwide`, `flightback`, `flighttime`.

**Lesson 2 again, labels an addon puts on game frames (OneForAll zone level on the world map, 2026-12-20).** The
owner reported "Level 53 - 60" at the map's top right more than once. OneForAll draws it on a nameless frame on
WorldMapFrame.ScrollContainer; its craft timer, on a nameless frame on UIParent, had the same gap (and a code comment
that said so). No walk root and no known parent reaches them, so the words in our data never went in, and a range
"53 - 60" was no value for the shared reader either. Rule: when mapping an addon, list every frame it makes on a game
frame (WorldMapFrame, UIParent, Minimap) without a name; each is a root, a birth hook or a reason in the code. A gap
noted in a comment is a bug to fix, not a note. Fix: `UADD_OneForAll/Born.lua` (new; at birth by place and stack,
ours within its room in a Cyrillic font). Check: `python3 tools/harness/flow_ofa.py --prove` step 29
(`flow_ofa_born.lua`, built as the pinned MapButton.lua and QoLExtras.lua build them), mutants `born*`.

**Lesson 2 again, the rest of that list (OneForAll's nameless windows on UIParent, 2026-12-20).** The fix above
listed two frames; a full sweep of the pinned code found five more nameless windows on UIParent with texts: its
shared drop-down list (every drop-down of its Settings and Gear Planner), its cascade filter menus, its "never
suggested" lists, its dungeon map settings and its info bar menus. All English: no root reaches them, and a comment
in Screen.lua said the drop-down was "under these roots". Rule: the list is the whole pinned code, every
`CreateFrame(..., nil, <game frame>)` and what hangs under it, each with its verdict in the lesson's commit; a
comment that says "reached" is checked by a flow. Swept (6.16.1): reached 7 (zone level, craft timer, these five);
no text 10 (three click catchers, a minimap button frame, the info bar's handle, two model probes, the map's quest
watcher, its map pins, the minimap border); numbers only 2 (the map's level range, nameplate quest counts); never
shown 1 (the AH tab's hidden holder). Fix: `UADD_OneForAll/Born.lua` (a nameless window on UIParent with `rows`
or `_ofaNoBG`, made by its files) hands each text to `Menus.lua` (new: the walker's hooks at birth, so its own
measure sees ours; an open list widens when ours comes later; the player's set names as typed; the never list's
title and item rows). Left: with the module off at login, windows built before it is turned on stay English until
/reload (Born installs only while on, lesson 37). Check: `python3 tools/harness/flow_ofa_menus.py --prove` (stand-in
`ofa/OneForAll/Menus.lua`, Lang.lua; SHAPES from the pinned Widgets, QoL, DungeonMap, InfoBar).

**Lesson 104 again, the gather that never said a module was dead (Waypoint UI, Mastercraft, 2026-12-20).** The owner
reported Waypoint UI's English again and again from 2026-11-21; each «перевірив» gather listed English texts one by
one, and nothing in it said the whole module drew no Ukrainian. The saved file said so all along: its font check's
one-time note (`modules.waypointui.fontNote`), and for Mastercraft today the kill switch (`health.off`, its last error in
the installed UADD). Tried on the owner's saved file: these two signs caught both, no false alarm; a third ("many
English game names we have, none Ukrainian") also hit three live modules, so it was left out. Rule: a module that
refused, gave up or was turned off in the installed build is printed first and last in the gather, with what it
means for the player, and the gather's exit code is not 0; a key a module saves that is not a plain setting is such a
sign. Fix: `tools/health_dead.py` (SETTINGS, SIGNS), `tools/missed.py` (block first and last, exit 3). Check:
`python3 -m unittest tools.test_health_dead` (a fixture of the file's shapes; every key a UADD_*/ module saves must be
in SETTINGS or SIGNS).

**Lesson 98 again, a secret number in a tooltip line's colour (Mastercraft, 2026-12-20).** The owner's saved data of
UADD 1.6.2: "TipTitle.lua:30: attempt to perform arithmetic on local 'r' (a secret number value", 31 errors, and the
kill switch turned Mastercraft off for the session (its English everywhere). Its AddLine hook asks every line of the
game's tooltip "is this Mastercraft's gold?" by the colour the caller passed; the client passes some colours as
secret numbers. type() still says "number", so the type test let it through, and the sum threw. Lesson 98 had covered
frame answers (IsShown, GetOwner), not the numbers a hook is handed. Rule: a number a hook is handed or reads from a
frame (a colour, a line count, a width, a size, a point) goes through U.Secret before any sum, compare or `..`; a
secret one takes the safe side (not ours, no fit, the line as it is). Fix: `UADD_Mastercraft/TipTitle.lua` Gold and
the line count, `Tooltip.lua` Typed and Line, `TooltipHold.lua` Shown, `Find.lua` Forbidden and Inside, `Screen.lua`
Fit, Box and Restore, `Kept.lua` Give, `Share.lua`, `Language.lua`, `LangRow.lua` Num. Check: `python3
tools/harness/flow_mc_shot1216.py --prove` step tt 9 (a secret red, green or blue, six times, then a secret line count,
with type() saying "number" as the client does: the title stays English, no error, the module stays on), mutants
`tt-secret` (the owner's line back) and `tt-count`.
