# Lessons, part 10

Lesson 78 on (new lessons go here now: `LESSONS9.md` is full).

## 78. Our word inside the addon's own English took a slot of ours (EllesmereUI, 2026-12-04)

**What went wrong.** The owner saw a theme footer half Ukrainian (shot 114). The addon builds the theme's name with
a template of its own ("<name> (edited)"), then puts that into a footer template. We kept the inner template
English (its slot was not sorted), so its result was our word with English around it. The footer's slot took any
text with Cyrillic as ours, so the half line went into our footer. A second case on the same day: a popup shown
every time (presets) sat in a file read as news, so its texts never reached our data (shot 116).

**Rule.** A slot of ours takes Cyrillic only when the text is whole: no English letters, or a text one call of ours
gave (L, or an Lf we filled). Anything else keeps the whole line English. A news file may hold a window shown every
time: read that one block, keep the rest hidden.

**How.** `UADD_EllesmereUI/Engine.lua` Arg: Cyrillic with English letters left (after colour codes, links and icons)
goes in only when `back` or `drawn` knows it. `tools/eui_sorts.py` sorts the theme templates (t). `tools/eui_reach.py`
SHOWN_BLOCKS reads only the presets block of the guides file.

**Check.** `tools/harness/flow_eui.py` step 13 (`flow_eui5.lua`) with mutant `half-slot`; `tools/test_eui_text.py`
`Guides` (made-up blocks, and the real pin when it is there).

## 79. One label, many words: terms drifted between modules (all modules, 2026-12-05)

**What went wrong.** Each batch picked its own words: "Bar" was «смуга» in one module and «панель» in the next,
"Opacity" «непрозорість» and «прозорість», "Zeppelin" «цепелін» while the glossary said «дирижабль». The report
(`word_consistency.py`) showed it, but nothing failed, so it grew to over 300 cases in 30 modules. The owner: terms
must be universal, done systematically so we never come back to it.

