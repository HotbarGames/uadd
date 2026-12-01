"""Makes UADD_LeatrixSounds's Ukrainian from review files, keyed by hashes of Leatrix Sounds's string literals.

  python3 tools/make_ls_text.py review [DIR]   write local/ls/review_NN.txt (keeps every UA by key; fills an empty
                                                UA from the draft files)
  python3 tools/make_ls_text.py build  [DIR]   write UADD_LeatrixSounds/data/text01..NN.lua
  python3 tools/make_ls_text.py stats  [DIR]   count done / left / refused per batch

Leatrix Sounds has no licence file: all rights reserved.
Its English is read from the installed addon (or DIR, or $UADD_ADDONS_DIR/Leatrix_Sounds) and goes only into local/ls/
(git-ignored). The data keeps only hashes and our Ukrainian. Rules: tools/ls_rules.py; source: tools/ls_source.py
(`python3 tools/ls_source.py all` prints every literal and why it is left out); machinery: tools/key_text.py,
tools/make_code_text.py.
"""
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent
sys.path.insert(0, str(HERE))
import make_code_text as C  # noqa: E402
import ls_rules as R  # noqa: E402
from ls_source import addon_dir, source, version  # noqa: E402,F401

NAME = "Leatrix_Sounds"
TOOL = "tools/make_ls_text.py"
LOCAL = ROOT / "local" / "ls"
DATA = ROOT / "UADD_LeatrixSounds" / "data"
FILES = 1  # the TOC lists all of them. ~210 rows: about 20 of 24 KB (key_text.MAX_BYTES) in one file. When the build
# says "does not fit", raise to 2 in the same change that adds data/text02.lua to UADD_LeatrixSounds.toc (agent C's file)
BATCHES = R.BATCHES
HELP = """\
# Keys: Code.<hash> of one locale key of Leatrix Sounds (its L is key->key: the key is the English shown).
# Slots: v a value (a number, a time, a date, money), f a player's own name (kept as it is), n a game name
#   (the line stays English), t another text of ours glued in, u a duration in English units (line stays English).
# Plurals: after a number slot write {one|few|many}: %d {звук|звуки|звуків}. Never without a number slot.
# A fixed box (button, menu row, tab) says "box: at most N letters" in its head line: keep within it (slots and
#   plural marks do not count). Shorten words; never more letters.
# Each head line says file:line and the window. A game name (place, creature, item) takes ClassicUA's word, then
#   UALL Forever's (lesson 9); none: say it without the name.
"""
DATA_HEAD = [
    "-- Made by tools/make_ls_text.py build from Leatrix Sounds {ver}. Do not edit: change the review files",
    "-- (local/ls/review_NN.txt) and build again. Only hashes and our Ukrainian.",
    "-- T: key = Ukrainian (Code.<hash>: UADD.Hash of one locale key, the English shown). S: what each slot of a",
    "-- template holds, in order: v value, f free (kept as it is), n game name, t our text.",
    "local _, ns = ...",
    "local T = ns.LS or {}; ns.LS = T",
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
