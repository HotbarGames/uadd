# Lessons, part 7

Lessons 58 and up. The rules for this list and "Before a new addon" are in `docs/LESSONS.md`.

## 58. The checks read the addons live from the game, so each addon update blocked pushes of tested work

**What went wrong.** On 2026-11-30 the push of tag v1.4.0 (on a commit already pushed and checked) and of the
next commit was blocked: `test_fxpb_strings` failed, because ForeverXP Bar had changed in the game that day.
About 40 tools read the other addons straight from the game's AddOns folder, each with its own copy of the
path. The owner updates the addons every day, so any update could fail the pre-push check for work that was
tested and fine. The old versions the work was tested against were gone from the game, so nobody could check
it again either.

**Why.** A check must read the same input each time, like a lockfile and its saved packages. The live game is
an input that changes by itself.

**Rule.**
- Tools read the other addons only through `tools/addons_path.py`: `$UADD_ADDONS_DIR`, else the pin
  (`local/addons-pinned/`), else the live game with a note (a fresh clone). No other file names the game's
  AddOns folder. `live_dir()` is only for copying into the pin and comparing with it.
- The pin is refreshed on purpose, at the start of an update, only for its addons: `pin_addons.py --only <Folder>`
  (update-translations step 1), then `drift.py`; a bare run moved all on 2026-12-10 and blocked every land.
- An addon newer in the game than the pin is information: a line in `drift.py` ("game vs pin") and one note
  in `check_repo.py`. Never a failure.
- A new tool or test that reads another addon folder adds it to `pin_addons.py` (MODULES, copy_scan's lists or
  `EXTRA`), or it reads nothing from the pin.
- The pre-push hook skips a pushed commit that is already in the remote's main (it passed when it was pushed),
  so a tag on a checked commit is never blocked by a later addon update.

**How to check.** `python3 -m unittest tools.test_addons_path`: no `tools/` file but the helper holds the
path; the order env > pin > live; the pin is found from a worktree and from the hook's temp copy; a newer game
addon is a note.

## 59. A row hook put in after the list took its method never ran

**What went wrong.** RareScanner's Explorer (the owner's shot, 2026-11-30) showed its NPC and loot names and its
search hint in English. Its lists fill rows through a ScrollBox: on the window's first show, each list gives the
scroll view its row method wrapped in a closure (GenerateClosure). A hook put on that method after that is never
called, because the closure holds the old function. The hint is a SearchBoxTemplate's `Instructions`, and the
module's font walk skips edit boxes.

**Rule.**
- A row method that a ScrollBox gets through SetElementInitializer (or any closure) is hooked before it is taken:
  at load or login, only while ns.On() (lesson 37). A hook put in too late does nothing and says nothing.
- A row the hook missed is read by its data: the row's GetElementData() (the font string's parent, when its
  `Name` is that font string), not by guessing from the text.
- The swap runs under pcall + U.ReportError + U.Fault, then reads back (lessons 19, 26); a route's "wait" is not
  kept and is asked again (lesson 34). A search box: only its hint, never typed text (lesson 44); never write the
  global SEARCH (lesson 1).

**How to check.** `python3 tools/harness/flow_rarescanner.py --prove`, step "rs: 11 explorer"
(`tools/harness/flow_rarescanner_explorer.py`; the stand-in takes the row methods at first open, as
GenerateClosure does). Mutants rows, missed, guard, retry, hint, item, back each fail their step.

## 60. A flow kept the addon's old behaviour after its update

