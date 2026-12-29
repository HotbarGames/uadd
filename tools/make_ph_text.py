"""Makes UADD_PriceHead's Ukrainian from review files, keyed by hashes of PriceHead's string literals.

  python3 tools/make_ph_text.py review [DIR]   write local/ph/review_NN.txt (keeps every UA by key; fills an empty
                                                UA from the draft files)
  python3 tools/make_ph_text.py build  [DIR]   write UADD_PriceHead/data/text01..NN.lua
  python3 tools/make_ph_text.py stats  [DIR]   count done / left / refused per batch

PriceHead is MIT (its notice goes with copies).
Its English is read from the installed addon (or DIR, or $UADD_ADDONS_DIR/PriceHead) and goes only into local/ph/
(git-ignored). The data keeps only hashes and our Ukrainian. Rules: tools/ph_rules.py; source: tools/ph_source.py
(`python3 tools/ph_source.py all` prints every literal and why it is left out); machinery: tools/key_text.py,
tools/make_code_text.py.
"""
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent
sys.path.insert(0, str(HERE))
import make_code_text as C  # noqa: E402
import ph_rules as R  # noqa: E402
from ph_source import addon_dir, source, version  # noqa: E402,F401

NAME = "PriceHead"
TOOL = "tools/make_ph_text.py"
LOCAL = ROOT / "local" / "ph"
DATA = ROOT / "UADD_PriceHead" / "data"
FILES = 3  # the TOC lists all of them (304 texts: the three have room for an update)
BATCHES = R.BATCHES
HELP = """\
# Keys: Code.<hash> is one string literal of its code, or a line it glues from pieces (tools/ph_joined.py).
# Slots: v a value (a number, money, a region, a raw link), n item names (from ClassicUA or UALL Forever at runtime),
#   t another text of ours glued in.
# Plurals: after a number slot write {one|few|many}: %d {квест|квести|квестів}. Never without a number slot.
# A fixed box (tab, tile label, button) has a letter limit in its "# box" line: keep it short.
"""
DATA_HEAD = [
    "-- Made by tools/make_ph_text.py build from PriceHead {ver}. Do not edit: change the review files",
    "-- (local/ph/review_NN.txt) and build again. Only hashes and our Ukrainian.",
    "-- T: key = Ukrainian (Code.<hash>: UADD.Hash of one string literal, or of a line its code glues). S: what each",
    "-- slot of a template holds, in order: v value, n item names, t our text.",
    "local _, ns = ...",
    "local T = ns.PH or {}; ns.PH = T",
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
