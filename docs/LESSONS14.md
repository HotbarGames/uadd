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
