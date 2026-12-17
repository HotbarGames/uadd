"""Makes UADD_Baganator's Ukrainian from review files, keyed by hashes of Baganator's string literals.

  python3 tools/make_bgt_text.py review [DIR]   write local/bgt/review_NN.txt (keeps every UA by key; fills an empty
                                                UA from the draft files)
  python3 tools/make_bgt_text.py build  [DIR]   write UADD_Baganator/data/text01..NN.lua
  python3 tools/make_bgt_text.py stats  [DIR]   count done / left / refused per batch

Baganator is all rights reserved (its TOC says so).
Its English is read from the installed addon (or DIR, or $UADD_ADDONS_DIR/Baganator) and goes only into local/bgt/
(git-ignored). The data keeps only hashes and our Ukrainian. Rules: tools/bgt_rules.py; source: tools/bgt_source.py
(`python3 tools/bgt_source.py all` prints every literal and why it is left out); machinery: tools/key_text.py,
tools/make_code_text.py.
"""
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent
sys.path.insert(0, str(HERE))
import make_code_text as C  # noqa: E402
import bgt_rules as R  # noqa: E402
from bgt_source import addon_dir, source, version  # noqa: E402,F401

NAME = "Baganator"
TOOL = "tools/make_bgt_text.py"
LOCAL = ROOT / "local" / "bgt"
DATA = ROOT / "UADD_Baganator" / "data"
# The TOC lists all of them; the last one is room for an update. About 360 rows (380 lines) need 2 files of
# key_text.MAX_LINES.
FILES = 3
BATCHES = R.BATCHES
HELP = """\
# Keys: Code.<hash> is one text of its Locales.lua enUS block; the note starts with its locale key.
# Keep symbols, search examples (#gear&explorer), /bgr, addon names (Syndicator, ElvUI) and colour codes as they are.
# Professions and bag words (Herbalism, Soul, Keys...): UALL Forever's exact word (lesson 17), else leave it empty.
# Slots: v a value (a number, a time, a date, money), f a player's own name (kept as it is), n a game name
#   (the line stays English), t another text of ours glued in, u a duration in English units (line stays English).
# Plurals: after a number slot write {one|few|many}: %d {квест|квести|квестів}. Never without a number slot.
# A fixed box (an options tab, a button sized once to its English) has a letter limit in its note: keep it short.
"""
DATA_HEAD = [
    "-- Made by tools/make_bgt_text.py build from Baganator {ver}. Do not edit: change the review files",
    "-- (local/bgt/review_NN.txt) and build again. Only hashes and our Ukrainian.",
    "-- T: key = Ukrainian (Code.<hash>: UADD.Hash of one string literal of its code). S: what each slot of a",
    "-- template holds, in order: v value, f free (kept as it is), n game name, t our text.",
    "local _, ns = ...",
    "local T = ns.BGT or {}; ns.BGT = T",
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
