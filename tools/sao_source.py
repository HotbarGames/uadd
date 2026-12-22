"""Reads SpellActivationOverlay 3.1.5's texts for UADD_SpellActivationOverlay: a thin config over tools/lua_literals.py. SpellActivationOverlay 3.1.5 is MIT (its notice goes with copies).

Nothing here names its English. Left out: FILES_OUT, EXCLUDE, tools/sao_rules.py's keep, and news (lesson 43,
tools/news_texts.py). `python3 tools/sao_source.py all` prints every literal of its files and why it is left out (for
a look, never into a tracked file); with no argument it prints the rows.
"""
import re
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import hashtext as H  # noqa: E402
import lua_literals as LL  # noqa: E402
import news_texts as N  # noqa: E402
import sao_rules as R  # noqa: E402

FOLDER, TOC = "SpellActivationOverlay", "SpellActivationOverlay.toc"
# Files that show nothing (libraries, other locales, data) are left out here; line ranges (first, last) left out are in EXCLUDE below
FILES_OUT = ("Libs/", "libs/", "Locales/", "locales/")
# Only these files show words to players (the rest of the 2400 literals are keys, spell data and dev assertions).
FILES_IN = ("components/tr.lua", "options/InterfaceOptionsPanels.lua", "options/InterfaceOptionsPanels.xml")
# tr.lua: each function has its ["en"] row, then 9 other locales (de fr es ru it pt ko zh zhTW): only en is ours.
# Dead functions (AnyStance 66, whenCastable 96, unknownSpell 276) are left out. Panels .lua: "Build for Developers"
# (dev build, 74) and the test overlay position keys (235-262) are not shown. XML glowOff text (284) never shows.
_EN = (36, 51, 66, 81, 96, 111, 126, 141, 156, 171, 186, 201, 216, 231, 246, 261, 276, 291, 306, 321, 336, 351, 366,
       381, 396, 411, 426, 441, 456, 471, 486, 501, 516, 531, 546)
EXCLUDE = {
    "components/tr.lua": [(1, 33)] + [(n + 1, n + 9) for n in _EN] + [(66, 66), (96, 96), (276, 276)],
    # 86-87 colour, 139-151 icon paths, Low/High name suffixes, 514 a table key
    "options/InterfaceOptionsPanels.lua": [(74, 74), (86, 87), (97, 97), (139, 151), (159, 159), (173, 174), (185, 186),
                                           (200, 201), (212, 213), (225, 226), (237, 238), (249, 250), (267, 274),
                                           (565, 565)],
    "options/InterfaceOptionsPanels.xml": [(284, 284)],
}


def addon_dir(arg=None):
    return LL.addon_dir(arg, FOLDER)


def version(addon):
    return LL.toc_version(addon, TOC)


def files(addon):
    every = [f for f in LL.toc_files(addon, TOC) if not f.startswith(FILES_OUT)]
    shown = [f for f in every if f.replace("\\", "/") in FILES_IN]
    return shown or every       # a made-up addon (the tests) has none of the real files: read them all


def wanted(f, line):
    return not any(a <= line <= b for a, b in EXCLUDE.get(f, []))


def source(addon):
    """(rows, why). rows: (key, English, batch, [(file, line)], note) in batch order; why: {reason: count}."""
    addon = Path(addon)
    if not (addon / TOC).is_file():
        return [], {}
    found, why = {}, {}
    for f in files(addon):
        for en, line, left, ctx in LL.literals(addon / f):
            key = "Code." + H.djb2(en)
            kept, reason = False, "line left out"
            if wanted(f, line):
                kept, reason = (False, left.split(" ")[0]) if left else R.keep(key, en, ctx)
            if not kept:
                why[reason] = why.get(reason, 0) + 1
            elif key in found:
                found[key][3].append((f, line))
            else:
                found[key] = [key, en, R.batch_of(f), [(f, line)], R.note(key, f, ctx)]
    # The XML text="Spell Alerts" label (the literal reader reads .lua only); same key as the Lua hash of its English.
    xml = addon / "options" / "InterfaceOptionsPanels.xml"
    if xml.is_file():
        m = re.search(r'name="\$parentSpellAlertLabel"\s+text="([^"]+)"', xml.read_text(encoding="utf-8", errors="replace"))
        if m:
            k = "Code." + H.djb2(m.group(1))
            found.setdefault(k, [k, m.group(1), R.batch_of("options/InterfaceOptionsPanels.xml"),
                                 [("options/InterfaceOptionsPanels.xml", 297)], R.note(k, "options/InterfaceOptionsPanels.xml", "XML label")])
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