**What went wrong.** In the 1.4.1 update (2026-12-01) flows failed because the addon changed, not UADD: OneForAll
6.5.0 drew its gear tooltip in a new shape (the old lines' keys were gone), Questie 12.16's search no longer built its
tabs again, Dungeon Journal 2.1.9 hid two of its own notes on purpose. New flow lines written from memory of the old
shape, or a check that wants a label shown, test an addon that no longer exists, or blame UADD for the addon's choice.

**Rule.**
- After an addon update, read a failing flow against the pinned code first (lesson 58). New lines come from the
  pin's code (its file and line in a comment), never from memory. Better: build them from the pin's literals at run
  time, by hash, keeping no English (Road to Sixty's step 14, `flow_rts_mod.py` `pieces`).
- Rewrite a check to what the new version does, keeping what it proved (Questie: search on, the shown tab's
  Ukrainian still in our font).
- What the addon decides (a label shown or hidden) is compared with UADD off, never with a fixed value: UADD never
  changes it.

**How to check.** Dungeon Journal: "head: the notes show and hide as FDJ's own" (`tools/harness/flow_dj_head.py`,
shown state on vs off). OneForAll: step 13's 6.5.0 gear lines, mutants gear, geargate, geartyped, gearsense, gearnote
(`python3 tools/harness/flow_ofa.py --prove`). Road to Sixty: step 14 "the pieces ... are the addon's"
(`pieces_real`). No check yet that OneForAll's hand-written flow lines match the pin.

## 61. A list eaten from the front, measured with `#`, so the box guard's sweep stopped early

**What went wrong.** A review (2026-12-01) found that the box guard (`UADD/BoxGuard.lua`) looked again at only the
first 32 or 64 shown texts in its slow sweep. The sweep is a list it eats from the front (`sweep[at] = nil`), and it
asked `#sweep` for the length. In Lua 5.1 the `#` of a list with nil holes is any border: with 100 texts it said 64,
so the other 36 were never looked at again. A text there that turned to boxes with no Lua call on it (a font object
changed under it) stayed boxes. Every flow had fewer than 32 watched texts, so nothing failed.

**Rule.** Never take `#` of a table that has, or may get, nil holes (a list eaten from the front, a list with
entries set to nil). Keep its length in a counter of your own, set when the list is built.

**How to check.** `python3 tools/harness/flow_button.py --prove`, step 17 "the slow sweep reaches every shown text,
also past 64" (`boxSweep` in `tools/harness/flow_button_guard.lua`): 100 watched texts turn to boxes with no Lua call;
all 100 are repaired within 25 s. Its mutant `sweeplen` puts `#sweep` back: 36 of 100 never reached.

## More cases of older lessons

**Lesson 42 again, extractors after the 1.4.1 update (2026-12-01).** Three ways new texts went unread:
- ForeverXP Bar 0.9.72 wraps its texts in its own call `FXPB_Tr(...)`, so the scanner saw a call, not a literal.
  Rule: an addon's own translate call is read as the literal it wraps, glued to its `..` neighbours and sent where
  the call's result goes (`TR_CALLS` in `tools/fxpb_scan.py`). After an update, grep for a new wrapper around its
  literals. Check: `python3 -m unittest tools.test_fxpb_strings` (`test_scanner_and_rules`: a wrapped label, glued
  pieces, a format, a compare).
- New code files: drift prints "== new file", but each extractor reads only its own list (FILES, V1, INCLUDE,
  LOCAL_SOURCES). DeleteCheapestItem's SoulShards.lua, four new Road to Sixty files and Mastercraft's
  GuideLocale/GatherLocale (texts held in locals and used as keys) were read by none. Rule: each new file drift
  names goes into its extractor's list, or a note says why it shows nothing (data, debug). Check: none yet.
- Dungeon Journal 2.1.9 added `KEY = { enUS = ... }` tables inside the table it copies into its locales; our reader
  missed 4 such keys. A file's own `local X = { enUS = ... }` (a word it picks by language itself) is no locale key.
  Check: `python3 -m unittest tools.test_dj_strings` (`side_english`; `test_every_key_is_fdj_key`,
  `test_every_fdj_key_translated`).

**Lesson 12 again, a number line behind the tooltip gate (OneForAll 6.5.0, 2026-12-01).** Its talent tooltip's
"Rank 0/5" stayed English though our data had "Rank %d/%d". The cheap gate on tooltip lines (W.Maybe) let a line
through only by a whole-line key or a known head; the numbers are in the hash, so a %d template never passed. Rule:
the gate also lets through a short line (at most 40 bytes, with digits, no | or %) whose %d form is our key: one
hash, still cheap (W.Headed, `UADD_OneForAll/Routed.lua`). Check: `python3 tools/harness/flow_ofa.py --prove`,
step 13 ("Rank 0/5" in its ours list), mutant numhead.

**Lesson 54 again, the core font path drew Pawn's marks as boxes (2026-12-01).** `UADD/AceFont.lua` `A.Set` put our
file on Pawn's labels without U.Glue.Watch, so with the original-text key held the help page's • lines and the
swap button's ‹ › drew as boxes; ‹ › were in no swap list either. Rule: every core path that puts our file on a text
calls U.Glue.Watch, except a tooltip line (it would hook every tooltip in the game, lesson 12) and a game menu row
(it throws, lesson 38). A mark our file lacks gets a SWAPS entry. A module that reads its own text back to match it
reads it through U.Glue.Real (`UADD_Pawn/Swap.lua` One()), or our swapped text matches nothing. Check:
`tools/harness/flow_pawn.py` step 4 "no mark UADD's file lacks" (mutant: cut ‹ › from SWAPS, it fails).

**Lesson 2 again, the harness after Questie 12.16 (2026-12-01).** The main flow died with a TypeError: Questie's new
code called a frame method (SetPropagateMouseMotion) and a global (RegisterStateDriver) the harness lacked, so its
init threw and no names were collected. The stand-in gave every edit box auto-focus, so 12.16's search box
(SearchBoxTemplate: no auto-focus in the client) took the keyboard and the show-original key did nothing. And 12.16
renamed the canvas field our build wait looked for (UpdateScrollLayout to UpdateLayout), so `HeaderFont.lua` took a
shown tab as still building and looked at it every 0.1 s. Rule: after an addon update, grep its new code for game
API the harness lacks and add stand-ins; a stand-in copies its template's XML flags (`NO_AUTO_FOCUS` in
`tools/harness/wow_focus.lua`). A field the module waits on accepts the old and the new name, and a check counts the
looks. Check: the main flow (run.py); `tools/harness/flow_controls.py` controlLooks (a built tab is not looked at
every 0.1 s), mutants updatelayout and searchhint. No check finds missing stand-in API before a flow dies on it.

**Lesson 38 again, in Forever Quest Pins 1.3.0 (2026-12-01).** Its own world map filter button and list are gone;
the pin filters are now checkbox rows in the game's world map tracking menu (Menu.ModifyMenu), with labels copied
from L at load, so English. Our hook on the old button was dead code. Rule: our ModifyMenu on the same menu runs
after its own and adds an initializer to each of its rows: U.CyrOnLocked, read back, then the Ukrainian; no
Cyrillic font: English; held and off: English only where ours shows; an error: U.Fault and English. Check:
`python3 tools/harness/flow_fqp.py` step "menu" (`menu_compositor.lua`: lent rows throw on SetFont); mutants menu,
menufont. scan_addon.py missed the move: the addon calls `pcall(Menu.ModifyMenu, ...)`, and the scanner read only
a direct call. It reads that form now. Check: `tools/test_scan_addon.py` test_menu (MENU_WOBBLE_GUARDED), test_5.

**Lesson 34 again, Forever Quest Pins' Quest Finder (2026-12-01).** Its new window glues quest titles and zone names
into rows and tooltips. Rule: a title through UADD.UALL.Quest by the row's quest id, a zone through the Zone route;
one unknown name, a mixed Cyrillic and Latin answer, or a "wait": the whole line English; a wait is asked again
(every 3 s, at most 10), never kept. Words the addon compares ("In log") stay out of L (lesson 14): `Finder.lua`
draws them itself. Check: `python3 tools/harness/flow_fqp.py`, steps 8-10 (`flow_fqp_finder.py`); mutants fwait
("finder wait"), funknown, fcyrfix, fglue, fcount, frestore (fglue dropped 2026-12-04: the core watch, lesson 77,
covers it).

**Lesson 49 again, LayerSwap's minimap tooltip (2026-12-01).** LibDBIcon fills its own tooltip (not GameTooltip)
through the data object's OnTooltipShow. Rule: wrap that function on the object (made late, as LayerSwap does), never
hook the library's frame; another addon's wrapper on top stays; off gives LayerSwap's own function back by identity,
only while ours is on top; a watch keeps the lines while the button owns the tooltip. Check:
`python3 tools/harness/flow_lsw.py --prove`, steps "minimap 1" and "minimap 2" (`tools/harness/flow_lsw_mini.py`);
mutants mini wrap, mini unwrap, mini watch, mini back.

**Lesson 7 again, Road to Sixty's History lines (2026-12-01).** Some of its lines are only glue and slots: a flight
detail (two zones and a duration) and two short move pieces (a word before a zone, a word between two zones). A
template with no letters of ours cannot be a data row: the build refuses it, and as a free slot it would swallow
English. Rule: the module's code builds such a line (`UADD_RoadToSixty/Journal.lua`: «Зона: <zone>», «<from> - <to>»,
durations in our units), each name through its route; one unknown or a wait: the whole line English. Check:
`python3 tools/harness/flow_rts.py`, step 14 (lines built from the pin's literals; its move and flight cases; "the
pieces ... hash to Journal.lua's keys"); mutants jtitle, jdetail, jchar, jmap, jplayed, jdur, jwait. No mutant cuts
the move or flight builder itself.

**Lesson 9 again, names in Dungeon Journal's prose (2026-12-01).** Two quest texts named an enemy group with a word
we wrote, and spoke of "the one who gave you the quest" where the giver is known. Rule: a name in prose goes in only
as a placeholder that UALL Forever has (`{npc:...}`, `{zone:...}`, `{item:...}`); without one, say it without the
name. Check: none yet.

**Lesson 51 again, the chaos check and U.Glue (2026-12-01).** Chaos fed Forever Quest Pins' Finder a line with a
dot; U.Glue swapped the dot for our font, and chaos read the swapped text as UADD's change: a "mixed scripts" half
line the game never shows. Rule: a harness reader that judges whether UADD changed a line reads it through
UADD.Glue.Real (`C.Text` in `tools/harness/chaos.lua`). Check: `CHAOS_ONLY=UADD_ForeverQuestPins python3
tools/harness/chaos.py` (84 of 85 before the fix).

**Lesson 17 again, UALL Forever changed its own word (2026-12-01).** Its new version names the Fishing Trainer with
another word; the glossary test caught our old one. Rule: follow UALL Forever's new word (glossary
`npc.trainer_fishing`) and ban the old in the same commit (lesson 4). Check: `python3 -m unittest
tools.test_glossary_uallf` (`test_game_names_are_uallf_words`) and `tools.test_banned_words`.

