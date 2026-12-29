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

## 111. Line ranges kept for an old version of the addon (Leatrix Plus and Leatrix Maps, 2026-12-22)

**What went wrong.** `tools/lp_rules.py` leaves out parts of Leatrix_Plus.lua by line number (developer `/ltp`
commands, game-name tables, the tooltip body ClassicUA translates). Leatrix Plus went from 1.60.41 to 1.60.47 and
the file grew by about 5,600 lines, but the ranges stayed. Drift showed 810 "new" texts (developer text and game
names the ranges used to leave out), and 117 rows we had translated fell inside a stale range: a build would have
dropped them. Leatrix Maps had the same fault (124 coverage gaps). `test_lp_text` did compare PIN with the pin,
but its failure sat among the many others of a big update and nobody read it.

**Rule.** A rules file with line ranges is only true for its PIN. When the pinned addon moves, move every range
to the new file by its section (find each by its anchor text or function, never by adding a fixed shift), set PIN,
and before any build check that the translated rows that are gone are only texts the addon removed.

**Fix.** `tools/lp_rules.py` (all ranges, AREAS and BATCHES at 1.60.47, PIN 1.60.47, a range for the tooltip tag
words of other game languages, a range for the new built-in quest rules' NPC names and quest titles);
`tools/lm_rules.py` (1.60.45, done before).

**Check.** `python3 -m unittest tools.test_rules_pin`: every `tools/*_rules.py` with a PIN and line ranges is
found with its `_source.py` (FOLDER, TOC), and its PIN must be the pinned addon's version; the message says to
move the ranges. A rules file with ranges but no `_source.py` fails too, so none is left unchecked.

**Lesson 32 again, a new window whose labels get no font call (GearQuest Forever, 2026-12-22).** GearQuest 1.5 added
a Filter window (GearQuestFilterWindow). Its headings go through its own font calls, which the module already wraps
(Fonts.lua), but its small labels («Усі», «Лише», play-style names, side rows, button labels) keep the game font
object they were made on, with no Cyrillic on Forever: our Ukrainian from Locale.lua drew as boxes. The module
covered only the font calls it knew, not every label a new window makes. Rule: when an update adds a window, look at
each label's font, not only at the font calls; a label with none gets ours through the core while it shows Cyrillic,
its own back when it does not. Fix: `UADD_GearQuestForever/Filter.lua` (post-hooks on its window's build and refresh,
and Module.lua's on/held/off pass; Rows.lua's CyrOn and FontBack). Check: `flow_gq_window.py --prove` step "window
7b" (mutants `filterfont`, `filterrefresh`).

## 112. The test suite held 7-10 GB (2026-12-22)

**What went wrong.** A push ran 14 to 26 test processes at once and filled the PC's memory; two sessions pushing
together stopped WSL. Three causes. A closure in `tools/harness/encoding.py` held its Lua state in a loop Python's
collector does not see in time, so every game a job ever made stayed (43 games, 2.6 GB). Flows and benches built the
next game while the last was still in a variable. The Lua reader behind the coverage check kept a tuple per token and
a set per line (up to 690 MB for one addon). Each pool also had its own limit, so pools in pools multiplied.

**Rule.** A job holds one game at a time and lets it go before the next. A function given to Lua never holds the
state. A limit on processes is one budget for the whole PC, and a limit alone is no fix: with 3 workers the old code
still held 6 GB and took twice as long. Look for what holds the memory first.

**Fix.** `tools/harness/encoding.py`, `loader.py` (`sweep`, TOC fields and big files not kept, Lua's collector starts
earlier), `tocfields.py`, `flow.py`, `flow_routes.py`, `flow_questie_lang.py`, the `test_load_bench*.py` mutant loops,
`tools/scan_toks.py` (flat arrays), `tools/slots.py` (the budget). `docs/TEST-MEMORY.md`.

**Check.** `python3 -m unittest tools.test_harness_memory tools.test_slots`: with Python's collector off a game goes
with its `Client`, a looped one goes at the next, and pools in pools never pass the budget or block each other.

## 113. A guard on sent text that judged by words (Wuber, 2026-12-24)

**What went wrong.** Wuber writes to other players: whispers, group lines, addon messages, a share macro. Our guard
turned our Ukrainian back to English before a send. First it missed lines: Wuber had cut them at 200 bytes or put
"Me: " in front, or had kept a month's name of ours from before the module went off. Then it was made to look for our
words in the text, and a player named «Тінь» was posted as "Shadow", and a crew line with such a name was not posted.

**Rule.** Judge a value by where it comes from (the field, the template's slot), never by its words: a name or typed
text may equal a word of ours. Turn what the addon kept in our words by field, build the line in English, send it as it
is. Turn before the addon cuts or joins it. The guards all go in before our first word, or the module stays English;
they stay until `/reload`, since kept texts outlive off. Never drop a message the addon would send.

**Fix.** `UADD_Wuber/Sends.lua` (the guards), `Slots.lua` (which slots hold a player's name), `Fields.lua`.

**Check.** `python3 tools/harness/flow_wub.py --prove`: the step "names" sends the same data with and without the
module (on, held, off, after 5 errors; names equal to our words): each line must be the same byte for byte. A new
module whose addon sends text gets the same comparison.

## 114. Another addon's font on our own font objects (core, 2026-12-27)

**What went wrong.** An addon that puts one font on all of the game's text loops over `GetFonts()` and calls `SetFont`
on each object, ours too. Texts follow an object live, so with a Latin file all our Ukrainian turned into boxes in every
module, with no call on any text. We made our objects once and used them again unread. The box guard mended only short
one-line texts, each by hand, over about 10 seconds; texts of two lines, over 200 bytes or under 3 Cyrillic letters
stayed boxes. EllesmereUI's "all game text" font does the same. The harness gave a text a copy of its object's font, so no
check saw it. A text of ours on the addon's own Cyrillic font got no font of ours, so a sweep in a fight left it in boxes
till the fight's end. And the chat: such an addon sets its font on the chat windows, where a printed line stays as it is.

**Rule.** What `CreateFont` makes is shared: anybody may change it. Our object is made by `U.KeepFont` (a post-hook puts
our file back in the same call, once per call of theirs) and used again only after `U.KeptFont`. When their side wins,
our texts go English. A text on the addon's own Cyrillic object can lose it: the modules draw again (`U.TellAgain`),
rarer each time. A fix never rests on a hook only the client can prove: `U.FontTick` reads every object of ours once a
second and puts our file back, in a fight too. Compare a font with what it read back when ours went on, size within a
hair, not with what we asked for: else a client that writes it another way is set again every second.
A module that leaves a text's font on because it draws Cyrillic asks `U.OwnCyr(fs)`, not `U.IsCyrFont`: that notes the
text, and `U.OwnFonts` (the same tick, and the frame after a sweep) lends it our font once its own has no
Cyrillic. Its own goes back within a second after off. A secure frame's text waits for the fight's end. Hidden texts
count too, or a window opens with boxes; thousands of texts are done a few a frame, the shown ones first. A file or size
set by hand over an object: the object tells nothing of that text, and a font file we do not know is not a font that
draws: ours goes on in the same call (`UADD/Hooks.lua`), also on a text noted by `U.OwnCyr`. Work
spread over frames reads the font anew each frame: one kept from its start dropped texts for good when the font
changed meanwhile.
An addon may change only its OWN font object: a hook on that object (`OwnFont.lua` `OnObj`) gives its shown texts our font
in the same call, up to 500, as a look once a second is too late: on screen a box is worse than a slow frame. Then the
hidden ones, up to 300 beside them: the addon may close and reopen their window in that click. A window
opened while its texts still wait comes first. A noted text that is empty or English when its font goes Latin is
answered at its next text, by a hook on that one text only; a text UADD itself sets waits a frame, for its module writes
the text first and saves the font after: ours in between, and at off that module gave nothing back (Dialogue UI). What we keep of an addon's font is its newest: each later
size, outline or file it sets renews the record, and ours follows its size. "Ours by hand" is a mark of our own
`SetFont`, never a guess from the path: Arial Narrow is ours and the addon's choice too. A module that knows more Cyrillic files than the core (`U.OwnCyr` false)
watches the font object itself (`UADD_DialogueUI/Fonts.lua` `Follow`; `flow_dialogueui.py --prove`, cut `unknown`).
It knows them by the letters read from the file, never by "_cyr" in the name: the client's MORPHEUS_CYR.TTF is not measured, so ours
goes over it (cut `unmeasured`). A step that puts a font on by name runs with `boxes.segment` too: alone, this flow passed with
20 boxes that only `run.py` counted. The client's FRIZQT__.TTF draws Cyrillic only as a game
family's member, and a family is known by the game's own name of the object, never by the file (`Glue.lua` `Family`).
Words that go in through an addon's own table land on texts the core never saw: that module puts our file on the addon's
objects itself (`UADD_WhatTheWhisper/Fonts.lua`). A file set by hand is answered by hand: an object for each size used up
the 64 of all UADD with a slider, and new texts stayed English. A module's font hook that reads "Cyrillic now" as
the addon's own choice asks `UADD.FontOurs(fs)` first, else it drops its record and off leaves our font on English text.
And the other way: a record of the old font says nothing of the font on now. The addon picks a font with our letters, our
redraw gives it back, the record stays: taken for ours, it was not noted, and the next Latin pick drew boxes. So a record
counts only while ours is on: `U.FontStale(fs)` first (the walker, `U.CyrFix`, `U.CyrUnfix`, AceFont). While the key is held
ours stays on, so its record stays too, also of a font with our letters, or off leaves ours there (step 37, cuts `held*`).
A chat line is judged before it is printed (`U.ChatDraws`): only a font that surely has no Cyrillic turns the line to
English (UADD's own to Latin letters, `U.ChatLatin`); one we cannot judge counts as drawing. Never touch lines others
print. An addon that prints our words from its own table needs its printed keys in English then, at the source; what it
SENDS to other players never depends on this player's font, so a key used both ways turns only in the print call.
An addon's own print: `ns.chatKeys` + `U.ChatTable`. A title it saves or sends: English at the source.

**Fix.** `UADD/FontObject.lua` ("Our objects keep our file"), `OwnFont.lua` (`U.OwnCyr`, `U.OwnFonts`), `OwnFontNew.lua`,
`FontReadBack.lua` (`U.FontHand`), `Font.lua`, `ButtonFont.lua`, `CharFix.lua`, `Guard.lua` (once a second). Chat: `Print.lua`, `Lines.lua`,
`UADD_Questie/ChatWords.lua` with `ChatKeys.lua` (`tools/extract_questie_chat.py`). Harness: `wow_fontlive.lua`.

**Check.** `python3 tools/harness/flow_font_sweep.py --prove` (step 9: the hook dead; 14-22: `U.OwnCyr`; 23-27, 30,
31: by hand; 28, 29: an addon's own object; 32-34: what it does after; 35, 36: a stale record), `python3 tools/harness/flow_wtw_fonts.py --prove`,
`python3 tools/harness/flow_font_chat.py --prove`, `python3 -m unittest tools.test_questie_chat` (a new printing key).
Only the client shows: that a hook on a font object runs for another addon's call (if not: boxes for up to a second).

**Lesson 76 again (Mastercraft, 2026-12-22).** Mastercraft's tooltip lines put our Cyrillic font on, then set our
Ukrainian, but never ran CharFix: a " · " from Mastercraft, or a ʼ in a ClassicUA or UALL Forever name, drew as a box.
Rule: every tooltip line of ours goes through the core's `U.TipFix` once our font is on, before `SetText`, and is read
again in the file drawn; a letter still missing keeps the whole line English. The module keeps the text really shown
(`said`), so the hold key, off and `Back` match it. Held, the English stays in our font, so it goes through
`ns.TipChar` too (`TooltipHold.lua` `HeldText`, kept as that line's English); a letter our file lacks there gets the
line's own font back, forced. Fix: `UADD_Mastercraft/TipChar.lua` `ns.TipChar`, from `Tooltip.lua` `Put` and
`TooltipHold.lua` `Want`. Check: `python3 tools/harness/flow_mc_shot1221.py --prove` steps "dot: …", mutants `dot`,
`dotheld`, `dotrefill`.

**Lesson 1 again, the game's own words parked as "old gaps" (Questie, 2026-12-27).** The owner saw English on
Questie's Journey window: "Overview", "World", "Show Map", "Rewards", a faction in a reward line, a quest's goal, the
hint's "Got It". Questie takes these from the game (OVERVIEW, SHOW_MAP, the client's own quest and faction text), not
from its locale table. `scan_addon.py` had seen 55 of them, but `--seed` had put them in `tools/coverage_todo`, which
the gate only counts in a note. Names built at run time (`GetText("FACTION_STANDING_LABEL" .. n)`) and
`HelpTip.ButtonStyle.GotIt` were not seen at all, and in the harness the globals were nil, so the flow drew nothing.
Rule: a game word an addon draws is never parked: translate it on the addon's frames (the global stays as it is), STAY
it, or ALLOW it with a reason. A game frame lent to the addon (HelpTip) gets our word only while it shows the addon's
hint, and its own word, font and size back after. A line with a faction or quest no source knows stays English whole.
The harness defines each global the addon draws, with the client's English. Fix: `UADD_Questie/GameWords.lua`,
`GameSpots.lua`, `GameNames.lua`, `GameHints.lua`, `GameMenus.lua`; `UADD.UALL.QuestGoal` (`UADD/cua_api.lua`). Check:
`tools/coverage_globals.py` (in `check_repo.py`; other modules' old counts may only go down),
`python3 -m unittest tools.test_coverage_globals`, `python3 tools/harness/flow_questie_gamewords.py --prove`.
The first `land.py` then failed on a box: the text of Questie's own yes/no questions had our words and the game's font
(docs/OPEN-BOXES.md). The flow had passed alone, since only the full run counts boxes: a new flow calls
`boxes.segment` in its `__main__` (lesson 96). A text Questie asks for but never lists (`l10n("...")` with no key in its
table) was skipped as "unknown": `Locale.lua` gives it an entry. Check: mutants `asktext`, `unlisted`.

**Lesson 6 again, hints glued from two of our own texts (Glowing Bars, 2026-12-27).** A hint and the Help bullets
stayed English though both halves had Ukrainian: the addon glues them with `..`, and the glued line has no key. An
audit's page list did not show it: a page it names was not always drawn. Rule: list each `getText(..) ..` in the
pinned addon and feed the real glued lines to the module. Fix: `UADD_GlowingBars/Glued.lua`. Check:
`python3 tools/harness/flow_gb_real.py`.

**Lesson 2 again, a card made in a fight (OneForAll, 2026-12-27).** A buff card first made in combat kept its long
English title: our walk over frames waits for the fight to end, and the title was judged too wide before the addon hid
the snooze button beside it. Rule: a frame an addon makes on first need is hooked at birth (`U.OnNewFontString`), not
by the walk; names it may show are asked for at PLAYER_REGEN_DISABLED; a width beside a button is judged only after
the addon has shown or hidden that button. Fix: `UADD_OneForAll/Born.lua`, `CardWait.lua` (`T.Zz`), `Cards.lua`. Check:
`python3 tools/harness/flow_ofa.py --prove`, mutants `cardborn`, `cardwarm`, `zzpend`, `zzask`.

**Lesson 58 again, a pin refresh changes what the full suite sees (release 1.6.3, 2026-12-27).** The pins were
refreshed and the push failed 12 checks: a version number written into a test, a fixed count of UALL Forever's names,
three Dungeon Journal texts whose NPC now had a name. Rule: a test reads the addon's version from its TOC and counts
from the data, never from a number typed in. After `pin_addons.py` run `python3 -m unittest tools.test_harness`
before the first `land.py`: its precheck does not run it (test_dj_prose it does, since 2026-12-28). Check: `flow_ph_chat.lua` (`PV`),
`flow_live.lua` (`F.byVariant`), `flow_routes.py`.

**Lesson 56 again, a card's own tooltip repeats its name (OneForAll, 2026-12-28).** A buff card's title was ours, but
the tooltip it opens starts with the buff's name alone, and the tooltip gate asks only our words, which hold no game
names: it stayed English and saved no reason. The missed row named the card's title, so the first look went to the
wrong place: a row keeps the path of its FIRST sighting (`UADD/Missed.lua`), only its count and dates move on. Rule: a
frame whose title is a game name is checked together with the tooltip it opens; that line is known by the tooltip's
owner, never let in as a bare name. A wait that ends in English says why (`U.Lost`: `tries`, `zz`). Fix:
`UADD_OneForAll/CardWait.lua` (`T.Tip`, `T.IsTip`), `Chat.lua`. Check: `python3 tools/harness/flow_ofa.py --prove`,
mutants `cardtip`, `cardtipowner`, `cardtipmemo`, `cardtipwait`, `cardlost`. The owner question ran on
every tooltip line and broke the budget (lesson 84), so it starts with the first card (`W.Index` in `Cards.lua`).

**Lesson 71 again, a line made while held, inside another one (Wuber, 2026-12-28).** A line filled while the
original-text key was held is turned to Ukrainian at release by its template and values. A value that was itself such a
line (a price in a longer line) was looked up only as a finished text, so it stayed English for good. Rule: at release
a value is asked the same way as the whole line, with a depth limit. Fix: `UADD_Wuber/Back.lua` (`ns.Ukrainian`).
Check: `python3 tools/harness/flow_wub.py --prove`, mutant "a filled value in a line made on hold".

**Lesson 101 again, the addon brings its own Ukrainian (GearQuest Forever 1.6.0, 2026-12-29).** GearQuest's list now has
«Українська» itself, and a pick of it loads that addon's own Ukrainian from its Languages addon. Our module added no
second row and gave way, as it should, but the flow still expected our words there and blocked the landing. Rule: with
its Languages addon on and ukUA picked, its Ukrainian is shown whole and ours steps back; our font stays on the list's
Cyrillic rows; without that addon, ours is used. The box check is quiet in games without our module: there the row in a
Latin font is the addon's own box. Check: `python3 tools/harness/flow_gq.py` steps L1-L3.

## 115. The addon wrote over its own tooltip line (OneForAll, 2026-12-29)

"Gear Score: 601" and "Affliction (40/11/0)" in other players' tooltips stayed English (226 times). A reader and the
gate were missing (lessons 6, 12), and the "fixed by" commit had changed only data: a row is fixed by a reader that
takes it, shown by a flow that feeds it. But a reader alone would have held only for a moment: when the player's gear
comes, OneForAll writes the same lines again by `SetText` on the line's own font string (`GameTooltipTextLeft<i>`), and
no hook of ours sees that (`U.TipLines` sees the tooltip's `AddLine`, `AddDoubleLine`, `SetText`).
Rule: look in the addon's code for `"TextLeft"`; a line it writes over is watched on that font string from the moment it
is ours, before the addon's own `Show()`. The hook leaves at once on any other text, and wants the addon's own mark on
the line and its file in the stack. Cleared: our text off first, then the font back. The flow runs the pinned code
itself for both ways. Fix: `UADD_OneForAll/PlayerTip.lua`. Check: `python3 tools/harness/flow_ofa.py --prove`, step 32,
mutants `ptip...` (`ptipwatch`: the second way).
