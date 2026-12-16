# Lessons, part 14

## 100. A word an ordinary player can't read (fitness modules, 2026-12-16)

**What went wrong.** The four fitness modules shipped names no ordinary Ukrainian knows: a transliteration
(«Гоблет-присідання», «Спрол», «Степ-джеки», «Тюлень-джек»), a niche gym term («Жим Паллофа», «Тандемна стійка»,
«Ротація грудного відділу»), a calque («Кубкове присідання», «Захльост гомілки», «Віджимання кутом»), a clumsy
shortening («Гомілковостоп», «Нахил у тазостегнах», «Носки з гантелями») and two words that read as a person,
not a move: «Скелелаз» and «альпініст» for Mountain Climbers. The owner (2026-12-16) asked for words an ordinary
Ukrainian knows. Our checks passed: each word was a fair match for the English, and nobody had asked "would my
neighbour understand it?".

**Rule.** A name for a move, a muscle or a pose says what it is in everyday words: describe the move
(«Біг у планці», «Присідання з гантеллю», «Берпі без віджимання»), never carry the English or a trainer's slang over.
No transliteration of a person's or a gym's name (Goblet, Pallof, Sprawl), no word the player must look up. A word
that describes the move wins even when it is longer; then measure it for its box (lesson 5), and shorten words, never
the font. The word goes in the glossary (lesson 79) with the note "plain word, 2026-12-16", the old word is banned
(lessons 4, 8).

**Check.** `python3 -m unittest tools.test_banned_words`: each replaced word is banned (`tools/banned_plain.py`: `PLAIN`
everywhere; `PLAIN_IN` for the fitness folders where the word means a person or a cup elsewhere: «скелелаз», «альпініст», «кубков», «тандемн»).
The plain-word pass of the translation skills (`../.claude/skills/translate-addon/plain_brief.md`, run by
translate-addon and update-translations): before a batch lands, read each new name once as an ordinary player and
replace what needs a lookup.

**Lesson 48 again, a window made late waited for the whole login walk (WoW Forever Fitness picker, 2026-12-16).**
What went wrong: the owner's check showed the addon's daily picker all English, though each text had a row. The
addon makes the picker 5 s after login, on its first show. Its name is a walker root, but the login's roots walk
(thousands of kept hidden frames, sliced) was still going: a walk asked meanwhile only marks it "again" (WalkJob
`J.Start`), and that walk's root list was made before the picker existed. Rule: a window an addon makes or shows
late on its own (a daily popup, a login question) gets its own walk at once: post-hook the addon's show function and
call `W.Walk(frame)`, only while the module is on. Check: `python3 tools/harness/flow_wff.py --prove`, step 11
(`flow_wff2.lua` `M.picker`: 3000 hidden frames, a walk begun, then the picker; 0.2 s later its texts are ours),
mutant `picker` (`W.Walk(f)` cut from `UADD_WoWForeverFitness/Screen.lua` `Picked`).

**Lesson 31 again, a label cut from its value, and numbers or money in the addon's own form (WoW Forever Fitness,
2026-12-16).** What went wrong: most stat panels stayed English while our rows were there. Its row list cuts each
"Label: value" line into two cells, so a label cell has no row of its own; its numbers are grouped ("157,846"),
which the template reader took as two numbers; its money ("329g 10s 21c") has English letters; its roster card puts
each character's name on its own line; profession names in its cells had no route. Rule: read the cells the addon
really draws (lesson 50):

- A label cell cut from its value: the head of our template with the same tail («Досвід рівня:»).
- Grouped numbers: the commas out, the line asked, the same commas back on the same number. A number whose digits
  show twice in the line keeps it English (it could go back to the wrong place).
- Money in the addon's letters: our letters from the glossary (`game.money_short`); none there, English.
- A player's name line in a card of many lines: kept as it is, told by its frame (lesson 13), never by its words.
- A profession is a game name: only through `U.UALL.Spell` (lessons 17, 20); no answer keeps the line English.

