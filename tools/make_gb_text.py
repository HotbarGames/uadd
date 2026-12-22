"""Makes UADD_GlowingBars's Ukrainian from review files, keyed by hashes of Glowing Bars's string literals.

  python3 tools/make_gb_text.py review [DIR]   write local/gb/review_NN.txt (keeps every UA by key; fills an empty
                                                UA from the draft files)
  python3 tools/make_gb_text.py build  [DIR]   write UADD_GlowingBars/data/text01..NN.lua
  python3 tools/make_gb_text.py stats  [DIR]   count done / left / refused per batch

Glowing Bars is MIT (its notice goes with copies).
Its English is read from the installed addon (or DIR, or $UADD_ADDONS_DIR/GlowingBars) and goes only into local/gb/
(git-ignored). The data keeps only hashes and our Ukrainian. Rules: tools/gb_rules.py; source: tools/gb_source.py
(`python3 tools/gb_source.py all` prints every literal and why it is left out); machinery: tools/key_text.py,
tools/make_code_text.py.
"""
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent
sys.path.insert(0, str(HERE))
import make_code_text as C  # noqa: E402
import gb_rules as R  # noqa: E402
from gb_source import addon_dir, source, version  # noqa: E402,F401

NAME = "GlowingBars"
TOOL = "tools/make_gb_text.py"
LOCAL = ROOT / "local" / "gb"
DATA = ROOT / "UADD_GlowingBars" / "data"
FILES = 7  # the TOC lists all of them; the last ones are room for an update (617 rows of 4.12.2 need about 5:
#            24000 bytes and 280 lines a file)
BATCHES = R.BATCHES
HELP = """\
# Keys: Code.<hash> is one string literal of its code (a piece the code glues with .. is its own row).
# Slots: v a value (a number, a time, a date, money), f a player's own name (kept as it is), n a game name
#   (the line stays English), t another text of ours glued in, u a duration in English units (line stays English).
# Plurals: after a number slot write {one|few|many}: %d {квест|квести|квестів}. Never without a number slot.
# A fixed box (tab, tile label, button) has a letter limit in its "# box" line: keep it short.
"""
DATA_HEAD = [
    "-- Made by tools/make_gb_text.py build from Glowing Bars {ver}. Do not edit: change the review files",
    "-- (local/gb/review_NN.txt) and build again. Only hashes and our Ukrainian.",
    "-- T: key = Ukrainian (Code.<hash>: UADD.Hash of one string literal of its code). S: what each slot of a",
    "-- template holds, in order: v value, f free (kept as it is), n game name, t our text.",
    "local _, ns = ...",
    "local T = ns.GB or {}; ns.GB = T",
    "local S = ns.SORT or {}; ns.STAY = ns.STAY or {}; ns.SORT = S",
]


def _stay_lines(keys, width=110):
    """ns.STAY: the hashes tools/gb_rules.py STAY keeps English (group names, the title...), for U.Missed (Module.lua
    Keep): they never show as missed. A few lines in each data file's head (no file needs another)."""
    out, line = [], []
    for k in sorted(keys):
        if line and len(", ".join(line + [f'"{k}"'])) > width:
            out.append(line)
            line = []
        line.append(f'"{k}"')
    if line:
        out.append(line)
    return [f"for _, k in ipairs({{ {', '.join(x)} }}) do ns.STAY[k] = true end" for x in out]


DATA_HEAD += _stay_lines(R.STAY)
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
