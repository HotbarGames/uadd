"""Makes UADD_AtlasLoot's Ukrainian from review files, keyed by hashes of AtlasLoot Forever's AL keys.

  python3 tools/make_alf_text.py review [DIR]   write local/alf/review_NN.txt (keeps every UA by key; fills an empty
                                                UA from local/alf/draft_NN.txt, matched by the row's [KEY], else by its
                                                EN; lost edge spaces come back from the key's English)
  python3 tools/make_alf_text.py review --only 3-4 [DIR]   the same, filling only from draft_03, draft_04
  python3 tools/make_alf_text.py build  [DIR]   write UADD_AtlasLoot/data/text01..NN.lua and game.lua
  python3 tools/make_alf_text.py stats  [DIR]   count done / left / refused per batch, and the class counts
  python3 tools/make_alf_text.py check FILE [--skip-unsorted]   refused rows of a draft or review file, with why

AtlasLoot Forever is GPL-2.0. Its English is read from the pin (or DIR, or $UADD_ADDONS_DIR/AtlasLootClassic and its
sibling folders) and goes only into local/alf/ (git-ignored); the data keeps only hashes and our Ukrainian. Each review
row has "#" lines before it: where it sits and the Russian hint of AtlasLoot's own ruRU file (a meaning hint, never
copied). Rules: tools/alf_rules.py; source: tools/alf_source.py; machinery: tools/key_text.py, tools/make_code_text.py.
game.lua: ns.GAME["Code.<hash>"] = U.NameText kind (npc, zone, item, text) for every GAME key, no English: the module
routes those names at runtime and we write none. (The hand-off's "L."/AL-write design is replaced: the module matches
English on AtlasLoot's frames.)
"""
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent
sys.path.insert(0, str(HERE))
import alf_rules as R  # noqa: E402
import alf_source as S  # noqa: E402
import hashtext as H  # noqa: E402
import key_text as K  # noqa: E402
import make_code_text as C  # noqa: E402
from alf_source import addon_dir, source, version  # noqa: E402,F401

NAME = "AtlasLoot Forever"
TOOL = "tools/make_alf_text.py"
LOCAL = ROOT / "local" / "alf"
DATA = ROOT / "UADD_AtlasLoot" / "data"
FILES = 3  # ~526 rows, ~35 KB with their Ukrainian, files of 24 KB / 280 lines: 2 are filled, the 3rd is room
BATCHES = [(1, ""), (2, "")]   # review() sets the real list
HELP = """\
# Keys: Code.<hash> is the hash of the English as shown (an AL key of AtlasLoot, whose English is the key, or a
#   literal English text of its code). The "# ..." lines before a row say where it sits and give a Russian hint
#   (a meaning hint only: never copy it). A text that ends or starts with a space has something glued to it: keep it.
# Slots: v a value (a number), f a free name (a player, a list name, a folder name), n a game name (the line stays
#   English), t another text of ours glued in, u units in English (the line stays English).
# Keep |cff...|r colour codes and line breaks where the English has them. Boss, NPC, zone, item and set names are not
#   here (the game and its Ukrainian addons own them). A game word (Head, Chest, Mana...): the glossary word, G"id".
"""
DATA_HEAD = [
    "-- Made by tools/make_alf_text.py build from AtlasLoot Forever {ver}. Do not edit: change the review files",
    "-- (local/alf/review_NN.txt) and build again. Only hashes and our Ukrainian.",
    "-- T: key = Ukrainian (Code.<hash>: UADD.Hash of the English as shown: an AL key or a literal text of the code).",
    "-- S: what each slot of a template holds, in order: v value, f free (kept as it is), t our text.",
    "local _, ns = ...",
    "local T = ns.ALF or {}; ns.ALF = T",
    "local S = ns.SORT or {}; ns.SORT = S",
]
check, sorts = R.check, R.sorts
SPEC = sys.modules[__name__]
KIND_NAMES = {"n": "npc or boss", "z": "zone", "i": "item", "o": "other", "f": "faction", "c": "class"}


def hint_lines(rows, addon):
    """{row key: ["# ..." lines]}: where the code names the key and AtlasLoot's own Russian text for it."""
    ru = S.ru_hints(addon)
    out = {}
    for key, en, batch, live, note in rows:
        places = ", ".join(f"{f}:{n}" for f, n in live[:3]) + (f" (+{len(live) - 3})" if len(live) > 3 else "")
        lines = [f"# src: {places}"]
        if en in ru:
            lines.append("# ru: " + K.esc(ru[en]).rstrip("]"))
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


def game_lua(addon, ver):
    """The text of data/game.lua: ns.GAME["Code.<hash>"] = U.NameText kind for every GAME key. No English."""
    game = sorted((("Code." + H.djb2(k)), R.GAME_NAME[d]) for k, (c, d, _) in S.classes(addon).items() if c == "game")
    own = {r[0] for r in source(addon)[0]}
    seen = {}
    for key, kind in game:
        if seen.setdefault(key, kind) != kind or key in own:
            raise SystemExit(f"hash clash between a game name and another row: {key}")
    head = [f"-- Made by tools/make_alf_text.py build from AtlasLoot Forever {ver}. Do not edit.",
            "-- G: row key (Code.<hash> of the English) -> U.NameText kind of the game name: npc, zone, item or text.",
            "-- Only hashes: the module asks ClassicUA, then UALL Forever, at runtime; we write no game name.",
            "local _, ns = ...", "local G = ns.GAME or {}; ns.GAME = G",
            'local function Add(kind, list) for _, h in ipairs(list) do G["Code." .. h] = kind end end']
    lines = []
    for kind in sorted({d for _, d in game}):
        hashes = [k[5:] for k, d in game if d == kind]
        for i in range(0, len(hashes), 8):
            lines.append(f'Add("{kind}", {{' + ", ".join(f'"{h}"' for h in hashes[i:i + 8]) + "})")
    return "\n".join(head + lines) + "\n"


def build_names(addon, out_dir=None):
    out_dir = Path(out_dir or DATA)
    out_dir.mkdir(parents=True, exist_ok=True)
    (out_dir / "game.lua").write_text(game_lua(addon, version(addon)), encoding="utf-8", newline="\n")


def stats_extra(addon):
    cl = S.classes(addon)
    own = sum(1 for c, *_ in cl.values() if c == "own")
    stay = sum(1 for c, *_ in cl.values() if c == "stay")
    kinds = {}
    for c, d, _ in cl.values():
        if c == "game":
            kinds[d] = kinds.get(d, 0) + 1
    rows, _ = source(addon)
    lits = sum(1 for r in rows if "." in r[3][0][0] and not r[3][0][0].startswith("AtlasLootClassic_")
               and r[4].startswith(("literal", "a spec")))
    print(f"AL keys {len(cl)}: own {own}, stay {stay}, game {sum(kinds.values())} "
          + ", ".join(f"{KIND_NAMES[k]} {n}" for k, n in sorted(kinds.items()))
          + f"; literal rows {lits}; rows {len(rows)}")


def main(argv):
    code = C.main(SPEC, argv, __doc__)
    if code in (0, 1) and len(argv) > 1 and argv[1] in ("build", "stats"):
        addon = addon_dir(argv[2] if len(argv) > 2 else None)
        if argv[1] == "build":
            build_names(addon)
            print(f"game.lua: {sum(1 for c, *_ in S.classes(addon).values() if c == 'game')} game keys")
        stats_extra(addon)
    return code


if __name__ == "__main__":
    sys.exit(main(sys.argv))