Check: `python3 tools/harness/flow_wff.py --prove`, the "cells:" checks (`tools/harness/flow_wff_cells.lua`;
code: `UADD_WoWForeverFitness/Cells.lua`): label cells, grouped numbers (a bad grouping and a repeated number stay
English), money (cut short stays English), professions behind a route stub, the roster card (a name like our word,
hold, a line not ours, the same text on another frame). Mutants `cells look`, `label`, `groups`, `money`, `prof`,
`roster`, `roster names`.

**Lesson 45 again, the member reported with its object, and a mark of ours left stale (self-test, 2026-12-16).**
What went wrong: the owner's `/uadd selftest` on 1.6.1 (the 2026-12-14 fix in) still failed "off, UADD's font
stays" on GTFO's four Test buttons, Auto Potion's Heal label, Flight Path Fitness's options label and WoW Forever
Fitness's tracker label (our copy `UADD_CyrFontB1/B3/B9/B16` before and after off), and "held, English not in UADD's
font" on plain labels of WoW Forever Fitness, Flight Path Fitness, GTFO, DCI, OneForAll, LayerSwap and Auto Potion
(before `FRIZQT___CYR.TTF/-`, held `FRIZQT__.TTF/GameFontHighlight*`). Off: `U.LabelStateFont` ran only when no
object was reported. A label saved while the member drew it with its object still named (or while our copy was on:
our file, the copy's base) kept our Cyrillic file as its own; the walker's Unfont drops such a record at the hold
while the states keep our copies, and off had nothing to give back. Hold: `hand` (our file set by hand) was cleared
only by SetFont, never by SetFontObject; once the addon or a give-back put a game object on and the member drew the
label again, the stale mark called it ours.
Rule: a button label read as our file saves the object it reports (or its state's) and that object's file, with or
without an object; a mark that a file is ours by hand ends when any object goes on the label.
Fix: `UADD/Font.lua` SaveFont, `UADD/ButtonFont.lua` U.LabelStateFont `(fs, o, p, s, f)`; `UADD/FontReadBack.lua`
`Hand` (a SetFontObject post-hook on each label it marks, a non-nil object clears `hand`).
Check: `flow_button.py --prove` step 20 (`flow_button_member.lua` `memberObject`: the member reported with its
object, `H.memberKeepsObject` in `family_member.lua`; a save under our copy), mutant `stateobject`;
`flow_selftest.py --prove` st 11d (`flow_selftest5.lua`: our file by hand, an object on, the client's drop, the
member draws: not ours), cut `hand object`.

**Lesson 6 again, a feed line cut by its own colours (WoW Forever Fitness, 2026-12-16).** What went wrong: its Live
Feed's achievement and rank lines stayed English while both template rows and the rank names were ours. A line is the
time, a dash, the player's name, then the sentence in the event's colour, which the addon closes around the white slot
and opens again after it. Words.lua's pieces stopped at the player's name (no row, rightly), and the verb cut from its
slot fit no template. A full feed (150 lines) is also past Words.lua's length cap, so it was never asked.
Rule: a line the addon colours around its slots gets a reader of its shape (`UADD_WoWForeverFitness/Feed.lua`): the
verb and slot read back as the template, the slot ours only by its exact row, the name kept (lesson 13), a weekday by
`U.DateUk`, every colour code back in its place. One part missing: that line stays English as drawn; each feed line
stands alone. Asked only after the other readers found nothing, and past the cap only for a feed.
Check: `python3 tools/harness/flow_wff.py --prove`, the "feed:" checks (`tools/harness/flow_wff_feed.lua`, the rows'
English read at run time): one line and many, a slot with no row, odd names and times, a long feed under 5 ms, the
window held, off and on. Mutants `feed`, `feed long`, `feed slot`, `feed name`, `feed day`, `feed lines`.

**Lesson 13 again, a player named like one of our words (WoW Forever Fitness, 2026-12-16).** What went wrong: a
player may be named like a row of ours (an exercise, a rank). Words.lua's pieces read each coloured part alone, so in a
Live Feed line, a leaderboard line with the player's own name in gold, a name label (a champion card, the kill-on-sight
toast, the account debt card's headers, the heat map's list of names) such a name came out in Ukrainian. A real name
has no row, so the same lines with it stayed as they were, and no check fed one.
Rule: the name slot is free, so it is taken by its place in the line's shape or by its frame, never by looking the word
up. A Live Feed text with a named line is read only by Feed.lua (`ns.FeedNamed`; the addon's own "You" may still use its
row there); a board line (a rank mark, the name, " - ", a number) only by its template, each slot as it is
(`UADD_WoWForeverFitness/Names.lua` Board); a name label is kept by its frame (Names.lua Label, from Screen.lua), but
for the addon's own placeholder rows (a card with nobody yet), known by their keys. Words anywhere else translate as before. Its two prints that end in a name
("... for %s.") went through core U.Shapes: the next entry.
Check: `python3 tools/harness/flow_wff.py --prove`, the "feed:" name cases and the "names:" checks
(`tools/harness/flow_wff_names.lua`; a rank row's English, read at run time, is the name). Mutants `feed named`,
`board`, `name label`, `place`.

**Lesson 13 again, the core's free slot asked our words first (U.Shapes, 2026-12-16).** What went wrong: in
`UADD/Shapes.lua`'s Resolver, a slot that a try had cut out as a piece (the tail try's last word, a bracket group)
was filled by its word row first, and only then, for a free slot (`f`), as it is. So a print that ends in a player's
name ("... for %s.") put our Ukrainian for a player named like one of our words. Every module on U.Shapes shared it.
Rule: a free slot keeps one name as it is (OneName) before any word lookup; a slot that is not free still takes our
word. A slot that must take our word is not free: change its mark, never the order back.
Check: `python3 tools/harness/flow_wff.py --prove`, the "names: print 1-2" checks (two real prints, a rank row as the
name), mutant `free first` (the old order back in core); `python3 -m unittest tools.test_shapes` (made-up words, a free
and a non-free slot), mutant `free first`.

**Lesson 56 again, a new block of game names in a tracker another addon translates (Questie, 2026-12-16).** What went
wrong: Questie 12.20 added the tracked recipes under the quests: a recipe's name, then "<item>: <have>/<need>" per
reagent. The owner saw them English under a Ukrainian «Рецепти» header. UALL Forever's tracker hook translates the
zone headers (so the block's header) and quest lines only (it reads `line.Quest`, nil on a recipe line), and we had
left the whole tracker to it.
Rule: "another addon translates this window" covers only the lines its hook reads; a new kind of line in that window
is ours unless its hook reads it too (lesson 3: read its *Hooks.lua again). Each name is known by its source, the
line's own recipe (`line.Recipe`): the title by the recipe's name (Spell route, then Item), a reagent line by one of
its reagents and a "<have>/<need>" rest (Item route); anything else, or a name no source has, stays whole English.
Ours runs after the other hook and reads what shows: a line it already made Ukrainian is left
(`UADD_Questie/Recipes.lua`).
Check: `python3 tools/harness/flow_questie_recipes.py` (also run by `flow_questie_coords.py`): steps 1-9 in a game
with UALL Forever and one with stubbed routes (title, reagents, made-up names, 10 redraws ask nothing, held, UALL
first, off, font, "not now"). Mutants `hook`, `reagent`, `count`, `memo`, `hold`, `arg`, `off`, `fix`, `later`.

## 101. An addon's own language picker gets ours, and a stand-in that builds it as the addon does (Mastercraft, 2026-12-16)

**What went wrong.** Mastercraft has its own language list (a globe button, "EN" on it). The owner saw our Ukrainian
in its windows while the button said EN, and «Українська» was not in the list. Our module had a row for that list
since 2.3.x, but it found the button through its list (`button.menu`). Mastercraft 2.4.2 makes the list only on the
button's first click, so the module never found the button in the game. The harness stand-in still made the list
with the window, so every flow passed. The owner (2026-12-16): an addon with a language picker gets ours in it.

**Rule.** When an addon has its own language picker (a dropdown, a list of locales, a flag menu), «Українська» goes
in it, with our flag (blue `#0057B7` over yellow `#FFD700`), picked and saved like its other languages:

- Ours picked: the addon on its English, our module on. Another picked: the module steps aside, that language whole.
  First install (nothing saved): ours. The choice is ours to save (our saved data); the addon's saved language is
  only ever one it knows, written only by its own code.
- Find the picker by its button (its own fields and its paint function), never by a list that may not exist yet; add
  our row when the addon makes the list (hook the click that makes it), and also to a list made with the window.
- Before the list exists, the button's own code tells what the addon draws (its "EN" means English, also for a code
  it cannot draw).
- Our row's name is ours: in our Cyrillic font (`U.CyrOnLocked`), never the game's font object as it is (an English
  client's GameFontHighlight has no Cyrillic: boxes; the chaos game's box check caught it).
- A pick in combat: our part is never refused; work on others' frames waits for the end of combat (lesson 36).
- A stand-in makes a list when the addon does (lazy or with the window, both shapes in a flow).
Mapping a new addon looks for such a picker: `python3 tools/scan_addon.py <Addon> --kind picker` (locale lists in a few
lines, a saved language, its own GetLocale). Pickers that only work after a reload (Leatrix, WoW Fitness, OneForAll,
EllesmereUI, Plater) need a reload-time hook on their saved language to add ours.

**Check.** `python3 tools/harness/flow_mc_lang.py --prove`: mcl 1-15 (`flow_mc_lang_more.py`: the list made on the first
click, the flag, /reload, combat, a list made with the window), each with a mutant in `flow_mc_lang_proofs.py`; the
stand-in's list is lazy by default (`tools/harness/mastercraft/Lang.lua`, shape "eager" for the old way). The chaos
shake (`tools/harness/chaos_mc_lang.py`, from `chaos_mods._mc`): 200 random picks, off/on, hold, combat, errors, every
text whole. `python3 -m unittest tools.test_scan_addon` (`test_picker`, `test_picker_not_a_list`,
`test_9_mastercraft_picker`; code `tools/scan_picker.py`).

**Lesson 101 again, one list frame for every drop-down (OneForAll, 2026-12-16).** OneForAll's Language list is its
shared drop-down frame (UI.OpenDropDown), reused by all its lists, and a pick there applies after a reload. Rule: know
the language list by the options it is given (its LANGUAGES table), add our row on that open only and hide it on any
other; press its own pick function for English, never a row whose click another list may own; its language is read at
login. Check: `python3 tools/harness/flow_ofa_lang.py --prove` (ofl 1-8), chaos `chaos_ofa_lang.py` (from `_ofa`).

**Lesson 101 again, a game dropdown's radios (WoW Fitness, 2026-12-16).** Its Language list is a game dropdown
(WowStyle1DropdownTemplate), built again through Menu.PopulateDescription at each open and each update of its shown
text; a pick applies after a reload. Rule: an always-on post-hook knows the list by its owner's `options` (its
LANGUAGE_OPTIONS) and the radios' data, adds our radio ("Ukrainian" as its element text, so the dropdown's shown text
never boxes; «Українська» drawn by U.MenuRow), makes its radios read as not picked while ours is (SetIsSelected), and
wraps each radio's responder so the module steps aside before its own code saves; its English radio's own responder
saves English when ours is picked. Check: `python3 tools/harness/flow_wfit_lang.py --prove` (wfl 1-8), chaos
`chaos_wfit_lang.py` (from `chaos_wfit._wfit`).

