# Lessons, part 17

## Later cases of older lessons

**Lesson 104 again, a record that kept one run, and a kill switch read as live (all modules, 2026-12-21).** The owner
ran `/uadd audit bgt shots`, then rts, then mastercraft, in one session. The audit's slot (`health.audit`, lesson 104
again of 2026-12-20) held one whole run, so each audit replaced the one before: bgt's and rts's findings were lost and
`health_report.py --audit bgt` printed nothing. In the same gather `triage.py` shouted "DEAD OR OFF: mastercraft OFF
since 2026-12-20 15:26 ... TipTitle.lua:30" and exited 3, though c01d1a5 had fixed that error and the fixed build was
in the game: the check called an OFF live while its last error's UADD version was the installed one, and a fix inside
one version does not move it. Rule: a record that a run per module fills keeps one entry per module (its own time and
version), and a run that skipped a module leaves that module's earlier entry. A saved error counts against the
installed build only while the installed code can still throw it: the failing line of the game copy still holds the
name the error names, and no commit after the error changed that file into what the game has. Fix:
`UADD/SelfTestTold.lua` (`T.KeepAudit`: `UADD_DB.health.audits[key]`; the old slot moves in once), `UADD/SelfTest.lua`,
`tools/health_audit.py` (`newest`: each module's newest run, a skip only when no real one); `tools/health_dead.py`
(`fixed_since`, `game_dir`), `tools/triage.py` and `tools/missed.py` (pass the game folder; a fixed OFF is one quiet
line, not counted). Check: `python3 tools/harness/flow_selftest.py --prove` st 15 (mutants `audit per module`, `audit
skip keeps`, `audit old slot`, `audit run head`), `python3 -m unittest tools.test_health_audit`
(`test_each_modules_newest_run`), `python3 -m unittest tools.test_health_dead tools.test_triage` (`FixedSince`: a
changed line, a commit after the error installed, the error repeated from the installed line stays loud, `--` inside
a string; `test_off_fixed_since_is_quiet`).

**Lesson 41 again, a cache nobody kept (2026-12-23).** `tools/land.py`'s precheck took 6 min for 200 tests. Its files
ran one after another, and its check caches were cold at almost every landing: the export's own writes were deleted
with it, and the checkout's caches had another key whenever another session had a new extractor there
(`test_check_repo` 130 s instead of 13). Rule: a throwaway copy hands its content-keyed caches on to the next one, apart
from the checkout's. Fix: `tools/land_export.py` `keep` (`tools/.cache/land/`), `land.py` `run_tests` through the hook's
own pool, and the text tests that had failed pushes joined the precheck (375 s before, about 110 s after).
Check: `python3 -m unittest tools.test_land_export`.

**Lesson 67 again, a rebuilt window under its old name (Questie 12.22, 2026-12-23).** Questie rebuilt its Journey. The
function we hook was still there, so `tools/drift_hooks.py` was green, but the window was now the global itself, not
its `.frame`: the hold key and off reached none of it. Its new hints are the game's `HelpTip` frames, which Questie
finds again only by their text: after a language change the old hint could never be hidden. A zone's name, kept in the
language of its first use, made half a line. Rule: after an update that rebuilds a window, the flow opens the addon's
real pinned window and presses the key on it. A text that is also the key to find its frame (`HelpTip:Hide(parent,
text)`) goes away before the other language comes. A name the addon caches is put in our language where it is drawn.
Fix: `UADD_Questie/OriginalJourney.lua`. Check: `python3 tools/harness/flow_questie_journey.py --prove`.

**Lesson 6 again, a slot another player fills (GearQuest Forever 1.5.7, 2026-12-23).** Its new score line holds a spec
name that comes from the other player's addon, so one with no word of ours made a half line. Rule: such a line is
built in English first, its words are looked up, and only when all have ours is it built again in Ukrainian; what is
sent out stays the addon's English. Fix: `UADD_GearQuestForever/Score.lua`. Check: `python3
tools/harness/flow_gq_score.py --prove` (runs the addon's own file).

**Lesson 60 again, a row lost with its old shape (Mastercraft 2.4.8, 2026-12-23).** Mastercraft put a mark in front of
its disenchant rows, so the shape we know (`tools/mc_rules.py` `IN_CODE`) had another hash: the build moved our row to
"gone" and the tooltip line would have been English again. Only one flow step noticed, for the one row it uses. Rule:
"gone" for a text built in code means "look for its new shape" first. Check: `python3 -m unittest
tools.test_mc_slots` (`test_code_texts_are_there`: each `IN_CODE` key is in the pinned addon), `flow_mc_code.py` (the
row with the mark and without).

**Lesson 70 again, a new window in the game's own fonts (Questie 12.22's Journey, 2026-12-23).** The Journey draws our
words on GameFontNormal and GameFontHighlight, and `boxes.lua` called them boxes. The first try told `boxes.lua` that
both are families: it went blind for the box guard and the button flows, whose bad examples use the same two fonts.
Rule: do not widen `FAMILY` to pass a window. The window's labels get our font from birth
(`UADD_Questie/JourneyFont.lua`: labels, template texts, buttons), and it stays after an off, because Questie keeps
our names on new labels until /reload. Only a game frame whose font we never touch (HelpTip) is excused, by its own
mark. Check: `flow_questie_journey.py --prove` (cuts "birth", "button", "off").

**Lesson 70 again, a look that holds only for the font it was made in (UADD_OpenMap, 2026-12-28).** UADD's own record
(`health.boxchars`): the middle dot of Shortest Path Forever's town service tooltip on the World Map, a box again. With
ClassicUA's font on the tooltip the line needs no swap when it is added (that file has the dot), so U.Glue.Once left
it; then UADD_OpenMap put OUR font on every Cyrillic line of a map tooltip and did not look at the characters. Rule:
whoever puts our font on a line it did not write asks U.Glue right after, there and then; an earlier look, made in
another font, proves nothing. A player's own text is known by what it shows after the swap too. Fixed in
`UADD_OpenMap/Tooltip.lua` (Take, in combat too) and `Popup.lua` (the notes in the shared-pins question). Check:
`flow_openmap_nodes.py --prove` steps 13-16, mutants `dot`, `dotfight`; `flow_openmap_popup.py`.
