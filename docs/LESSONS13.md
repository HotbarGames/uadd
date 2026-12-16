# Lessons, part 13

## 88. A tooltip the addon fills only on enter kept our Ukrainian at the hold key and at off (BigWigs, 2026-12-12)

**What went wrong.** BigWigs fills its minimap tooltip once, when the mouse enters the button. `U.TipLines` swaps
each line to Ukrainian, and its Restore keeps a line that still shows Cyrillic until the tooltip is cleared. So with
the tooltip open, the original-text key (held) or `/uadd bw off` changed nothing: the line stayed Ukrainian, and after
"on" again too. The harness did not see it: its steps 2 and 3 refilled the tooltip each time, as a mouse leaving and
entering would. A tooltip that the addon refills on each show hides the fault; one filled on enter only shows it.

**Rule.** A module that swaps tooltip lines notes each answer (Ukrainian to its English; at most 200; one Ukrainian
with two Englishes is never put back). At the hold key and at off, each shown line of GameTooltip, LibDBIconTooltip and
the addon's own tooltip that still shows such a Ukrainian gets its English back first; only then `U.TipLines` gives
the font back. On release, ours comes back only if the line still shows that English in a Cyrillic font. A flow must
leave a tooltip shown, not refill it, between the key and the look.

**Fix.** `UADD_BigWigs/Chat.lua` (the noted answers, `EachLine`, `Back`, `Again`). Check: `tools/harness/flow_bw4.lua`
step 5 (2 checks); three mutants in `tools/harness/flow_bw_cuts.py` ("tip: off leaves ours on a shown tooltip", "tip:
the hold key leaves ours on a shown tooltip", "tip: ours not back on release") each fail step 5.

**Open.** The gap is in the core: every other `U.TipLines` module (Deadly Boss Mods and the rest) behaves the same on
a tooltip filled on enter only. The core's Restore should put the English back on a shown line at hold and off; until
then each such module repeats this fix or leaves the gap.

## 89. Each walker watched every new frame on its own (core walker, 2026-12-13)

**What went wrong.** Each module's walker (`UADD/Walk.lua`) put its own handler on `U.OnNewFrame`. Every frame the
game makes (nameplates, rows, other addons' windows) ran all 15 walkers' name and parent tests one after another,
each under its own pcall: 171,500 VM steps on 1000 frames, and each new module's walker added about 10,780 more.
With `/uadd missed on` the recorder read the clock once per handler, and that clock cost more than most handlers
(about 20 us noted for 1.9 us of work), so the record showed mostly its own cost.

**Rule.** One shared new-frame watcher for walkers (Walk.lua Fan): a new walker registers through FanJoin at Install,
never its own U.OnNewFrame. A named frame asks only the walkers whose prefix starts with the name's first byte; a
nameless one asks them only when some walker met its parent on a walk. A walker's prefix is read once, at its first
Install. The recorder times a fan-out once, not each handler.

**Fix.** `UADD/Walk.lua` (Fan, FanJoin, `known` feeding the joint set), `UADD/Widgets.lua` and `UADD/PerfPath.lua`
(U.PerfFan: one time for all handlers, labelled "all N handlers"). 1000 nameless frames 171,500 -> 16,268 steps,
1000 named frames 229,467 -> 19,698; RunFrame x20000 with the recorder on 597 -> 112 ms (off 195 -> 89).

**Check.** Step 14 of `python3 -m unittest tools.test_walk_shapes` enforces it (a second walker: one U.OnNewFrame
call), and the `newframe` mutant there now needs a name of the prefix's first byte ("Rover"). `tools.test_load_bench_walk`
budgets FAN 19,500 and NAMED 23,000; mutants `fan known` and `fan byte` cut each test and break them (they replace
`on first`). Plater's walkers wake late (Wake.lua) and join then: `flow_pl.py --prove` step 21 still passes.

## 90. A key-up listener rebuilt what never changes between presses (RareScanner, Pawn, LiteMount, 2026-12-13)

**What went wrong.** On each release of the original-text key (`UADD/Original.lua`) every module's listener runs in
the same frame. RareScanner and Pawn picked again, for every locale key, whether it takes our word (its format specs
read again each time); LiteMount checked each game global's fit again. Nothing they rest on had changed: 1,059k VM
steps on one release, most of them that work done again.

**Rule.** A key-up listener caches what never changes between presses: keep the picks with what they rest on (the
table, the English of keys that took none), reuse them while those are unchanged, and forget them on off.

**Fix.** `UADD_RareScanner/Module.lua` (Reuse, `plan`, `held`, ns.Forget at End), `UADD_Pawn/Swap.lua` (Reuse, Full,
W.Forget, called at End in `Module.lua`), `UADD_LiteMount/Locale.lua` (Lc.Extra keeps each answer with its English,
wiped in Lc.Restore). One release 1,059k -> 896k steps; RareScanner's file 120,050 -> 29,792, Pawn's 82,124 -> 33,271,
LiteMount's 37,142 -> 12,397.

**Check.** `python3 -m unittest tools.test_hold_cost`: step budgets per module and per file on the second release, the
shown texts and locale tables equal to the full path's, and mutants (each cache cut out) that break their file's budget.

## 91. The name net's budget was read only between frames (name net, 2026-12-13)

**What went wrong.** The name net (`UADD/NameNet.lua`, testers only, `/uadd missed on`) checked its 2 ms budget only
between frames. One frame of 60 new texts, or one text of 8 new parts, asked every part of the name routes in one
step: 57 ms at once. Each frame visit also made a few closures, so the net left 14.4 MB of garbage per 120 s.

**Rule.** A budgeted walk checks its budget inside a frame's texts, not only between frames: after each text and each
text part. The next step goes on from that text and moves at least one part further. The watch sees each text once a
pass.

**Fix.** `UADD/NameNet.lua` (Visit goes on from a region, N.stopAt), `UADD/NameNetText.lua` (Check stops after a part,
`floor`, N.Cut; the watch only when `floor` is 0), named functions instead of closures in `UADD/WalkFrames.lua`,
`UADD/ButtonFont.lua` and `UADD_DeleteCheapestItem/Screen.lua`; `tools/perf.py` shows UADD's sum without the net.
Slowest step 57 -> 2.6 ms, garbage 14.4 -> 6.1 MB per 120 s, same names noted.

**Check.** `python3 -m unittest tools.test_namenet_slice`: slowest step near the budget on a made-up clock, the same
names as one unsliced step, each text watched once a pass; three mutants (each half of the fix cut out) fail it.

## 92. Two texts, one hash key (all modules, 2026-12-13)

**What went wrong.** djb2 (h * 33 + byte) gives some short texts one hash by construction: "No" and "ON", "On"
and "PM", "OK" and a code literal. EllesmereUI's data keyed «УВІМК» for its ON, so its No buttons read «УВІМК»; in
Details the same key gave «Ні» to the DF switch's ON. No check looked for two texts behind one key.

**Rule.** One data key, one English text of that addon. A hash that two texts of an addon share is a twin: it goes
into `UADD/HashTwins.lua`, and every whole text with that hash is keyed by its 2nd hash (U.HashAlt). Template
pieces stay plain. A review file keyed by a twin's plain hash stops the build, loud.

**Fix.** `UADD/HashTwins.lua` (in the TOC before Hash.lua) lists the 7 twin hashes; Hash.lua's HashNum swaps a twin's
hash for U.HashAlt(s); `tools/hashtext.py` reads the same list (djb2 whole texts, djb2_piece pieces); 27 data lines
and the local review files re-keyed; `tools/key_text.py` and `tools/text_lib.py` refuse a review key that is a plain
twin hash; drift ids use the plain hash, so re-keying moves no id.

**Check.** `python3 -m unittest tools.test_hash_twins`: each module's data keys against its pinned addon's literals;
two texts behind one key fail and are named; a plain twin hash as a data key fails; both builds refuse a plain twin
review key (a mutant that lets it through fails the test). 8 clashes on the old hash, 0 now.

## 93. Each tooltip hook read its own debugstack (tooltip core, 2026-12-13)

**What went wrong.** With `/uadd missed on`, each tooltip hook (Lines, TipMissed, the modules) asked "who made this
line" by its own debugstack, so one 31-line tooltip fill read the stack hundreds of times: 5330 debugstack calls per
20 new fills, and 17.35M UADD steps. Hash.lua also hashed the same short texts again on every fill.

**Rule.** Tooltip code asks the shared stack answer (U.TipStack(tip) before its hooks, st.Turn per hook, only while
missed is on), never its own debugstack; a call not counted reads its own: slower, never wrong.

**Fix.** `UADD/TipWait.lua` (U.TipStack: numbering hooks per method before the modules' hooks, one chain per call for
st.CalledFrom and st.MadeBy; with missed off no Turn), `UADD/Lines.lua` and `UADD/TipMissed.lua` take `st`;
`UADD/Hash.lua` keeps a memo of short texts (512, wiped when full). Per 20 new fills, missed on: debugstack 5330 -> 574,
UADD steps 17.35M -> 9.89M; hashing per new fill 117.7k -> 73.2k steps.

**Check.** `python3 -m unittest tools.test_tip_shared` (bench `tools/harness/tip_bench.py`): the same lines and
missed notes as each hook reading its own stack, missed off and on; TipWait under 500 steps a refill with missed
off (a mutant that turns every line fails it); the old files fail it. Tooltip line hooks go through one shared fan (UADD/TipFan.lua): each module's handler is in its own pcall, a nested call runs all handlers, and a module that loads later is picked up; tools/test_tip_fan.py checks it.

**Lesson 22 again, a bare ms bound that the push's load broke (ForeverXPBar ticks, 2026-12-13).** Lesson 93's land
failed twice on time bounds: ForeverXPBar's "under 0.25 ms per bar update" (0.302 ms; a bare bound, no clock.py) and
OpenMap's half-line text (12.8 ms over a clock.py bound of 12.4). Counted VM steps showed no slowdown: 1000 bar
updates 8,781k steps on the old files, 8,798k on the new (+0.2%); OpenMap's hard texts 634,830 steps on both. Under
7 busy harness jobs both old and new passed (ticks 0.13-0.17 ms; OpenMap 3.3-6.2 ms against 8-11 ms). And the bare
0.25 ms caught only a 3x slowdown: a cut memo (0.092 ms) passed it. Rule: a speed check on a path we can count
holds a step budget (the same on any load) next to a clock.py-stretched ms bound (for C work steps do not see).
Fix: `tools/harness/flow_fxpb.py` (TICK_STEPS 9700, M.tickSteps; the ms bound by clock.bound). Check: the fxpb flow
205/205; mutants `memo cut` (10,101 steps) and `One twice` (10,557) fail the steps, `C work per miss` (1.17 ms, 8,898
steps) fails the ms bound.

**Lesson 45 again, the family member taken for a label's own font and for ours (self-test, 2026-12-14).** The owner's
`/uadd selftest` (1.5.0) failed "held, English not in UADD's font" on about 300 labels (DCI, OneForAll, Auto Potion,
GTFO, LayerSwap: before `FRIZQT___CYR.TTF/-`, held `FRIZQT__.TTF/GameFont*`) and "off, UADD's font stays" on GTFO's
four Test buttons and Auto Potion's Reset to Default (our copy `UADD_CyrFontB*` after off). The hold lines were a
false alarm: those labels were on their own game object, drawn in the family's Cyrillic member; `U.FontWatched` was a
bare mark that nothing cleared once a game object went back on (SetFontObject is not watched, and the member's file
fools the SetFont test). The off lines were real: a button label got our words before our font, so `U.SaveFont`
saved the member's file and no object as its own; the hold key's give-back then dropped that record ("its own font is
Cyrillic") while the button's states kept our copies, nothing saved again on release, and off had nothing to give.
Rule: a button label read as the member (our file, no object, Cyrillic text) saves its button's state object and that
object's file; UADD's font on a label is our file set by hand (by the core, or by the addon's SetFont of ours read
back, lesson 48) and still drawn, or our object (or button copy) on it.
Fix: U.SaveFont calls `U.LabelStateFont` (`UADD/ButtonFont.lua`); `UADD/FontReadBack.lua` U.FontWatched (`hand`).
Check: `flow_button.py --prove` step 19 (`flow_button_member.lua`), mutant `statefont`; `flow_selftest.py --prove` st
11b, cut `watched stale`; st 11c, cut `pinned ours`. Open: a plain label saved under the member has no object to recover (record: the member's file).

## 94. Pages deeper than the walk, and files Forever loads by its family (BigWigs, 2026-12-14)

**What went wrong.** In the owner's check of 1.5.0, most of BigWigs' options window stayed English: its main page,
the auras page with its tabs, and half the tree on the left. `/uadd missed on` showed nothing for it. Four causes:

- The core walker goes 12 frames down by default. An AceConfigDialog page in that window sits 13 frames down (window,
  tab group, group, tree, scroll frame, widget, its text), and a page with tabs 17. Their texts were never hooked; the
  few in Ukrainian were widgets reused from the pool that had been hooked before.
- A tree label is an icon glued before the word (`|T...|t ` and the word). The window's lookup asked the whole text,
  icon and all, so no word was found.
- `tools/bw_source.py` read only the files gated for Forever's own game type ("camelot"). Forever also loads the
  files gated for its family, "mainline" (the owner saw the auras page and its sound tab), but not "classic" or
  "standard" files. So the texts of three files never became rows.
- The window's miss path never called `U.Missed`, and the walker never does.

**Rule.** A walker over a window built of nested containers sets `depth` to its deepest page (count it in the
harness: frames from the root to the deepest text), as the Leatrix modules do with 30. A label that may carry an icon
or one colour is asked through the module's peeling lookup (Words.Text), never the bare one. A source reader takes a
file when its allow gate names Forever's game type or its family and its exclude gate names neither
(`GAMES = ("camelot", "mainline")`). Each window's lookup that leaves our text English calls `U.Missed` (never for an
open list's rows, a name still loading, or a "wait" answer).

**Check.** `python3 -m unittest tools.test_bw_text`: a file gated for the family is read; one gated for "classic" or
"standard", or excluded for the family, is not. `python3 tools/harness/flow_bw.py --prove`, step 10: the stand-in's
tree tab (a page 17 frames down, a tree label with an icon, a toggle with no word of ours) wants each text ours in a
Cyrillic font and the one with no word noted missed once; mutants "the walk stops at the core's 12 frames", "a tree
label's icon hides our word" and "a text left English is never noted missed" each fail it. `tools/eui_reach.py` takes
the same `GAMES` (EllesmereUI has no "mainline" gate today, so its rows did not change).

## 95. An addon's frame sets its font file by hand after an update (Dungeon Journal quest arrow, 2026-12-15)

**What went wrong.** ForeverDungeonJournal 3.0.10 made a quest arrow that sets its font file by hand (`SetFont`
with the Latin file of its font object) on each line, at each redraw. Our distance («499 ярдів») and the zone names
on its route line drew as boxes. The arrow is outside the walk's roots, and its lines are redrawn often.

**Rule.** Hook the addon's own redraw entry (a post-hook, in `UADD.SafeCall`), not a walk root: the arrow redraws
too often for a root walk (lesson 84). In the hook, give each line `Fonts.Fix`, so its `SetFont` hook keeps ours
when the addon sets the file again (lesson 83). Off: the addon's font comes back. Held: ours stays on the English
text (owner, 2026-11-27).

**Fix.** `UADD_DungeonJournal/Arrow.lua`, installed from `Language.lua`.
**Check.** `python3 tools/harness/flow_dj_district.py --prove`, step 10 (the arrow grows, a goal, held, released,
off, on; no box hits) and mutant `arrow` (the install cut).

## 96. A module's box check passed a real box by the text's shape (Flight Path Fitness, 2026-12-15)

**What went wrong.** Flight Path Fitness's flow (`box_cases`) let a made-up text pass when it still began with
«Гаджет» and ended with " 5", whether or not the mark our Cyrillic file lacks (ʼ · −) was swapped. Its dropdown rows
drew ʼ · − in UADD_CyrFont1 unswapped: boxes. A flow run alone (`python3 flow_x.py`, `--prove`) never ran the
game-wide glyph check either: `boxes.py` only collects hits, and only run.py turned them into "no boxes on screen".
So the module's own checks passed, and only the full run.py caught the box.

**Rule.** A module's own box check judges by the drawn font's glyphs or by the text as core U.CharFix leaves it
(lesson 76), never by the text's shape (no `startswith`/`endswith`/`re.match` allowance). Every flow with
`box_cases` runs the game-wide glyph check in its own run: `boxes.segment(<key>, ...)` in its `__main__` (run.py's
jobs.py still does it per segment, so a full run reports the same).

**Check.** `python3 -m unittest tools.test_flow_boxes` (each flow with `box_cases`: a `boxes.segment` call in code,
no shape test inside `box_cases`; self-check cases: the loose allowance and a missing call fail).

## 97. Texts left English by oversight among the ones English on purpose (Flight Path Fitness, 2026-12-16)

**What went wrong.** The custom exercise form's five field labels ("Difficulty (beginner/...)") held lists of
machine keys from the addon's old typed form, so the words batch left them empty along with the slash-command
messages that must stay English. But the form now has dropdowns in Ukrainian under them: the labels were plain
texts to translate. The build only counted "untranslated 11", with no reason per row, so nobody saw which ones were
English on purpose and which were not. The owner found them in the game.

**Rule.** Every row the build leaves English has its reason, by hash, in the module's rules (`ENGLISH` in
`tools/fpf_rules.py`); an empty row with no reason is a gap to fill, not a count. When a list of keys in a label is
also shown as Ukrainian options, the label lists our words.

**Check.** `python3 -m unittest tools.test_fpf_text` (`test_english_only_with_a_reason`: the pinned addon's rows
minus our data and STAY must equal `ENGLISH`; a row with no reason and a stale entry both fail).

## 98. A frame's answer was secret, and our test of it threw (core key judge, 2026-12-16)

**What went wrong.** The player's saved data of UADD 1.6.1 held, twice: "KeyJudgeLook.lua:29: attempt to perform
boolean test on local 'yes' (a secret boolean value ...". The key judge asked another addon's frame
`pcall(Call, f, "IsVisible")` and then `return ok and yes and true or false`. The client answers some frame
questions with a secret value, not only texts (lesson 35), and any test of one throws: not only a compare, `#` or
`..`, but a plain boolean test (`if v`, `v and`, `not v`). The pcall guarded the call, not the test after it. The
same `ok and yes` stood in the core walker's questions (WalkFrames Visible, Forbidden, Protected) and in the
self-test, tooltip wait, walk job and button reads. U.Plain covered only strings, and the harness faked only
secret strings.

**Rule.** A value read from another addon's frame (IsVisible, IsShown, IsForbidden, IsProtected, GetOwner, GetUnit,
GetParent, a field) goes through `U.Yes(v)` (true only for a set value that is not secret) or `U.Secret(v)`
(`UADD/Core.lua`) before any test, compare or index; a text still through U.Plain. A secret answer takes the safe
side: not shown, forbidden, protected, no tab, not the same owner, a unit (no text kept), typing (no look). The
object type is left untested: no setter can make it secret, and F.Kind runs on every region of a walk (its test
cost the key judge 18k steps in the bench). Each test costs a call (lesson 84): the bench's key judge went
325k -> 348k steps run alone (its fake issecretvalue is Lua; the client's is a C call). Fix: `UADD/Core.lua` U.Secret, U.Yes; `UADD/KeyJudgeLook.lua` (Visible, Shown, OursFont, Tab,
OwnerIn, TipSame, TipUnit, Begin), `KeyJudge.lua` Typing, `WalkFrames.lua`, `Original.lua` Typing, `ButtonFont.lua`
Free, `uall_obj.lua` Pinned, `WalkJob.lua` Shows, `TipWait.lua` Tick, `Font.lua` ShowsCyr, `SelfTestSweep.lua`,
`SelfTestWalk.lua`.

**Check.** `python3 tools/harness/flow_keyjudge.py --prove`, step 13: H.SecretValue() (`tools/harness/wow_api2.lua`:
issecretvalue says yes; an index, compare, `..`, `#` or call on it throws; plain Lua cannot make a boolean test
throw, so it is truthy and a read that skips U.Yes takes it as "yes") as IsVisible, IsShown, IsForbidden,
IsProtected, the tab, the tooltip's unit and owner: each read gives the safe answer; a press over a window
whose IsVisible is secret looks past it with no fail and no error. Mutants `secret visible` (the owner's line as it
was), `secret owner`, `walker visible` each fail it. The popup helpers and the keyboard guard too (a guard that
throws is worse than none): `Popups.lua` and `SushiPopups.lua` ask `Up(d)` (a secret IsShown: not shown, its English
stays), `Guard.lua` Forbidden (secret: forbidden) and Unseen (secret: seen, the box keeps the keyboard). Checks:
`flow_popups.py` step 8 (a dialog shown while off, a secret IsShown, then on: English), mutant `secret`;
`flow_sushi_popup.py` step 1 (the core's count with a secret IsShown is 0), mutant `secret`; `flow_keyjudge.py`
step 13 (a typed-in box with no parent or size and a secret IsVisible keeps the keyboard), mutant `guard unseen`.