**Lesson 101 again, our End rebuilds its page before its setter wrote (EllesmereUI, 2026-12-16).** Picking another
language ran our Other (End, which builds its open page again) before its own setter wrote the language, so the row
showed the old pick. Rule: after its setter, build the page once more (`ns.Pages`, waits in combat). A label whose
builder set a file by hand: our object does not take, so `U.CyrOnOwn` after `U.CyrOnLocked` (lesson 44), else
"Ukrainian". Check: `python3 tools/harness/flow_eui_lang.py --prove` (eul 1-11, stand-in
`tools/harness/eui/EllesmereUIOptionsLang`), chaos `chaos_eui_lang.py` (from `_eui`).

**Lesson 101 again, a list that names ours itself (Questie, 2026-12-16).** Questie's "Select UI Locale" list already
showed «Українська» (from our QUESTIE_LOCALES_OVERRIDE), but a pick of ours saved "ukUA" in Questie's own settings,
another pick left our module running, and after "/uadd questie off" or in combat the row's Cyrillic sat in Questie's
font (our font code was off or waiting for the fight's end: boxes, found by the chaos shake). Rule: ours picked hands
its own setter its English and saves our choice; at load a wrap of its locale start makes ours the one in force; another
pick: the module stands aside (only our font code for the row); the row's name is plain "Ukrainian" whenever our font
code cannot put our font on it. Check: `python3 tools/harness/flow_questie_lang.py --prove` (ql 1-10), chaos
`chaos_questie_lang.py` (from that flow's run_checks: UADD_Questie has no chaos.py recipe).

**Lesson 56 again, a tooltip's title is an item's name (Mastercraft, 2026-12-16).** What went wrong: a material's
source tooltip (the magnifier on a recipe's reagent row) showed its title English while the row said
«Рунна Нитка» and the lines under the title were ours. Mastercraft adds the item's name as the first line in gold
with the game's AddLine; our words have no row for an item's name, and nothing asked the Item route.
Rule: a gold first line that Mastercraft's own code adds to a tooltip is asked through the Item route (ClassicUA
first, then UALL Forever); no answer, a "not now", another addon's line or another colour: as it was. The same path
covers its fish and next-material tooltips (`UADD_Mastercraft/TipTitle.lua`).
Check: `python3 tools/harness/flow_mc_shot1216.py --prove` (also from `flow_mastercraft.py`): tt 1-7, mutants
`tt-put`, `tt-source`, `tt-gold`.

**Lesson 31 again, a slot sorted by a word near it (Mastercraft cost line, 2026-12-16).** What went wrong: a recipe
card's cost line (the materials' price, then a bracket saying the player paid it, then what a vendor pays, then the
profit) stayed English. `tools/mc_rules.py` sorted its money slots as game names, because the line's first word
matched the name rule, and the bracket after the money had no shape in `Glue.lua`.
Rule: a slot is sorted by what it holds (here money: `v`, by `OVERRIDE` of its key and hash), never by a word next to
it; a money slot with our bracket after it reads as a value and the bracket as ours (`Glue.lua` `Paid`); a bracket
that is not ours keeps the line English.
Check: `flow_mc_shot1216.py` mat 1-2, mutants `mat-paid`, `mat-sort`; the halves check in `run.py`.

**Lesson 50 again, our word on the game's own button (Mastercraft share button, 2026-12-16).** What went wrong: the
recipe card's share button stayed English beside our «Стежити». It is the game's button template, so its label has
none of the fields our Screen.lua looks for; the words were in our data, but no reader reached it.
Rule: a label the addon makes through a game template is marked by its own field (`mcShareText`, the English) and
handed to the same screen code (font, hold, off); the button is sized for the English, so a short word (lesson 5:
«Поділитися»), only for that English (`UADD_Mastercraft/Share.lua`).
Check: `flow_mc_shot1216.py` share 1-2, mutants `share-look`, `share-short`.

**Lesson 36 again: a wait that leaves boxes (Questie, 2026-12-16).** UADD_Questie's ControlFont did nothing in
combat, so an options tab first opened in a fight showed our Ukrainian in Questie's fonts until its end (boxes).
Rule: putting our font on a Cyrillic text is never what waits (lesson 45 comes first); only a give-back, a big walk
again or a secure frame waits. Check: `python3 tools/harness/flow_controls.py --prove`, step "combat: options tabs".

**Lesson 15 again, a page title set only by the full draw (Dungeon Journal, 2026-12-16).** The owner held Shift on a
dungeon's page: its name stayed Ukrainian. The journal sets the title only in its full page draw; our hold key runs
the light redraw (lists, not the header), so the title kept the words of its draw both ways: ours while held, and a
page opened while held kept its English after the release (lesson 71). Rule: on each hold and release (off and on
run the full draw), a header text the light redraw skips gets the words of now, by the addon's own path in each state (`Head.lua`
`Named`: the name with our hold flag set and unset), and only while it shows the other state's word.
Check: `python3 tools/harness/flow_dj_title.py --prove` steps 1-6, mutants `title` (step 2), `release` (step 4).

