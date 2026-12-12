"""Makes UADD_BigWigs's Ukrainian from review files, keyed by hashes of the texts BigWigs draws.

  python3 tools/make_bw_text.py review [DIR]   write local/bw/review_NN.txt (keeps every UA by key; fills an empty
                                               UA from the draft files local/bw/draft_NN.txt; --only 3-5 reads
                                               only those drafts)
  python3 tools/make_bw_text.py build  [DIR]   write UADD_BigWigs/data/text01..NN.lua
  python3 tools/make_bw_text.py stats  [DIR]   count done / left / refused per batch
  python3 tools/make_bw_text.py check FILE [--skip-unsorted]   refused rows of a draft or review file, with why

BigWigs is all rights reserved (its TOC says so).
Its English is read from the pinned addons (or DIR, or $UADD_ADDONS_DIR/BigWigs and its four siblings) and goes only
into local/bw/ (git-ignored). The data keeps only hashes and our Ukrainian. Rules: tools/bw_rules.py, tools/bw_sorts.py;
source: tools/bw_source.py (`python3 tools/bw_source.py all` prints every place and why it is left out); locale
tables: tools/bw_locale.py; machinery: tools/key_text.py, tools/make_code_text.py.
"""
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent
sys.path.insert(0, str(HERE))
import make_code_text as C  # noqa: E402
import bw_rules as R  # noqa: E402
from bw_source import addon_dir, source, version  # noqa: E402,F401

NAME = "BigWigs"
TOOL = "tools/make_bw_text.py"
LOCAL = ROOT / "local" / "bw"
DATA = ROOT / "UADD_BigWigs" / "data"
FILES = 5  # the TOC lists all of them. 665 rows at about 2x English bytes in Ukrainian ~ 80 KB / 24 KB a file = 4
#            files; the 5th is room for an update. Raise it with the TOC when full (build says so).
BATCHES = R.BATCHES
HELP = """\
# Keys: Code.<hash> of the text as BigWigs draws it (a value of its locale tables, L.key or CL.key; colour codes
#   |c...|r and icons |T...|t stay in the text as they are).
# Slots: v a value (a number, a time), f a name kept as it is (a player, a profile, an addon), n a game name
#   (a spell, a boss, an NPC, a zone: UALL Forever / ClassicUA fill it, else the line stays English), t our text glued in.
# Plurals: this module reads them (the "No plural" line above is the shared head's): after a number slot write
#   {one|few|many}: %d {гравець|гравці|гравців}. Never without a number slot.
# "|4one:other;" is the game's own plural, read by the English rule (1 or not 1): write a form that needs no
#   plural instead (a short unit: с, хв), never |4.
# "# ru:" above a row is BigWigs's own Russian for the same text: a hint for the meaning, never a source to copy.
# A fixed box (tab, tile label, button) has a letter limit in its "# box" line: keep it short.
"""
DATA_HEAD = [
    "-- Made by tools/make_bw_text.py build from BigWigs {ver}. Do not edit: change the review files",
    "-- (local/bw/review_NN.txt) and build again. Only hashes and our Ukrainian.",
    "-- T: key = Ukrainian (Code.<hash>: UADD.Hash of the text as BigWigs draws it, a value of its locale tables).",
    "-- S: what each slot of a template holds, in order: v value, f free (kept as it is), n game name, t our text.",
    "local _, ns = ...",
    "local T = ns.BW or {}; ns.BW = T",
    "local S = ns.SORT or {}; ns.SORT = S",
]
check, sorts = R.check, R.sorts
SPEC = sys.modules[__name__]
DRAFT, HEADER = C.DRAFT, C.HEADER
draft_key, read_drafts, draft_fills, fill_review = C.draft_key, C.read_drafts, C.draft_fills, C.fill_review


def review(rows, folder=None, drafts=None, only=None, hints=None):
    """Review files for `rows` in `folder`, then fill empty UAs from the drafts (only those numbered in `only`, when
    given). (sizes, gone, filled, unmatched). Each row whose locale path BigWigs's Russian has gets a "# ru: ..."
    line just before its header (a hint for the meaning and the slots; a "#" line after the header would cut the
    header's [KEY] off its EN line). `rows` must come from bw_source.source (it fills the paths the hints use)."""
    out = C.review(SPEC, rows, folder, drafts, only)
    if hints is None:
        from bw_source import ru_hints
        hints = ru_hints(addon_dir(None))
    add_hints(Path(folder or LOCAL), hints)
    return out


def add_hints(folder, hints):
    """Put "# ru: <hint>" before each header whose key has one (old hint lines are dropped first)."""
    for p in C.K.review_files(folder):
        lines, out = p.read_text(encoding="utf-8").split("\n"), []
        for line in lines:
            if line.startswith("# ru: "):
                continue
            m = HEADER.match(line)
            if m and hints.get(m.group(1)):
                out.append("# ru: " + C.K.esc(hints[m.group(1)]))
            out.append(line)
        if out != lines:
            p.write_text("\n".join(out), encoding="utf-8", newline="\n")


def main(argv):
    return C.main(SPEC, argv, __doc__)


if __name__ == "__main__":
    sys.exit(main(sys.argv))