**Rule.** One glossary for every module: `UADD/glossary/*.lua`. No per-addon term sheets. A short label (1-3 words)
uses a form of the glossary's word for it, or of one of its meanings. With no glossary word, one English label has one
word in every module. A batch agent that needs a new term proposes it; the lead adds it to the glossary (and bans the
old word, lesson 4) before the batch lands. A label may differ only for another meaning (SENSE), a grammar form the
stem match misses (FORM), a proper name (NAME) or a fixed box the glossary's word does not fit (SHORT, both widths
given), each with a reason in `tools/word_allow.py` (keys: module, label
hash, our word; never another addon's English). A real drift never goes there: fix the module's source.

**How.** `word_match.follow`: per label, our words grouped by form (`compatible`: forms of one text, or the same
words with fewer of them). Rule "glossary" when an entry exists; else "majority", or "tie" (all sides fail). The
addons are read the way the drift check reads them (pin, installed, else review file); one missing is a named skip
(lesson 63). `python3 tools/word_consistency.py --follow` prints the cases by module: hash, key, our word, the wanted
word, the data line, and the git-ignored review file to edit (a fix in generated data alone is undone by the next
build). An allow entry whose case is gone fails as stale.

**Check.** `tools/test_glossary_follow.py`: made-up mutants (two words across modules fail, a word against the
glossary fails, an allowed case passes, a stale entry fails, every reason is SENSE/FORM/NAME/SHORT with a why) and
`RealModules` over every module (about 20 s).

**Lesson 6 again, glued lines in the trainer window (OneForAll, 2026-12-06).** The owner's shot showed its trainer
window English: the title "<head> - <class>", each row a spell with its rank, TP, talent, side and demon glued after
it, and the footer with its money. No reader split them, and Beasts took a talent row as its own and kept it English.
Rule: one reader per shape, run before the others; the class from the glossary (lesson 17), the spell and demon
through the routes (lesson 9), every part known or the whole line English. A spell with no tail at all is a name
alone: known only by its row (lessons 13, 56: `row.name` on the window's scroll child, a spell `row.id`, the text
its row's own name), never by its words. Fix: `UADD_OneForAll/Trained.lua` (W.TrainedBare, called by Screen.lua's
Lookup). Check: `flow_ofa.py --prove` step 25 (`flow_ofa_trainer.lua`), mutants `trainedtitle`, `trainedrow`,
`trainedclass`, `trainedspell`, `trainedtail`, `trainedbare`, `trainedbarerow`.

**Lesson 31 again, a money template whose last slot is a tail of marks (OneForAll, 2026-12-06).** Its footer
"Available now: %d  |  Cost: %s%s" ends in "" or " + ?", so Coins built a key with no last slot and found nothing.
Rule: a tail of only the marks the addon glues there (spaces, "+", "?"; at most 8 bytes) may be that last %s; a
whitelist, never "no letter" (bytes of another script, ":" and line breaks pass that). Fix: Routed.lua Coins. Check:
step 25, mutants `coinstail`, `coinsmarks`.

**Lesson 5 again, a picture code measured as letters (OneForAll, 2026-12-06).** Fit measured the footer with its
coin codes (|T<path>|t) in it, so the path counted as letters and ours never fit. The legend shares the footer's
line; the addon hides it when the total runs into it, but only in its refresh, while our swap of either may come
later (the first walk, the hold key, off and on). Rule: measure with picture codes out, each one line high as wide as
the font's size; a label's room is what its addon leaves it now. Beside a shown neighbour ours fits the room left
beside it as drawn, never only "no wider than its English", and that answer is not kept (it hangs on the
neighbour). Fix: Fit.lua Bare, Measure and Room's `strict`; Trained.lua W.TrainedFit (title, footer, legend, rows)
and W.TrainedPair (Screen.lua keeps no answer for them). Check: step 25, mutants `fiticons`, `trainedfit`,
`trainedroom`, `trainedtitleroom`, `trainedbeside`, `trainedpair`.

**Lesson 15 again, a tooltip the addon fills on hover (Dungeon Journal, 2026-12-06).** The owner held the key over
a quest giver's mark on the world map and its tooltip stayed Ukrainian. The journal fills that tip once, in the
mark's own OnEnter, through its L; our hold key, off and on redrew its pages but never a tip already shown, so it
kept the words of the hover. The same holds for about a hundred tips of the journal (buttons, rows, the minimap
button), so the fix covers them all at once, not one kind a report. Rule: a tip the addon fills in its own hover is
words set once: while it shows, its owner is the addon's and under the mouse, run that owner's OnEnter again (base
script and hooks, `ExecuteFrameScript` as the addon does) on hold, release, off and on; never in combat (lesson 36),
once after it; an OnEnter that leads back to the redraw runs once (a busy flag). No `ExecuteFrameScript`: leave the
tip, never GetScript alone (it gives the base without the hooks, and a hook that fills the whole tip would lose).
The addon's own is proven by the stack once per owner at `GameTooltip:SetOwner` (lesson 66; a weak memo read before
any call, lesson 12; UIParent and WorldFrame never, shared by all; a game family by name, U.GameMade), or by a name
(its LibDBIcon button, whose OnEnter is the library's) or by its own fields (map marks). Another owner is left
alone, even when the addon adds lines to its tip (items: the game fills those again). The excluded kinds and why
are in the code. Harness: a stand-in whose stack matters is loaded under a harness path, never as a `[string]`
chunk (that reads as game code to U.MadeBy); the stand-ins hook as the client does (GetScript gives the base alone)
and the mark carries the addon's real walk hook. Fix: `UADD_DungeonJournal/Redraw.lua` L.TipInstall and L.MapTip,
called by L.Light and by L.Redraw (Language.lua). Check: `flow_dj_maptip.py --prove` (in `flow_dj_module.py`),
mutants `maptiplight`, `maptipredraw`, `maptipcombat`, `tipmade`, `tipmini`, `tipother`, `tipexec`, `tipmemo`,
`tipgame`, `tiprunning`.

**Lesson 42 again, a text the code glues from literals (EllesmereUI, 2026-12-07).** Its code splits some long texts
into string literals joined with `..` and passes the whole to L. Lua joins them before L sees them, so L is asked
for the joined text, while the extractor took each piece alone: a key the game never asks for, and no row for the
text it does. Measured on the pin: 33 such chains, 21 of them in a compression library it leaves out, 11 shown UI
texts. Rule: an extractor of code literals joins a chain that holds only literals (`"A" .. "B"`) into one row, keyed
by the joined text; a chain with a name or a call in it stays pieces (the addon builds that line at runtime). Fix:
`tools/eui_source.py` join_chains. Check: `tools/test_eui_text.py` test_rows (a two-line literal chain is one row;
a chain with a name glued on gives none).

**Lesson 56 again, a game name alone in a row, or in a slot, of a code-literal module (EllesmereUI, 2026-12-07).**
Its options list buffs, items and places by their game name, as a whole row or in a `%s` of its Lf. A name in our
data would be a name we wrote (lesson 9), and a slot filled with the English name made a half line. Rule: a row whose
whole English is a name in the sources' tables (and has no Ukrainian of ours) is marked by kind at build
(`data/names.lua`; `NO_NAME` in `tools/eui_rules.py` for a word in the UI's own sense, with why); at runtime
U.NameText gives the source's Ukrainian, else the English stays. An `n` slot asks the same routes for its value: an
answer fills it, none or a Latin answer keeps the whole line English, "wait" is never kept (asked again next time).
Fix: `UADD_EllesmereUI/Engine.lua` Name and the `n` branch of Arg. Check: `tools/harness/flow_eui.py --prove` step
14, mutants `name-slot` and `name-row`. The game-name check (lesson 9) reads this module's own words from all its
literals, as it has no locale table (`tools/game_names_src2.py`); what it still flags was read
(`tools/game_names_allow_eui.py`).

**Lesson 13 again, the player's community names went through its own L (EllesmereUI 10.0.8, 2026-12-08).** Its new
Shown Communities picker (Chat and Minimap options) lists the player's communities as rows of its checkbox dropdown,
and that dropdown draws every row label, and the summary, through EllesmereUI.L. A community named like a text of
ours would show our Ukrainian, and every other name was noted as missed. Rule: a module that wraps an addon's own L
knows the player's names that reach it by their source, never by words, and gives them back as typed (no miss, no
swap in the walk). Fix: `UADD_EllesmereUI/Typed.lua` notes the names its `Communities.List` returns (installed only
while on, its own function back on off only while ours is on top, lesson 37); `Wrappers.lua` Ours and `Screen.lua`
Text pass such a name as it is. Check: `tools/harness/flow_eui.py --prove` step 15 (`flow_eui7.lua`: the pinned
`EllesmereUI_Communities.lua` loaded before UADD, made-up names, one named like a text of ours), mutant `typed`.

## 80. Draft rows lost the spaces at their ends in an editor (code-literal modules, 2026-12-07)

**What went wrong.** The Write and Edit tools strip the spaces at a line's ends. A fragment the code glues to a name
("Wobble ", " Gizmo") lost its edge space in the draft's EN and UA. The row then matched nothing (translated, never
built), or matched the key of the stripped text ("Wobble", a standalone button), so the fragment stayed English and
the line was half English. In EllesmereUI's drafts a few translated rows were lost this way.

