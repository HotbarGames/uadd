"""Reads Syndicator's texts for UADD_Syndicator: a thin config over tools/lua_literals.py. Syndicator is all rights reserved (its TOC says so).

Rows: the enUS block of Locales.lua, by locale key (every key but the search words L.KEYWORD_* and the brand), and
the shown literals of its code (the /syn remove and hide replies, the unknown-command reply, the builder's item level
chip labels). Nothing here names its English. Left out: FILES_OUT, WHOLE_OUT, the other locales' blocks, the /syn
developer commands (DEV_FUNCS), tools/syn_rules.py's keep, and news (lesson 43, tools/news_texts.py).
`python3 tools/syn_source.py all` prints every literal of its files and why it is left out (for a look, never into a
tracked file); with no argument it prints the rows.
"""
import re
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import hashtext as H  # noqa: E402
import lua_literals as LL  # noqa: E402
import news_texts as N  # noqa: E402
import syn_rules as R  # noqa: E402

FOLDER, TOC = "Syndicator", "Syndicator.toc"
LOCALES = "Locales.lua"
FILES_OUT = ("Libs/", "libs/", "Locales/", "locales/")
# files whose literals no player reads as text: the search engine's words are compared with what players type
# (lesson 14, map B section 4)
WHOLE_OUT = {"Search/CheckItem.lua": "search words (compared and typed: stay English, lesson 14)"}
# /syn commands for developers and power users (lead, stage 1): config, debug, timers, version replies stay English
DEV_FUNCS = {"Core/SlashCmd.lua": ("Config", "Debug", "Timers", "Version")}
EXCLUDE = {}        # file -> [(first, last)] line ranges left out (none fixed: ranges are found, see ranges())
LKEY = re.compile(r'^\s*L\["([A-Za-z0-9_]+)"\]\s*=')


def addon_dir(arg=None):
    return LL.addon_dir(arg, FOLDER)


def version(addon):
    return LL.toc_version(addon, TOC)


def files(addon):
    return [f for f in LL.toc_files(addon, TOC) if not f.startswith(FILES_OUT)]


def enus(addon):
    """{line: locale key} of Locales.lua's enUS block (from `local L = Locales.enUS` to the next locale)."""
    p = Path(addon) / LOCALES
    if not p.is_file():
        return {}
    out, inside = {}, False
    for n, text in enumerate(p.read_text(encoding="utf-8", errors="replace").split("\n"), 1):
        m = re.match(r"\s*local\s+L\s*=\s*Locales\.(\w+)", text)
        if m:
            inside = m.group(1) == "enUS"
            continue
        k = LKEY.match(text)
        if inside and k:
            out[n] = k.group(1)
    return out


def ranges(addon, f):
    """Line ranges left out of file `f`: EXCLUDE, and each DEV_FUNCS function up to its closing `end`."""
    out = list(EXCLUDE.get(f, []))
    names = DEV_FUNCS.get(f)
    if names:
        lines = (Path(addon) / f).read_text(encoding="utf-8", errors="replace").split("\n")
        rx = re.compile(r"^function\s+[\w.]*\.(%s)\s*\(" % "|".join(names))
        for i, text in enumerate(lines):
            if rx.match(text):
                end = next((j for j in range(i + 1, len(lines)) if re.match(r"^end\b", lines[j])), len(lines) - 1)
                out.append((i + 1, end + 1))
    return out


def judge(addon, f, en, line, left, ctx, locale, cut):
    """(kept, reason left out, context) for one literal."""
    key = "Code." + H.djb2(en)
    if f in WHOLE_OUT:
        return False, WHOLE_OUT[f], ctx
    if f == LOCALES:
        if line not in locale:
            return False, "not enUS", ctx
        if left.startswith("table"):
            return False, "table", ctx                     # the key itself; its value goes by key (L.ALL_UPPER is no machine word)
        kept, why = R.keep_locale(key, locale[line])
        return kept, why, "L." + locale[line]
    if any(a <= line <= b for a, b in cut):
        return False, "developer command", ctx
    if left:
        return False, left.split(" ")[0], ctx
    kept, why = R.keep(key, en, ctx)
    return kept, why, ctx


def literals(addon):
    """(file, English, line, kept, reason, context) of every literal of its files."""
    addon = Path(addon)
    locale = enus(addon)
    for f in files(addon):
        cut = ranges(addon, f)
        for en, line, left, ctx in LL.literals(addon / f):
            yield (f, en, line, *judge(addon, f, en, line, left, ctx, locale, cut))


def source(addon):
    """(rows, why). rows: (key, English, batch, [(file, line)], note) in batch order; why: {reason: count}."""
    addon = Path(addon)
    if not (addon / TOC).is_file():
        return [], {}
    found, why = {}, {}
    for f, en, line, kept, reason, ctx in literals(addon):
        key = "Code." + H.djb2(en)
        if not kept:
            why[reason] = why.get(reason, 0) + 1
        elif key in found:
            found[key][3].append((f, line))
        else:
            found[key] = [key, en, R.batch_of(f), [(f, line)], R.note(key, f, ctx)]
    rows = N.drop(list(found.values()))
    if len(rows) < len(found):
        why["news"] = len(found) - len(rows)
    return R.split(sorted(rows, key=lambda r: r[2])), why


if __name__ == "__main__":
    a = addon_dir(sys.argv[2] if len(sys.argv) > 2 else None)
    if len(sys.argv) > 1 and sys.argv[1] == "all":
        for f, en, line, kept, reason, ctx in literals(a):
            print(f, line, H.djb2(en), "KEEP" if kept else reason, ctx, repr(en)[:90])
    else:
        rs, w = source(a)
        for r in rs:
            print(r[2], r[0], repr(r[1])[:80], r[3][:2], r[4][:40])
        print(w)
