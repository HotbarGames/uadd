"""Makes UADD_EllesmereUI's Ukrainian from review files, keyed by hashes of EllesmereUI's string literals.

  python3 tools/make_eui_text.py review [DIR]   write local/eui/review_NN.txt (keeps every UA by key; fills an empty
                                                UA from the draft files, ALL of them: a UA cleared on purpose
                                                comes back from an old draft that still has it)
  python3 tools/make_eui_text.py review --only 28-31 [DIR]   the same, filling only from draft_28..draft_31.txt
  python3 tools/make_eui_text.py build  [DIR]   write UADD_EllesmereUI/data/text01..NN.lua
  python3 tools/make_eui_text.py stats  [DIR]   count done / left / refused per batch
  python3 tools/make_eui_text.py names  [DIR]   print the whole-game-name rows (key, kind, English, where) to judge;
                                                build writes their keys and kinds to data/names.lua (NO_NAME:
                                                tools/eui_rules.py)

EllesmereUI is all rights reserved (its TOC says so).
Its English is read from the installed addon (or DIR, or $UADD_ADDONS_DIR/EllesmereUI) and goes only into local/eui/
(git-ignored). The data keeps only hashes and our Ukrainian. Rules: tools/eui_rules.py; source: tools/eui_source.py
(`python3 tools/eui_source.py all` prints every literal and why it is left out); machinery: tools/key_text.py,
tools/make_code_text.py.
"""
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent
sys.path.insert(0, str(HERE))
import make_code_text as C  # noqa: E402
import eui_rules as R  # noqa: E402
from eui_source import addon_dir, source, version  # noqa: E402,F401

NAME = "EllesmereUI"
TOOL = "tools/make_eui_text.py"
LOCAL = ROOT / "local" / "eui"
DATA = ROOT / "UADD_EllesmereUI" / "data"
FILES = 40  # the TOC lists all of them (9.5k keys fit in ~30 files of 280 lines / 24 KB); the last are room for an update
BATCHES = R.BATCHES
HELP = """\
# Keys: Code.<hash> is one string literal of its code (a piece the code glues with .. is its own row).
# Slots: v a value (a number, a time, a date, money), f a player's own name (kept as it is), n a game name
#   (filled from ClassicUA or UALL Forever at runtime; none has it: the line stays English), t another text of ours glued in, u a duration in English units (line stays English).
# Plurals: after a number slot write {one|few|many}: %d {квест|квести|квестів}. Never without a number slot.
# A fixed box (tab, tile label, button) has a letter limit in its "# box" line: keep it short.
"""
DATA_HEAD = [
    "-- Made by tools/make_eui_text.py build from EllesmereUI {ver}. Do not edit: change the review files",
    "-- (local/eui/review_NN.txt) and build again. Only hashes and our Ukrainian.",
    "-- T: key = Ukrainian (Code.<hash>: UADD.Hash of one string literal of its code). S: what each slot of a",
    "-- template holds, in order: v value, f free (kept as it is), n game name, t our text.",
    "local _, ns = ...",
    "local T = ns.EUI or {}; ns.EUI = T",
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


NAMES_FILE = DATA / "names.lua"
NAMES_HEAD = [
    "-- Made by tools/make_eui_text.py build from EllesmereUI {ver}. Do not edit: see tools/eui_rules.py (NO_NAME).",
    "-- Rows EllesmereUI draws that are one whole game name, by kind: U.NameText gives a source's Ukrainian",
    "-- (ClassicUA, then UALL Forever) at runtime, else the English stays. Only hashes and kinds.",
    "local _, ns = ...",
    "local N = ns.EUI_NAMES or {}; ns.EUI_NAMES = N",
]


def name_marks(rows):
    """[(key, kind)] of the whole-name rows, or None when UALL Forever's tables are not there (keep the file)."""
    import key_text as K
    from game_names_src import uallf_names
    names = uallf_names()
    if not names:
        return None
    have = {k for k, v in K.read_all(LOCAL).items() if v[1].strip()}
    return R.name_rows(rows, have, names)


def write_names(marks, ver):
    lines = [h.replace("{ver}", str(ver)) for h in NAMES_HEAD] + [f'N["{k}"] = "{kind}"' for k, kind in marks]
    NAMES_FILE.write_text("\n".join(lines) + "\n", encoding="utf-8", newline="\n")


def main(argv):
    if argv[1:2] == ["names"]:                    # the candidates, to judge (stdout only; English never stored)
        addon = addon_dir(argv[2] if len(argv) > 2 else None)
        rows, _ = source(addon)
        marks = name_marks(rows)
        if marks is None:
            print("UALL Forever's name tables not found (set UALLF_DIR)")
            return 1
        en = {r[0]: (r[1], r[4]) for r in rows}
        for k, kind in marks:
            print(f"{k}\t{kind}\t{en[k][0]}\t{en[k][1]}")
        print(f"{len(marks)} whole-name rows; {len(R.NO_NAME)} in NO_NAME")
        return 0
    code = C.main(SPEC, argv, __doc__)
    if argv[1:2] == ["build"]:
        addon = addon_dir(argv[2] if len(argv) > 2 else None)
        rows, _ = source(addon)
        marks = name_marks(rows) if rows else None
        if marks is None:
            print(f"names: UALL Forever's tables or {NAME} not found: {NAMES_FILE.name} kept as it is")
        else:
            write_names(marks, version(addon))
            print(f"names: {len(marks)} whole-name rows -> {NAMES_FILE}")
    return code


if __name__ == "__main__":
    sys.exit(main(sys.argv))