**Rule.** A tool never depends on edge spaces surviving an editor. A row with a `[KEY]` goes to that key, and its EN
must equal the key's English apart from edge spaces, else it is refused with a message, never guessed. A row with no
key goes to its exact English first; else to the one row that differs only by edge spaces; two such rows: refused.
The UA gets the leading and trailing spaces of the key's own English (`K.restore_edges`), at the draft fill, at
`check FILE` and at build (a review file's UA too).

**Check.** `tools/test_key_check.py` `EdgeSpaces` (made-up "Wobble " and " Gizmo" with the standalone keys beside
them; fails with the old matching).

## 81. The pin missed the folders a tool finds by a name pattern (EllesmereUI, 2026-12-08)

**What went wrong.** `tools/pin_addons.py` pinned the folders named in the modules' list, copy_scan's lists and
EXTRA. EllesmereUI is a suite: its tools read every `EllesmereUI*` folder next to the parent (the sub-addons, the
locale folder). Those 22 folders were pinned once by hand and never again, so on an update the parent was 10.0.8
while its sub-addons stayed 10.0.7 in the pin. drift saw 41 new texts instead of 157; the rest would have stayed
English with every check green.

**Rule.** A tool that finds addon folders by a name pattern has that pattern in `SUITES` of `tools/pin_addons.py`;
a full pin takes every game folder that matches it, beside the named ones.

**Check.** `tools/test_addons_path.py`: `SuitesPinned` (every `.glob("<Name>*")` of an addon folder in tools/ is in
SUITES) and `test_suite_folders_are_pinned` (a full pin copies a made-up `EllesmereUIWobble`; fails without SUITES).

## 82. The addon wrapped its texts in its own fill call with {1} slots (LayerSwap, 2026-12-08)

**What went wrong.** LayerSwap 1.14.80 added locale files and moved its words into two calls of its own: `L(text)`
and `LF(text, ...)`, which puts each value in a `{1}`, `{2}` slot. On an English client the locale files do nothing,
so the screen still shows "5 min". But our extractor read `"{1} min"` as a fixed text with the braces in it, so no
shown line matched it: 170 texts went dark at once, and the glue recipes for its plural and after-swap lines broke
too. All checks stayed green until the data was rebuilt.

**Rule.** When an addon gets a new call around its texts, the extractor reads through it the way the client runs
it (lesson 42 again). LayerSwap: `tools/lsw_scan.py` reads `L("x"[, n])` as x, sent where L's result goes, and
each text `LF` fills (also both sides of `a and "x" or "y"`, and an `L` inside it) as a template: `{n}` becomes
`%s`, a real `%` becomes `%%`. Review rows written in the `{n}` form move onto the new English (`%k$s` when the
Ukrainian puts the slots in another order). A line the addon now builds whole in one call needs no glue recipe;
one that ends in two or more slots in a row gets a "fill" recipe per real form (`lsw_rules.JOINED`).

**Check.** `tools/test_lsw_strings.py` `Fixture.test_own_l_and_lf` (made-up L/LF lines; fails without each part
of the reading). `tools/harness/flow_lsw_lf.py` runs the pinned `L`, `LF` and locale files in the harness: every
line `LF` shows must be a text we find, and our words turn it whole Ukrainian or leave it whole English.

## 83. The addon set its own font file after our text, a file the core did not know (Details, 2026-12-09)

**What went wrong.** Details! Damage Meter sets the player's font file by hand after a text is drawn: it reads the
size back and calls SetFont with its file, and again a second later from a timer. Its options preview is a window
numbered 90, made later. Our walker had put Ukrainian in its title, then the file came in. The core SetFont repair
(lesson 77) fixed only files the glyph table knows (since 2026-12-28 any other file too), so the title drew boxes.
UADD's box detector found it; the harness did not, because its stand-in never set a font after the text.

**Rule.** A module whose addon sets its own font files puts a SetFont post-hook on each text it answered (as its
Cooltip lines already had): when the new file has no Cyrillic and the text is ours, the text is redone, which gives
our font again and saves the addon's file for off. Windows the addon makes later (numbered ones) are roots of the
walk. A stand-in that copies such an addon sets its font after the text, and again later, as the addon does.

**Check.** `tools/harness/flow_dt.py --prove`, step 4: the title and a window numbered 90 get a font file with no
Cyrillic after our text, now and a second later; ours stays, in a Cyrillic font, and off gives back the English and
the addon's file. Mutant `setfont` (the hook taken out of `UADD_Details/Screen.lua`) fails it.

**Lesson 50 again, a flight stop's other form (OneForAll, 2026-12-10).** The owner's shot: its flight bar showed
«Раджет», then "Next: Crossroads"; its tooltip «Раджет, Пустки», then "Crossroads, The Barrens". Two gaps. The bar's
second line had no reader: its "Next: %s" holds the stop in white, and Shapes asks an `n` slot only the Item route, so
it never worked for any stop (the 12-04 fix read only `bar.dest`; the halves fit check fed a link, not a white place).
And the sources key that stop by its area, "The Crossroads" (UALL Forever's UI words; ClassicUA keeps both forms), the
taxi name says "Crossroads". Rule: a line the addon formats around a game name gets a reader by its frame field
(`W.FlightNext`); a stop the routes miss is asked again as "The <stop>" (`J.Stop`, `UADD_OneForAll/Cards.lua`; also
the tooltip's `Node` and `bar.dest`). Check: `flow_ofa.py --prove` step 24 (`flow_ofa_cards.lua`: the bar's next
line in each form, a place and a tooltip line known as their area), mutants `flightnext`, `stopthe`.

**Lesson 50 again, a transport stop with its zone (OneForAll, 2026-12-10).** The owner's shot: its zeppelin window
showed «Напрямок: Оргріммар», then "To Grom'gol, Stranglethorn Vale" in English. Its data names a zeppelin's or ship's
stop as "<stop>, <zone>", and the "To %s" reader (`To`, `UADD_OneForAll/Routed.lua`) took only a zone without a comma,
so every ship and zeppelin line with a stop stayed English. And UALL Forever has no "Grom'gol" alone, only the taxi's
whole "Grom'gol, Stranglethorn" (ClassicUA has "Grom'gol"). Rule: a "<stop>, <zone>" asks each part (ClassicUA first),
else the whole text, else the exact taxi name of the same stop (`Place2`, `AS_TAXI`: exact names, never a guess; a
name no source has stays English). Its dock window cuts a long line with "..." (222 px, one line): «Напрямок: » is
about 60 px longer than "To ", so a "To" line on a fixed one-line label is ours only within its room, else no wider
than its English (`Fit.lua`). Its dock rows take the glossary's short «Рейс: %s» (`W.DockTo`, `Cards.lua`;
`map.transport_to_short`): of the 16 real stops, measured with PIL, 15 fit with UALL Forever's words and 14 with
ClassicUA's (with «Напрямок: » 10 and 8). The shared "To %s" keeps «Напрямок: %s»: its pins also mark zone borders.
Check: `flow_ofa.py --prove` step 24 (`flow_ofa_cards.lua`: the dock rows, another label of that window, a node known
only whole, the pin tooltip with UALL Forever alone and with ClassicUA), mutants `tostop`, `placewhole`, `astaxi`,
`tofit`, `dockto`, `dockrow`.
