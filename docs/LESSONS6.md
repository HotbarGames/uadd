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
