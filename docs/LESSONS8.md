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

## 68. The game-health report read the pinned copy for UADD's own install (tools/missed.py, 2026-12-02)

The report asked `addons_dir()` which UADD was installed and whether it dates repairs. That gives the pin, which holds
the translated addons and no UADD, so an old count (209 repairs) was shouted as if live. Rule: facts about the
installed UADD (version, guardLast) come from the live game folder (`$UADD_ADDONS_DIR`, else
`addons_path.live_dir()`); the pin is only for the translated addons. Fix: `health_report.game_health`, called by missed.py. Check:
`tools/test_health_report.py` GameHealthDir (pin without UADD, live with it).

**Lesson 22 again, a mutant that measured the PC (2026-12-02).** The Dungeon Journal check "mutant settle" (the
collection without its wait for a late ClassicUA must keep UALL Forever titles) passed alone (552 such titles) and
failed in the pre-push run (0). The collector does `BUDGET_MS` of real-clock work per frame, while ClassicUA's
retry waits 3 game seconds: under the push's load fewer names were done before the retry found ClassicUA, so the
mutant had nothing wrong left to show. Rule: as for frame counts, a flow whose result depends on how much work fits
before a game-time wait lifts the per-frame budget first. Fix: `tools/harness/flow_dj_cua.py` `late` sets
`UADD.Collector.BUDGET_MS` to 1e9. Check: the same mutant, now steady (552 UALL Forever titles, the real game 0).

**Lesson 6 again, a tooltip gate that let every "ends in a date" line in (Road to Sixty, 2026-12-02).** The item
tooltip's cheap gate (`Tips.lua` `T.Maybe`) passed any line whose tail looked like a when, so every such line of any
addon went to the readers; and a quest title the route gave back with Latin left in it filled a slot as if it were
ours. Rule: the gate makes the same cuts as the reader, hashes only: a tail key we have, our exact word before
", ", or a known head; a route's answer with Latin letters left is no answer (whole English). Fix:
`Tips.lua` `WornMaybe`/`LeftMaybe`, `JournalParts.lua` `Route` (titled). Check: `flow_rts.py`, step 15 and mutants
`tipsgate`, `tipswhen`, `questlatin` (stub "Mixed Quest" and three made-up lines the gate must refuse).

## 69. A tool did something other than asked, and said nothing (tools/harness/run.py, tools/modules.py, 2026-12-02)

`run.py UADD_Pawn` ignored the module name and ran the whole harness (about 15 minutes); three agents did that
in one day and read a failure of another module as theirs. `tools/modules.py` matched the short key "lm" to
LiteMount (and "ls" to LayerSwap), so Leatrix Maps's and Leatrix Sounds's generator and tests were listed under
the wrong module, and an agent ran the wrong tests. Rule: a tool refuses an argument it does not use, with the
command that does it (exit 2), and a lookup by short name refuses or names an alias when two things match.
Fix: `run.py` main (only `--fresh`), `modules.py` ALIAS. Check: `tools/test_jobcache.py`
test_run_refuses_a_module_key; `tools/test_modules.py` (capitals two modules share must be in ALIAS).

## 70. Our names in another addon's line, drawn by a game font family (Shortest Path Forever, 2026-12-03)

The owner saw «Асоран▯ Зазубрена Стріла» in Shortest Path Forever's Nearby services rows on the World Map. That
addon has no module of ours, but its rows hold Ukrainian anyway: UADD_Questie writes our NPC and item names into
the Questie database, and the addon reads them there and joins them with " · ". Its texts are on game font
families (GameFontHighlightSmall), which draw a Cyrillic line in their Cyrillic member, FRIZQT___CYR.TTF: the same
file as ours, with no dot (lesson 51). U.Glue knew "our file" only by GetFont, which names the family's Latin file,
and nothing watched that addon's texts. Rule: a name we publish into another addon's data makes that addon's lines
ours to keep drawable, module or not: a Cyrillic text on a game family counts as drawn in our file (U.Glue's family
rule), and a core watch scoped to that addon's own frames (by name at birth, U.OnNewFontString; one walk at install,
UADD's or the addon's ADDON_LOADED, for older ones) puts U.Glue on them, as a box guard: always, no module key. Its
Latin lines keep the dot exactly. Our audit then found the same join on its map pin tooltip (UI/TownServices.lua
EntryLine): a line of the game's tooltip, a game frame filled inside the client, so no text hook sees it. There:
one post-hook on GameTooltip's AddLine, cheapest first (a plain find of the dot, then Cyrillic), and U.Glue.Once
swaps that line while drawn in our file; no English back, since the tooltip is filled again on each show. Fix:
`UADD/Glue.lua` FamilyCyr and Once, `UADD/SpfDots.lua`. Check: `flow_spfdots.py --prove` (a stand-in panel and pin
tooltip, GetFont naming the Latin file and the member: both), mutants `family`, `watch`, `walk`, `tip`.
Again on 2026-12-28 (our font put on after the look): the end of `LESSONS17.md`.

