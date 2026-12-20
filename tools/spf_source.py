"""Reads Shortest Path Forever's texts for UADD_ShortestPathForever. Shortest Path Forever is GPL-3.0-or-later.

Its texts live in a private ns.L keyed by English, used in code only as L["<English>"]; so this reads those
tokens (tools/luatok.py), not every literal, and a game global's English fallback (`rawget(_G, "OFF") or "Off"`, a
menu row of the tracker). Left out: FILES_OUT (the embedded ForeverCore library with its own
locale, the locale files, the Data tables of dock, taxi and portal names, which are game names; but the words of a
lift's stops and sites in Data/Transports.lua: dock_words), EXCLUDE, the
rules' keep (tools/spf_rules.py) and news (lesson 43, tools/news_texts.py: UI/WhatsNew.lua; a key it shares with
another file stays). Hard-coded English outside L (developer prints, the chat prefix) stays English.
`python3 tools/spf_source.py all` prints every L key of its files and why one is left out (for a look, never into
a tracked file); with no argument it prints the rows.
"""
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import hashtext as H  # noqa: E402
import lua_literals as LL  # noqa: E402
import luatok as T  # noqa: E402
import news_texts as N  # noqa: E402
import spf_rules as R  # noqa: E402

FOLDER, TOC = "ShortestPathForever", "ShortestPathForever.toc"
FILES_OUT = ("Libs/", "libs/", "Locales/", "locales/", "Data/")
# Files of the embedded ForeverCore library that draw a text on the addon's own windows (its tab tooltip and menu; the
# tracker's right-click menu rows, TrackerHost.lua): read like its own files, though the TOC lists them under Libs/.
# Its other texts stay out.
LIB_FILES = ("Libs/ForeverCore/UI/QuestLogTabs.lua", "Libs/ForeverCore/UI/TrackerHost.lua")
EXCLUDE = {}         # file -> [(first, last)] line ranges left out
DOCKS = "Data/Transports.lua"   # its docks' stop and lift words (dock_words): the only Data texts read


def addon_dir(arg=None):
    return LL.addon_dir(arg, FOLDER)


def version(addon):
    return LL.toc_version(addon, TOC)


def files(addon):
    return [f for f in LL.toc_files(addon, TOC) if not f.startswith(FILES_OUT)] + \
        [f for f in LIB_FILES if (Path(addon) / f).is_file()]


def wanted(f, line):
    return not any(a <= line <= b for a, b in EXCLUDE.get(f, []))


def l_keys(path):
    """(English, line, ctx) for each L["..."] in a file. ctx: the table field it fills, else the call it sits in."""
    toks, calls, out = list(T.tokens(T.read(path))), [], []
    for i, (kind, value, line) in enumerate(toks):
        if kind == T.SYM and value == "(":
            prev = toks[i - 1] if i else None
            calls.append(prev[1] if prev and prev[0] == T.NAME else "")
        elif kind == T.SYM and value == ")" and calls:
            calls.pop()
        elif kind == T.NAME and value == "L" and i + 3 < len(toks) and toks[i + 1][1] == "[" \
                and toks[i + 2][0] == T.STR and toks[i + 3][1] == "]":
            if i and toks[i - 1][1] == "." and not (i > 1 and toks[i - 2][1] == "ns"):
                continue                                       # someone else's .L
            ctx = toks[i - 2][1] if i > 1 and toks[i - 1][1] == "=" and toks[i - 2][0] == T.NAME else \
                (calls[-1] if calls else "")
            out.append((toks[i + 2][1], line, ctx))
        elif kind == T.NAME and value == "rawget" and i + 8 < len(toks) and toks[i + 2][1] == "_G" \
                and toks[i + 4][0] == T.STR and toks[i + 5][1] == ")" and toks[i + 6][1] == "or" \
                and toks[i + 7][0] == T.STR:
            out.append((toks[i + 7][1], line, "global"))     # a game global with its English fallback (a menu row)
    return out


def dock_words(path):
    """(English, line, ctx) of the words a dock's title is made of (Data/Transports.lua, plain data, no L): each
    `name = "..."` (a lift's stop, a tram station) and of each `site = "..."` the part after its comma ("<town>, <lift
    word>") or, with no comma, "%s" and its last word ("<town> lift"). The tracker glues them (Core.lua DockTitle:
    site, a comma, name); UADD_ShortestPathForever/Journey.lua reads them back. Which are ours: spf_rules DOCK_WORDS
    (the rest are places: the zone route's)."""
    if not path.is_file():
        return []
    toks, out = list(T.tokens(T.read(path))), []
    for i in range(len(toks) - 2):
        kind, value, line = toks[i]
        if kind != T.NAME or value not in ("site", "name") or toks[i + 1][1] != "=" or toks[i + 2][0] != T.STR:
            continue
        s = toks[i + 2][1]
        if value == "name":
            out.append((s, line, "dock name"))
        elif ", " in s:
            out.append((s.rsplit(", ", 1)[1], line, "dock site"))
        elif " " in s:
            out.append(("%s " + s.rsplit(" ", 1)[1], line, "dock site"))
    return out


def source(addon):
    """(rows, why). rows: (key, English, batch, [(file, line)], note) in batch order; why: {reason: count}."""
    addon = Path(addon)
    if not (addon / TOC).is_file():
        return [], {}
    found, why = {}, {}
    for en, line, ctx in dock_words(addon / DOCKS):
        key = "Code." + H.djb2(en)
        if key not in R.DOCK_WORDS:
            why["dock place (zone route)"] = why.get("dock place (zone route)", 0) + 1
        elif key in found:
            found[key][3].append((DOCKS, line))
        else:
            found[key] = [key, en, R.batch_of(DOCKS), [(DOCKS, line)], R.note(key, DOCKS, ctx)]
    for f in files(addon):
        for en, line, ctx in l_keys(addon / f):
            key = "Code." + H.djb2(en)
            kept, reason = (R.keep(key, en, ctx) if wanted(f, line) else (False, "line left out"))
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
        for f in files(a):
            for en, line, ctx in l_keys(a / f):
                kept, reason = R.keep("Code." + H.djb2(en), en, ctx)
                print(f, line, H.djb2(en), ("KEEP" if wanted(f, line) else "outside") if kept else reason, ctx,
                      repr(en)[:90])
    else:
        rs, w = source(a)
        for r in rs:
            print(r[2], r[0], repr(r[1])[:80], r[3][:2], r[4][:40])
        print(w)
