"""Reads Forever UwU's texts for UADD_ForeverUwU: a thin config over tools/lua_literals.py. Forever UwU is GPL-3.0.

Nothing here names its English. Left out: FILES_OUT, EXCLUDE, tools/uwu_rules.py's keep, and news (lesson 43,
tools/news_texts.py). `python3 tools/uwu_source.py all` prints every literal of its files and why it is left out (for
a look, never into a tracked file); with no argument it prints the rows.
"""
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import hashtext as H  # noqa: E402
import lua_literals as LL  # noqa: E402
import news_texts as N  # noqa: E402
import uwu_rules as R  # noqa: E402

FOLDER, TOC = "ForeverUwU", "ForeverUwU.toc"
# Files that show nothing of ours: libraries; its clip lists (Sounds.lua, Emotes.lua); the floating captions
# (Captions.lua, Bubble.lua: Mochiy Pop One, decision 2); the creator's tooltip line (CreatorTooltip.lua, decision 3).
FILES_OUT = ("Libs/", "libs/", "Locales/", "locales/", "Sounds.lua", "Emotes.lua", "Captions.lua", "Bubble.lua",
             "CreatorTooltip.lua")
EXCLUDE = {}        # by content instead (lesson 71 again): uwu_rules.ONLY, STAY, MOCHIY


def addon_dir(arg=None):
    return LL.addon_dir(arg, FOLDER)


def version(addon):
    return LL.toc_version(addon, TOC)


def files(addon):
    return [f for f in LL.toc_files(addon, TOC) if not f.startswith(FILES_OUT)]


def wanted(f, line):
    return not any(a <= line <= b for a, b in EXCLUDE.get(f, []))


def synth(every, f, parts, letters, where):
    """One glued line as it shows (uwu_rules.SYNTH), or None when a piece is gone from the addon. Its slot letters
    go into uwu_rules.SORTS under its key."""
    out, lines = [], []
    for p in parts:
        if p.startswith("Code."):
            if p not in every:
                return None
            out.append(every[p][0])
            lines.append(every[p][2])
        else:
            out.append(p)
    en = "".join(out)
    key = "Code." + H.djb2(en)
    if letters:
        R.SORTS.setdefault(key, letters)
    return [key, en, R.batch_of(f), [(f, lines[0] if lines else 0)], where]


def source(addon):
    """(rows, why). rows: (key, English, batch, [(file, line)], note) in batch order; why: {reason: count}."""
    addon = Path(addon)
    if not (addon / TOC).is_file():
        return [], {}
    found, why, every = {}, {}, {}
    for f in files(addon):
        for en, line, left, ctx in LL.literals(addon / f):
            key = "Code." + H.djb2(en)
            every.setdefault(key, (en, f, line))
            kept, reason = False, "line left out"
            if f in R.ONLY and key not in R.ONLY[f]:
                kept, reason = False, "not shown (ONLY)"
            elif wanted(f, line):
                kept, reason = (False, left.split(" ")[0]) if left else R.keep(key, en, ctx)
            if not kept:
                why[reason] = why.get(reason, 0) + 1
            elif key in found:
                found[key][3].append((f, line))
            else:
                found[key] = [key, en, R.batch_of(f), [(f, line)], R.note(key, f, ctx)]
    for f, parts, letters, where in R.SYNTH:
        row = synth(every, f, parts, letters, where)
        if row is None:
            why["glued line gone"] = why.get("glued line gone", 0) + 1
        elif row[0] not in found:
            found[row[0]] = row
    rows = N.drop(list(found.values()))
    if len(rows) < len(found):
        why["news"] = len(found) - len(rows)
    return R.split(sorted(rows, key=lambda r: r[2])), why


if __name__ == "__main__":
    a = addon_dir(sys.argv[2] if len(sys.argv) > 2 else None)
    if len(sys.argv) > 1 and sys.argv[1] == "all":
        for f in files(a):
            for en, line, left, ctx in LL.literals(a / f):
                kept, reason = (False, left) if left else R.keep("Code." + H.djb2(en), en, ctx)
                print(f, line, H.djb2(en), ("KEEP" if wanted(f, line) else "outside") if kept else reason, ctx, repr(en)[:90])
    else:
        rs, w = source(a)
        for r in rs:
            print(r[2], r[0], repr(r[1])[:80], r[3][:2], r[4][:40])
        print(w)
