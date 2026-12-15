"""Makes UADD_FitCraft's Ukrainian from review files, keyed by hashes of FitCraft's string literals.

  python3 tools/make_fcr_text.py review [DIR]   write local/fcr/review_NN.txt (keeps every UA by key; fills an empty
                                                UA from the draft files)
  python3 tools/make_fcr_text.py build  [DIR]   write UADD_FitCraft/data/text01..NN.lua
  python3 tools/make_fcr_text.py stats  [DIR]   count done / left / refused per batch

FitCraft has no licence file: all rights reserved.
Its English is read from the installed addon (or DIR, or $UADD_ADDONS_DIR/FitCraft) and goes only into local/fcr/
(git-ignored). The data keeps only hashes and our Ukrainian. Rules: tools/fcr_rules.py; source: tools/fcr_source.py
(`python3 tools/fcr_source.py all` prints every literal and why it is left out); machinery: tools/key_text.py,
tools/make_code_text.py.
"""
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent
sys.path.insert(0, str(HERE))
import make_code_text as C  # noqa: E402
import fcr_rules as R  # noqa: E402
from fcr_source import addon_dir, source, version  # noqa: E402,F401

NAME = "FitCraft"
TOOL = "tools/make_fcr_text.py"
LOCAL = ROOT / "local" / "fcr"
DATA = ROOT / "UADD_FitCraft" / "data"
FILES = 4  # the TOC lists all of them (data/text01.lua .. text04.lua); the last one is room for an update
BATCHES = R.BATCHES
HELP = """\
# HERE PLURALS ARE READ (this overrides the line above): after a number or a number slot write {one|few|many}:
#   "%d {віджимання|віджимання|віджимань}", "1 {берпі|берпі|берпі}". The runtime picks the form by that number.
#   A row "%d <name>" and its twin of one ("%d <name in the singular>") take the same Ukrainian.
# Keys: Code.<hash> is one text: a string literal, or a line the code glues with .. (its other parts are %s / %d).
# Slots: v a value (a number), f a player's own name (kept as typed: a workout, an exercise, a sender, a slash word),
#   n a game name (a zone, quest, boss, dungeon, item: UALL Forever's word comes in at run time), t another text of
#   ours glued in (an exercise, a trigger label, a workout type).
# Words: the shared glossary (local/new-addon/fitness-glossary.md, fit.* ids; G"fit.x" puts one in at build time).
#   UI words a text names in colour (|cffffd100Test|r, Save, Edit, Goal Oriented ...) must equal our word for that
#   button or option exactly.
# A fixed box (a tab, a button) says "a fixed box: at most N letters" in its note: keep it that short.
# Commands (/fit ...), their words (on, off, novice, pushups ...) and links stay as they are.
"""
DATA_HEAD = [
    "-- Made by tools/make_fcr_text.py build from FitCraft {ver}. Do not edit: change the review files",
    "-- (local/fcr/review_NN.txt) and build again. Only hashes and our Ukrainian.",
    "-- T: key = Ukrainian (Code.<hash>: UADD.Hash of one text: a literal, a line glued with .., or an exercise name).",
    "-- S: what each slot of a template holds, in order: v value, f free (kept as it is), n game name, t our text.",
    "-- {one|few|many} after a number: its plural form (UADD/Plural.lua, U.Plural).",
    "local _, ns = ...",
    "local T = ns.FCR or {}; ns.FCR = T",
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
