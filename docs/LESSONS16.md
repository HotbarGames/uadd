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

**Lesson 104 again, a button the stand-in did not make the real way (Mastercraft, 2026-12-20).** The owner saw the
share button on Mastercraft's recipe card in English, the module on. Share.lua had our word since 2026-12-16 and its
flow step passed, but the module never reached the button. Two causes, both in how Find.lua finds texts. The card is
a named window Mastercraft makes when the profession window first opens: after the login scan, so it was never a
root and got no walk when it shows. The button is the game's own, made from a template, and the client makes a
template's label with no CreateFontString call, so the hook that finds new texts never saw it. The stand-in made the
label with CreateFontString, so the step passed on code that could not work in the game. Rule: a stand-in makes each
frame the way the pinned code makes it (a template button from its template, a window at the moment the addon makes
it); a module that finds its texts through its windows also watches for those windows made later, and for frames
made on them later. Fix: `UADD_Mastercraft/Find.lua` (`Root`, `OnNewFrame` on U.OnNewFrame: a window of ours by its
name, or a frame made on one; the walk on the next frame, never in combat); `tools/harness/wow_button.lua`
(`H.quietTemplates`: a template's label made with no hook, as in the client; `SharedButtonSmallTemplate`); the
stand-in's `RecipePanel` and `ShareButton`. Check: `python3 tools/harness/flow_mc_shot1216.py --prove` step share 1
(the card made after login, the button a second later), mutants `share-frame`, `share-root`, `share-late`. Open: the
other flows still make template labels through the hook (the flag is off unless a flow sets it).

## 107. A fix is done when the player's data shows it, not when the checks pass (all modules, 2026-12-20)

**What went wrong.** Among the problems the owner reported up to 2026-12-20, 6 were fixes that did not take: the
checks passed, the commit landed, and the owner's next saved file still held English rows on the very frame the fix
named (Waypoint UI's pinpoint: rows from 2026-12-13, a week before the owner said it again). 8 more were in the saved
file days before the report. Nobody read it that way: tools/missed.py listed each module's rows by
count, with no time, no frame for missed texts, and nothing tying a row to the fix it should have ended. The rows
kept only their first-seen day.

**Rule.** After each play session the lead runs `python3 tools/triage.py` (it reads the saved file and git log). A
fix is done only when no row of the frame it names is seen in a session loaded after it. Every new row gets a verdict
(ours-fix, on-purpose, not-ours, name-no-source, or `fixed <hash>`); a "fixed" row seen again after that commit is
shown as a fix that did not take. The recorder keeps, per row, when it was last seen (UTC) and the UADD version then,
and the frame path of missed texts; each session's load time is kept, so a row seen before a /reload into the fix
does not count against it. It still records only while `/uadd missed on`, once per text per session.

**Fix.** `UADD/Missed.lua` (`l`, `lv`, text rows' `p`, `missed.loads`, `U.MissedLoad`), `UADD/Watch.lua` (`l`),
`tools/missed_read.py` (reads them), `tools/triage.py` (new: DEAD OR OFF first, FIX DID NOT TAKE by the module's
folder and a frame word of 5+ letters, not generic and not the addon's own name, in the commit's changed lines or
message; commits touching more than 4 module folders and the one that made the module are left out; NEW ROWS without
a verdict; `--mark`, `--brief`; verdicts in git-ignored `local/triage.tsv`). On the owner's file of 2026-12-20 it
flagged 14 fixes, among them Waypoint UI's from 2026-12-13 and OneForAll's flight bar.

**Check.** `python3 -m unittest tools.test_triage` (a made-up file and git history; mutants: no frame-word rule, no
session load, verdicts ignored, a "fixed" row never shown again, a verdict that never quiets) and `python3
tools/harness/flow_missed.py` (last seen, version, path and load kept once a session; moved in a new one).

## 108. Ours ended English in the game, and no record said why (all modules, 2026-12-20)

**What went wrong.** OneForAll's oil card title stayed English in the owner's game ("Minor Wizard Oil", ClassicUA on,
the line below ours), at a commit where every offline run, with the real ClassicUA, the live OneForAll and the
owner's saved files, showed «Слабка чарівна олія». The route, the width, the fit, the box guard and old code were
ruled out one by one; the lead left was UADD's 64 Cyrillic font objects (`UADD/Font.lua` CyrObject) used up, since
the title is the card's only text at its size. Counted with every module loaded (load_bench's game, 47 modules): 2
objects after login, 4 after every window shown and every bench scenario. The harness's sizes are few and whole, so it
neither confirms the lead nor rules it out for the real game. Each try cost an agent run, and the owner's saved file
could not say which of six reasons sent the text back to English.

**Rule.** Where a module's text had our Ukrainian and still ends English, the code that sends it back says why, in
one short row (`U.Lost(mod, en, why, fs)`, `UADD/Lost.lua`): `route`/`later` (no source, or "not now"), `width`
(the module's fit), `cap` (our 64 font objects or button copies used up), `font` (a Cyrillic font did not take),
`button` (protected, or a state kept its font), `box` (the box guard gave it up), `back` (the addon's SetText kept its
English). Data about play: it records only while `/uadd missed on`, once per text and reason a session, at most 60
rows, wiped by `/uadd missed clear`; off it is one call and one test, only on paths that already fall back. Font.lua
keeps the last reason (`U.FontWhy`) and the count made (`U.FontMade`); the core walker (`UADD/Walk.lua` Apply,
English), `U.CyrFix` and OneForAll's card title and labels (`Cards.lua`, `Screen.lua`) call it.
`tools/health_lost.py` prints the rows in the «перевірив» report, the font count, and FONT CAP REACHED at 64.

**Check.** `python3 tools/harness/flow_lost.py --prove` (core alone and a made-up walker module: off saves nothing;
back, box, cap with "64/" said; once a session and 60 rows; the report; clear; a mutant for each),
`python3 tools/harness/flow_ofa.py --prove` step 24 "title: ends English with /uadd missed on" (route, width; mutants
`cardlost`, `cardlostwide`), `python3 -m unittest tools.test_health_lost`. Answered by the owner's next session: `width`
(lesson 5 again, below).

**Lesson 5 again, room kept for a button that is not there (OneForAll, 2026-12-20).** The oil card's title stayed
English after each /reload, the third report. The owner's saved row (lesson 108) said `width`: the route had answered.
`W.BuffTitle` left room for the card's snooze button always (26 of the 202 beside the icon), but OneForAll hides it by
default (`buffSnoozeBtn = false`), and «Слабка чарівна олія» took about 180 of the 176 left (the shot: the English about
146). A "too wide" was never asked again, and OneForAll sets the title only when an aura changes, before it lays the
card out and shows or hides that button (QoL.lua checkBuffs: `c.spell`, `c.title:SetText`, `layoutCard`,
`c.zz:SetShown`). Offline it never showed: the harness draws GameFontNormalLarge at 12, so ours took 110 of 176; its
cards had no button. Rule: a room counts only the neighbours shown now; a "no" that hangs on layout the addon does
after its SetText is asked again (CardWait.lua's retry). Measure near the limit in the client's own size, not the
stand-in's. Fix: `UADD_OneForAll/Cards.lua` (`Zz`; `Later` on width). Check: `python3 tools/harness/flow_ofa.py
--prove` step 24 "title: no snooze button shown" and "beside its snooze button", mutants `cardzz`, `cardwidewait`.

**Lesson 5 again, a room that is not known is no final no (GearQuest Forever buttons, Pawn scale rows, 2026-12-20).**
Two sites kept English when they judged ours too wide, and said nothing (no `U.Lost` row). GearQuest's faction and
spec buttons (`Window.lua` Fits) took width 0 or nil as "no", so a refresh before the layout kept English for good;
Pawn's rows (`ScaleSelector.lua`) took only the row's width or the English, with no later ask for a row at width 0.
Both hosts have fixed-size buttons that cut a longer text (`UIPanelButtonTemplate`, a 150-wide line), so a real fit
test stays. Rule: a room that is nil or 0 is asked again (GearQuest: 2 s timer, 5 times, not in combat; Pawn: its
3 s retry); ours is also taken when no wider than the English x1.05 + 2; each remaining refusal calls
`U.Lost(mod, en, "width", fs)`. Fix: `UADD_GearQuestForever/Window.lua`, `UADD_Pawn/ScaleSelector.lua`. Check:
`python3 tools/harness/flow_gq_window.py --prove` step "window 6" (`flow_gq_width.py`; mutants `waitnil`, `enbound`,
`lostcall`, `unknownno`) and `python3 tools/harness/flow_pawn_scales.py --prove` step 14 (`flow_pawn_room.py`;
mutants `selenglish`, `selunknown`, `sellost`).

**Lesson 5 again, fit the real room, never "no longer than the English" (OneForAll, every site, 2026-12-20).** An
audit of OneForAll's width tests found the same fault in five forms. Its small-caps titles (`Caps.lua`) were refused
whenever ours was wider than the English x1.05 + 2, though most stand in rooms far wider (a 400-wide recipe box, a
600-wide setup window); its column heads always kept 16 px for a sort arrow, also on columns without one, and a
right-aligned head was held to the column width where OneForAll itself gives it 999. A "no" stuck for good: Caps
kept `r.bad`, a flight bar's place was judged before its host set its width, a craft label with no room yet was a
no, a trainer window at width 0 was a no. Only the cards and Screen said why (`U.Lost`), with no numbers. The
harness drew every font at 12, so nothing showed near the limit. Rule, one for every site (`Fit.lua` `F.Verdict`):
ours is taken when it fits the real room (only the neighbours shown now: an arrow only where that column has one),
or when it is no wider than the English x1.05 + 2 where the English does not fit either; a room not known yet is
"ask later" (after the host's `SetWidth`, or a few short timers, never in combat), never a kept no; each refusal
calls `U.Lost(mod, en, "width", fs, {ours, room, en})`, saved as "ours/room/en px". Measure the English in its own
font, not the Cyrillic one. Measured (step 30): small-caps titles English 18 of 45 before, 2 now; card titles 2
of 58 and flight stops 25 of 67, before and now (those are really too wide). Fix: `UADD_OneForAll/Fit.lua`
(`Verdict`, `Take`), `Caps.lua`, `CapsRoom.lua`, `Cards.lua`, `Screen.lua`, `Born.lua`, `Trained.lua`,
`UADD/Lost.lua`. Check: `python3 tools/harness/flow_ofa.py --prove` step 30 (`ofa_room.py`, `flow_ofa_room.lua`:
every caps title, card title and flight name at its real size and room fails when refused though it fits;
mutants `capswide`, `capsroom`, `fitspill`, `fitenfont`), step 28 heads (`headroom`, `headopen`, `headlate`,
`fitunknown`), step 24 (`flightagain`, `cardlostwide`, `lostpx`), `python3 -m unittest tools.test_health_lost`.

**Lesson 48 again, a kept screen redraws into known frames (Road to Sixty, 2026-12-21).** `/uadd audit rts` showed
the Stats screen's Life page all English, no miss noted. Each screen is a nameless frame on its window, made once and
kept hidden; its tab shows it and the redraw sets texts on frames that already exist, so no walk ran. Rule: each
kept screen gets an OnShow hook that walks it on the next frame; later ones are hooked when a nameless frame
appears on the window. Fix: `UADD_RoadToSixty/Screen.lua` (`HookViews`). Check: `flow_rts.py --prove` step 26,
mutant `viewshow`.

**Lesson 56 again, a gear bar's item name (Road to Sixty, 2026-12-21).** The same audit: about 73 item names English
on the Gear timeline. A bar keeps its top frame as `.top` and its name as `.text`; the reader knew only `.name`,
`.title`, `.value`. Fix: `UADD_RoadToSixty/StatsCells.lua` (`BAR`, the Item route). Check: step 26, mutant `gearbar`.

## 109. The word check saw only short labels, so one sentence had two words in two modules (all modules, 2026-12-21)

**What went wrong.** Lesson 79's check (`--follow`) compared modules only for labels of 1-3 words. A sentence or a text
with a slot was never compared across modules, so 195 English texts shared by 2+ modules read differently, and 8 of
them were the same meaning in other words: «параметр» (Leatrix Maps) and «опція» (Leatrix Plus) in four sentences;
«Ви не в групі» and «Ти не в групі» (WoW Fitness spoke to the player as «Ти», 45 texts against 3402 with «Ви»);
«Усього» and «Разом» for Total; «через» and «за» for a time. A scan of the rest found 14 more (trainer «Тренер» /
«Вчитель», skill «навичка» / «вміння», Bar «смуга» / «панель», craft, guild members, wait, soon, the Default profile).
The address form had no glossary entry, so nothing could fail.

**Rule.** The same English text in 2+ modules (a sentence or a slot text too) has one wording. `follow` now also
compares such texts (rule "text"): two Ukrainian texts of one English fail when they differ at exactly one word place
(one word with no form in the other, the rest the same: `word_swap.swapped`); forms, one text saying less, other
wording at 2+ places, agreeing pronouns («цей/цю») and time units («хв») pass. The same `word_allow.py` entries (SENSE
with a reason) allow a case: the key is the hash of the normalised English. The glossary has the address form
(`ui.address_you`: «Ви») and `ui.option` («параметр», «опція» banned in Leatrix Plus).

**Fix and check.** `tools/word_swap.py` (`swapped`, `text_compatible`), `tools/word_match.py` (`follow_units(texts=True)`),
`tools/word_allow_text.py` (the allowed cases),
the 8 words and the 14 above fixed in each module's review files and rebuilt. Check:
`python3 -m unittest tools.test_glossary_follow` (mutants: a split sentence, a split slot text and a split «Ви/Ти»
must fail; forms, rewordings and units must pass; with the text pass removed 4 tests fail).
