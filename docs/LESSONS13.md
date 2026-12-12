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