## 71. A page first built while the key was held stayed English (Questie options, 2026-12-03)

The owner held Shift over Questie's options window: English, right. Let go: it stayed English. Questie builds each
page (a tab of its own window, a page in the game's settings) once, on its first show, and never again. A tab first
shown while the key was held was built with l10n speaking English (and quest names through our English wrap). On
release we put back only the labels we had swapped ourselves, so the new page kept its English for the session.
The check opened the window before the key and never switched tabs while held, so nothing failed.
Rule: the hold key's release fixes what was built during the hold, not only what it swapped. Keep each of the
addon's own frames shown while held (hidden later too); on release give each label that shows exactly the English
of one key of ours (or a name we made English while held), marks kept, its Ukrainian, read the font back, and put
the English back where no Cyrillic font took (lesson 45). Texts the page keeps in its data, not on a label (Questie:
each control's item, `control.itemData`, read again by its hover tooltip and a refresh), the same way, exact keys
only. After combat only (lesson 36), and only while the module is still on. A check that holds the key must also
open, build and switch pages while held, and hover them after release.
Not turned back: a format key (Questie's table value, the Journey's title) gave a filled text with no key, so it
stays English, whole. Dropdown entries are not built with the page (the tab's lists, or a function at menu open), so
they need nothing. Each window root gets its own walk limit (4000 frames), so a big page never starves the next.
Fix: `UADD_Questie/OriginalBuilt.lua` O.HeldShown, Restore, O.UkrainianLabel, O.UkrainianItem;
`OriginalWindows.lua` O.Shown, O.Walk, the ShowFrame hook; `Original.lua` O.EnglishName (O.MadeEnglish). Check:
`flow.py` "page built while held" (`flow_original_held` tab_built_held: left shown, hidden before release; labels
and hover tooltips), "window opened while held" (windowHeld: the search hint); mutants "Restore cut", "item
write-back cut", "ShowFrame hook cut" run in the same step and fail as wanted.

**Lesson 60 again, an update moved every line range (Road to Sixty, Leatrix Maps, Leatrix Plus, 2026-12-02).** The
rules files took texts by line ranges of the pinned files. Each update moved the lines, so kept texts showed as
"gone" and debug lines came in as new. Rule: anchor a range by content (a function's first line, a key), never by
a line number alone; a rules file names the version it was anchored on (PIN). Fix: `rts_source.py`,
`lm_rules.py`, `lp_rules.py` re-anchored. Check: drift after `--update-versions` shows 0 new and only real "gone".

**Lesson 2 again, a title found only by its font object (Questie options, 2026-12-02).** The owner saw a box for
«і» in the options page titles: HeaderFont.lua found a title only by its font object and never read the font
back, so a title drawn in another object kept a Latin-only font. Rule: find the label by its place too, read the
font back after the swap; not ours: U.CyrOnOwn; no take: English. Fix: `UADD_Questie/HeaderFont.lua`
IsHeaderText, Fix, Apply. Check: `flow.py` late_header, mutants `noobject`, `handset`.

**Lesson 2 again, a label outside every walk root (Leatrix Maps, 2026-12-02).** The zone button sits on a nameless
title bar of nameless buttons on the World Map, so no walk reached it. Rule: hook the label at birth
(U.OnNewFontString), cheap shape tests first, then U.CalledFrom; after our hold and off, redo the addon's own fit.
Fix: `UADD_LeatrixMaps/Menu.lua`. Check: `flow_lm.py` step 19, mutants `menu-*`.

**Lesson 15 again, headings set once and a template with a spec slot (GearQuest Forever, 2026-12-02).** The
simulator's headings are drawn once at build, and its context line glues a spec name in. Rule: hook the builder and
the filler; the line is all ours or all English; redo on switch, hold and off. Fix:
`UADD_GearQuestForever/Window.lua`. Check: `flow_gq_window.py --prove`, mutants `simhook`, `headsync`, `ctxhook`,
`promote`.

**Lesson 50 again, one name set in two places (Pawn, 2026-12-02).** Pawn's own scale names show in the tooltip and
in the scale selector; only the tooltip had a reader. Rule: each place that draws the set gets its own reader; a
player's scale or a renamed one stays as written. Fix: `UADD_Pawn/Scales.lua`, `Swap.lua`. Check:
`flow_pawn_scales.py --prove`, mutants `selector`, `selprovider`, `selfit`, `selback`, `selretry`.

**Lesson 19 again, a text hook under U.Safe (Dungeon Journal Tier.lua, 2026-12-02).** A new text hook used U.Safe,
which turns the whole module off after 5 errors and gives no English back. Rule: a hook that gives text back runs
under pcall, U.ReportError, U.Fault. Fix: `UADD_DungeonJournal/Tier.lua` Guard. Check: `tools/test_hook_guards.py`
(failed before), `flow_dj_tier.py --prove`.

**Lesson 53 again, a pin tooltip the addon fills itself (Waypoint UI, 2026-12-02).** The map pin fills GameTooltip
on its own OnEnter. Rule: a GameTooltip:Show post-hook gated first by the owner frame's name, each line kept as
English and Ukrainian for hold and off. Fix: `UADD_WaypointUI/Tooltip.lua`. Check: `flow_wp.py` step 17, mutants
`pintip`, `pinhold`, `pinoff`. The same day TomTom's arrow fed `/uadd missed` its translated distance line: only a
line with no Ukrainian is a miss (`UADD_TomTom/Fonts.lua` Known). Check: `flow_tomtom_arrow.py` step E.

**Lesson 38 again, a context menu with no tag (Road to Sixty, 2026-12-02).** The replay button opens a MenuUtil
menu with no tag to hook by. Rule: post-hook `Menu.PopulateDescription`, know the menu by the hashes of all its
rows, add one initializer per row (U.CyrOnLocked, read back, SetTextToFit) before the menu measures its width.
Fix: `UADD_RoadToSixty/Menu.lua`. Check: `flow_rts.py` step 17, mutants `menuhook`, `menufont`, `menuhold`.

**Lesson 13 again, a realm glued next to our words (OneForAll Characters page, 2026-12-02).** The card glues the
realm after the race and class. Rule: know the realm by its place (last, or before Alliance/Horde), never by its
words; only the addon's own "Server %s" is ours; a race or class word in that place: the whole line English. A flow
case for one reader uses a word no other reader takes. Fix: `UADD_OneForAll/Chars.lua` RealmAt. Check:
`flow_ofa.py` step 23, mutants `realm`, `realmplace`, `charcat`.

**Lesson 15 again, game names we fed into the addon's data did not follow the hold key (Questie, 2026-12-02).**
The owner held Shift over a Questie map pin: "shift pressed: questie still ua". The hold switched Questie's
l10n and swapped quest titles, but the NPC and item names in the pin tooltip (the giver, Shift's creature list,
an item objective) come from QuestieDB, where Names.lua put our Ukrainian, and Questie keeps them in its icons.
UALL Forever's map hook skips any Cyrillic line, so nobody gave them back. Rule: a name we publish into another
addon's data is ours on hold too; switch it where the addon draws it (one call all rows pass), by hash look-up
of the exact name between the addon's own marks, only while held. Fix: `UADD_Questie/Original.lua` WrapLayout,
EnglishRows, EnglishText (a wrap of TooltipLayout:Render). Check: `flow.py` "pin tooltip NPC and item names
English while held" (`flow_original` pin_names, real TooltipLayout); it fails with WrapLayout taken out.
The same report covered a Questie window already open (options, Journey): its words are set once at build, and
a rebuild loses page and scroll (lesson 67). Fix: `UADD_Questie/OriginalWindows.lua` swaps the shown labels' words
only (exact Ukrainian of one key or name, marks kept), and on release puts back only a label still showing our
English in a Cyrillic font. Check: `flow.py` "open options window English while held" (`flow_original`
options_hold), with its mutant (Redraw cut) run in the same step and required to fail.
A reverse map (Ukrainian to English) must keep every id per Ukrainian: two NPCs may share our name with different
English (lesson 23), and keeping the first gave a random one. Swap only when all ids give one English; a Ukrainian of
two Questie keys stops the look-up, never falls through to names. Fix: `Original.lua` Back/English,
`OriginalWindows.lua` Word. Check: `flow_original_held` journey, mutant "first" (first id's English) must fail.

**Lesson 46 again, a window walk redoes a text a hook kept English (GearQuest Forever, 2026-12-02).** Rule: run
the hook's own sync after the walk when switching on, and before it when switching off. Fix:
`UADD_GearQuestForever/Module.lua` step order. Check: `flow_gq_window.py` mutants `after`, `adopt`.

**Lesson 22 again, a "wait" taken for a miss, and a stack window of fixed size (core tooltip lines, 2026-12-02).**
`UADD/uall.lua` answers "not now" in combat, while UALL Forever's original key is held and before login. Words.lua
kept no such answer (right), but told nobody, so `U.TipLines` logged the line in /uadd missed and left it English
while the tooltip stayed shown: a false miss and a lost line. Also `U.CalledFrom` looked only 14 frames up the
stack; each tooltip hook added after ours puts frames between the addon's call and ours, so its call fell out of
sight (the same as `UADD_Mastercraft/Tooltip.lua`, 12 frames). Rule: a wait is no miss: ask the caller
(`W.Waited()`), log nothing, and ask again once the wait is over, only while the line still shows that English
(last state, lesson 36). Who called: going up the stack, a folder that matches the asked pattern says yes (also a
UADD_* module asking about its own lines); else the first addon file that is not UADD's, a Blizzard_ one or a
library folder ("Lib", "Ace", "!") decides, never a fixed window. On the wait path a kept "yes" from U.SourceMemo
is asked again uncached (lesson 53); only a kept "no" is trusted. The harness's debugstack now honours start and count, as the client's. Fix: `UADD/Words.lua` W.Waited,
`UADD/Lines.lua` Redo, `UADD/TipWait.lua` (U.TipWait, U.CalledFrom). Check: `flow_core_tipwait.py` (real uall.lua, a UALL Forever
stand-in); `--prove` cuts W.Waited (the old Redo) and puts the 14-frame window back: each step fails.

**Lesson 9 again, a new module the check never read (Shortest Path Forever, 2026-12-03).** Two game names of our
own reached its word data in batches 02-04. Only the review caught them: `tools/test_game_names.py` read only the 7
modules with a reader in `MODULES` (`tools/game_names_src.py`), and nobody had added one for the new module. Rule:
every module in SHOWS (`tools/test_uall_routes.py`) gets a reader in `MODULES`, in the same change. Fix: reader
`shortestpathforever()` (`tools/game_names_src2.py`). Check: `python3 -m unittest tools.test_game_names_cover` (a
SHOWS module with no reader fails, unless in `OLD`, the modules from before this check, which only shrinks) and
`tools.test_game_names` (a made-up SPF row naming a UALL Forever item in our words fails).

**Lesson 7 again, a free slot at the line start that a tooltip gate by whole-line hash missed (Shortest Path
Forever, 2026-12-03).** The owner's missed list held Shortest Path Forever's map hints, "Shift-click …" and "Shift + right click …". They
are templates whose first slot is the key name ("%s-click …"), filled by the addon before the line reaches the
tooltip. The cheap gate (W.Maybe) only looked up the hash of the whole line, so a filled line never passed it, and
U.Shapes never cuts a free slot at the line start either. Rule: a template with a free slot at the line start
gets its own shape: take the first word, check it is one of the addon's own keys (Shift, Ctrl, Alt), look up the
rest's template, which must mark that slot free, and keep the key as it is. The gate asks only that (one hash, no
cache, no Shapes): a gate that runs the full translate path on every other addon's "Word-…" line fills the shared
cache (lesson 12) and ties a memo to route state. Fix: `UADD_ShortestPathForever/Words.lua` Keyed, W.Maybe. Check:
`flow_spf.py --prove` step 17 (keyed lines Ukrainian, "Self-Found" and a 100-character line English under 5 ms,
1000 other lines leave W.CacheSize unchanged), mutants `keyslot`, `maybecache`; step 18, mutant `hints` (search hint).

## 72. Our menu modifier ran before the addon's own (Forever Quest Pins, 2026-12-03)

Forever Quest Pins' pin filters in the World Map's tracking menu went English once Shortest Path Forever 1.51.5
added its own modifiers to that menu (`MENU_WORLD_MAP_TRACKING`). Ours was a modifier added right after Forever
Quest Pins' own, and it relied on running after it: it looks for its title row and works on the rows after it. The
client keeps a tag's modifiers in a callback registry and runs them in its own order, not the order they were
added; once more modifiers came in, ours could run first, find no title and silently leave every row English.
Rule: never rely on the order of `Menu.ModifyMenu` callbacks. Post-hook `Menu.PopulateDescription` (it runs the
generator, which tags the root, then every modifier of that tag), cheap test first, the tag read from the root;
add one initializer per row (a weak `seen` table, since the modifier and the post-hook may both meet it in one
open), and end another addon's block at its divider, so a row of a later block that shares an English label stays
its own. Both paths go through the one guarded callback (lesson 19): a one-off error counts once, an error on
every open counts on both paths.
Fix: `UADD_ForeverQuestPins/Menu.lua` OnMenu, `seen`, the divider stop in M.Retext. Check: `flow_fqp.py` "menu
order" (`flow_fqp_pages.lua` M.clientOrder: ours first, then its own, then a Shortest Path Forever-like block after
a divider with one of its labels), mutants `menuorder` (post-hook cut) and `menublock` (divider stop cut) fail.

**Lesson 1 again, game names a module showed in English were never listed (core missed recorder, 2026-12-03).**
In every new addon, item, NPC, zone and quest names reached the owner's in-game check still English, often for
several rounds. `/uadd missed on` dropped a whole text that UALL Forever knew ("its job"), but on a module's own
frames nobody else translates it; and it saw only what a module's miss path handed it, never a name another setter
drew (Button:SetText, SetFormattedText, a tooltip line: lesson 70) or one glued into a line. Rule: a recorder never
drops a text because a name source knows it; that is a game name shown English and goes to the game bucket
(U.MissedName, with its kind and frame path). While missed mode is on, the name net (UADD/NameNet.lua) reads the
shown texts of each module's windows and their tooltips, splits glued lines and asks the routes, out of combat
and by clock; `tools/missed.py` lists "game names shown English" first; `tools/scan_addon.py` lists each name API
call with where its result goes ("namesite"). Fix: UADD/Missed.lua Entry, U.MissedName; UADD/NameNet.lua;
tools/missed.py; tools/scan_addon.py find_name_sites. Check: `python3 -m unittest tools.test_name_net` (mutants:
combat gate, clock budget, the " - " split, tooltip lines, U.Walk roots, hidden frames, the old drop).

**Lesson 53 again (OneForAll, 2026-12-04).** A memo kept the answer for "Target: <name>" by its text, so the next unit with that line got a stale answer. Rule: an answer that reads the unit or state shown now is never memoized by text (W.now, Words.lua). Check: flow_ofa.py step 13, mutant `targetnow`.

**Lesson 34 again (EllesmereUI, 2026-12-04).** Its quest tracker sets a line only when the English changes, so a "wait" at login left it English all session. Rule: a reader that gets "wait" asks again on a timer (5 times, 2 s apart), then redraws. Fix: Tracker.lua. Check: flow_eui.py step 10, mutant `trk-wait`.