**Lesson 45 again, Questie 12.16 options tabs (2026-12-01).** Questie 12.16 builds a tab in a coroutine and draws
the tab name at once, in the game's font; our look after each show came 0.1 s later, so the name showed boxes for a
few frames. Rule: a label an addon draws the moment it makes it gets our font in that same SetText, hooked at the
FontString's birth (`UADD_Questie/HeaderBorn.lua`, as OpenMap's Born.lua), not by a timed look. A wait for "build
done" checks every name the addon used for that mark (`UpdateLayout` and `UpdateScrollLayout`), or it never ends.
Check: `python3 tools/harness/run.py` (Questie "no boxes on screen: main").

**Lesson 60 again, a local read as a global (Pawn, 2026-12-01).** A selector header stayed English: UADD_Pawn read the
line count by `rawget(_G, ...)`, but Pawn keeps it `local` (nil, so the loop never ran); the stand-in, from memory, had
it global. Rule: read from outside only what the pin makes global, else what is surely there (lines to the first nil);
stand-ins keep the pin's locals; no redraw that remakes frames (hooks pile up). Check: flow_pawn "4 lesson 60 again".

## 62. Words glued with no space in RareScanner's Ukrainian, and the old mount word still in it

**What went wrong.** (2026-12-01) The owner saw «незібраніїздові тварини», «незібранівихованці», «незібранііграшки» and
«незібранівигляди» in RareScanner's Loot Explorer options: the review file's Ukrainian had lost the space after
«незібрані», and the build only checks slots, colours and line breaks, so it passed. The same texts still said
«їздові тварини» for mounts; the glossary word is «маунт» (owner, 2026-11-20), but the ban on the old word was only
in LiteMount's list.

