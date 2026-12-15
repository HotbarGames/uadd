"""Makes UADD_WoWForeverFitness's Ukrainian from review files, keyed by hashes of WoW Forever Fitness's string literals.

  python3 tools/make_wff_text.py review [DIR]   write local/wff/review_NN.txt (keeps every UA by key; fills an empty
                                                UA from the draft files)
  python3 tools/make_wff_text.py build  [DIR]   write UADD_WoWForeverFitness/data/text01..NN.lua
  python3 tools/make_wff_text.py stats  [DIR]   count done / left / refused per batch

WoW Forever Fitness has no licence file: all rights reserved.
Its English is read from the installed addon (or DIR, or $UADD_ADDONS_DIR/WoWForeverFitness) and goes only into local/wff/
(git-ignored). The data keeps only hashes and our Ukrainian. Rules: tools/wff_rules.py; source: tools/wff_source.py
(`python3 tools/wff_source.py all` prints every literal and why it is left out); machinery: tools/key_text.py,
tools/make_code_text.py.
"""
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent
sys.path.insert(0, str(HERE))
import make_code_text as C  # noqa: E402
import wff_rules as R  # noqa: E402
from wff_source import addon_dir, source, version  # noqa: E402,F401

NAME = "WoWForeverFitness"
TOOL = "tools/make_wff_text.py"
LOCAL = ROOT / "local" / "wff"
DATA = ROOT / "UADD_WoWForeverFitness" / "data"
# The TOC lists all of them. 2,526 rows, ~103k English letters: about 12 files by bytes, 14 by lines; the rest is
# room for an update. Raise it with the TOC when full (write_data says so).
FILES = 16
BATCHES = R.BATCHES
HELP = """\
# Keys: Code.<hash> is one string literal of its code (a piece the code glues with .. is its own row).
# Slots: v a value (a number, a time, a date, money), f a player's own name (kept as it is), n a game name
#   (the line stays English), t another text of ours glued in, u a duration in English units (line stays English).
# Plurals: after a number slot write {one|few|many}: %d {квест|квести|квестів}. Never without a number slot.
# A fixed box (tab, tile label, button) has a letter limit in its "# box" line: keep it short.
"""
DATA_HEAD = [
    "-- Made by tools/make_wff_text.py build from WoW Forever Fitness {ver}. Do not edit: change the review files",
    "-- (local/wff/review_NN.txt) and build again. Only hashes and our Ukrainian.",
    "-- T: key = Ukrainian (Code.<hash>: UADD.Hash of one string literal of its code). S: what each slot of a",
    "-- template holds, in order: v value, f free (kept as it is), n game name, t our text.",
    "local _, ns = ...",
    "local T = ns.WFF or {}; ns.WFF = T",
    "local S = ns.SORT or {}; ns.SORT = S",
]
check, sorts = R.check, R.sorts
SPEC = sys.modules[__name__]
DRAFT, HEADER = C.DRAFT, C.HEADER
draft_key, read_drafts, draft_fills, fill_review = C.draft_key, C.read_drafts, C.draft_fills, C.fill_review


def review(rows, folder=None, drafts=None):
    """Review files for `rows` in `folder`, then fill empty UAs from the drafts. (sizes, gone, filled, unmatched)."""
    return C.review(SPEC, rows, folder, drafts)


# Templates with a t, f or p slot (our text, a free name, its plural letter) also go into data/index01..NN.lua for UADD.TextIndex: U.Shapes
# finds such a slot only alone at a line's end, Hash.lua finds it anywhere by the hashes of the pieces around it
# (UADD_WoWForeverFitness/Index.lua). No English: piece lengths and hashes, our Ukrainian, the slot letters.
INDEX_FILES = 2
INDEX_HEAD = ["-- Made by tools/make_wff_text.py build. Do not edit. Only hashes of WoW Forever Fitness's English pieces and",
              "-- our Ukrainian, for UADD.TextIndex (UADD_WoWForeverFitness/Index.lua); s: what each slot holds.",
              "local _, ns = ...", "local I = ns.WFFI or { exact = {}, templates = {} }; ns.WFFI = I",
              "local T = I.templates"]


def index_records(rows, folder=None):
    """[hashtext.template record + its slot letters] of each template with our Ukrainian and a t or f slot (no n/u)."""
    import hashtext as H
    import key_text as K
    from glossary import Glossary
    rev, gl, out = K.read_all(folder or LOCAL), Glossary(), []
    for key, en, *_ in rows:
        ua = rev.get(key, ("", ""))[1]
        letters = "".join(sorts(key, en) or [])
        if not ua.strip() or not H.is_template(en) or not set(letters) & set("tfp") or set(letters) & set("nu?"):
            continue
        full, problems = K.expand(K.restore_edges(en, ua), gl)
        if problems or check(key, en, full):
            continue
        try:
            rec = H.template(en, full, id=key, s=letters)
        except ValueError:
            continue
        if rec:
            out.append(rec)
    return sorted(out, key=lambda t: (-t["lit"], t["id"]))


def write_index(rows, out_dir=None):
    import hashtext as H
    import key_text as K
    lines = ["T[#T + 1] = %s" % H.lua_value({k: v for k, v in t.items() if k != "lit"}) for t in index_records(rows)]
    parts, i, size = [[] for _ in range(INDEX_FILES)], 0, 0
    room = K.MAX_BYTES - len("\n".join(INDEX_HEAD).encode("utf-8")) - 1
    for ln in lines:
        b = len(ln.encode("utf-8")) + 1
        if parts[i] and (size + b > room or len(parts[i]) >= K.MAX_LINES - len(INDEX_HEAD) - 1):
            i, size = i + 1, 0
            if i == INDEX_FILES:
                raise SystemExit(f"the index does not fit in {INDEX_FILES} files: raise INDEX_FILES (and the TOC)")
        parts[i].append(ln)
        size += b
    for n, p in enumerate(parts, 1):
        (Path(out_dir or DATA) / f"index{n:02d}.lua").write_text("\n".join(INDEX_HEAD + p) + "\n", encoding="utf-8",
                                                                 newline="\n")
    return len(lines)


def main(argv):
    code = C.main(SPEC, argv, __doc__)
    if not code and argv[1:2] == ["build"]:
        rows, _ = source(addon_dir(argv[2] if len(argv) > 2 else None))
        print(f"index: {write_index(rows)} templates with a t or f slot -> {DATA} (index01.lua ... "
              f"index{INDEX_FILES:02d}.lua)")
    return code


if __name__ == "__main__":
    sys.exit(main(sys.argv))
