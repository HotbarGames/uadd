"""Makes UADD_TellMeWhen's Ukrainian from review files, keyed by a hash of TellMeWhen's locale keys.

  python3 tools/make_tmw_text.py review [DIR]   write local/tmw/review_NN.txt (keeps every UA by key; fills an empty
                                                UA from local/tmw/draft_NN.txt, matched by the row's [KEY], else by its
                                                EN; lost edge spaces come back from the key's English)
  python3 tools/make_tmw_text.py review --only 3-4 [DIR]   the same, filling only from draft_03, draft_04
  python3 tools/make_tmw_text.py build  [DIR]   write UADD_TellMeWhen/data/text01..NN.lua
  python3 tools/make_tmw_text.py stats  [DIR]   count done / left / refused per batch
  python3 tools/make_tmw_text.py check FILE [--skip-unsorted]   refused rows of a draft or review file, with why

TellMeWhen is GPL-3.0. Its English is read from the pin (or DIR, or $UADD_ADDONS_DIR/TellMeWhen) and goes only into
local/tmw/ (git-ignored); the data keeps only hashes and our Ukrainian. Each review row has "#" lines before it:
the source files and lines, the Russian hint of TellMeWhen's own ruRU file (a meaning hint, never copied). Rules:
tools/tmw_rules.py; source: tools/tmw_source.py; machinery: tools/key_text.py, tools/make_code_text.py.
"""
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent
sys.path.insert(0, str(HERE))
import key_text as K  # noqa: E402
import make_code_text as C  # noqa: E402
import tmw_rules as R  # noqa: E402
import tmw_source as S  # noqa: E402
from tmw_source import addon_dir, source, version  # noqa: E402,F401

NAME = "TellMeWhen"
TOOL = "tools/make_tmw_text.py"
LOCAL = ROOT / "local" / "tmw"
DATA = ROOT / "UADD_TellMeWhen" / "data"
FILES = 12  # ~1990 keys, ~250 KB of Ukrainian in files of 24 KB / 280 lines: ~10 are used, the rest is room
BATCHES = [(n, "") for n in range(1, 9)]   # review() sets the real list (the batches are cut from the rows)
HELP = """\
# Keys: L.<hash> is one key of TellMeWhen's locale table; the "# ..." line before a row names it, its source files
#   and a Russian hint (a meaning hint only: never copy it). A "# box" line gives a letter limit: keep it.
# Slots: v a value (a number), f a free name (the player, an icon, group or profile name, text the player typed),
#   n a game name or a game text (a spell name: the line stays English unless the game's Ukrainian name is known),
#   t another text of ours glued in (a word of TellMeWhen's table). StaticFormats rows: the EN is the template.
# A text that ends with a space has something glued after it in the code: keep the space at the end.
# Keep |cff...|r colour codes and line breaks where the English has them. Spell, item and zone names come from the
#   game and are not here. A game word (Health, Mana...): the glossary word, G"id".
"""
DATA_HEAD = [
    "-- Made by tools/make_tmw_text.py build from TellMeWhen {ver}. Do not edit: change the review files",
    "-- (local/tmw/review_NN.txt) and build again. Only hashes and our Ukrainian.",
    "-- T: key = Ukrainian (L.<hash>: UADD.Hash of TellMeWhen's locale key). S: what each slot of a template",
    "-- holds, in order: v value, f free (kept as it is), n game name (the line stays English), t our text.",
    "local _, ns = ...",
    "local T = ns.AL or {}; ns.AL = T",
    "local S = ns.SORT or {}; ns.SORT = S",
]
check, sorts = R.check, R.sorts
SPEC = sys.modules[__name__]


def hint_lines(rows, addon):
    """{row key: ["# ..." lines]}: where the code names the key and TellMeWhen's own Russian text for it."""
    ru = S.ru_hints(addon)
    out = {}
    for key, en, batch, live, note in rows:
        lk = S.locale_key(note)
        places = ", ".join(f"{f}:{n}" for f, n in live[:4]) + (f" (+{len(live) - 4})" if len(live) > 4 else "")
        lines = [f"# src: {places}"]
        if lk in ru:
            lines.append("# ru: " + K.esc(ru[lk]).rstrip("]"))
        out[key] = lines
    return out


def review(rows, folder=None, drafts=None, only=None, addon=None):
    """Review files for `rows`, then fill empty UAs from the drafts (only those numbered in `only`, when given),
    then put the hint lines before each row. (sizes, gone, filled, unmatched)."""
    folder = Path(folder or LOCAL)
    global BATCHES
    BATCHES = sorted(R.areas(rows).items())
    flat = [(k, en, b, [("by key", 0)], note) for k, en, b, live, note in rows]   # one section per batch
    sizes, gone = K.review(SPEC, flat, folder)
    fills, unmatched = C.draft_fills(rows, drafts or folder, only)
    filled = C.fill_review(folder, fills)
    hints = hint_lines(rows, addon or addon_dir())
    for p in K.review_files(folder):
        out = []
        for line in p.read_text(encoding="utf-8").split("\n"):
            m = C.HEADER.match(line)
            if m and m.group(1) in hints:
                out += hints[m.group(1)]
            out.append(line)
        p.write_text("\n".join(out), encoding="utf-8", newline="\n")
    return sizes, gone, filled, unmatched


def main(argv):
    return C.main(SPEC, argv, __doc__)


if __name__ == "__main__":
    sys.exit(main(sys.argv))
