"""Makes UADD_LiminalPassage's Ukrainian from review files, keyed by hashes of Liminal Passage's string literals.

  python3 tools/make_lim_text.py review [DIR]   write local/lim/review_NN.txt (keeps every UA by key; fills an empty
                                                UA from the draft files)
  python3 tools/make_lim_text.py build  [DIR]   write UADD_LiminalPassage/data/text01..NN.lua
  python3 tools/make_lim_text.py stats  [DIR]   count done / left / refused per batch

Liminal Passage has no licence file: all rights reserved.
Its English is read from the installed addon (or DIR, or $UADD_ADDONS_DIR/LiminalPassage) and goes only into local/lim/
(git-ignored). The data keeps only hashes and our Ukrainian. Rules: tools/lim_rules.py; source: tools/lim_source.py
(`python3 tools/lim_source.py all` prints every literal and why it is left out); machinery: tools/key_text.py,
tools/make_code_text.py.
"""
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent
sys.path.insert(0, str(HERE))
import make_code_text as C  # noqa: E402
import lim_rules as R  # noqa: E402
from lim_source import addon_dir, source, version  # noqa: E402,F401

NAME = "LiminalPassage"
TOOL = "tools/make_lim_text.py"
LOCAL = ROOT / "local" / "lim"
DATA = ROOT / "UADD_LiminalPassage" / "data"
FILES = 1  # the TOC lists all of them (about 170 rows fit one); raise it with the TOC when full
BATCHES = R.BATCHES
HELP = """\
# Keys: Code.<hash> is one string literal of its code, or a whole line the code glues from pieces (its "%s" are
#   where the code puts a number or a name; the pieces themselves are no rows).
# Slots: v a value (a number, seconds), f a name kept as it is (a player, the /who search as sent), n a game name
#   (a zone, a place: the module puts in ClassicUA's or UALL Forever's word, nominative; write the sentence so that
#   form fits), t another text of ours (T3: the template's language).
# Plurals: this module reads them (the "No plural" line above is for others): after a number slot write
#   {one|few|many}: %d {квест|квести|квестів}. Never without a number slot.
# Keep as written: {destination} {zone} {inn} {scroll}, /lp, /who, /lp minimap, Liminal Passage, WoW: Forever.
# Scroll is the item (a teleport scroll), never UI scrolling. Words: the shared glossary (docs/GLOSSARY*.md).
# Head notes: "box: at most N letters" (a fixed box: count your first line), "about as long as the English"
#   (one-line status or a small tip).
"""
DATA_HEAD = [
    "-- Made by tools/make_lim_text.py build from Liminal Passage {ver}. Do not edit: change the review files",
    "-- (local/lim/review_NN.txt) and build again. Only hashes and our Ukrainian.",
    "-- T: key = Ukrainian (Code.<hash>: UADD.Hash of one string literal of its code). S: what each slot of a",
    "-- template holds, in order: v value, f free (kept as it is), n game name, t our text.",
    "local _, ns = ...",
    "local T = ns.LIM or {}; ns.LIM = T",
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
