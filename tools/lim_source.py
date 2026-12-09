"""Reads Liminal Passage's texts for UADD_LiminalPassage: a thin config over tools/lua_literals.py. Liminal Passage has no licence file: all rights reserved.

Nothing here names its English. Left out: FILES_OUT, EXCLUDE, tools/lim_rules.py's keep, and news (lesson 43,
tools/news_texts.py). Lines the code glues from pieces are rows of their own (GLUED). `python3 tools/lim_source.py all`
prints every literal of its files and why it is left out (for a look, never into a tracked file); with no argument it
prints the rows. Line numbers and pieces: Liminal Passage 0.1.17 (the pin, 2026-12-09).
"""
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import hashtext as H  # noqa: E402
import lua_literals as LL  # noqa: E402
import news_texts as N  # noqa: E402
import lim_rules as R  # noqa: E402

FOLDER, TOC = "LiminalPassage", "LiminalPassage.toc"
# Libraries and other locales show nothing of ours; Data.lua holds the stops' facts (NPC, city, zone names and their
# sources: game names, lesson 9; its evidence lines are built by Logic.lua's pieces, which are rows).
FILES_OUT = ("Libs/", "libs/", "Locales/", "locales/", "Data.lua")
# Line ranges (first, last) left out: the debug print of the /lp debug command (map id, zone and subzone as the
# client gives them, for the addon's author).
EXCLUDE = {"Core.lua": [(456, 456)]}
# Literals lua_literals.py takes for keys, but the addon shows them: the level range's label (W28).
SHOWN = {"Code.be380790"}
# Lines the code glues from pieces (lessons 6, 7): each a row of its own, its parts' English in order, "%s" where the
# code puts a number, a name or our word, so the whole line is one sentence of ours. key -> parts (piece keys and
# "%s"); each slot's letter is in lim_rules.SORTS, the pieces are STAY there (read only inside the whole row).
GLUED = {
    "Code.9e4abda6": ("Code.0e5c527a", "%s", "Code.a6d9b1f9"),                  # S10 the /who wait
    "Code.ee16a4e5": ("Code.0e5c527a", "%s", "Code.0002b618"),                  # W30 the search button's wait
    "Code.c7b86f3b": ("Code.35185959", "%s", "Code.7c6f656f"),                  # S14 searching
    "Code.546bf65c": ("%s", "Code.296a6eec", "%s", "Code.00596ec0", "%s", "Code.0ec930d2"),     # S16 results
    "Code.1cdca951": ("%s", "Code.296a6eec", "%s", "Code.00596ec0", "%s", "Code.0ec930d2", "Code.680aecda"),
    "Code.8f0feddf": ("Code.6009b9e9", "%s", "Code.e1cde083"),                  # S21 whisper opened
    "Code.a741968a": ("Code.d098e938", "%s", "Code.fed50fff"),                  # S29 resting recorded
    "Code.31ee5e3b": ("Code.0dfdf9f5", "%s", "Code.0002b5d3"),                  # S45 open the World Map
    "Code.e7e078d1": ("Code.98095c6e", "%s", "Code.bd1db770"),                  # S53 waypoint set
    "Code.848bbdf3": ("%s", "Code.829c737b"),                                   # W07 scrolls in bags
    "Code.f68e4e63": ("%s", "Code.d7c77deb"),                                   # W08 faction + neutral
    "Code.b43992e3": ("Code.252a7931", "%s", "Code.7e6c11bf"),                  # W34 results' age
    "Code.3392b4c5": ("Code.252a7931", "%s", "Code.7e6c11bf", "Code.194df63c", "%s", "Code.0002b618"),
    "Code.72ab04a1": ("Code.70471fbf", "Code.194df63c", "%s", "Code.0002b618"),  # W34 the hint and the /who wait
    "Code.0f2c013c": ("Code.ed352b04", "%s"),                                   # W44 whisper to
    "Code.a17369b3": ("Code.c6ca09bb", "%s"),                                   # T3 template language
}


def addon_dir(arg=None):
    return LL.addon_dir(arg, FOLDER)


def version(addon):
    return LL.toc_version(addon, TOC)


def files(addon):
    return [f for f in LL.toc_files(addon, TOC) if not f.startswith(FILES_OUT)]


def wanted(f, line):
    return not any(a <= line <= b for a, b in EXCLUDE.get(f, []))


def source(addon):
    """(rows, why). rows: (key, English, batch, [(file, line)], note) in batch order; why: {reason: count}."""
    addon = Path(addon)
    if not (addon / TOC).is_file():
        return [], {}
    found, why, seen = {}, {}, {}
    for f in files(addon):
        for en, line, left, ctx in LL.literals(addon / f):
            key = "Code." + H.djb2(en)
            kept, reason = False, "line left out"
            if wanted(f, line):
                seen.setdefault(key, (en, R.batch_of(f), [(f, line)]))
                kept, reason = ((True, "") if key in SHOWN and key not in R.STAY else
                                (False, left.split(" ")[0]) if left else R.keep(key, en, ctx))
            if not kept:
                why[reason] = why.get(reason, 0) + 1
            elif key in found:
                found[key][3].append((f, line))
            else:
                found[key] = [key, en, R.batch_of(f), [(f, line)], R.note(key, f, ctx)]
    rows = N.drop(list(found.values()))
    if len(rows) < len(found):
        why["news"] = len(found) - len(rows)
    rows += glued(seen, why)
    return R.split(sorted(rows, key=lambda r: r[2])), why


def glued(seen, why):
    """A row per GLUED recipe whose pieces are all read: their English in order, at the first piece's place."""
    out = []
    for key, parts in GLUED.items():
        pieces = [p for p in parts if p != "%s"]
        if any(p not in seen for p in pieces):
            why["glued: a piece gone"] = why.get("glued: a piece gone", 0) + 1
            continue
        en = "".join("%s" if p == "%s" else seen[p][0] for p in parts)
        if any("%" in seen[p][0] for p in pieces) or "Code." + H.djb2(en) != key:
            why["glued: a piece changed"] = why.get("glued: a piece changed", 0) + 1
            continue
        first = seen[pieces[0]]
        out.append([key, en, first[1], list(first[2]), R.note(key, first[2][0][0], "glued in code: one line")])
    return out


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
