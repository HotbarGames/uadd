# Lessons, part 7

Lessons 58 and up. The rules for this list and "Before a new addon" are in `docs/LESSONS.md`.

## 58. The checks read the addons live from the game, so each addon update blocked pushes of tested work

**What went wrong.** On 2026-11-30 the push of tag v1.4.0 (on a commit already pushed and checked) and of the
next commit was blocked: `test_fxpb_strings` failed, because ForeverXP Bar had changed in the game that day.
About 40 tools read the other addons straight from the game's AddOns folder, each with its own copy of the
path. The owner updates the addons every day, so any update could fail the pre-push check for work that was
tested and fine. The old versions the work was tested against were gone from the game, so nobody could check
it again either.

**Why.** A check must read the same input each time, like a lockfile and its saved packages. The live game is
an input that changes by itself.

**Rule.**
- Tools read the other addons only through `tools/addons_path.py`: `$UADD_ADDONS_DIR`, else the pin
  (`local/addons-pinned/`), else the live game with a note (a fresh clone). No other file names the game's
  AddOns folder. `live_dir()` is only for copying into the pin and comparing with it.
- The pin is refreshed on purpose, at the start of an update: `python3 tools/pin_addons.py` (the
  update-translations skill, step 1), then `python3 tools/drift.py`. `--only <Folder>` pins one addon.
- An addon newer in the game than the pin is information: a line in `drift.py` ("game vs pin") and one note
  in `check_repo.py`. Never a failure.
- A new tool or test that reads another addon folder adds it to `pin_addons.py` (MODULES, copy_scan's lists or
  `EXTRA`), or it reads nothing from the pin.
- The pre-push hook skips a pushed commit that is already in the remote's main (it passed when it was pushed),
  so a tag on a checked commit is never blocked by a later addon update.

**How to check.** `python3 -m unittest tools.test_addons_path`: no `tools/` file but the helper holds the
path; the order env > pin > live; the pin is found from a worktree and from the hook's temp copy; a newer game
addon is a note.