**Lesson 54 again, a tab's controls shown before our timed look (Questie, 2026-12-16).** Questie builds an options
tab's controls in a hidden scroll box and shows it when the build ends; our look came every 0.1 s, so for those frames
a title with a size set by hand and the button labels showed our Ukrainian in Latin files (boxes). The flows read
fonts only after a wait, so only the game-wide box check saw it, once `flow_controls` ran in run.py. Rule as before:
look in the frame the texts show (`UADD_Questie/HeaderBorn.lua` hooks that scroll box's OnShow at birth, HeaderWait.lua
`H.LookNow`). Check: `flow_controls.py --prove` step "boxes: options tabs" (mutant `lookshow`).

## 102. A library's own right-click menu was nobody's (Shortest Path Forever, 2026-12-16)

The owner's shot: the journey tracker's right-click menu had our title, but every row was English (Guide me, Use
Hearthstone, Lock the tracker, the Tracker submenu). Its library, ForeverCore, draws menus in its own frames
(`ForeverCoreContextMenu`, `...2` for a submenu), not in the game's Menu: Menu.lua's hooks never saw them, and no walker
root held them. The submenu's words live in the library's TrackerHost.lua, which our extractor did not read, and one row
is the game global `OFF`. The menu sets each row's text, then measures it and sizes itself to the widest row, so a
word put on later (a walk on the next frame) would be cut or overflow.
Rule: when an addon brings its own menu or popup frames, list them as a surface of their own. Put ours on in the
row's own SetText post-hook (per object, found as the row makes its label: `U.OnNewFontString`), so the measure
already sees ours; leave clicks, ticks and arrows alone. Look up a row's whole text exactly first: the same English
may also be the start of a template ("Use Hearthstone" against "Use <item>"). The extractor reads the library files
that hold its rows (`tools/spf_source.py` LIB_FILES, and `rawget(_G, "OFF") or "Off"`).
Check: `python3 tools/harness/flow_spf.py --prove` step 22, mutants `popup`, `popexact`, `popheld`.

**Lesson 34 again, a buff card's title set once (OneForAll, 2026-12-17).** The owner's shot: a weapon oil's card
showed its item in English over our weapon line. Both sources have the item (ClassicUA's 20744, UALL Forever's
Items.lua) and it fits (about 150 of 176 pixels). But OneForAll sets a title only when an aura or an item changes; its
ticker repaints only the line below. A card shown at login or a /reload, before ClassicUA settles, or in combat, got
"not now"; the miss was not kept, but nothing asked again. P.Item and the Spell piece drop the "not now" too.
Rule: a text set once with a game name asks again after a "not now": every 3 s, at most 10 times, never in combat,
while it still shows that English, through the walker (`W.Apply`). Fix: `UADD_OneForAll/Cards.lua` (`NotNow`,
`Later`, `Again`). Check: `python3 tools/harness/flow_ofa.py --prove` step 24 "title: not now", mutant `cardwait`.
