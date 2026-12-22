# Lessons, part 11

## 84. Each call was cheap, the game made them all the time (all modules, 2026-12-10)

**What went wrong.** The owner's game showed addons at 13% CPU on average and 88% at peak. Our checks timed one call
of one module at a time (clock.py, lesson 22) and every call was cheap, so all passed. But the game makes some calls
many times a second: a tooltip fills again on each hover, nameplates make frames, chat lines arrive, texts get the
same English again every frame. And on such a path every module's hook runs, one after another, all under a pcall.
No check counted how often a path runs, nor all the hooks on it together. A one-second count showed it: a bag
item's tooltip refilled 5 times cost UADD about 900,000 Lua steps (most in Hash.lua and Mastercraft's tooltip hook),
400 new frames about 970,000 (the CreateFrame and CreateFontString fan-out in Widgets.lua), one module's text set
1000 times about 920,000 (a hook with no exit for the same text).

**Rule.** Judge a hook by its cost per second of play, not per call: how often the game makes that call, times all
the hooks of UADD on that path together. A hook on a busy path (tooltips, frame making, SetText, chat, OnUpdate,
tickers) leaves at once when it has nothing to do (another addon's object, the same text as last time), and a
change that adds work there shows its cost in the bench before it lands.

**Check.** `tools/harness/load_bench.py` loads every module with the core and the stand-ins in one game and counts
the VM steps UADD adds to scripted seconds of play (tooltip, module text, plain text, frames, chat, idle, the
original-text key), ranked by file, hook and module. `tools/test_load_bench.py` holds a budget per scenario (about
20% over the 2026-12-10 counts); mutants `fan-out twice` (Widgets.lua's fan-out run twice) and `kept answers`
(Memo.lua and Mastercraft's memo cut out) break it. A fix that makes a path cheaper lowers its budget there.

**Fixed the same day.** Hash.lua tried every template whose first piece fit, and every loose one, on each new
tooltip line and chat line; now each template has a key piece and is tried only when the text holds it
(`UADD/HashKeys.lua`, docs/HASH.md "Speed"). The CreateFrame and CreateFontString fan-out now leaves at once for
the game's busy families (U.GameMade, by name) and calls each fn under a plain pcall. Frames 969k to 420k steps,
tooltip 906k to 646k, chat 453k to 352k. Mutants `busy gate` and `key pieces` cut each out and break the budget;
`tools.test_tip_switch` test_keys_cut cuts the key test in a bare Hash.lua. Attune's module scenario stays: about
3/4 of it is the harness's own SetText (its box oracle) under Attune's Put, which the client does in C.

**Lesson 6 again, a part another key shares, a number filled in code, a game slot word (TellMeWhen, 2026-12-10).**
The owner's shots showed "Buff - Duration", "Buff - Stacks", "Buff - Tooltip Number #1" and "Equipped item type -
Main Hand" English. Three causes: "Duration" and "Stacks" are also the English of keys that stay English on purpose
(STAY: text layout defaults), and the English -> ours map is poisoned for a text two keys give different answers,
so the part had no word; "#1" comes from `L["TOOLTIPSCAN2"]:format(i)`, which no exact lookup matches; "Main Hand"
is the game global INVTYPE_WEAPONMAINHAND, which had no glossary word. Rule: a glued part asks a map where a STAY
key's English does not count (the whole text alone stays English); a template whose slots are all values (`v`)
answers its filled form, numbers put back in their order; a game global the addon glues gets its glossary word
(Game.lua WORDS), only while the global is English. Fix: `UADD_TellMeWhen/Swap.lua` W.Part, W.Number;
`Copies.lua` Glued; `Game.lua` WORDS (weapon slots). Check: `tools/harness/flow_tmw.py --prove` step 15
(`flow_tmw_held.lua`) and its real-locale line (the real glued lines are Cyrillic), mutants `partstay`, `number`,
`invtype`.

**Lesson 23 again, two English with one Ukrainian, held on an open list (TellMeWhen, 2026-12-10).** Holding the
key over its icon type list kept «Перезарядка закляття»: the type name "Spell Cooldown" and the condition "Spell
cooldown" (two keys) share our word, so ours -> English had no single answer and the row stayed ours. Rule: a drawn
text finds its English through the object it was drawn from, not its words: a list row keeps its `arg1` / `arg2`
(the type, the condition) and Copies keeps, per copied table, ours -> its English; the words-only maps come after.
The row's own tip fields (`tooltipTitle`, `tooltipText`) follow the label. Fix: `Copies.lua` C.BackIn (`kept`),
`Redraw.lua` RowData, DataBack, TIPS. Check: step 15, mutants `rowdata`, `kept`, `tipfields`.

**Lesson 15 again, a tip shown while the key goes down (TellMeWhen, 2026-12-10).** The icon type dropdown's tip
(TMW:TT: its title a function of the shown type's name) stayed Ukrainian while held. Rule as in the Dungeon Journal
case: on hold, release, off and on (never in combat; Redraw.Run's callers keep it out) a shown tip whose owner is
the addon's is filled again its own way: a TMW:TT frame (`__ttHooked`) by TMW:TT_Update (leave, enter again, only
while the mouse is on it), a row of its lists by `ExecuteFrameScript(row, "OnEnter")` while under the mouse; any
other owner is left alone. Fix: `Redraw.lua` Tip. Check: step 15, mutants `tiprerun`, `rowtip`. Only the client
shows that TMW:TT_Update's mouse test passes on 1.16.

**Lesson 84 again, the work the steps do not see (Auctionator, 2026-12-10).** In the owner's 90-minute record
UADD_Auctionator was UADD's dearest folder (0.077 ms a frame on average, about half of all 38), while the bench
showed it cheap: its stand-in lines never matched, and VM steps do not count the client's C work. A busy second
(`auction`: 5 item tooltips with its price lines, its list scrolled, its sell prices set every frame) showed three
paths. (1) Each changed tooltip got a second Show one frame later, so every addon's Show hooks ran again and the
tooltip was laid out again, on every item hovered, though Auctionator shows it itself right after its lines on
Classic (10 Show calls for 5 fills). (2) An empty pooled row cell gave its font back, and the next scroll step put
ours on again: 168 fonts set a second. (3) Its sell prices, set every frame with the same English, were looked up
and their font given back each time (about 240 steps a set). Rule: count the client's dear calls too (Show, SetFont,
SetFontObject) on a busy path, not only the steps; re-lay-out only when no Show came after our change; an empty text
keeps whatever font it has; the same English as last time on the same text costs one compare. Fix: `Tooltip.lua`
Layout (`t.dirty`, cleared by the Show hook) and its answers kept by text (U.TextMemo, lesson 53); `Texts.lua` the
empty-cell exit and `plain` (not for `by` texts: an item's name can come later); `Module.lua` reads the locale once.
After: 5 Show calls, 28 fonts, UADD_Auctionator 502,838 -> 370,538 steps, the sell texts 29k -> 9.7k. Check:
`load_bench.py` `auction` and its other counts (`MORE` in `tools/test_load_bench.py`: shows, fonts, module, sale);
mutants `auc layout`, `auc empty cell`, `auc same English`; `test_tip_memo_all.py` test_auc_memo_cut. Not done: the
auction house's opening walks its roots 4 times in half a second (about 68k steps each in the bench), unsliced.

## 85. Another addon wraps our wrapper; our "on" again makes a loop (EllesmereUI, 2026-12-10)

**What went wrong.** The review of EllesmereUI's nameplate names found it before any player did. Ours wraps a field
(its `SetNameElementText`); off puts its own function back only while the field is still ours (lesson 23). But
when another addon wrapped the field over ours, off left that wrap there, and the next "on" took it as the
addon's own function, put ours on top, and so ours called that wrap, which called ours: a stack overflow on every
plate's name. The same was in EllesmereUI's font pick wrap (Fonts.lua). The Dungeon Journal had met it before and
kept its first function, but no lesson said so, so a new wrapper made it again.

**Rule.** A wrapper whose off leaves another's wrap over ours knows ours is still in that chain: its "on" again
takes no new function and leaves the field to that wrap (ours runs through it). Only after off really put the
addon's function back does "on" take the field again. A call that comes back into ours while ours runs goes to the
function under ours once, never deeper, so a loop from any other cause ends in English, not an overflow. A "no"
the names core does not keep (no source yet, a route that threw) is not kept for good on a plate either.

**Check.** `tools/harness/flow_eui.py --prove` step 18 (`flow_eui9.lua`): a wrap over ours, off and on x3, ours
through it, its wrap still the field; a stale wrap that calls ours, put under ours: no overflow; a wrap over its
font pick: one call runs it once. Mutants `plate-chain`, `plate-loop`, `font-chain`; also `plate-sync` (each
plate writes once on "on") and, step 17, `plate-nokeep`.

**Again in LiteMount (2026-12-10).** Its menu generators in `Copies.lua` (the Mounts filter menu) and `Tables.lua`
(the Falling dropdown) took the current generator again into one shared `theirs`: the same loop. Fixed the same way;
its own generator put back (the Falling box's OnShow does that on each show) is taken again. Check:
`tools/harness/flow_litemount.py --prove` steps "chain-filter" and "chain-falling": a wrap over ours, off and on x3,
the menu built each time; a stale wrap of ours under ours runs at most twice per pass. Mutants `filter-chain`,
`filter-loop`, `falling-chain`, `falling-loop`.

**Lesson 74 again, an addon's change at its own load is part of the client (core probe, 2026-12-12).** What went
wrong: the probe, read at our load, said GameTooltipText names ClassicUA's FRIZQT_UA.ttf, and every push failed. Not
another addon's login code this time: ClassicUA (loads before UADD) re-fonts Tooltip_Med at its ADDON_LOADED
(override_system_fonts, on by default), and GameTooltipText inherits it live; the harness had no such link. Rule: a
fact that depends on an addon's setup is recorded with its setup mark, and the harness models each setup; never one
value for all. Our code stays right: that file has Ukrainian letters and · • ×; U.IsCyrFont says no, so U.Glue leaves
such a line alone and a module puts its own font (letters either way). Fix: `tools/harness/wow_fontfam.lua` (bases
Tooltip_Med, GameTooltipHeader pass their font to their heirs), `client_facts.py` CUA_FACTS, `UADD/Probe.lua`
cuaFonts. Check: `tools.test_client_facts` (Harness: pinned ClassicUA + UADD, its file on GameTooltipText; mutant: no
link, fails; SelfTest: each mark wants its setup's file).

**Lesson 25 again, a window that hides the game's frame (Dialogue UI, 2026-12-12).** What went wrong: with ClassicUA
and no UALL Forever, Dialogue UI's quest window was all English. ClassicUA hooks the game's QuestFrame, and Dialogue
UI never shows it; only UALL Forever has its own layer there. Rule: such a window's game names go through our routes,
known by source: the header title equals GetTitleText(), a list button is a quest button (type, questID; its level
kept), a reward name equals the name of the button's itemID. Only while UALL Forever and Dialogue UI - UALL are not
loaded (their layer, their settings). The quest's own text stays English: ClassicUA keeps it in its private table,
reachable only by running the game's QuestInfo_Display on shared frames (taint, the quest log), so we do not.
Check: `tools/harness/flow_dialogueui_cua.py --prove` (game H; cuts `names`, `gate`, `source`, `itemsource`).

**Lesson 84 again, the bench measured a different path once another addon was installed (Forever UwU, 2026-12-12).**
What went wrong: the load bench's "module" scenario sets one hooked text 1000 times. It takes the first text of the
core walker that shows Ukrainian, else any module's. Its budget was set on Attune's hook (874 steps a set), because no
walked text showed Ukrainian then. Once Forever UwU was in the game folder, the bench measured the walker instead
(1354 steps a set) against Attune's budget, and the push failed with no change to either path. Had the walker been
cheaper, a slower Attune would have passed unseen. Rule: a bench that picks its subject from what is installed
records the subject, and each subject has its own budget; a new subject fails until it has one. Fix:
`tools/harness/load_bench.py` keeps the hook's file (`src`); `tools/test_load_bench.py` `MODULE_BY`. Check:
`python3 -m unittest tools.test_load_bench` (an unknown subject's budget is 0).

**Lesson 84 again, the sampler fell in step with alike calls (AtlasLoot Forever, 2026-12-12).** Adding a module
put frames' `first` count at 58702 (budget 52000) though the new module's own file was not in it: the bench took a
sample every 50 steps, and 200 alike frames of a few dozen steps each fell in step with it, so a file got 0 or 1
sample per frame by where the samples fell (DeleteCheapestItem's Module.lua 1960 -> 9751 steps). The plain count
then sat between the two mutants' (58065, 59633): no budget could tell them apart. Rule: a sampled count of many
alike calls needs a gap that is not fixed. Fix: `tools/harness/load_bench.lua` Gap (P - P/2 .. P + P/2, fixed seed,
mean P). After: 48265 with the new module, 47334 without; mutants 58065-61642. Check:
`tools/test_load_bench.py` test_sampler_not_in_step (a probe's sampled share near its exact share for 16 lengths;
with `LB.FIXED`, the old gap, it must fail).

**Lesson 84 again, the sampler's spread ate the budget, and the budget knew no module count (all modules,
2026-12-22).** What went wrong: two landings in a row failed the frames budget, and it looked like slow creep from
the modules added since 2026-12-12. Measured per commit, there was none: frames 320117 with 38 modules (e5ab1f7),
317871 with 47 (adf4f7a). Two things were wrong instead. The frames' `first` count is about 1000 samples, and its
seed alone moved it -4% .. +2% (46403 .. 49098, exact 48200), so a real +3200 (a module's ns.On asked on each new
frame) passed or failed by where the samples fell. And the budgets were fixed numbers, so each new module with a
new-frame handler took the slack meant for regressions. Rule: a count near its budget is counted finely enough
that the sampler's spread is well under the slack; a budget on a path every module joins is set for N modules and
grows by a measured module's share, so a new module of normal cost passes and a dearer one still fails. Fix:
`tools/harness/load_bench.py` P_FRAMES (frames sampled every 10 steps: -0.3% .. +0.9%); `tools/test_load_bench.py`
AT, PER_MODULE (8000 frames, 2000 first per module over 47). Check: test_one_more_module_fits (one module's
handlers registered twice add no more than a share; it must add something), the mutants `fan-out twice`,
`busy gate`, `locale each call` and `dots walk` still break their budgets.

**Lesson 84 again, the key's switch did each walker's texts twice (core walker, 2026-12-22).** What went wrong:
the keyjudge bench (the key held 1.5 s and let go) cost UADD 2,296,140 steps. At each switch the walker's own
listener gave every known text its state, and then each walker module's own listener called W.Sync, which went
over every known text again and started a walk from the roots. `U.IsCyrFont` also lowered and compared each font
path on every font look, and our font object's key string was made again for each text. Rule: during a switch
(`U.originalSwitch`, set by Original.lua around its listeners) W.Sync of a walker whose own listener is on returns
at once; a W.Sync asked outside the switch still runs whole. A busy, pure answer (a font path's verdict, a key
string) is kept, with a cap. Fix: `UADD/Original.lua` Run, `UADD/Walk.lua` W.Sync, `UADD/Font.lua` (U.IsCyrFont,
CyrObject). After: keyjudge 1,837,696, hold 1,860,530 -> 1,487,591, idle 62,367 -> 38,950. Check:
`tools/test_load_bench.py` budgets lowered (keyjudge 2,205,000, hold 1,785,000, idle 47,000); flow_keyjudge,
flow_selftest, flow_litemount and flow_wtw `--prove` (held: English; released: ours). Not done: LiteMount's hidden
panels (about -325k more) need its flow's steps 3, 4 and 9 to show a panel before they read it.

**Lesson 12 again, a word slot behind the tooltip gate (FitCraft, 2026-12-16).** The owner's check showed the
minimap tip's "Active (Standard)" and the menu tip's "Current: Standard" English, and missed.py the quest trigger's
"Stacks up to 12 quests on Standard; ...", though our data had all three templates. The tooltip gate (W.Maybe) let
a line in only by its whole hash or its numbers as %d, so a line whose slot holds a word (the workout type) never
reached Translate. And the third had no shape in the core at all: U.Shapes cuts a word slot only at a line's end,
never in its middle beside a number, so "day 3 of 7" (one number the slot, the 7 written in the template) failed too.
Rule: the gate lets in every shape the module's Translate can fill, each by one hash (a capitalised word of ours
as %s, each number alone, the rest after ": " or the last space), kept by text (lesson 53); a shape the core lacks
is a module try built on P.Fill. Fix: `UADD_FitCraft/Words.lua` OneSlot (the gate), Word and OneNum (the tries).
Check: `python3 tools/harness/flow_fcr.py --prove`, "real tooltip templates with ours pass the tooltip gate" (every
real tooltip template whose slots are values and our texts, filled, must be ours and pass the gate), mutants
`gate`, `word`, `onenum`; 5 FitCraft templates left `UNFIT` in `tools/halves_unfit.py`. The checks moved to
`tools/harness/flow_fcr_lines.py`.

**Lesson 6 again, a reminder title glued from parts (FitCraft, 2026-12-16).** The owner's shot showed the reminder
window's title, a quest with the water and eye break, English while every row under it was ours. When several
triggers share one popup, FitCraft joins each part's name by " + " (a stacked part gets " x<n>"); each part was ours
alone, the joined line has no key. Rule: a line glued from parts is read part by part, all ours or the whole line
English. Fix: `UADD_FitCraft/Words.lua` Parts. Check: `python3 tools/harness/flow_fcr.py --prove`, "a reminder title
of several parts is ours, or English whole" (parts and joiner read from the installed Prompts.lua; a part not ours
keeps the exact English), mutant `parts`.
