"""Makes UADD_DBM's Ukrainian from review files, keyed by hashes of the texts Deadly Boss Mods draws.

  python3 tools/make_dbm_text.py review [DIR]   write local/dbm/review_NN.txt (keeps every UA by key; fills an empty
                                                UA from the draft files)
  python3 tools/make_dbm_text.py build  [DIR]   write UADD_DBM/data/text01..NN.lua
  python3 tools/make_dbm_text.py stats  [DIR]   count done / left / refused per batch

Deadly Boss Mods is all rights reserved (its TOC says so).
Its English is read from the installed addon (or DIR, or $UADD_ADDONS_DIR/DBM-Core) and goes only into local/dbm/
(git-ignored). The data keeps only hashes and our Ukrainian. Rules: tools/dbm_rules.py; source: tools/dbm_source.py
(`python3 tools/dbm_source.py all` prints every literal and why it is left out); machinery: tools/key_text.py,
tools/make_code_text.py.
"""
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent
sys.path.insert(0, str(HERE))
import make_code_text as C  # noqa: E402
import dbm_rules as R  # noqa: E402
from dbm_source import addon_dir, source, version  # noqa: E402,F401

NAME = "DBM-Core"
TOOL = "tools/make_dbm_text.py"
LOCAL = ROOT / "local" / "dbm"
DATA = ROOT / "UADD_DBM" / "data"
FILES = 8  # the TOC lists all of them. 1069 rows at about 2x English bytes in Ukrainian ~ 130 KB / 24 KB a file
#            = 6 files; 7-8 are room for an update. Raise it with the TOC when full (build says so).
BATCHES = R.BATCHES
HELP = """\
# Keys: Code.<hash> of the text as DBM shows it (a locale text, or one literal of its code). Two-level templates
#   (warnings, bars, boss options) are shown flat: "$spell:%s" and ">%s<" read as a plain %s.
# Slots: v a value (a number, a time), f a name kept as it is (a player, a profile, a mod package), n a game name
#   (a spell, a boss, an NPC: UALL Forever / ClassicUA fill it, else the line stays English), t our text glued in.
# "|4one:other;" is the game's own plural, read by the English rule here (1 or not 1): write a form that needs no
#   plural instead (a short unit: с, хв), never three forms.
# "# ru:" above a row is DBM's own Russian for the same text: a hint for the meaning, never a source to copy.
# A fixed box (tab, tile label, button) has a letter limit in its "# box" line: keep it short.
"""
DATA_HEAD = [
    "-- Made by tools/make_dbm_text.py build from Deadly Boss Mods {ver}. Do not edit: change the review files",
    "-- (local/dbm/review_NN.txt) and build again. Only hashes and our Ukrainian.",
    "-- T: key = Ukrainian (Code.<hash>: UADD.Hash of the text as DBM draws it; $spell:%s and >%s< read as %s).",
    "-- S: what each slot of a template holds, in order: v value, f free (kept as it is), n game name, t our text.",
    "local _, ns = ...",
    "local T = ns.DBM or {}; ns.DBM = T",
    "local S = ns.SORT or {}; ns.SORT = S",
]
check, sorts = R.check, R.sorts
SPEC = sys.modules[__name__]
DRAFT, HEADER = C.DRAFT, C.HEADER
draft_key, read_drafts, draft_fills, fill_review = C.draft_key, C.read_drafts, C.draft_fills, C.fill_review


def review(rows, folder=None, drafts=None, hints=None):
    """Review files for `rows` in `folder`, then fill empty UAs from the drafts. (sizes, gone, filled, unmatched).
    Each row whose locale key DBM's Russian has gets a "# ru: ..." line just before its header (a hint for the
    meaning and the slots; a "#" line after the header would cut the header's [KEY] off its EN line)."""
    out = C.review(SPEC, rows, folder, drafts)
    if hints is None:
        from dbm_source import ru_hints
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
