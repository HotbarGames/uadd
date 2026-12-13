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
