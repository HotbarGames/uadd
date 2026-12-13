"""Makes UADD_GTFO's Ukrainian from review files, keyed by hashes of GTFO's string literals.

  python3 tools/make_gtfo_text.py review [DIR]   write local/gtfo/review_NN.txt (keeps every UA by key; fills an empty
                                                UA from the draft files)
  python3 tools/make_gtfo_text.py build  [DIR]   write UADD_GTFO/data/text01..NN.lua
  python3 tools/make_gtfo_text.py stats  [DIR]   count done / left / refused per batch

GTFO has no licence file: all rights reserved.
Its English is read from the installed addon (or DIR, or $UADD_ADDONS_DIR/GTFO) and goes only into local/gtfo/
(git-ignored). The data keeps only hashes and our Ukrainian. Rules: tools/gtfo_rules.py; source: tools/gtfo_source.py
(`python3 tools/gtfo_source.py all` prints every literal and why it is left out); machinery: tools/key_text.py,
tools/make_code_text.py.
"""
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent
sys.path.insert(0, str(HERE))
import make_code_text as C  # noqa: E402
import gtfo_rules as R  # noqa: E402
from gtfo_source import addon_dir, source, version  # noqa: E402,F401

NAME = "GTFO"
TOOL = "tools/make_gtfo_text.py"
LOCAL = ROOT / "local" / "gtfo"
DATA = ROOT / "UADD_GTFO" / "data"
FILES = 1  # the TOC lists all of them (about 100 rows today: one file); raise it with the TOC when a batch is added
BATCHES = R.BATCHES
HELP = """\
# Keys: Code.<hash> is one string literal of its code (a piece the code glues with .. is its own row).
# Slots: v a value (a number, a time, a date, money), f a player's own name (kept as it is), n a game name
#   (the line stays English), t another text of ours glued in, u a duration in English units (line stays English).
# Plurals: after a number slot write {one|few|many}: %d {квест|квести|квестів}. Never without a number slot.
# A fixed box (tab, tile label, button) has a letter limit in its "# box" line: keep it short.
"""
DATA_HEAD = [
    "-- Made by tools/make_gtfo_text.py build from GTFO {ver}. Do not edit: change the review files",
    "-- (local/gtfo/review_NN.txt) and build again. Only hashes and our Ukrainian.",
    "-- T: key = Ukrainian (Code.<hash>: UADD.Hash of one string literal of its code). S: what each slot of a",
    "-- template holds, in order: v value, f free (kept as it is), n game name, t our text.",
    "local _, ns = ...",
    "local T = ns.GTFO or {}; ns.GTFO = T",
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
