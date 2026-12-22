"""Reads Glowing Bars's texts for UADD_GlowingBars: a thin config over tools/lua_literals.py. Glowing Bars is MIT (its notice goes with copies).

Nothing here names its English. Left out: FILES_OUT, the modules of EXCLUDE_MODULES (line ranges found at each read),
SKIP_CALLS, tools/gb_rules.py's keep, and news (lesson 43, tools/news_texts.py; Glowing Bars has no news file by
name, so its release notes and What's New modules are in EXCLUDE_MODULES). `python3 tools/gb_source.py all` prints
every literal of its files and why it is left out (for a look, never into a tracked file); with no argument it prints
the rows.
"""
import re
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import hashtext as H  # noqa: E402
import lua_literals as LL  # noqa: E402
import news_texts as N  # noqa: E402
import gb_rules as R  # noqa: E402

FOLDER, TOC = "GlowingBars", "GlowingBars.toc"
# Files that show nothing (libraries). Glowing Bars 4.12.2 is one file, GlowingBars.lua: TypeScript compiled by TSTL into
# a table of modules, each opened by a line `["<module name>"] = function(...)`.
FILES_OUT = ("Libs/", "libs/", "Locales/", "locales/")
# Modules left out whole, by name (their line ranges are found at each read, so an update that moves lines moves them
# too; a new module of the addon is read, so drift sees its texts). Each: (pattern, why).
EXCLUDE_MODULES = (
    (r"^lualib_bundle$", "the TypeScript runtime: error texts no player sees"),
    (r"^packages\.@wowkit\.(?:core|wow)\.", "the engine (events, bars, auras, glows): event and frame names, "
                                              "its layout name = the product name"),
    (r"^packages\.@wowkit\.wow-data\.", "spell and item data: SPELL_NAME_HINT is game names (lesson 9)"),
    (r"\.changelog\.|\.whats-new", "What's New and its release notes (lesson 43, lead decision 6)"),
    (r"\.options\.scan-report$", "the scan report pasted into bug reports (lead decision 5)"),
    (r"\.reagents\.reagents_constants$", "reagent item names: game names (Item route)"),
    (r"\.reminders\.class-buffs_constants$", "class buff spell names: game names"),
    (r"\.reminders\.weapon\.weapon-buffs_constants$", "poison and imbue names, matched on the game's text"),
)
# Calls whose literal arguments are never a shown text here: module loads, the addon's own event bus, row ids,
# frame name suffixes, library names, aura filters.
SKIP_CALLS = LL.SKIP_CALLS | {
    "require", "emit", "OnEvent", "error", "describeRow", "describeUsable", "createClassBuff", "addControl",
    "readLibrary", "loader", "getGlobal", "scanAuras", "IsObjectType", "isOn", "isAnsweredTrue", "contains",
    "__TS__StringIncludes", "__TS__Symbol", "__TS__New", "__TS__ArrayMap",
}
EXCLUDE = {}        # file -> [(first, last)] of EXCLUDE_MODULES, filled by exclude(addon)
HEAD = re.compile(r'^\["([^"]+)"\] = function')


def addon_dir(arg=None):
    return LL.addon_dir(arg, FOLDER)


def version(addon):
    return LL.toc_version(addon, TOC)


def files(addon):
    return [f for f in LL.toc_files(addon, TOC) if not f.startswith(FILES_OUT)]


def modules(path):
    """[(name, first line, last line)] of the TSTL modules of one file ([] when it has none)."""
    lines = Path(path).read_text(encoding="utf-8", errors="replace").split("\n")
    heads = [(i + 1, m.group(1)) for i, ln in enumerate(lines) for m in [HEAD.match(ln)] if m]
    return [(name, first, heads[j + 1][0] - 1 if j + 1 < len(heads) else len(lines))
            for j, (first, name) in enumerate(heads)]


def exclude(addon):
    """Fill EXCLUDE from the modules of each file; returns it."""
    EXCLUDE.clear()
    for f in files(addon):
        EXCLUDE[f] = [(a, b) for name, a, b in modules(Path(addon) / f)
                      if any(re.search(rx, name) for rx, _ in EXCLUDE_MODULES)]
    return EXCLUDE


def wanted(f, line):
    return not any(a <= line <= b for a, b in EXCLUDE.get(f, []))


def source(addon):
    """(rows, why). rows: (key, English, batch, [(file, line)], note) in batch order; why: {reason: count}."""
    addon = Path(addon)
    if not (addon / TOC).is_file():
        return [], {}
    found, why = {}, {}
    exclude(addon)
    for f in files(addon):
        mods = modules(addon / f)
        for en, line, left, ctx in LL.literals(addon / f, SKIP_CALLS):
            key = "Code." + H.djb2(en)
            kept, reason = False, "line left out"
            if wanted(f, line):
                kept, reason = (False, left.split(" ")[0]) if left and key not in R.KEEP else R.keep(key, en, ctx)
            if not kept:
                why[reason] = why.get(reason, 0) + 1
            elif key in found:
                found[key][3].append((f, line))
            else:
                mod = next((name for name, a, b in mods if a <= line <= b), "")
                found[key] = [key, en, R.batch_of(f, mod), [(f, line)], R.note(key, f, ctx)]
    rows = N.drop(list(found.values()))
    if len(rows) < len(found):
        why["news"] = len(found) - len(rows)
    return R.split(sorted(rows, key=lambda r: r[2])), why


if __name__ == "__main__":
    a = addon_dir(sys.argv[2] if len(sys.argv) > 2 else None)
    if len(sys.argv) > 1 and sys.argv[1] == "all":
        exclude(a)
        for f in files(a):
            for en, line, left, ctx in LL.literals(a / f, SKIP_CALLS):
                key = "Code." + H.djb2(en)
                kept, reason = (False, left) if left and key not in R.KEEP else R.keep(key, en, ctx)
                print(f, line, H.djb2(en), ("KEEP" if wanted(f, line) else "outside") if kept else reason, ctx, repr(en)[:90])
    else:
        rs, w = source(a)
        for r in rs:
            print(r[2], r[0], repr(r[1])[:80], r[3][:2], r[4][:40])
        print(w)
