"""Reads FitCraft's texts for UADD_FitCraft. FitCraft has no licence file: all rights reserved. Nothing here names its English.

FitCraft has no locale table: every text is built in its code. Rows come from three readers, all from the pinned files:
  1. literals (tools/lua_literals.py): a whole string literal (a setter's text, a data table's title, a format template);
  2. chains (tools/fcr_chains.py): a line glued with `..` becomes one template, each operand that is no literal a slot (%d
     for a number, %s else; `(c and "a" or "b")` gives one row per side); the literals inside a chain are no rows;
  3. composed: the exercise names in every form the addon draws them (fcr_rules.COMPOSE), read from its data tables.
A template's slot sorts come from its operands' code (fcr_rules.OPERAND), or fcr_rules.SORTS by key. A button made by
its MakeButton with a width in pixels gets a letter limit (fcr_rules.MADE, lesson 5).
Left out: FILES_OUT, fcr_rules.OUT ranges and keep(), news (lesson 43). `python3 tools/fcr_source.py all` prints every
literal and why it is left out; `chains` prints every chain (for a look, never into a tracked file).
"""
import re
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import hashtext as H  # noqa: E402
import key_text as K  # noqa: E402
import lua_literals as LL  # noqa: E402
import news_texts as N  # noqa: E402
import fcr_chains as C  # noqa: E402
import fcr_rules as R  # noqa: E402

FOLDER, TOC = "FitCraft", "FitCraft.toc"
FILES_OUT = ("Libs/", "libs/", "Locales/", "locales/")
MADE = re.compile(r'MakeButton\([^,"]+,\s*"[^"]*",\s*(\d+)\s*,')     # a button with its width in pixels


def addon_dir(arg=None):
    return LL.addon_dir(arg, FOLDER)


def version(addon):
    return LL.toc_version(addon, TOC)


def files(addon):
    return [f for f in LL.toc_files(addon, TOC) if not f.startswith(FILES_OUT)]


def key_of(en):
    return "Code." + H.djb2(en)


def scan(addon, f):
    return C.scan(Path(addon) / f)


def composed(addon):
    """[(English, file, line, note)] of the exercise names in each form the addon draws them (R.COMPOSE)."""
    path = Path(addon) / "FitCraft.lua"
    if not path.is_file():
        return []
    text = path.read_text(encoding="utf-8", errors="replace")
    tables = {}
    for name in ("EXERCISES", "SINGULAR", "TIMED_NAMES"):
        m = re.search(r"^%s\s*=\s*\{(.*?)\}" % name, text, re.M | re.S)
        tables[name] = dict(re.findall(r'(\w+)\s*=\s*"([^"]*)"', m.group(1))) if m else {}
    line = {name: text[:text.find(name + " =")].count("\n") + 1 for name in tables}
    out = []
    for form, table, pattern, keys, where, note in R.COMPOSE:
        for k, word in tables.get(table, {}).items():
            if keys and k not in keys:
                continue
            word = word[:1].upper() + word[1:] if form == "capital" else word
            out.append((pattern.replace("{}", word.replace("%", "%%")), where or "FitCraft.lua",
                        line.get(table, 1), f"{note}: {k}"))
    return out


def source(addon):
    """(rows, why). rows: (key, English, batch, [(file, line)], note) in batch order; why: {reason: count}."""
    addon = Path(addon)
    if not (addon / TOC).is_file():
        return [], {}
    found, why = {}, {}

    def add(en, f, line, note):
        key = key_of(en)
        R.limit(key, f, line)
        if key in found:
            found[key][3].append((f, line))
        else:
            found[key] = [key, en, R.batch_of(f, line), [(f, line)], note]

    for f in files(addon):
        for n, text in enumerate((addon / f).read_text(encoding="utf-8", errors="replace").split("\n"), 1):
            m = MADE.search(text)
            if m:
                R.MADE[f, n] = max(4, (int(m.group(1)) - 12) // 6)
        for en, line, left, ctx, codes in scan(addon, f):
            kept, reason = False, "line left out"
            if R.wanted(f, line):
                R.auto_sorts(key_of(en), en, codes)
                kept, reason = (False, left.split(" ")[0]) if left else R.keep(key_of(en), en, ctx)
            if not kept:
                why[reason] = why.get(reason, 0) + 1
                continue
            add(en, f, line, f"{f}:{line}" + (f" ({ctx})" if ctx else ""))
    for en, f, line, note in composed(addon):
        R.auto_sorts(key_of(en), en, ["n"] * len(K.slots(en)))     # its one slot is a number or a total
        add(en, f, line, note)
    for r in found.values():
        r[4] = R.note(r[0], r[4])
    rows = N.drop(list(found.values()))
    if len(rows) < len(found):
        why["news"] = len(found) - len(rows)
    return R.split(sorted(rows, key=lambda r: r[2])), why


if __name__ == "__main__":
    a = addon_dir(sys.argv[2] if len(sys.argv) > 2 else None)
    if len(sys.argv) > 1 and sys.argv[1] in ("all", "chains"):
        for f in files(a):
            for en, line, left, ctx, codes in scan(a, f):
                if sys.argv[1] == "chains" and not ctx.endswith(".."):
                    continue
                kept, reason = (False, left) if left else R.keep(key_of(en), en, ctx)
                print(f, line, H.djb2(en), ("KEEP" if R.wanted(f, line) else "outside") if kept else reason, ctx,
                      repr(en)[:90], codes if codes else "")
    else:
        rs, w = source(a)
        for r in rs:
            print(r[2], r[0], "".join(x or "?" for x in R.sorts(r[0], r[1])), repr(r[1])[:80], r[3][:2], r[4][:40])
        print(len(rs), w)
