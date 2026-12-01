# Lessons, part 6

Lessons 49 and up. The rules for this list and "Before a new addon" are in `docs/LESSONS.md`.

## 49. A library refused our HookScript on its tooltip, and a pcall could not stop the report

**What went wrong.** In the owner's game (2026-11-28) BugSack caught an error each time a RareScanner pin on the
map was hovered: LibQTip refuses HookScript on its tooltips. RareScanner draws them with its own copy of LibQTip.
UADD_RareScanner hooked the library's Acquire and, in that post-hook, called HookScript("OnShow") on the tooltip,
to put our font on its texts. LibQTip's own HookScript does not throw: it calls the error handler itself and
returns. So the pcall around it caught nothing, and the report came out of RareScanner's call, on every pin. Core
BoxGuard had the same path: it hooks OnShow on up to 20 parents of a hidden text of ours, and a pin's cell has the
tooltip among them.

**Rule.**

- Never HookScript (or SetScript) a frame that a library owns and lends out (LibQTip tooltips, pooled rows). Hook
  the library's own call instead (Acquire), and look at the frame on the next frame, when the addon has filled and
  shown it, only while it is lent under the key it was last acquired with, read when the timer fires (a pooled
  frame may be released and lent again under another key in the same frame). Not shown yet: try again, up to 3
  times, 0.1 s apart. Mark it pending only once C_Timer.After took the timer, so a failed one never blocks that
  pooled frame (UADD_RareScanner/Fonts.lua `TipNow`, `Queue`). The texts' own SetText and SetFont hooks see later
  changes; F.Scan (at login and on each Sync) looks at the shown ones. There is no periodic scan.
- Any OnShow hook on a frame we did not make goes through U.HookScript (UADD/Widgets.lua). It hooks only when
  U.HookRefused says the frame's HookScript is the game's: not one set on the frame itself (a wrapper), not a
  library's own (any LibStub library with a `tipPrototype` whose HookScript is the frame's). A frame refused
  stays unhooked and is never tried again.
- A post-hook on another addon's function runs its whole body under U.SafeCall: nothing of ours may throw or
  report out of it into the addon's call (lessons 19, 35).

