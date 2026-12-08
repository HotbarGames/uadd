"""Makes UADD_Details's Ukrainian from review files, keyed by hashes of Details! Damage Meter's string literals.

  python3 tools/make_dt_text.py review [DIR]   write local/dt/review_NN.txt (keeps every UA by key; fills an empty
                                                UA from the draft files)
  python3 tools/make_dt_text.py build  [DIR]   write UADD_Details/data/text01..NN.lua
  python3 tools/make_dt_text.py stats  [DIR]   count done / left / refused per batch

Details! Damage Meter is all rights reserved (its TOC says so).
Its English is read from the installed addon (or DIR, or $UADD_ADDONS_DIR/Details) and goes only into local/dt/
(git-ignored). The data keeps only hashes and our Ukrainian. Rules: tools/dt_rules.py; source: tools/dt_source.py
(`python3 tools/dt_source.py all` prints every literal and why it is left out); machinery: tools/key_text.py,
tools/make_code_text.py.
"""
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent
sys.path.insert(0, str(HERE))
import make_code_text as C  # noqa: E402
import dt_rules as R  # noqa: E402
from dt_source import addon_dir, source, version  # noqa: E402,F401

NAME = "Details"
TOOL = "tools/make_dt_text.py"
LOCAL = ROOT / "local" / "dt"
DATA = ROOT / "UADD_Details" / "data"
FILES = 10  # the TOC lists all of them; ~1650 rows (280 lines, 24 KB a file) need about 8, two spare for an update
#             (the build says when it is full)
BATCHES = R.BATCHES
HELP = """\
# Keys: Code.<hash> is one string literal of its code (a piece the code glues with .. is its own row).
# Slots: v a value (a number, a time, a date, money), f a player's own name (kept as it is), n a game name
#   (the line stays English), t another text of ours glued in, u a duration in English units (line stays English).
# Plurals: after a number slot write {one|few|many}: %d {квест|квести|квестів}. Never without a number slot.
# A fixed box (a button, a tab, a section) ends its note with "box N": at most N letters, keep it short.
"""
DATA_HEAD = [
    "-- Made by tools/make_dt_text.py build from Details! Damage Meter {ver}. Do not edit: change the review files",
    "-- (local/dt/review_NN.txt) and build again. Only hashes and our Ukrainian.",
    "-- T: key = Ukrainian (Code.<hash>: UADD.Hash of one string literal of its code). S: what each slot of a",
    "-- template holds, in order: v value, f free (kept as it is), n game name, t our text.",
    "local _, ns = ...",
    "local T = ns.DT or {}; ns.DT = T",
    "local S = ns.SORT or {}; ns.SORT = S",
]
check, sorts = R.check, R.sorts
SPEC = sys.modules[__name__]
DRAFT, HEADER = C.DRAFT, C.HEADER
draft_key, read_drafts, draft_fills, fill_review = C.draft_key, C.read_drafts, C.draft_fills, C.fill_review


def review(rows, folder=None, drafts=None, only=None):
    """Review files for `rows` in `folder`, then fill empty UAs from the drafts (only those numbered in `only`,
    when given). (sizes, gone, filled, unmatched)."""
    return C.review(SPEC, rows, folder, drafts, only)


def main(argv):
    return C.main(SPEC, argv, __doc__)


if __name__ == "__main__":
    sys.exit(main(sys.argv))
