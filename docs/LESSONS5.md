# Lessons, part 5

Lessons 48 and up. The rules for this list and "Before a new addon" are in `docs/LESSONS.md`.

## 48. Pages kept hidden filled the walk, so the pages opened later stayed English

**What went wrong.** In the owner's game check of OneForAll (2026-11-27), "Your professions", the Dungeons & Raids
page and the Armory stayed English, though our data had their Ukrainian. OneForAll builds each page, and each
dungeon, pet and recipe view, once and keeps it hidden. The core walker visits at most 4000 frames in one walk,
over all roots, and it counts hidden frames too. The kept views used up the 4000 before the walk reached the page
just opened. Two smaller kinds on the same pages: labels its code dresses ("Diet:" from the word and a colon, "None"
inside one grey colour code) are not a whole text of ours, so they stayed English; and its tab bar sizes each tab by
the width of its name when it lays the tabs out, so our longer names ran over the next tab.

**Rule.**

- A window that keeps built pages hidden: the walk leaves out a hidden frame that is not a root, and hooks its
  OnShow (UADD_OneForAll/Screen.lua `Hidden`). A show walks only that frame's own subtree, all frames shown in one
  frame together, on the next frame, never in combat: a pooled row shown while scrolling costs its few frames,
  never a whole walk. Never a protected frame, nor one the walk skips by name (lesson 43). Its own
  SetScript("OnShow") drops our hook (lesson 2): each walk compares the script with the one seen after hooking and
  hooks again. Roots keep the walker's own OnShow hook.
- A label dressed by its code: a colon after a whole text of ours, or a whole text of ours in one colour, is ours
  with the colon or the colour kept. Anything else inside the colour: whole English (Words.lua `Dressed`). A
  profile name dressed so stays as typed (lesson 13, Screen.lua `Typed`).
- A bar that sizes its tabs by their names: once a tab name of ours was seen, each change between ours and the
  English (a tab name of ours, on, off, the hold key and its release) calls the addon's own layout function once,
  on the next frame, after combat (Screen.lua `TabName`, `Queue`). Never set the widths or sizes ourselves; the
  addon's own layout may take all its tab names down a size (13 to 10), as it does for its own long names.