**Check.** `python3 tools/harness/flow_rarescanner.py --prove`, step 9 (`tools/harness/flow_rarescanner_qtip.py`).
On the installed RareScanner's own LibQTip (read only), a pin hovered as RareScanner does it: no error, next frame
ours in our font with its record; hidden a while, released and hovered again: no error; our part throws: the pin
still drawn. With more lines each (new cells): lent again under another key in the same frame, shown 0.05 s late,
hovered after our timer threw: every line ours in our font. Mutants `addroot` (HookScript on the tooltip), `look`,
`guard` (no U.SafeCall), `sleep` (BoxGuard's plain pcall), `key` (the key the timer saw), `retry` and `pending`
(pending before After) each fail their step. Core Walk.lua still hooks module roots by a plain pcall: no root is a
library's frame today; a new root that is one goes through U.HookScript.

**Lesson 40 again, in Dungeon Journal (2026-11-28).** The PvP pages added battleground names to the name
collector's sources with no version change. The saved copy kept its signature, `N.Start` collected only the
kinds that were missing, and the cards stayed English in the game. Every flow started with no saved copy, so
none saw it. Rule: a saved name cache answers only the names it was asked. Save, per kind, a mark of its
sources (count + hash of id and English) and collect a kind again when the mark differs; a signature bump is
not enough, since sources can grow without one. Check: `tools/harness/flow_dj_stale.py --prove` (an older
build, by a cut, saves; this build runs on that save; mutants `marks`, `stamp`: a mark that differs each login,
`empty`: a kind with no sources must keep its saved names).

**Lesson 1 again, in Dungeon Journal's PvP pages (2026-11-29).** The owner's shots of build 81a2f19 (in the
game, file by file) showed the Honor & Ranks card's season, rank title and Rank Points line, a battleground
page's faction, its standing bar, the standing heads of its reward rows and the quartermaster line in English.
None goes through FDJ.L: the journal builds them from the game (GetText of the rank and standing keys,
C_MajorFactions, EXPANSION_SEASON_NAME, PVP_RANK_CURRENT_PROGRESS) or from its own data (the faction name), and
refreshes the card on its own events. The quartermaster line stayed English since its NPC and places were never
asked of the collector. Rule: a text the journal takes from the game is ours only while it equals the English the
journal builds now from the same globals and calls (`READ` in `UADD_DungeonJournal/PvPGame.lua`), hooked on its
own frame (SetText, so a refresh is caught), only while the page is open (lesson 48), in a Cyrillic font or not
at all (lesson 45). No global is written; a global already Cyrillic is left. The faction and the rank title are
game names (lesson 9): asked of the collector (`PvPData.lua` feeds factions, rank titles, vendors' places and the
NPCs), the title also of the Text route; one unknown keeps the whole line English. Standings use the glossary's
`rep.*` (ClassicUA's), she-forms when the player is female. Check: `python3 tools/harness/flow_dj_pvp.py
--prove`, steps 20-24 (`flow_dj_pvp_rank.py` with `.lua`: made-up titles and globals); mutants `season`,
`ranktitle`, `points`, `titlehalf`, `held`, `faction`, `bar`, `heads`, `lines`, `feminine`, `factions`, `places`,
`npcs`, `guard`. Not covered: the Fonts.Fix line in `Put` (the walker fixes the font anyway, so no mutant fails).

**Lesson 37 again, a wrap left on a table the addon swapped (OneForAll, 2026-11-28).** We wrap OneForAll's
`UI.SmallCaps` (through it our page headers drew boxes). The harness swapped the `UI` table while
the module was on. Off looked only at the current table, so our wrap stayed on the old one. When that table came
back, install took our own function as the addon's, and it called itself until a stack overflow (game-breaking;
caught before release). With another addon's wrapper over ours, a wrong "original" loops by tail calls: no
overflow, a freeze. Rule: each wrap of ours remembers the function right under it; off puts exactly that back on
every table where ours is on top, and leaves a later wrapper alone; install never saves a function of ours as
the original. Check: `tools/harness/flow_ofa.py --prove`, step 17 (`capsOrder` in `flow_ofa_pets.lua`; the
stand-in foreign wrapper throws after 20 passes, so a loop fails fast), mutants `capstable`, `capsloop`,
`capsback`, `capsoff`, `capsletgo`, `capsbase`; chaos `capsShake` (300 random calls, off, on, hold, a foreign
wrapper set and let go).

**Lesson 9 again, a route word in another sense (Dungeon Journal's rank titles, 2026-11-29).** The rank card asks
a title of the collector and then of the UI-text route. UALL Forever 1.0.20 has every title in its UI words, but
not all in the rank sense: "General" is the settings tab's «Загальне», "Grunt" is «Воїн», and four sergeant ranks
are one «Старший сержант». The Horde's rank 13 would have read «Ранг 13 — Загальне». UALL Forever's faction names
are not reachable at all: no hook looks them up by the English name, so the factions stay English with UALL Forever
alone. Rule: before a route's answer goes into a slot, read the source's word for every name that slot can hold
(here all 28 titles). A word in another sense, or one word for several names, gets no Ukrainian: the name goes on a
no-word list (`NO_WORD` in `UADD_DungeonJournal/PvPGame.lua`), and its line stays whole English. Never reach a
source's private table by a back door. Check: `python3 tools/harness/flow_dj_pvp.py --prove`, step 20 (the Text
route gives «Загальне» for "General": the rank line whole English); mutant `noword`.

## 50. The same data drawn again in another form stayed English

**What went wrong.** In the owner's game (build 81a2f19, OneForAll 6.3.0, 2026-11-29) the Rare Tames page of
OneForAll's Hunter Pets showed our row, but its tooltip and many lines stayed English. OneForAll draws each
rare's data more than once. The row is "<name>  <family>, level <n>, speed <x>". The tooltip is "<family>, level
<n>, attack speed <x>". A "why" sentence ends "...; teaches Claw 4 and Dash 2." We read only the row. Each other
form had its own gap:

- The tooltip's stat line had no reader. Core's tooltip gate (W.Maybe) also let none of its lines through: a line
  with a number has no whole-line key, since the number is in the hash.
- A teach sentence's key held the ability's name inside it ("...; teaches Claw %s."). The ability is a game
  name, so that key could never be ours. It sat in UNFIT on purpose.
- Rak'Shiri stayed English: its data spells it with a capital S, ClassicUA and UALL Forever with a small one.
- Seven families had no UALL Forever word alone, so every row of theirs stayed English.
- The row's name box (300 wide) wraps, and «рівень», «швидкість» made a second line.

**Rule.**

- Find every place the addon draws one piece of data: its rows, tooltips, search labels, chat. Each form gets a
  reader of its own, and a flow with a real line of that form.
- A tooltip line goes through W.Maybe: a form whose line has a number must be known by W.Headed (by its data:
  a family before ", level ", a name of its data, a teach sentence, a numbered sentence by its LNum key).
- A sentence with a game name and a number inside: make the key with a slot for each (`n` the name, `v` the
  number; `tools/ofa_source.py` `teach_key`, `UADD_OneForAll/Rares.lua` `Teach`). The name goes through its route;
  one unknown keeps the whole line English.
- A name its data spells in another letter case than the sources: ask the sources' case too (`W.Beast`).
- A family the routes lack gets our word (the one UALL Forever uses after «Улюбленець»). In a wrapping box,
  measure the whole line at run time (Fit.lua): ours on one line, else no wider than the English, else English.
  Short words where the row is tight («рів.», «шв.»); the tooltip keeps the full ones.

**Check.** `python3 tools/harness/flow_ofa.py --prove`, step 19 (`tools/harness/flow_ofa_rares.lua`): the tooltip's
single, range, elite and decimal lines; teach sentences with one and two abilities, one unknown, and one real
sentence of its data; Rak'Wobble in the row, alone and in a Where to tame row; a row too wide for its box. Every
one also from other code, held and off. Mutants `tametip`, `teach`, `beastname`, `teachgate`, `numgate`, `famgate`,
`beastgate`, `beastset`, `npccase`, `wherebeast`, `short`, `famword`, `tamefit`. `tools/test_ofa_text.py`:
`test_teach_key` and `RareRowWidth`: every real rare row in PIL's Cyrillic Friz Quadrata at 12 is at most 280
(the owner saw a wrap near 286); with the old words 4 rows are over 300.

## 51. A joining mark our font file lacks drew a box

**What went wrong.** In the owner's game (2026-11-29) Dungeon Journal's PvP page showed boxes between the levels of
an Arathi Basin reward: the journal joins them with a middle dot (·), and UADD's file FRIZQT___CYR.TTF has no such
letter. A new glyph rule in the harness then found more of the same kind: a · in OpenMap's pin tooltip and editor
titles, a • on ForeverXP Bar's tooltip, a · in OneForAll's quest, profession and Favor lines. It also found Dungeon
Journal's language menu (한국어, 简体中文, Français) and the journal's saved German drawn in our file while the key
was held. Our checks looked only at Cyrillic and Latin letters, so a mark between them passed.

**Rule.**

- An addon may join a line's parts with a mark (· • ×) its own font has and ours lacks. While our file draws
  that text (our Ukrainian, or the English while the key is held), swap the mark through the core helper
  U.Glue (`UADD/Glue.lua`; Dungeon Journal, OpenMap, ForeverXP Bar and core Walk use it). When the addon's font
  goes back, give back its exact text.
- Our own Ukrainian joins with « — » or a comma, never with such a mark.
- Never put into our file a text it cannot draw (Korean, Chinese, accented letters). Held: show the English,
  not the addon's saved other language.
- A · in a player's own note is swapped too while our file draws it: no box beats lesson 13 here.

**Check.** `tools/harness/boxes.lua` fails on any character outside `tools/font_chars.py` in a text UADD drew in
our file (`tools/harness/boxes_by.lua` skips texts another addon put our file on); `tools/test_boxes_by.py`.
Flows: `flow_dj_pvp_dots`, `flow_openmap_dots` (from `flow_dj_module.py`), `flow_ofa` step 12 and its gather
step 15, the ForeverXP Bar glue proof, each with mutants that fail without the swap. WhatTheWhisper's export
title (drawn in its own font, which has the dot): ours joins with « — »; `flow_wtw_lines.py` step titlefont reads
the font back (mutants lnjoin, lnfont).

## 52. A slot the addon fills with a name it made itself mixed the languages

**What went wrong.** In the owner's game (2026-11-29) Pawn and GearQuest Forever showed tooltip lines with our
Ukrainian around an English spec name («... (Fury): ...»). The slot was marked free, as if it held a player's
name, but the addon fills it from its own list of specs and scales.

**Rule.**

- A slot the addon fills with a name from its own set (a spec, a built-in scale) is not free: tell it by source.
- Ask the sources (UADD.UALL.Text) for each name of the set. A name with no source word keeps the whole line
  English. A source word in another sense (Frost as the spell «Іній») goes in NO_WORD.
- A scale the player named stays as typed (lesson 13).

**Check.** `python3 tools/harness/flow_gq_specs.py` and `flow_pawn_scales.py`, with their mutants; the slot sort
`p` in `tools/gq_rules.py`.

## 53. A tooltip filled again and again cost a frame each time

**What went wrong.** In the owner's game (2026-11-29) the FPS dropped while a ring in the bags was hovered. The
game fills that tooltip and the two compare tooltips again about 5 times a second. Each tooltip hook asked its
words for every line each time (Mastercraft's Maybe: a full Index:Match), and with `/uadd missed on` it also walked
the stack (debugstack) for every English line. In the harness, seven modules cost 5.4 ms per fill (8.6 ms with
missed on: 212 stack walks); the same lines, the same answers, every time.

**Rule.**

- A hook that runs on every fill of a game tooltip keeps an answer that depends only on the text and our words:
  Mastercraft's Maybe (`Could` in its Tooltip.lua) and U.TipLines with `memo = <its words table>` (U.TextMemo).
  Only for a Maybe that reads nothing else: one that looks at the tooltip's owner or line count (DCI, LootTriage)
  gets no `memo`.
- What is kept is bounded (2000 texts, then the whole table goes), never a text over 512 bytes, a non-string
  or a secret text (U.Plain). The words table's Forget and a new W.Index() empty it.
- With missed on, the stack's answer for a text is kept too (U.SourceMemo) and asked again every 64th time, so
  a text another addon showed first still gets noted. A kept "ours" still calls U.Missed each time: `n` in the
  saved data counts as before. The stack walk before a write of ours is never kept (the source decides).
- A "wait" answer (a game name not ready yet) is still not kept (lesson 22).

**Check.** `python3 -m unittest tools.test_tip_memo`: on the Mastercraft and OneForAll stand-ins, a fill the
same as the last asks the words nothing and walks the stack no more with missed on than off; our line is
Ukrainian on each fill; missed notes Mastercraft's line once per fill and never the game's; Forget empties; a
secret text is never kept; the bound holds. Its mutants cut each kept answer out and must fail.

**Lesson 53 again, every module (2026-11-30).** The check above saw two modules; a new one could leave out
`memo` unseen. Now every U.TipLines call and every line-by-line tooltip hook keeps its answers, or is in
EXEMPT with its reason (DCI and LootTriage: their Maybe reads the owner or the line count; with `memo` their
flows fail). Check: `python3 -m unittest tools.test_tip_memo_all` (static, all `UADD_*` files). The whole
hover (all modules, cold and warm, missed off and on) has a VM-step bound in `tools/test_tip_switch.py`
(TOTAL); its mutant cuts the kept answers out and goes over it.

## 54. A font family drew Cyrillic in its Cyrillic member: our own file, and still boxes

**What went wrong.** After lesson 51 the owner still saw boxes (2026-11-29) between the levels on the Dungeon
Journal's PvP reputation rows. Those rows use the journal's font family. For a line with Ukrainian letters the
family draws it in its Cyrillic member, which is our file, and GetFont names that file. Fonts.lua saw "already
a Cyrillic font, nothing to do" and returned before U.Glue.Watch, so the "·" stayed and showed as a box.

**Rule.**

- Wherever the file a line is drawn in is a Cyrillic file we know (`U.IsCyrFont`), whoever put it on (we, the
  addon, a font family), its joining marks go through `U.Glue.Watch`.
- A branch "the font is already Cyrillic, nothing to do" is never an exit from the glue: watch first, then
  return.

**Check.** `python3 tools/harness/flow_dj_pvp_member.py --prove`: a row drawn by a family whose Cyrillic member
is our file shows no mark our file lacks; the mutant `member` (no Watch in that branch) must fail.

## 55. A source word in another sense kept a spec line English; a set label lost its spec

**What went wrong.** In Pawn and GearQuest Forever (2026-11-29) "Frost" stayed English: the first source has
it only as the spell («Іній»), so the route was in NO_WORD, while UALL Forever has the right spec word. And a
set + spec label, "Battle Mage (Frost)", was refused whole for its brackets.

**Rule.**

- A word whose first source has it in another sense, where a later source has the right sense, goes in SENSE
  with a glossary word from that later source (note the source and version). NO_WORD only when no source has it.
- A label "<set> (<spec>)" is Ukrainian only when both parts have a word; else the whole label stays English.

**Check.** `flow_gq_specs.py` steps 10-11 (`flow_gq_sets.py`) and `flow_pawn_scales.py` step 6, with the
mutants `sense`, `set`, `setroute`, `keep` and `setneed`: each must fail.

## 56. An item name drawn alone in a row stayed English while the game's tooltip showed it Ukrainian

**What went wrong.** The owner saw (2026-11-30) English item names in OneForAll's Gear Planner rows and in the
Dungeon Journal's PvP reward rows, while hovering the same item showed UALL Forever's Ukrainian. Two causes:

- OneForAll: a row's name line is the item's name alone. No reader asked the Item route for a bare line (the
  module's words never hold game names), so it stayed English.
- Dungeon Journal: its reward rows were already item rows, but the name collector (Names.lua `Sources`) never
  listed the PvP reward items, so their Ukrainian was never asked and the row had nothing to show.

Mastercraft's line on a player's tooltip ("Mastercraft" and "<profession> <skill>" parts after its dot) stayed
English the same way: no reader for that shape, and the tooltip's cheap gate let none of its parts through.

**Rule.**

- A game name drawn alone in a row is known by its source (the row's own entry, its id), never by its words,
  and asked through the Item route (ClassicUA first). An unknown name, or the same words on a label that is no
  such row, stay English.
- A collector of names is fed from the same data the pages draw. When a page draws a new kind of list, add it
  to the collector; the per-kind mark makes saved caches collect it again (lesson 40).
- A line of profession names takes the glossary's `prof.*` words (lesson 17), its numbers kept; one unknown
  part keeps the line English. The tooltip gate must let the new shape through, or the reader never runs.

**Check.** `flow_ofa.py --prove` step 20 (mutants `rowitem`, `rowsource`); `flow_dj_pvp.py --prove` step 25
(mutant `items`); `flow_mastercraft.py --prove` (flow_mc_blueprint.py, mutants `player line` and
`player line gate`). Each must fail.

## 57. One secure button made the whole window "protected", and every page opened after it stayed English

**What went wrong.** The owner saw (2026-11-30) OneForAll's pages stay English once its Professions page had
been open. That page makes a secure Craft button (SecureActionButtonTemplate). From then on the client says
the whole window is protected: `IsProtected()` gives true for any frame with a secure frame inside it, with a
second return of false ("only through a child"). The walker, the page OnShow hook and the box guard skipped
every protected frame with all under it, so every page and text in that window was left alone.

**Rule.**

- Skip only a frame that is secure itself: `U.WalkFrames.Protected(f)` (true when the second return is not
  false). A frame protected only through a child is walked; the secure child itself is still skipped, its own
  label stays English.
- A client that gives no second return, or a question that throws, counts as protected (the old way: the
  text stays English, never a touched secure frame). Never in combat stays as before (lesson 36).
- The box guard (BoxGuard.lua, its OnShow hooks on parents and texts) uses the same test. ButtonFont's state
  fonts keep the plain test: a button holds no secure button, and a protected one keeps its English label.
- Other modules still ask the plain `IsProtected()` (Attune, Auctionator, AutoPotion, Bagnon, DCI, DialogueUI,
  FXPB, LayerSwap, LootTriage, OpenMap, Scrap, TomTom): the same gap, where their addon puts a secure button
  in a window.
- The harness stand-in answers like the client: a frame made from a Secure template is protected itself
  (true, true); a frame with one below it, only through it (true, false).

**Check.** `python3 tools/harness/flow_ofa.py --prove` step 21 (flow_ofa_secure.lua), with the mutants
`explicit` (the old test), `secure`, `pagehook`, `boxsleep` and `boxhook`: each must fail.

**Lesson 6 again, glued lines on a page, and no missed list showed them (OneForAll, 2026-11-30).** Its recipe
page glues "<profession> - <filter>", "<part>   |   <part>", a template inside one colour, and a guild member
"<name>, lvl N <class> - <zone>". Each part was ours, the line was not. The walker (U.Walk) never calls
U.Missed, so an empty missed list says nothing about labels on a page: test each glued shape in a flow.
Fix: UADD_OneForAll/Glued.lua, one reader per shape. Check: flow_ofa.py --prove step 22 and its mutants.

**Lesson 13 again, the addon's own profile (OneForAll, 2026-11-30).** Its built-in profile "Default" sits in
the saved profile list, so the "Default" button counted as the player's text and stayed English. The addon
shows that profile through its own word (L["Default"]): not typed by the player. Screen.lua ProfileName
skips it. Check: step 22, mutant `default`.

**Lesson 32 again, a tooltip filled for a frame not its own (OpenMap launcher, 2026-12-01).** Its minimap button, compartment and broker fill GameTooltip with our «Клік: …» lines; the owner is no window of ours, so the font hook skipped it: і, ї as boxes.
Rule: know such a tooltip by its source (line 1: the launcher title), our font object per line (18), redraw on hold, release, off. Tooltip.lua Launcher, T.Sync. Check: flow_openmap_hold.py "launcher", mutants `launcher`, `launchsync`.
