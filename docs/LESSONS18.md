# Lessons, part 18

## 110. Half-Ukrainian lines from slots, and a tooltip gate that let no bare name in (Mastercraft, 2026-12-21)

**What went wrong.** The owner's `/uadd audit mc` of 2026-12-21 showed four kinds of lines, all from slots or gates
that looked fine one by one:

- Half lines. The cooldown line "<cooldown> ... <character>" had the cooldown's slot marked free (FREE in
  `tools/mc_rules.py`), so an item's English name sat in a Ukrainian sentence («... готово на ...» with the item in
  English). The trade board's crafter line is one English template: Mastercraft fills its slot with a player in one
  place (OrderTracker) and with a profession in another (TradeWatch), so «Майстер: <profession in English>». A value
  slot took "37m" or "2h 5m" (English time units) as a number, so «37m тому».
- The tag after your own character's name (the name in its class colour, two spaces, a tag in capitals in another
  colour) was one glued text; we had the tag's Ukrainian, but no split knew the shape, so it stayed English.
- Item and spell names alone on tooltips of Mastercraft's window (its gold rows, an alt's bags, the spells of a
  shared cooldown) stayed English while the same names were Ukrainian elsewhere. The tooltip hook's cheap test
  (`Could`/Maybe, lesson 12) asks only our words, and our words never hold game names (lesson 9), so the line never
  reached a name route.

**Rule.**

- A slot that holds a game name is a name slot (`n`/NAME), never free: the source's word or the whole line English.
- A free slot that one template fills with a player in one place and with a profession (or any other text of ours or
  the game's) in another says no to that other kind: the whole line stays English (`ns.Where.Prof` for professions).
- A value slot that can hold English time units is a value only when our time words take all of it; else the whole
  line stays English. "Minutes alone" with no template of ours stays English on purpose.
- A glued shape (name, gap, tag) gets its own split: the name kept as it is, the tag only when it is all ours.
- A tooltip hook's cheap gate that asks only our words also lets through a line that may be a game name, but only
  where the tooltip is surely the addon's (its owner is a frame inside the addon's window), only for 2+ words (one
  word may be a player's name, lesson 13), and asks the item route, then the spell route (ClassicUA first,
  lesson 25), never the NPC route. A name no source knows stays English.

**Fix.** `tools/mc_rules.py` (the cooldown line's slot NAME) and `UADD_Mastercraft/data/text12.lua` (rebuilt);
`UADD_Mastercraft/Words.lua` (the profession check in Slot; `Units` in `WordsUtil.lua`); `UADD_Mastercraft/Glue.lua`
(`Tag`); `UADD_Mastercraft/TipLone.lua` (new: `Owned`, the owner's parents up to the addon's window, kept per owner,
weak; `ns.TipLone`), asked from `Tooltip.lua` `Redo`.

**Check.** `python3 tools/harness/flow_mc_shot1221.py --prove` (run by `flow_mastercraft.py`): steps you, ready,
free, ago, tip (an item and a spell name on a tooltip owned by a button inside the window take the source's word;
one word, a name only the NPC route knows, a name no source knows, and the same name on a UIParent tooltip stay as
they are); mutants `tag`, `tag-phrase`, `prof`, `units`, `tip`, `tip-owner`, `tip-word`, each must fail its step.

**Lesson 53 again (OneForAll, 2026-12-22).** The walker keeps each label's last English and answer. A buff card
reused while the hold key was down, then hidden with no buff, was redrawn at the release; its "nil" (no buff now)
was kept for that English, so the card shown again with that buff stayed English all session. Rule: an answer that
reads the state now ("no buff on this card") is false (asked again), never nil (kept). Fix: `UADD_OneForAll/Cards.lua`
Card, BuffTitle, BuffSub. Check: `flow_ofa.py` step 24, mutant `cardhidden`.
