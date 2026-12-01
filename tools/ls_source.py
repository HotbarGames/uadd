"""Reads Leatrix Sounds's texts for UADD_LeatrixSounds. Leatrix Sounds has no licence file: all rights reserved.

Nothing here names its English. Its L is key->key (Leatrix_Sounds_Locale.lua), so a shown text is a locale key. A row
is one of:
  - a key of any language block of the locale file (`L["..."] = ...`; the values, other languages, are never read);
  - a literal inside an `L["..."]` lookup of Leatrix_Sounds.lua (a text with no locale key yet);
  - a string value in a SHOWN range of Leatrix_Sounds.lua (a table shown through L[...]: the role label with no key).
Left out: tools/ls_rules.py's STAY and keep, keys whose every use is in an EXCLUDE range, and news (lesson 43,
tools/news_texts.py). The other files (Data, Kits, Creatures: sound paths, kit and model data) show nothing of ours.
A row's places are its uses in Leatrix_Sounds.lua (every literal with the same text), else its locale line.
`python3 tools/ls_source.py all` prints every candidate and why it is left out (for a look, never into a tracked
file); with no argument it prints the rows.
"""
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import hashtext as H  # noqa: E402
import lua_literals as LL  # noqa: E402
import luatok  # noqa: E402
import news_texts as N  # noqa: E402
import ls_rules as R  # noqa: E402

FOLDER, TOC = "Leatrix_Sounds", "Leatrix_Sounds.toc"
MAIN, LOCALE = "Leatrix_Sounds.lua", "Leatrix_Sounds_Locale.lua"
# Files that show nothing of ours: sound file paths and IDs, sound kit and creature model data.
FILES_OUT = ("Leatrix_Sounds_Data.lua", "Leatrix_Sounds_Kits.lua", "Leatrix_Sounds_Creatures.lua")
EXCLUDE = {MAIN: R.EXCLUDE}


def addon_dir(arg=None):
    return LL.addon_dir(arg, FOLDER)


def version(addon):
    return LL.toc_version(addon, TOC)


def files(addon):
    return [f for f in LL.toc_files(addon, TOC) if not f.startswith(FILES_OUT)]


def wanted(f, line):
    return not any(a <= line <= b for a, b, *_ in EXCLUDE.get(f, []))


def _tokens(path):
    return list(luatok.tokens(luatok.read(path))) if Path(path).is_file() else []


def locale_keys(path):
    """{key: first line} of every `L["..."] = ` of the locale file, all language blocks."""
    t, out = _tokens(path), {}
    for i in range(2, len(t) - 2):
        if t[i][0] == luatok.STR and t[i - 1][:2] == (luatok.SYM, "[") and t[i - 2][:2] == (luatok.NAME, "L") \
                and t[i + 1][:2] == (luatok.SYM, "]") and t[i + 2][:2] == (luatok.SYM, "="):
            out.setdefault(t[i][1], t[i][2])
    return out


def l_lookups(path):
    """{literal: first line} of every `L["..."]` lookup (not an assignment) of one file."""
    t, out = _tokens(path), {}
    for i in range(2, len(t) - 1):
        if t[i][0] == luatok.STR and t[i - 1][:2] == (luatok.SYM, "[") and t[i - 2][:2] == (luatok.NAME, "L") \
                and t[i + 1][:2] == (luatok.SYM, "]") and not (i + 2 < len(t) and t[i + 2][:2] == (luatok.SYM, "=")):
            out.setdefault(t[i][1], t[i][2])
    return out


def candidates(addon):
    """[(English, [main lines, wanted only], locale line or None, ctx)] of every text that may be a row."""
    addon = Path(addon)
    uses = {}
    shown = set()
    if (addon / MAIN).is_file():
        for en, line, _left, _ctx in LL.literals(addon / MAIN):
            uses.setdefault(en, []).append(line)
            if R.shown_table(line):
                shown.add(en)
    keys = locale_keys(addon / LOCALE)
    names = dict.fromkeys(keys)
    names.update(dict.fromkeys(l_lookups(addon / MAIN)))
    names.update(dict.fromkeys(sorted(shown)))
    out = []
    for en in names:
        lines = sorted(set(uses.get(en, [])))
        out.append((en, [x for x in lines if wanted(MAIN, x)], keys.get(en), bool(lines)))
    return out


def source(addon):
    """(rows, why). rows: (key, English, batch, [(file, line)], note) in batch order; why: {reason: count}."""
    addon = Path(addon)
    if not (addon / TOC).is_file():
        return [], {}
    found, why = {}, {}
    for en, lines, kline, used in candidates(addon):
        key = "Code." + H.djb2(en)
        kept, reason = R.keep(key, en, "L")
        if kept and used and not lines:
            kept, reason = False, "line left out"
        if not kept:
            why[reason] = why.get(reason, 0) + 1
            continue
        places = [(MAIN, x) for x in lines] or [(LOCALE, kline or 0)]
        first = lines[0] if lines else 10 ** 9
        found[key] = [key, en, R.batch_of(first), places, R.note(key, en, places[0][0], lines)]
    rows = N.drop(list(found.values()))
    if len(rows) < len(found):
        why["news"] = len(found) - len(rows)
    order = {r[0]: (r[3][0][0] != MAIN, r[3][0][1]) for r in rows}
    return R.split(sorted(rows, key=lambda r: (r[2], order[r[0]]))), why


if __name__ == "__main__":
    a = addon_dir(sys.argv[2] if len(sys.argv) > 2 else None)
    if len(sys.argv) > 1 and sys.argv[1] == "all":
        for en, lines, kline, used in candidates(a):
            kept, reason = R.keep("Code." + H.djb2(en), en, "L")
            if kept and used and not lines:
                kept, reason = False, "line left out"
            print(H.djb2(en), "KEEP" if kept else reason, lines[:4], kline, repr(en)[:90])
    else:
        rs, w = source(a)
        for r in rs:
            print(r[2], r[0], repr(r[1])[:60], r[3][:2], r[4][:90])
        print(len(rs), "rows", {b: sum(1 for r in rs if r[2] == b) for b in sorted({r[2] for r in rs})}, w)
