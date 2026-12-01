"""Makes UADD_LeatrixMaps's Ukrainian from review files, keyed by hashes of Leatrix Maps's string literals.

  python3 tools/make_lm_text.py review [DIR]   write local/lm/review_NN.txt (keeps every UA by key; fills an empty
                                                UA from the draft files)
  python3 tools/make_lm_text.py build  [DIR]   write UADD_LeatrixMaps/data/text01..NN.lua
  python3 tools/make_lm_text.py stats  [DIR]   count done / left / refused per batch

Leatrix Maps has no licence file: all rights reserved.
Its English is read from the installed addon (or DIR, or $UADD_ADDONS_DIR/Leatrix_Maps) and goes only into local/lm/
(git-ignored). The data keeps only hashes and our Ukrainian. Rules: tools/lm_rules.py; source: tools/lm_source.py
(`python3 tools/lm_source.py all` prints every literal and why it is left out); machinery: tools/key_text.py,
tools/make_code_text.py.
"""
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent
sys.path.insert(0, str(HERE))
import make_code_text as C  # noqa: E402
import lm_rules as R  # noqa: E402
from lm_source import addon_dir, source, version  # noqa: E402,F401

NAME = "Leatrix_Maps"
TOOL = "tools/make_lm_text.py"
LOCAL = ROOT / "local" / "lm"
DATA = ROOT / "UADD_LeatrixMaps" / "data"
FILES = 2  # one per batch; the TOC (C1's) lists data/text01..02.lua. Raise both together when a batch is added
BATCHES = R.BATCHES
HELP = """\
# Keys: Code.<hash> is one string literal of its code (a piece the code glues with .. is its own row).
# Slots: v a value (a number, a time, a date, money), f a player's own name (kept as it is), n a game name
#   (the line stays English), t another text of ours glued in, u a duration in English units (line stays English).
# Plurals: after a number slot write {one|few|many}: %d {місце|місця|місць} (UADD_LeatrixMaps/Words.lua reads them
#   with U.Plural; the general line above about plurals is for other tools). Never without a number slot.
# A fixed width (checkbox caption, button, menu row) shows as "width: at most N px (what)" in its note: keep it
#   short (about N / 6.5 letters, never forced below the English length; a button: near the English length).
# Glued lines: the note says what goes around a piece. Game names (zones, dungeons, NPCs) are not rows.
"""
DATA_HEAD = [
    "-- Made by tools/make_lm_text.py build from Leatrix Maps {ver}. Do not edit: change the review files",
    "-- (local/lm/review_NN.txt) and build again. Only hashes and our Ukrainian.",
    "-- T: key = Ukrainian (Code.<hash>: UADD.Hash of one string literal of its code). S: what each slot of a",
    "-- template holds, in order: v value, f free (kept as it is), n game name, t our text.",
    "local _, ns = ...",
    "local T = ns.LM or {}; ns.LM = T",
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
