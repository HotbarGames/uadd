"""Reads Baganator's texts for UADD_Baganator: a thin config over tools/lua_literals.py. Baganator is all rights reserved (its LICENSE says so).

Nothing here names its English (locale keys and hashes only). Rows are the values of the enUS block of its
Locales.lua (`L["KEY"] = "..."`), each keyed Code.<hash of the English>: UADD_Baganator swaps them on screen by hash
(the map: local/new-addon/Baganator-map-A.md). Left out: every other locale's block (EXCLUDE), the locale keys
themselves (table keys), KEYS_OUT (by locale key), tools/bgt_rules.py's keep (STAY and the like), and every string
literal of its code files but SHOWN: those are developer prints, errors, frame and option keys, search words, other
addons' and expansions' names (game names, lesson 9), none a text of its own a player reads. News: it has none
(lesson 43; CHANGELOG.md is not read). `python3 tools/bgt_source.py all` prints every literal of its files and why
it is left out (for a look, never into a tracked file); with no argument it prints the rows.
"""
import re
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import hashtext as H  # noqa: E402
import lua_literals as LL  # noqa: E402
import news_texts as N  # noqa: E402
import bgt_rules as R  # noqa: E402

FOLDER, TOC = "Baganator", "Baganator.toc"
LOCALES = "Locales.lua"
FILES_OUT = ("Libs/", "libs/", "Locales/", "locales/")
# Line ranges (first, last) left out by hand: none. Locales.lua is read only inside its enUS block (enus_block: from
# `local L = Locales.enUS` to the next `local L = Locales.<other>`; lines 20-474 in 874), so the other ten locales and
# the table head are out whatever their lines after an update.
EXCLUDE = {}
BLOCK = re.compile(r"^\s*local\s+L\s*=\s*Locales\.(\w+)", re.M)
# Locale keys whose text is never a row of ours, with why (a hash shared with a kept key stays a row by that key).
KEYS_OUT = {f"GROUPING_ERA_{k}": "game name, Era only (item subclass names; on Forever the game gives them)"
            for k in ("0_1", "0_2", "0_3", "0_4", "0_5", "0_6", "0_7", "7_1", "7_2", "7_3", "7_5", "7_6", "7_7",
                      "7_8", "7_9", "7_10", "7_12")}
# Code literals (outside Locales.lua) it shows as its own text, by hash: none in 874 (map A section 2b).
SHOWN = set()


def addon_dir(arg=None):
    return LL.addon_dir(arg, FOLDER)


def version(addon):
    return LL.toc_version(addon, TOC)


def files(addon):
    return [f for f in LL.toc_files(addon, TOC) if not f.startswith(FILES_OUT)]


def enus_block(path):
    """(first, last) line of the enUS block of a Locales.lua (its `local L = Locales.enUS` line excluded), or None."""
    text = LL.luatok.read(path)
    marks = [(text.count("\n", 0, m.start()) + 1, m.group(1)) for m in BLOCK.finditer(text)]
    for i, (line, loc) in enumerate(marks):
        if loc == "enUS":
            end = marks[i + 1][0] - 1 if i + 1 < len(marks) else text.count("\n") + 1
            return line + 1, end
    return None


def wanted(f, line, block=None):
    if f == LOCALES and not (block and block[0] <= line <= block[1]):
        return False
    return not any(a <= line <= b for a, b in EXCLUDE.get(f, []))


def entries(addon, f):
    """(English, line, why left out or '', ctx, locale key or None, wanted) of each literal of one file. In
    Locales.lua a value takes the locale key of the `L["KEY"]` before it on its line; a key-like value there (a short
    name) is judged by the rules, not by its shape."""
    lk, out = None, []
    block = enus_block(Path(addon) / f) if f == LOCALES else None
    for en, line, left, ctx in LL.literals(Path(addon) / f):
        ok = wanted(f, line, block)
        if f == LOCALES:
            if left == "table key":
                lk = (en, line)
                continue
            key = lk[0] if lk and lk[1] == line and ctx == "[...]=" else None
            out.append((en, line, "" if key and left == "key-like" else left, ctx, key, ok))
        else:
            out.append((en, line, left, ctx, None, ok))
    return out


def judge(f, en, left, ctx, lk, ok):
    """(kept, reason left out) of one literal."""
    key = "Code." + H.djb2(en)
    if not ok:
        return False, "other locale or table head" if f == LOCALES else "line left out"
    if f != LOCALES and key not in SHOWN:
        return False, "code literal (dev print, key, name)" if not left else left.split(" ")[0]
    if f == LOCALES and not lk:
        return False, "not a locale value"
    if lk in KEYS_OUT:
        return False, "Era grouping (game name)"
    if left:
        return False, left.split(" ")[0]
    return R.keep(key, en, ctx)


def source(addon):
    """(rows, why). rows: (key, English, batch, [(file, line)], note) in batch order; why: {reason: count}."""
    addon = Path(addon)
    if not (addon / TOC).is_file():
        return [], {}
    found, why = {}, {}
    for f in files(addon):
        for en, line, left, ctx, lk, ok in entries(addon, f):
            key = "Code." + H.djb2(en)
            kept, reason = judge(f, en, left, ctx, lk, ok)
            if not kept:
                why[reason] = why.get(reason, 0) + 1
            elif key in found:
                found[key][3].append((f, line))
                if lk and lk not in found[key][4]:
                    found[key][4] = found[key][4].replace(":", f", {lk}:", 1)
            else:
                found[key] = [key, en, R.batch_of(f, line), [(f, line)], R.note(key, f, ctx, lk)]
    rows = N.drop(list(found.values()))
    if len(rows) < len(found):
        why["news"] = len(found) - len(rows)
    return R.split(sorted(rows, key=lambda r: r[2])), why


if __name__ == "__main__":
    a = addon_dir(sys.argv[2] if len(sys.argv) > 2 else None)
    if len(sys.argv) > 1 and sys.argv[1] == "all":
        for f in files(a):
            for en, line, left, ctx, lk, ok in entries(a, f):
                kept, reason = judge(f, en, left, ctx, lk, ok)
                print(f, line, H.djb2(en), "KEEP" if kept else reason.replace(" ", "_"), lk or ctx or "-",
                      repr(en)[:90])
    else:
        rs, w = source(a)
        for r in rs:
            print(r[2], r[0], repr(r[1])[:80], r[3][:2], r[4][:60])
        print(w)
