"""Makes UADD_WoWFitness's Ukrainian from review files, keyed by hashes of WoW Fitness's string literals.

  python3 tools/make_wfit_text.py review [DIR]   write local/wfit/review_NN.txt (keeps every UA by key; fills an empty
                                                UA from the draft files)
  python3 tools/make_wfit_text.py build  [DIR]   write UADD_WoWFitness/data/text01..NN.lua
  python3 tools/make_wfit_text.py stats  [DIR]   count done / left / refused per batch

WoW Fitness has no licence file: all rights reserved.
Its English is read from the installed addon (or DIR, or $UADD_ADDONS_DIR/WoWFitness) and goes only into local/wfit/
(git-ignored). The data keeps only hashes and our Ukrainian. Rules: tools/wfit_rules.py; source: tools/wfit_source.py
(`python3 tools/wfit_source.py all` prints every literal and why it is left out); machinery: tools/key_text.py,
tools/make_code_text.py.
"""
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent
sys.path.insert(0, str(HERE))
import make_code_text as C  # noqa: E402
import wfit_rules as R  # noqa: E402
from wfit_source import addon_dir, source, version  # noqa: E402,F401

NAME = "WoWFitness"
TOOL = "tools/make_wfit_text.py"
LOCAL = ROOT / "local" / "wfit"
DATA = ROOT / "UADD_WoWFitness" / "data"
FILES = 2  # the TOC lists all of them (about 300 rows fit one); raise it with the TOC when full
BATCHES = R.BATCHES
HELP = """\
# Keys: Code.<hash> is one English text of the addon (its own Russian table's key, or a code literal), or a whole
#   line the code glues from pieces (its "%s" are where the code puts a number or a name). A piece the code glues
#   with .. is its own row too: keep its leading and trailing spaces (the tool restores them from the English).
# Hints: "ru: ..." in the head line is the addon's own Russian: a hint for meaning, never a source to copy.
# Slots: v a value (a number, a time), f a name the player typed or a player's name (kept as it is), t our text
#   (an exercise name, a play time we translated). A custom exercise's name stays as typed in a t slot.
# Plurals: this module reads them (the "No plural" line above is for others): after a number slot write
#   {one|few|many}: %s {повтор|повтори|повторів}. Never without a number slot.
# Keep as written: /wf and its command words, WoW Fitness, Ko-fi, Ctrl+C, Ctrl+V, PLAYER_DEAD, done||todo, and every
#   || (one bar in chat). Words: the shared glossary (docs/GLOSSARY*.md) and the fitness terms file.
# A fixed box (tab, card label, button, dropdown) has "box: at most N letters" in its head line: count it.
"""
DATA_HEAD = [
    "-- Made by tools/make_wfit_text.py build from WoW Fitness {ver}. Do not edit: change the review files",
    "-- (local/wfit/review_NN.txt) and build again. Only hashes and our Ukrainian.",
    "-- T: key = Ukrainian (Code.<hash>: UADD.Hash of one string literal of its code). S: what each slot of a",
    "-- template holds, in order: v value, f free (kept as it is), n game name, t our text.",
    "local _, ns = ...",
    "local T = ns.WFIT or {}; ns.WFIT = T",
    "local S = ns.SORT or {}; ns.SORT = S",
]
check, sorts = R.check, R.sorts
SPEC = sys.modules[__name__]
DRAFT, HEADER = C.DRAFT, C.HEADER
draft_key, read_drafts, draft_fills, fill_review = C.draft_key, C.read_drafts, C.draft_fills, C.fill_review


def review(rows, folder=None, drafts=None):
    """Review files for `rows` in `folder`, then fill empty UAs from the drafts. (sizes, gone, filled, unmatched)."""
    return C.review(SPEC, rows, folder, drafts)


def main(argv):
    return C.main(SPEC, argv, __doc__)


if __name__ == "__main__":
    sys.exit(main(sys.argv))