- An addon's SetFont that reads our file back (that layout sets each size with the font GetFont gives) pins our
  Cyrillic file. A U.SaveFont record whose file goes back by path anyway (set by hand before us, `own`, as
  OneForAll's tab label at 13; or by U.CyrOnOwn, `byhand`) takes the new size and flags, so off gives
  back its own file at its latest size (UADD/FontReadBack.lua, for every module that puts our font on through the
  core). Never any other record: a line that follows its font object (a game tooltip line) gets its object back and
  keeps the file the addon pinned, English in our font, never a Latin file by path (lessons 18, 45). UADD's own
  SetFont (U.SetFontSelf for the core, the first addon file on the stack for a module) leaves the record; the
  stack is read once per size; no stack counts as the addon's (the file stays its own either way); a hook that
  fails 5 times goes quiet.

**Check.** `python3 tools/harness/flow_ofa.py --prove`, step 14 (`tools/harness/flow_ofa_pages.lua`): 50 kept
hidden pages of 90 frames, then a page made later; a kept page shown, hidden and shown again walks only itself; a
kept page whose OnShow it set again after our hook; "X:" and a grey "X"; a grey text with English left stays
English; a profile name in a colour or with a colon stays; a tab button whose layout sets each size 13 to 10 by
SetFont keeps our Cyrillic font and counts its layout calls on, on hold, on release and off; on hold its English
is in our Cyrillic file at size 10 and on off in its own file at size 10, as its layout reads it back (its label set to 13 by hand, its layout
run from a chunk in OneForAll's folder). Mutants `hidden`, `showwalk`, `rehook`, `typed`, `tabhold`, `dressed`,
`tabs` and `readback` cut each fix and want step 14 to fail. The core alone: `python3 tools/harness/flow_button.py
--prove`, step 14 (`flow_button_read.lua`): a label set by hand (`byhand`, then `own`; once called from a module,
as our Relayout calls OneForAll's layout) gets back its own file at its latest size and flags; a game tooltip line
gets its object back and no Latin file, and a later Ukrainian on it draws letters; UADD's own call three times
leaves the record and reads the stack once; a failing debugstack counts as the addon's; a hook whose GetFont throws
reports 5 errors of 10. Mutants `readback`, `objectrec` (the old hook: every record took the size as set by hand),
`byuadd`, `stackonce`, `stackfail` and `faults`.

**Lesson 22 again, a frame count under load (2026-11-27).** The route check "off: collection finishes fast"
(under 1000 frames) failed twice on the pre-push run of fine code: 1092 and 1018 frames, while another session's
tests kept the PC busy. The collector does 6 ms of real-clock work per frame (`BUDGET_MS`), so a busy PC does
less per frame and the frame count grows with load: the check measured the PC, not whether UADD waited. Rule: a
check that counts frames to catch a wait first lifts the per-frame work budget, so the frames left are the waits
only. Check: `tools/harness/flow_routes.py` `_budget` (an off route takes 1 frame, the bound is 100); with the
collector's off-route branches cut (old waiting kept) every route takes 2416 frames and fails.

**Lesson 32 again, modules with their own font code (2026-11-27).** DialogueUI and What's Training? put our font
on with their own code, so the core never saw it. DialogueUI kept our file while the key was held: the English
showed in our Cyrillic file. What's Training? gave back only the font object, but our file had been set by hand,
and the client keeps a hand-set file over a new object (`keepsFileOverObject`): the English stayed in our file
and a pooled row lost its size. Rule: a module puts our font on and takes it off only through U.CyrFix /
U.CyrUnfix, or through its own helper that gives the font back on every off path, English first (lesson 45).
Since the owner's call below, the hold key keeps our font on purpose: held, that helper leaves it.
Check: `python3 tools/harness/flow_dialogueui.py --prove` (game F in `flow_dialogueui_hold.py`, mutants
`holdback`, `heldsize`); `python3 tools/harness/flow_whatstraining.py --prove` (`flow_whatstraining_objs.py`,
mutants `unfix`, `refix`).

**Lesson 48 again, modules that set our font themselves (2026-11-27).** UADD/FontReadBack.lua watches only
records made through core helpers. Mastercraft put our file on through the addon's raw setter; the addon's
fitters read the font back and its wrapper stored our file as its own (`mcPath`), so off and hold gave our
Cyrillic file back. Dungeon Journal's own SetFont hook took the journal setting our read-back file again as the
journal choosing a Cyrillic font, and dropped the record, so off had nothing to put back. Rule: a module with its
own font code and its own SetFont hook takes an addon's SetFont of our file as a read-back: the record keeps the
addon's own file and takes the new size and flags. A SetFontObject while our hand-set file stays keeps the
record. Off forgets a record only once ours is off the line. A copy that reads the font again every few frames
(ForeverXP Bar's options preview) heals itself and needs nothing. Check: `python3 tools/harness/flow_mastercraft.py
--prove` (`flow_mc_readback.py`, mutants `readback_size`, `readback_kept`); `python3
tools/harness/flow_dj_readback.py --prove` (mutants `readback`, `object`, `keep`).

**Lesson 32 again, the hold key keeps our font (2026-11-27).** Lessons 18, 32 and 45 to 48 were each a bug in
giving a font back when the key was held: a Latin file pinned on a tooltip line, our font saved as a label's own,
a record dropped while ours was still on, a size lost. Each press gave every font back and put ours on again on
release, many times a session. The owner's call (2026-11-27): while the key is held, the English stays in UADD's
font (its file draws Latin too); only the text changes. Turning a module or UADD off still gives each addon its
own font back. Rule:

- The core's give-back calls leave the font and its record while the key is held (U.originalShown, reverse mode
  too): U.FontBack, and so U.CyrUnfix and U.CyrFollow; U.ButtonBack; AceFont's Back; the walker's Unfont (it
  keeps its record until ours is off the line); the popup helper. One test, `U.FontsKept()` (UADD/FontObject.lua).
  On release ours is still on and the record is still the label's own: U.CyrFix does nothing, nothing saves ours.
- A line of a game tooltip that has no lines now or is hidden (cleared, so the game fills it next) is the game's again: its
  font goes back also while held (`U.FontsKept(fs)`). Twelve modules give tooltip lines back from their own
  OnTooltipCleared; the first full run with the key keeping ours left Dungeon Journal's (OpenMap's) and Pawn's
  first lines in our file at 12 after a clear while held.
- Every off path gives the fonts back, also while the key is held: it runs inside `U.FontsForced(fn, ...)`. Today:
  "/uadd <module> ..." (Core.lua), off for errors (Safe.lua), the box guard's give-up, TellAgain, the guard's line
  repair, "no font took" in U.CyrFix and AceFont, a shared popup forgotten, hidden or after combat, and a game
  tooltip cleared or filled again (Lines.lua). What goes back goes by its record (the object), never a Latin file
  by path.
- A module's own off work outside its Command (a language change, work put off to the next frame) runs in
  U.FontsForced too. A module with its own give-back code leaves the font while `U.FontsKept()` is true and keeps
  its record until ours is off the line.
- Cheap: one boolean test in the give-back calls; no SetFont hook does more.

Check: `python3 tools/harness/flow_button.py --prove`, step 15 (`flow_button_hold.lua`): a stand-in module with a
label on GameFontNormal, a label set by hand to size 13 and a button. Held: the English in ours, the records kept.
Released: Ukrainian in ours, the record still its own. Its "/uadd flowhold off" while held, off for errors while
held (U.TurnOff) and a box guard give-up while held: each label its own font (GameFontNormal; its file at 13; the
button's own state objects). A tooltip line given back by a plain U.FontBack in its own OnTooltipCleared: held, it
keeps ours; cleared while held, its own object. Mutants `holdkeep`, `holdbutton`, `holdrecord`, `forced`,
`tipclear`, `slash`, `safeoff` and `giveupheld` each cut one part and want step 15 to fail. The walker: `python3 -m unittest tools.test_walk_shapes`
(held: the English in ours; an off while held: its own; mutants `held-keep`, `forced`). Questie's options:
`flow_controls.lua` `controlShift` (held: ours and its record kept; an English text after combat: its own).
What the Whisper: `python3 tools/harness/flow_wtw.py --prove`, mutants `heldback`, `langheld`, `langforced`.
Shared popups: `python3 tools/harness/flow_popups.py`, mutants `lmhold`, `djhold`, `unrecorded`. LiteMount:
`python3 tools/harness/flow_litemount.py` (`flow_litemount_hold.py`; it runs its mutants too): held, a line where
no font took gets its English and then its own font; a give-back while the module is off and the key held gets
its own font; no record is left. Mutants `holdback`, `heldfont`, `heldnone`, `heldoff`.

**Lesson 32 again, our object under its own file (2026-11-27).** A label whose file was set by hand keeps that
file over any font object (lesson 44). The core still left our object on it, under that file, and made three
faults of it. 1: U.CyrFix counted ours as on by our object's name, though the label drew its own Latin file; so
the record stayed, and off kept it. 2: when ours did not take, our object stayed on; a later SetFont by the
addon, or the next save, then took our object as the label's own. 3: U.SaveFont could save our object as a
label's own, so a give-back put ours back on. Dungeon Journal showed it: the journal sets its file by hand at its
object's own size, so the record's `own` cannot see it. Rule: ours is on only when the file drawn is ours; our
object counts only on a line with no file (U.FontOursOn). Ours did not take: the object it had before goes back
(U.FontUndo), or none when it had none. U.SaveFont never saves our object (U.OurObject: the core marks each one
with U.MarkOurObject); such a record has no object, and a give-back takes ours off (U.FontOursOff) before its file
goes back. A module whose own code tests for our object right after U.CyrOnLocked must use the call's result or
U.FontOursOn, never the object: since U.FontUndo the object is gone when ours did not take, so a test like
TomTom's old `Kept()` never reaches U.CyrOnOwn and the line stays English. Dungeon Journal calls U.CyrOnOwn
first when no object took.
Check: `python3 tools/harness/flow_button.py --prove`, step 16 (`flow_button_own.lua`): our object under a
label's own file is not ours; a label with its own file and one with no object get back what they had, with
no object of ours left; U.SaveFont of a label in ours saves no object. Mutants `oursfile`, `undo`, `saveours`.
LiteMount: `python3 tools/harness/flow_litemount.py`, step 4: off, also while held, leaves no record. Mutant
`oldcore` (all four core parts cut; any one of them alone is enough there).

**Lesson 18 again, a font family hides its Cyrillic member (2026-11-27).** Dungeon Journal's `ForeverDJ_*`
fonts are font families (CreateFontFamily) with a Russian member. Such an object reports only its Latin file, so
the record's path is the Latin file. Giving it back by that path would draw boxes on Russian text. Rule: a shown
Cyrillic text whose record is such a family keeps our font; it is never given back by path. So 13 shown Russian
texts keep our font, and the Dungeon Journal count check accepts exactly those (our object on, no hand-set file,
shown, Cyrillic text, its record a box family). Check: see flow_dj_module.py.

**Lesson 42 again, CRLF in an addon's long string (2026-11-27).** Bagnon's updated locale file had CRLF line
breaks inside a `[[...]]` string. Our tokenizer kept the `\r`, so the review file's `en:` line was cut at the
`\r` (splitlines) and the build refused every text ("codes differ").
Rule: read line breaks in long strings as Lua does: `\r\n`, `\n\r` and a lone `\r` are one `\n`; the first break
right after `[[` is dropped; a backslash plus a line break in a quoted string is one `\n`. One place does it:
`tools/luatok.py`, so every extractor gets it. A review file made by the old reader must be made again
(`review` keeps the uk: lines).
Check: `python3 -m unittest tools.test_glossary.Tokens.test_line_breaks_read_as_lua_does`.

**Lesson 32 again, tooltip lines that tested our object's name (2026-11-27).** Auto Potion's, ForeverXP Bar's,
LayerSwap's and TomTom's own code asked U.CyrOnOwn only when our object's name was still on the line (`Kept()`).
Since U.FontUndo gives the line's own object back when ours did not take, a line whose file was set by hand before
us stayed whole English. The first three FontsBack also wiped every record while the key was held, so after the
release and a hide the line kept our object. Rule: a module never keeps its own copy of the "is ours on?" test:
`U.CyrOnLocked(fs) or U.CyrOnOwn(fs, was)`, never the object's name; a record goes only once U.FontOursOn is
false. Check: `python3 tools/harness/flow_autopotion.py --prove` (flow_fxpb.py, flow_lsw.py the same;
`tools/harness/tiphand.py`), steps "tooltip hand 1-3", mutants `own`, `english`, `held`; TomTom:
`python3 tools/harness/flow_tomtom.py` ("review 4: TomTom's own GameTooltip line").

**Lesson 32 again, off while held, a row still Ukrainian (TomTom, 2026-11-27).** The module went off while the key
was held and a row still showed Ukrainian, so our font and its record stayed. TomTom then drew the row English,
still held; its off branch called AceFont.Back unforced, so U.FontsKept kept ours, and after the release nothing
gave the row its own font. Rule: a module that is off gives the font back on every redraw, forced
(U.FontsForced), by the record's object. Check: `python3 tools/harness/flow_tomtom_arrow.py --prove`, mutant
`heldoff` (proof "tt: arrow D").

**Lesson 32 again, a line the module no longer owns (Attune, 2026-11-27).** When another addon took an Attune
label (a pooled AceGUI widget moved out and given a new text), T.Forget dropped the font record and left our
Cyrillic file on it. Nothing could give that label its own font back later, not even "/uadd attune off": the other
addon's text stayed in our font for the session. Rule: a line the module stops owning gets its own font back at
once, by its record (U.CyrUnfix: the object), inside U.FontsForced, also while the key is held, as a cleared game
tooltip line; never ours put on it (`F.Give` in UADD_Attune/Fonts.lua, used by every T.Forget). Check: `python3
tools/harness/flow_att.py --prove` ("lent label taken / taken while held / released while held" in
flow_att_fix.py); mutants `drop` (the old Drop), `forced` (no U.FontsForced) and `left` (proves `_left` can fail).

**Lesson 37 again, a wrap lost when another addon lets go (RareScanner, 2026-11-27).** UADD_RareScanner/Wanted.lua
wrapped RARESCANNER_BUTTON.DisplayMessages once and kept `ours` set while another addon's wrapper sat on top. When
that addon let go, it put back the function it saw (RareScanner's own, or an old wrapper of ours). Install then
returned early ("ours" set), so the raid warning could get our title. Rule: Install wraps again whenever ours is not
on top; off always forgets ours; going back looks through every wrapper of ours (a weak map wrapper to wrapped) to
the addon's own function. Check: `python3 tools/harness/flow_rarescanner.py --prove` step "8 wanted: another
addon's wrap let go..."; mutants `lost`, `bare`. The chaos shake (tools/harness/chaos_rs.py) found it.

**Lesson 39 again, an error fallback that passes our text on to a font with no Cyrillic (2026-11-27).** On an
error of ours, Wanted.lua passed the message on as it was: our title, drawn by the raid warning frame in a game
font with no Cyrillic (boxes). Rule: an error fallback gives the addon's own English, not "what came in" when that
holds our words. Here a Cyrillic message goes as nil (with a name it can format), so RareScanner builds its own
English alarm line. Check: `flow_rarescanner.py --prove` step "8 wanted: our part throws, the raid warning whole
English"; mutant `fallback`.

**Lesson 5 again, RareScanner's button line, measured (2026-11-27).** Two of our texts in the scanner button's
wanted line (the click hint, the waiting countdown) were longer than the English. Rule: texts in a fixed-size place
are listed (tools/rs_rules.py BOX) and may be at most BOX_EXTRA letters longer. Check: `python3 -m unittest
tools.test_rs_text` (class Box; reads the English from the installed addon).

**Lesson 15 again, a number template drawn on a timer flips only at its next redraw (RareScanner, 2026-11-27).**
The hold key flipped whole texts at once, but the countdown line waited for RareScanner's redraw a second later.
Rule: Flip also matches our templates whose slots are only %d and swaps with the same numbers, both ways. Check:
`flow_rarescanner.py --prove` step "8 wanted held: the countdown line English at once..."; mutants `count`,
`recount`.

**Lesson 32 again, a count that proves nothing (Dungeon Journal, 2026-11-27).** The check "our fonts put back"
tested `ourFonts() == 0`. Records that have to stay (the journal's Russian on a font family; giving the Latin file
back by path shows boxes, lesson 18) made the check either wrong or switched off. Rule: count the records left and
prove each one fair (our object, not hand-set, shown, the journal's Russian only, its object a box family). A
record that is not fair fails. Check: tools/harness/flow_dj_left.lua and flow_dj_off.py (used by flow_dj_module.py
steps 7 and 8 and flow_dj_readback.py steps 4 and 6). Mutants `ownblock` (cut `if not was.own then ... end` in
Fonts.lua Fix: 308 records, 0 fair) and `cyronown` (cut `pcall(UADD.CyrOnOwn, fs, was)`: one unfair record, a
hand-set text not on our object); both fail readback step 4.

**Lesson 45 again, a stand-in that is not the client (Dungeon Journal, 2026-11-27).** The harness
Widget:GetFontString made an empty FontString on a button that has none; the real client returns nil. Core
UADD.LabelButton asks for it, so a stand-in that read an option's LAST FontString read an empty label, and readback
step 7 (switch_language while held) failed for no real reason. Rule: a stand-in reads the first FontString, or the
one by field name. Fix: tools/harness/dj_load.lua.

**Lesson 15 again, a window drawn once at show (Dungeon Journal, 2026-11-27).** The first-run mode window sets its
texts once, at show, so it stayed Ukrainian on hold and after a plain "/uadd dj off". Found by
flow_dj_readback.py step 6 (left_ok). Rule: a window the addon draws once at show is redrawn through the addon's
own show call while it is shown (never on a shut one: that opens it), on hold, release, off and on, and only after
combat (U.AfterCombat). Fix: UADD_DungeonJournal/Redraw.lua L.Chooser, called from L.Light and L.Redraw. Check:
`python3 tools/harness/flow_dj_chooser.py --prove` (steps 1-8; in flow_dj_module.py too); mutants `light` (step 2
fails), `redraw` (step 4), `combat` (step 7).

**Lesson 27 again, our word glued to an English cost or name (Dungeon Journal PvP, 2026-11-27).** The PvP pages
glued our "Ранг N" to an English Honor cost, and our quartermaster label to an English NPC: half lines. The PvP
icon's right-click menu (on UIParent, not the journal) set its label once on show, so it stayed Ukrainian held and
off, and its font was never looked at. Rule: a key glued to text we have no Ukrainian for gives its English
(Whole.lua GLUE and Pvp, through InEnglish) until every glued key is ours; a menu off the journal frame goes into
Screen.lua ROOTS and gets a redraw on hold and off (Redraw.lua L.PvPMenu, after combat). Check:
`python3 tools/harness/flow_dj_pvp.py --prove` (13 steps; in flow_dj_module.py too); mutants `rank`, `quarter`,
`roots`, `menulight`, `menuoff`.

**Lesson 46 again, a popup font that did not take (Road to Sixty, 2026-11-27).** The box check saw Road to Sixty's
popup buttons say «Так» and «Ні» in FRIZQT__.TTF. A button label with no font object of its own got its font back
by path, so it kept a Latin file set by hand. The module's own popup fix tried only our font object, which cannot
beat a hand-set file, and ignored that it failed. U.Popups trusted any module fix. Real StaticPopup buttons have a
template object, so this exact case is not seen in the game; but any popup line where no Cyrillic font takes (a
hand-set file, the 64-font cap) showed boxes. Rule: a module's popup fix and back go through U.CyrFix and
U.CyrUnfix (our object, then the Cyrillic file by hand; false when none took). When a fix left Ukrainian in a font
with no Cyrillic, U.Popups puts the English back first, then its font. Check: `python3 tools/harness/flow_rts.py`
step 10 "popup shown 3 times" and "no Cyrillic font at all"; mutants `popfix` (the old fix) and `popguard`
(U.Popups trusts the fix).

**Lesson 48 again, on while a kept page is open (2026-11-28).** The owner turned OneForAll off and on with its
window open: the tab names came back Ukrainian, the open page stayed English until the window was reopened. The
walker went only 12 levels down from the roots; the deep page text was reached only by the walk a page's OnShow
starts, and a page that stays open never shows again. Off forgets every text, so on found nothing deep. Rule: on
(and every state change that drops our texts) walks each kept page that is open now, the way its OnShow does, on
the next frame, never in combat (UADD_OneForAll/Screen.lua `OpenPages`); a window with deep pages sets the
walker's depth to reach them (OneForAll: 30). Check: `python3 tools/harness/flow_ofa.py --prove`, step 16
(`tools/harness/flow_ofa_reopen.lua`): a page 35 levels down and one built open 22 levels down, off then on with
the page open, and off/on in combat; mutants `depth` and `onwalk`.

## 67. The hold key moved Pawn's window to another tab

**What went wrong.** 2026-12-01: the hold key on Pawn's values tab jumped to the scales tab, losing the stat.
Our redraw (Swap.lua `W.Refresh`) ran every tab's refresh; the scales one calls `PawnUISwitchToTab`.

**Rule.** A words-only redraw never changes tab, pick or scroll. Read in the pin what each refresh calls; run a
tab's refresh only while its page `IsVisible()`. A stand-in's refresh changes state as the real one does.

**Check.** `flow_pawn.py` "4 lesson 67"; mutant: the scales refresh always run.