**Rule.** A ban on a decided word (lesson 4) goes in `BANNED` (all modules) unless a game name from ClassicUA or
UALL Forever legitimately carries it; a per-module list is only for a word that is right elsewhere. A kind of glue
that a regex can name (a word ending, then a letter) goes in `BANNED` too. Fix the Ukrainian in the review file under
`local/rs/` and rebuild (`python3 tools/make_rs_text.py build`); never edit `data/text*.lua` by hand.
Check: `python3 -m unittest tools.test_banned_words` (the «незібран…» join and the mount phrase fail without the fix).

## 63. Checks that passed while they checked nothing

**What went wrong.** An audit (2026-12-01) found three checks that could say "pass" and test nothing:

- What's Training?'s flows caught every error of their English reader and took it as "not installed". A broken
  reader or a renamed locale file gave a passing "skipped" line.
- `test_dj_prose` checked the translators' files against `tools/dj_prose/en_N.lua`. That file is git-ignored
  (Dungeon Journal's English is all rights reserved), and the push checks an export of the commit, so the check
  always skipped there. `test_bs_text`'s `test_build_refuses_none` skipped the same way (its `local/bs` files).
- Over 30 flows have a `--prove` mode: it cuts a fix and wants its step to fail. None ran in the push, so a step
  could rot into "always passes" and nobody would see it.

**Rule.**

- Only a really missing input may skip: the addon's folder is not where `tools/addons_path.py` points. Any other
  error is a FAIL with the error. An installed addon that gives no text is a FAIL too.
- A skip says what it did not check and where it looked: "skipped: ..." in a flow, "NOT CHECKED: ..." in a test.
- A git-ignored input is read where the push can find it: made in memory from the pin, or the main checkout's copy
  (`addons_path.roots()`). Never only from the folder under test.
- The cheap proves run in the push (`tools/test_prove.py`). A slow one is listed there with its time, to run by hand.

**Check.**

- `python3 tools/harness/flow_whatstraining.py`: a reader that throws or finds no file gives the FAIL "wt: What's
  Training?'s English read from the installed addon"; a header key gone gives "glue: ... header keys read".
- `python3 -m unittest tools.test_dj_prose`: en_N is made from the pin (`make_dj_prose.make`, the same as the
  en_N.lua files on 2026-12-01); a Ukrainian key with no English fails.
- `python3 -m unittest tools.test_prove`: each cheap prove exits 0 and shows that its mutants ran. A prove that
  skips with the pin there, fails, dies or runs too long is a FAIL with its repro line.

## 64. An addon update that changed only code passed every check

**What went wrong.** `tools/drift.py` compared only texts. Modules hook an addon by name (`hooksecurefunc`,
`rawget(_G, ..)`, `_G.X`, `Obj.field`, `GetAddon`/`ImportModule`). An update that renamed or removed such a name
and kept its texts gave "no drift", and the window turned English in the game. Example: Questie 12.16 renamed the
canvas field `UpdateScrollLayout` (UADD_Questie waits for either name, so it held).

**Rule.**

- `tools/drift_hooks.py` lists, per module, each name it hooks or reads in its addon (module side:
  `tools/drift_hooks_scan.py`) and finds it in the pinned addon (lesson 58). A missing one is drift:
  "<module>: <name> not found in <addon> <version>".
- Game names (the harness stand-ins, UADD's core) and names found in another pinned addon are not the addon's.
  Any other name that is missing on purpose goes in `ALLOW` there, with its reason; an entry found again fails
  as stale.
- A version record keeps a hash of the addon's code (`"code"`). Code changed, texts same: drift.py notes it.
- Only identifiers in `ALLOW` and the output, never the addon's English.

**Check.** `python3 -m unittest tools.test_hook_targets` (each made-up drop is missing; the pin has every target;
drift.py exits 1 on a missing one and notes "code changed, texts same"). `python3 tools/drift_hooks.py` (`--all`
lists every target and its verdict).

## 65. Several sessions, one checkout: a push carried another session's half-done work

**What went wrong.** On 2026-12-01 several new modules were made at once, each in its own Claude session, all
in this one checkout. A push sends every commit main has that origin lacks, so session A's push carried B's
commit. A plain `git commit` takes what B staged. Two pushes at once ran two full checks and two installs into
the same game folder. `new_module.py --register` reads and writes about 18 shared files whole, so two runs at
once lose one's lines. A shared file (install.bat, make_zip.py, drift_sources.py) holds B's line for a module
whose folder B has not committed: A's commit of that file breaks the install and the tests in the export.

**Rule.**

- Commit and push only with `python3 tools/land.py -F <message file> <paths>`: paths named one by one (a new file,
  or its new folder), never a glob, `.` sweeping others' files, `git add -A`, a stash or `--no-verify`. One lander
  at a time: land.py, `--register` and the pre-push hook (plain pushes) hold `.git/uadd-land.lock` (`land_lock.py`;
  a second waits, "waiting for <who>"; land.py sets `UADD_LAND_LOCK_HELD=1` for its own push).
- land.py refuses: a commit on main that origin lacks; another module's `UADD_*/` HEAD lacks (untracked or staged)
  swept in; a named path of which nothing lands; a would-be tree (a temporary index) where MODS, MODULES or FOLDERS
  names a folder it lacks, or with new_module's mark. A failed push undoes its commit; its changes stay staged.
- Never strip and restore another session's lines by hand (2026-12-16, two waves: ~950 tool calls, 3 failed pushes):
  land.py splits (`tools/land_split.py`). A named file whose changes name a `UADD_*/` HEAD lacks and it does not name
  lands as HEAD + this landing's hunks (the diff that lands is printed: read it); the working tree keeps the others'
  lines. A change naming no module FLAGS the file: `--ok <path>` or `--as <path>=<file>`. A changed tracked module
  is not split by (its names are in half of all commits' shared lines): a warning and the diff. Precheck: lesson 41.

**Check.** `python3 -m unittest tools.test_land tools.test_land_split` (refusals; a split; a flag; a wave B replay).

## 66. A root picked by its name's shape alone took a sibling addon's windows

**What went wrong.** UADD_LeatrixPlus took every frame in UISpecialFrames whose name was "F" and 16 letters as a
window of Leatrix Plus. Leatrix Maps and Leatrix Sounds name their windows in the same shape, so the Plus module
walked their panels too and put its own words on them. A name's shape says nothing about who made the frame.

**Rule.** A root found by a name pattern is taken only when its owner is proven: noted as made by the addon's own
files (U.OnNewFrame and the stack, `U.CalledFrom("AddOns[/\\]<Folder>[/\\]")`), hooked from the module's file load
so frames made at login count; a frame made before that, only by a mark of its own (the main panel's title is the
addon's name). UADD_LeatrixMaps/Screen.lua was the model. Any other module that picks roots by a name pattern does
the same.

**Check.** `python3 tools/harness/flow_lp.py --prove`: step 16 makes a sibling's window in that shape from another
addon's file; it stays English. Mutants: `owner` (no test), `title` (no main-panel mark), `stack` (no "made by").
