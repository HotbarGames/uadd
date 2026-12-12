# Lessons, part 12

**Lesson 31 again, a name slot that holds the addon's own word (Mastercraft 2.3.9, 2026-12-10).** Its item
tooltip shows where to get an item as "<who> - <zone>, <money>". For an NPC its data has no name for, it writes its
own word for the NPC's kind (vendor, trainer) where the name goes; the same tooltip lists the professions that use
the item, joined with ", ". No reader knew either shape, and the tooltip's cheap gate let neither in, so the owner
saw both in English. Rule: when a slot is filled from data that may lack a name, read the addon's code for what it
puts there instead (its own word: ours; a name: the routes) and let the gate in that shape too; each part is ours,
a game name or money as it is, or the whole row stays English. Fix: `UADD_Mastercraft/Where.lua` (Source, Profs,
Could, called from Rows.lua). Check: `tools/harness/flow_mc_missed.py` cases "a vendor's kind, a zone" to "a
profession list with English" and their tooltip twins; mutants `source row`, `source gate`, `source zone`, `source
money`, `source tail`, `source npc`, `professions`, `profession part`.

**Lesson 42 again, a page left out by a guess, and a library line glued around a name (Details, 2026-12-10).**
Details' tools window has a Spell List page with a button in its sidebar. We had marked its file "developer window"
and the walker skipped it, so every head and button stayed English. Its status bar, drawn by a library helper,
glues a literal around the author's name in white and puts a label before a link box; the extractor left out the
whole library as "not shown by Details", so both stayed English too. Rule: leave a page out only after opening it
the way a player can (a sidebar button counts); a file or library left out as a whole gets its shown call sites
read one by one. A line the code builds around a literal is a row of its own, keyed by the whole line with its
slot sorts (`GLUED` in `tools/dt_rules.py`; `dt_source.glued`). Fix: `UADD_Details/Screen.lua` (Skip, PREFIX),
`tools/dt_source.py`, `tools/dt_rules.py`. Check: `python3 -m unittest tools.test_dt_text` (`Real.test_glued_lines`,
`Real.test_spell_list_fits`: every head and button a row with ours, each within its real column width);
`tools/harness/flow_dt.py` step 15, mutants `forge`, `forge_page`.

**Lesson 56 again, game names in a meter's rows (Details, 2026-12-10).** Details draws spell and NPC names in its
bar tooltip, its breakdown window and its segments menu. The module had no route to the names, so the owner saw
them all in English. A name alone can't say what it is: a spell, a mob and a player can share one. Rule: know each
name by the row that holds it, never by its words: the row's data and the list it sits in (a spell list, a
targets list with the game's own "is a mob" flag, a session list from the client), then ask that one route
through U.NameText. A player's or a pet's name stays as typed; a shape the reader does not know stays English;
a "not now" answer is never kept. Fix: `UADD_Details/Names.lua` (Row, Session), called from Screen.lua and
Cooltip.lua. Check: `tools/harness/flow_dt.py` step 16 (`flow_dt_names.lua`; stand-in rows `dt/Details/Rows.lua`);
mutants `names_row`, `names_session`, `names_kind`, `names_mob`, `names_tail`, `names_wait`; `test_uall_routes`
(SHOWS), `test_game_names` (reader `details`, `tools/game_names_allow_dt.py`).

**Lesson 84 again, a walk cheap in a second, all of it in one frame (core walker, 2026-12-10).** The owner's 90 minutes
(`tools/perf.py`): UADD at 7.2% of all addon CPU, but its slowest walk pass took 72 ms, a visible stutter. A walk
from the roots (a window's OnShow, a new frame of the addon, "on") visited up to 4000 frames in one frame; the bench
counted it per second, so it looked cheap. The core folder's 653 ms peak is most likely the load (no play path
comes near it; all addons' peak 6024 ms is the loading screen), but the record could not tell, nor whose walk. Rule: a walk from the roots does at most 400 units a
frame (a frame visited, a text hooked), shown frames first, the rest on the next frame, never in combat; one asked
for mid-walk runs after it; off drops it; "on" gives each known text ours at once first (as the key's release), so
only new texts wait. The record names the slowest pass's walker ("(first 30 s)" at load) and the core folder's peak
30 s after login. Fix: `UADD/WalkJob.lua` (new: the frame side, Visit, Work, Slice), `UADD/Walk.lua` (Known), `UADD/Perf.lua` (U.Timed `what`, Peak30),
`tools/perf.py`. Check: `tools/test_load_bench.py` "walk" (a 4000-frame window: the walker's dearest frame, 19.2M
steps before, 0.68M after; every word done at the end), mutant `one frame`; `tools/test_walk_spread.py`
(mutants `one frame`, `shown first`, `combat`, `again`, `known`); `tools/test_perf.py` test_slowest_named (mutants
`no name`, `no early mark`, `no peak30`, `strings not saved`); `flow_ofa.py` step 16 now adds a text made while
off on the open page, so `onwalk` still fails without OpenPages.

**Lesson 84 again (2026-12-10).** UADD's CPU record runs only with `/uadd missed on`: `tools/test_perf_optin.py`.

**Lesson 75 again, a second detector without the tie rule, a cut without the English (selftest, 2026-12-10).** The
selftest (`/uadd test`) flagged 13 OneForAll texts as boxes at «Ч», which the font draws: it read Glyphs.lua's raw
`rec.boxes`, where the width ties (# Ç Ч ы) still stand. It flagged 13 trainer rows as cut, but their English is cut
in the same cell too, so the cell is the addon's. And 94 texts failed the hold as "English not in UADD's font",
most of them never in UADD's font before the key (a game family's Cyrillic member drew them). Rule: a box verdict
comes only from U.BoxChars (or BoxGuard), never from a glyph list read again; a cut is ours only when the English in
the same place is not cut, or ours is clearly wider (4 px); the hold fails a text only when UADD's font was on it
before the key, and each failed sample names the font file and object before and after. Fix:
`UADD/SelfTestWalk.lua` (Look, Found), `UADD/SelfTestKey.lua` (Before, CutJudge, Face). Check:
`tools/harness/flow_selftest.py --prove` step 2, mutants `tie rule`, `BoxChars`, `cut English`, `cut wider`,
`hold before`, `hold font`.

**Lesson 84 again, a selftest that runs only when asked (core passive watch, 2026-12-10).** `/uadd test` looked
only when the owner ran it, so a box, an English text we have words for, or a Ukrainian text cut in a window shown
once in normal play reached nobody's list. Rule: while `/uadd missed on` (opt-in, owner 2026-12-10), the name net's
2-second pass hands each text it reads to the watch (`UADD/Watch.lua`): a box (U.BoxChars, the one judge), English
the module's own test translates (its keep texts left out), a Ukrainian text cut whose English on the same string is
not cut (read 0.5 s after the original-text key goes down), and a lower-case English word in Ukrainian (maybe, its
own cap of 10). A text is judged once, on its 2nd look with the same text, never while the key is held; at most 60
places kept; `/uadd missed clear` wipes them; 5 own errors turn only the watch off. It only reads.
`tools/health_watch.py` prints it with «перевірив». Check: `python3 -m unittest tools.test_watch
tools.test_health_watch` (mutants hook, second look, English cut too, held, keep, shared cap, clear);
`tools/test_load_bench.py` "watch" (budget, the lent popup read; mutant `watch every look`); chaos `watch`
(`tools/harness/chaos_watch.py`: odd texts, key, off/on, clear; a mutant without the watch's own pcall fails it).

**Lesson 67 again, hold faults that reached the game unseen (core key judge, 2026-12-10).** 7 of 64 in-game finds
were hold faults the selftest never saw: a text left Ukrainian while the key was held, English drawn in a Latin
file, English left after the release, a tab that jumped (Pawn). Rule: while `/uadd missed on`, the key judge
(`UADD/KeyJudge.lua`, `KeyJudgePress.lua`, `KeyJudgeLook.lua`) judges every real press over module windows and their
tooltips, by text (held: the same English in UADD's font; back: the same Ukrainian; the open tab kept), skips taps,
typing, clicks during the press and combat, keeps a text only when a module has words for it (never chat or unit
frames), and records `health.keyjudge` (`/uadd missed clear` wipes it). Check: `tools/harness/flow_keyjudge.py
--prove` (kj 1-12, 23 cuts), chaos `key judge`, load_bench `keyjudge` (mutant `key judge, one look`).

**Lesson 63 again, a selftest that checked 1 module of 37 (core selftest, 2026-12-10).** `/uadd selftest` ran only
modules with a recipe (OneForAll); the other 36 were listed "no recipe", a skip nobody reads, and the selftest
caught 5 of 64 real bugs. Rule: a module with no recipe is swept: what it shows now, under its walker or name-net
roots and the lists and popups it opened (lent roots), shown windows only; a hidden one is "not shown", and the
module is never turned off for it. The same judges as a recipe (boxes by U.BoxChars, cut only when wider than its
English, English the module has words for, the key, off/on). A text still Ukrainian while the module is off fails
only when the module's test knows its held English; else it is another's (a sibling addon's window found by name,
UALL Forever's) and is counted, not failed. The name net (so the watch) waits while a run goes, or the off phase
would be noted as missed English. Opt-in: the record is saved only with `/uadd missed on` (its samples may hold a
whisper); without it the saved file holds only a mark (what a /reload needs to put back), gone at the end and at
login, also after a run cut short with nothing off. A module whose "on" throws is tried once more, else named in
chat («не ввімкнувся») and kept for the next login. It runs only on the command, sliced, never in combat: no busy
path, so no load_bench budget. Fix: `UADD/SelfTestSweep.lua` (new), `UADD/SelfTest.lua` (NextModule, Finish,
Recover, SelfTestLast), `UADD/SelfTestKey.lua` (heldEn, Judge `mine`), `UADD/NameNet.lua` (Work waits),
`tools/health_report.py` ("(swept)"). Check: `tools/harness/flow_selftest.py --prove` steps 8-10 (mutants `sweep`,
`sweep lent`, `sweep shown roots`, `sweep by name`, `sweep mine`, `sweep held English`, `opt-in`, `opt-in at login`,
`net waits`, `off kept`, `on retry`, `not on named`, `mark only`, `cut-short drop`); chaos `selftest sweep`;
`tools/test_health_report.py` test_swept_module.

**Lesson 34 again, in Waypoint UI's objectives (2026-12-10).** Over a quest, Waypoint UI's pinpoint lists the tracked
quest's unfinished objectives, one a line ("1/2 <NPC> slain"), all English (the owner's shot). It joins the quest API's
objective texts (`C_QuestLog.GetQuestObjectives`) with line breaks, so no locale table held them and only the title had
a route. UALL Forever translates objective lines only in its own windows; ClassicUA on Forever walks its tracker after
the layout, with no hook we can call. Rule: an objective line is a game text: tell the list by its source (each line is
an objective text of the tracked quest) and ask each line through `UADD.UALL.Objective` (`UADD/uall_obj.lua`): it
calls the SetText hook UALL Forever puts on its tracker lines, on a hidden string of ours whose parent's id is 0 (no
quest, so never a quest's summary), and keeps only a whole Cyrillic answer with no Latin letter, memoized by text,
never a "wait". UALL Forever off, its `quests.tracker` or `quests.objectives` off: English. With ClassicUA active an
item line ("1/8 <item>") comes from the Item route first (ClassicUA's word); a kill line only from UALL Forever. One
line with no answer keeps the whole pinpoint English. Only a quest block's objective line lends its hook (a number id
on a near parent, never a header: no other hook is called on our string). A "wait" is asked again 10 times; a new text
or quest starts the tries again, and in a fight the next try waits for its end (U.AfterCombat). Check: `python3
tools/harness/flow_wp_obj.py --prove` (obj 1-12, 11 cuts: the look, half lines, a half answer, off, held, UALLF off,
its setting, not loaded, memo, wait kept, decoy); `flow_wp_obj2.py --prove` (obj 13 a 40 s fight, 14 tries again,
15 headers; 4 cuts); chaos `objective route`; `tools.test_uall_routes` (WaypointUI asks Objective). Manual, in the game: that UALL Forever has
pinned a tracker line (a quest in the tracker) and answers through it.

**Lesson 84 again, the box guard's tick (core box guard, 2026-12-11).** The owner's record showed BoxGuard's slowest
1 s tick at 8-9 ms in all 5 sessions: a stutter each second. Its whole second of work ran in one frame (up to 40
texts measured), and each measure set a font on its probe and read it back twice (a SetFont and a GetFont for the
good file, again for the box file): about 400 C calls in that frame. Rule: a ticker's work goes over the frames after
it with a small share a frame (the tick's own bounds kept); a probe keeps its font (one probe per file, size and
flags), so a measure costs a SetText and a width only; count the C calls a busy path makes, not only its steps. A
tick that finds the last one's work left (frames slower than 10 a second) finishes it first, as before. Fix:
`UADD/BoxGuard.lua` (Work, Slice, U.BoxTick; Width's probes). Check: `python3 -m unittest tools.test_load_bench_core2`
(`tools/harness/load_bench_core2.py` "sweep": 3000 watched texts, 20 changed a second; dearest frame 102k -> 17k
steps, 393 -> 51 C calls; fonts a minute 5970 -> 1218), mutants `one frame`, `probe each measure`; the box checks
unchanged (`flow_button.py --prove` 30/30, step 17 the sweep).

## 86. The profiler's peak outlived a /reload, and it billed our hooks to others (core record, 2026-12-11)

**What went wrong.** `tools/perf.py` said UADD's 580.8 ms peak (session 5) was load or login work. But sessions 4 and
5, one /reload apart, had the same all-addon peak (3779 ms) and the same UADD peak (580.8 ms): on WoW Forever the
profiler does not reset its peaks at a /reload (the wiki says it does). The peak came in session 4, in play. And the
profiler bills a hook on a game frame (a tooltip's AddLine, CreateFrame) to the frame's owner and skips OnEnter and
OnClick scripts, so its rows can not name which path of ours was slow.

**Rule.** Read a profiler peak or hitch count only against the one read as UADD loads (`Perf.lua` `base`, saved as
`all0` / `uadd0`): equal means carried from before this session. To find our slow paths, read only our own timers:
each busy entry point (key switch, `/uadd` command, name net step, new frame and new text handlers, tooltip line
hooks, walk pass, box tick) notes its calls, ms in all, slowest with its label, and its most ms in one game frame
(`U.PerfNote`, `UADD/PerfPath.lua`), only while `/uadd missed on`. A saved date is the logout time.

**Check.** `python3 -m unittest tools.test_perf`: test_path_family (mutants `no frame sum`, `no count`, `no base`),
test_report_paths_and_carried_peak (perf.py: path lines, hitches minus those at load, memory a minute, a carried
peak said as such); `tools.test_perf_optin` (`timed always`: nothing timed while off).

## 87. The bench counted the core's one-time job as the module's, and missed the cells it never timed (Auctionator, 2026-12-11)

**What went wrong.** The first Auctionator minute bench said each bag tooltip refill put 14 fonts on texts, and a fix
for it was planned. But the bench began counting while the core's one-time glyph job (`UADD/Glyphs.lua`, 8 s after
login, spread over frames) still ran: it made 837 of the 857 fonts and most texts of that path. Our module put no font
at all on a refill. The same bench never scrolled a Classic shopping list, the path that cost most: 25.06M
UADD_Auctionator steps a minute, every price, count, item name and empty cell going through a whole Apply for an
English that had no Ukrainian last time either.

**Rule.** A bench lets the core's one-time jobs (the glyph job, a walk, a name net step) end before it counts, and
counts the client's C calls (Show, SetFont, SetText, timers) by the line of ours that made them, not only by kind and
not only steps; a cost blamed on a module is read from those lines first. Bench every busy path the addon has on each
client (Classic's Legacy AH lists too). A text whose answer is a kept "no" and whose own font is back costs a lookup or
two, not the whole look again.

**Fix.** `tools/harness/load_bench_auc.py` and `load_bench_aucplay.lua` (new): setup waits for the glyph job's saved
result; C calls also counted "ours" (a UADD_Auctionator function on the stack) and by line (`C calls from:`); paths
closed, browse and the scrolled `list`. `UADD_Auctionator/Texts.lua` `bare` and Nope (OnText's cheap exit; `T.Known`
for a `by` function's kept "no": `Items.lua` for item names), `Words.lua` `W.No`, `Fonts.lua` `F.Ours`. List 25.06M
-> 16.19M steps a minute; texts and fonts set unchanged.

**Check.** `python3 -m unittest tools.test_load_bench_auc` (budgets for the closed, browse and list minutes; mutant
`auc list exit` cuts the cheap exit and breaks the list budget); `tools.test_load_bench` mutants `auc empty cell` and
`auc same English` moved to the new code.

**Lesson 84 again, a module's own walk of one page (core walker, 2026-12-11).** The roots' walk was sliced, but a
module's own walk of one page (`W.Walk(f)`: OneForAll's and the Leatrix addons' pages on show, Details' options
pages and cooltip, DBM's options page, Road to Sixty's card) still walked the whole page in one frame: 19.5M steps
for a 4000-frame page in the bench, and 8 pages shown together each took their whole walk in that one frame. The
owner's record still showed 78 ms (OneForAll) and 14-22 ms (Details) walk passes after the roots' slicing. Rule:
every walk of a walker shares one budget a frame (200 units, about 340k steps; the roots' walk and the page walks
together); a page walk does what that budget allows in the call (shown frames first, so a cooltip or a card is done
at once) and the rest on the next frames, never in combat; each page its own 4000 frames; a page asked again
mid-walk is walked again after. A text is hooked and set whole, so it is never half done. The walkers' new-frame
handler makes its cheap name and parent tests before On(). Fix: `UADD/WalkJob.lua` (Room, J.Part), `UADD/Walk.lua`
(W.Walk, OnNewFrame). Check: `python3 -m unittest tools.test_load_bench_walk` (`tools/harness/load_bench_walk.py`:
dearest frame of a roots' walk, a 4000-frame page, 8 pages at once, an options page, a cooltip, a card, and 1000 new
frames), mutants `part whole`, `no shared share`, `roots one frame`, `on first`; `tools/test_walk_spread.py`.

**Lesson 84 again, the cheap first tests of every new frame (core fan-out, 2026-12-11).** Every frame another addon
makes with a text passes about 30 handlers of ours. Each module's ns.On asked the client's locale again on each call,
Shortest Path Forever's handler read a frame's name, kind and parent twice (arrow test, then row test, its row walk
going past UIParent), and SpfDots asked U.GameMade again (the fan-out had) and walked the parents with a new table
each time. 2000 such frames cost 3,808,182 steps. Rule: what never changes in a session is read once, in the core
(U.EnglishClient); a handler reads what it tests once; a cut of 10% in a path gets its own count, since a scenario's
x1.2 slack hides it. Fix: `UADD/Core.lua` U.EnglishClient, each Module.lua's `english`, `UADD_ShortestPathForever/
Screen.lua` Kind, `UADD/SpfDots.lua` Under. After: 2,580,144 (bare frames 1,846,075 -> 1,019,935). Check:
`tools/test_load_bench.py` frames' `first` count (each Module.lua and SPF's two handlers, budget x1.12), mutants
`locale each call` and `dots walk`; the frames budget 505000 -> 355000.

**Lesson 84 again, a unit count does not bound a stutter (core walker, 2026-12-11).** After the walk was sliced in
units, the owner's record still showed walk slices of 400 units at 78 ms (OneForAll) and 14-22 ms (Details): 0.04-0.2
ms a unit in the client, against about 1700 VM steps (about 6 microseconds) a unit in the bench. The client's C work
(SetFont, SetText, GetChildren, a big window's layout) costs what no step count sees, and differs by window. Rule: a
job spread over frames stops on real time too, not only on a count: `debugprofilestop()` differences only (never
`debugprofilestart()`, which resets the clock for every addon), read every few units so the read stays cheap; the
unit cap stays as a backstop; one time budget a frame for all walkers together (9 walkers turned on in one frame
were 9 shares). A check that counts frames or steps lifts the time cap (lesson 22 again), and one test with a stubbed
clock proves the cap. Fix: `UADD/WalkJob.lua` (U.WalkMS 3 ms, EVERY 4 units, MsLeft, Work). Check:
`python3 -m unittest tools.test_walk_spread` test_time_cap (the clock jumps 50 ms at one text: the slice stops within
4 units, another walker waits that frame, both finish later, every text whole), mutants `no time check`, `time per
walker`; the harness lifts it as UADD loads (`tools/harness/loader.py` WALK_MS: flow_rts step 14 failed under load
with the cap on) and the benches again (`tools/harness/load_bench_walk.lua` LB.walkLift).

**Lesson 75 again, our own file's box is a real glyph (core box detector, 2026-12-11).** The owner's `/uadd test`
«Символи у шрифтах» said «Проблем: 5 з 252»: — № ← → in the UADD Sans column, «квадратик (замір)», though they drew
fine. UADD Sans has all of them (its cmap). The client draws a char a file lacks as the file's own U+FFFD when it has
one: UADD Sans's is 1 em, the client's files have none (their box is the client's, 0.69 em). With widths snapped to
pixels, — (1000 units), № (1020) and ← → (1012) measured box-wide alone and as a run of 12, and a font object skips
the 2nd size, so U.BoxChars called them boxes. Not new in 94eb24d: e3059de's BoxGuard.lua and BoxChars.lua give the
same 5 red cells in the harness. The harness missed it: it gave UADD Sans its .notdef (0.6 em) as the box. Rule: in
a file we ship, its cmap (UADD.GlyphHas) settles a tie; a measure never overrules it. Fix: `UADD/BoxChars.lua` Source
(`own`), Judge. Check: `tools/harness/flow_testwin.py --prove` step 1 with `clientSans` (UADD Sans measured as the
client does: U+FFFD box, pixel snap), mutant `owncmap` (the 5 red cells, «Проблем: 5 з 252»).

**Lesson 45 again, the game's family member reports its own file (AutoPotion, LayerSwap, self-test, 2026-12-11).**
The owner's `/uadd selftest` on 94eb24d said "off, UADD's font stays" on AutoPotion's info page and LayerSwapMini
(off: `FRIZQT___CYR.TTF` with no object), and "held, English not in UADD's font" on DCI's and OneForAll's labels.
Not new in 94eb24d (the font code is the same in e3059de); the self-test was the first to look. A text on a game
family object (GameFont*) that shows Cyrillic is drawn in the family's Cyrillic member, and the client then reports
that member's file (the same file UADD's font uses) and no object. AutoPotion and LayerSwap saved that as the label's
own font after our words were on, and gave it back at off. The self-test took the member for UADD's font. The
harness always reported the Latin file and the object, so it saw neither. Rule: a label that already draws our
letters with no object of ours is the game's: nothing saved, nothing to give back (as `UADD/Walk.lua` and AceFont do);
UADD's font is its file with an object or one the core put on (`U.FontWatched`). Fix: `UADD_AutoPotion/Fonts.lua`,
`UADD_LayerSwap/Fonts.lua` Fix, `UADD/SelfTestKey.lua` Ours. Check: `tools/harness/family_member.lua` (the member
model, only while asked); `flow_autopotion.py` / `flow_lsw.py --prove` step "family member" (`flow_member.py`, its
mutant gives the in-game face); `flow_selftest.py --prove` st 11, cut `member Ours`.

**Lesson 3 again, UALL Forever took over an addon unnoted (Dialogue UI, 2026-12-12).** UALL Forever 1.0.23 added
`DialogueUIHooks.lua`: its own Dialogue UI layer (buttons, tags, headers, its Cyrillic file on every `DUIFont_*`),
on unless the old DialogueUI - UALL is loaded. No check ran the two together: our «Здати» and its «Завершити» gave
one button two words. With ours made «Завершити» too, UADD took their text for its own (our word, set again) and
put English over it at "off". Rule: a new UALL Forever `*Hooks.lua` for an addon we translate: run the module next
to the real pinned UALL Forever, take its word; our word set again by another layer is theirs (by its caller).
Fix: `UADD_DialogueUI/Texts.lua` Theirs; glossary `quest.complete_verb`. Check: `flow_dialogueui_uallf.py --prove`
(game G of `flow_dialogueui.py`, the real pinned UALLF), mutants `theirs`, `hascyr`, `cyrskip`.
