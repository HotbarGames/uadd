"""Makes UADD_BetterBlizzFrames's Ukrainian from review files, keyed by hashes of BetterBlizzFrames's texts.

  python3 tools/make_bbf_text.py review [DIR]   write local/bbf/review_NN.txt (keeps every UA by key; fills an empty
                                                UA from the draft files)
  python3 tools/make_bbf_text.py build  [DIR]   write UADD_BetterBlizzFrames/data/text01..NN.lua
  python3 tools/make_bbf_text.py stats  [DIR]   count done / left / refused per batch

BetterBlizzFrames is all rights reserved (its TOC says so).
Its English is read from the installed addon (or DIR, or $UADD_ADDONS_DIR/BetterBlizzFrames) and goes only into local/bbf/
(git-ignored). The data keeps only hashes and our Ukrainian. Rules: tools/bbf_rules.py; source: tools/bbf_source.py
(`python3 tools/bbf_source.py loose` prints drawn literals nobody has judged yet); machinery: tools/key_text.py,
tools/make_code_text.py.
"""
import re
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent
sys.path.insert(0, str(HERE))
import make_code_text as C  # noqa: E402
import bbf_rules as R  # noqa: E402
from bbf_source import addon_dir, source, version  # noqa: E402,F401

NAME = "BetterBlizzFrames"
TOOL = "tools/make_bbf_text.py"
LOCAL = ROOT / "local" / "bbf"
MODULE = ROOT / "UADD_BetterBlizzFrames"
DATA = MODULE / "data"


def toc_data(toc):
    """The data files a TOC text lists, in its order."""
    return re.findall(r"(?m)^data/text\d\d\.lua$", toc.replace("\r", "").replace("\\", "/"))


# how many data files the build may fill: what the module's TOC lists. A build that needs more stops and says so:
# add the lines to the TOC (about 1660 rows: about 200 KB, near 9 files, and two spare for an update)
FILES = len(toc_data((MODULE / "UADD_BetterBlizzFrames.toc").read_text(encoding="utf-8")))
BATCHES = R.BATCHES
HELP = """\
# Keys: Code.<hash> is one whole text, with its \\n and colour codes inside. The note names its L keys, where it shows,
#   what its slots hold, and "box N": at most N letters (a button, a narrow label), codes not counted.
# A slider is drawn as `label: value`: write the label with no colon.
# Slots: v a value (a number, a percent, a time), f a name kept as it is, t another text of ours glued in, n a game
#   name (Ukrainian only when the game's translation has the name, else the line stays English), u a duration.
# Plurals: after a number slot write {one|few|many}: %d {квест|квести|квестів}. Never without a number slot.
# "glued to other text": the code puts it next to another text or a mark, so keep it whole and its edge spaces.
"""
DATA_HEAD = [
    "-- Made by tools/make_bbf_text.py build from BetterBlizzFrames {ver}. Do not edit: change the review files",
    "-- (local/bbf/review_NN.txt) and build again. Only hashes and our Ukrainian.",
    "-- T: key = Ukrainian (Code.<hash>: UADD.Hash of one whole text). S: what each slot of a template holds, in",
    "-- order: v value, f free (kept as it is), n game name, t our text, u a duration in English units.",
    "local _, ns = ...",
    "local T = ns.BBF or {}; ns.BBF = T",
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
