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
