"""Reads GTFO's texts for UADD_GTFO: a thin config over tools/lua_literals.py. GTFO has no licence file: all rights reserved.

Nothing here names its English. Left out: FILES_OUT, EXCLUDE, tools/gtfo_rules.py's keep, and news (lesson 43,
tools/news_texts.py). `python3 tools/gtfo_source.py all` prints every literal of its files and why it is left out (for
a look, never into a tracked file); with no argument it prints the rows.
"""
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import hashtext as H  # noqa: E402
import lua_literals as LL  # noqa: E402
import news_texts as N  # noqa: E402
import gtfo_rules as R  # noqa: E402

FOLDER, TOC = "GTFO", "GTFO_Vanilla.toc"          # WoW Forever loads the Vanilla TOC (it has no GTFO.toc)
# Left out: the other locales and the boss names (game names), the parts for other addons (PowerAuras, WeakAuras,
# Recount, Skada: owner's brief), the spell and mob data (game names, ids), and the ignore categories of later
# expansions (Cataclysm and Retail only: never shown in WoW Forever, and their texts are game names).
FILES_OUT = ("Libs/", "libs/", "Localization/esES", "Localization/esMX", "Localization/deDE", "Localization/frFR",
             "Localization/ruRU", "Localization/zhCN", "Localization/zhTW", "Localization/koKR", "Localization/ptBR",
             "Localization/Boss", "Classic/GTFO_PowerAuras", "Classic/GTFO_WeakAuras", "Classic/GTFO_Recount",
             "Classic/GTFO_Skada", "Spells/GTFO_Spells", "Spells/GTFO_Fail", "Classic/GTFO_Mobs",
             "Classic/GTFO_Ignore_Classic")
EXCLUDE = {}
# Its code files show almost no text of their own: their literals are frame names, setting codes, debug and scan prints
# and glue pieces (the chat prefix and the help-line prefixes: UADD_GTFO/Chat.lua reads them as patterns). From them
# only these keys are kept (its texts are in Localization/enUS.lua and Spells/GTFO_Ignore.lua).
ONLY = {
    "GTFO.lua": {"Code.05c5a4b9"},                # the reply to a command it does not know
    "Classic/GTFO_Classic.lua": set(),
}


def addon_dir(arg=None):
    return LL.addon_dir(arg, FOLDER)


def version(addon):
    return LL.toc_version(addon, TOC)


def files(addon):
    return [f for f in LL.toc_files(addon, TOC) if not f.startswith(FILES_OUT)]


def wanted(f, line, key=None):
    if f in ONLY and key is not None and key not in ONLY[f]:
        return False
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
            if wanted(f, line, key):
                kept, reason = (False, left.split(" ")[0]) if left else R.keep(key, en, ctx)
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
            for en, line, left, ctx in LL.literals(a / f):
                kept, reason = (False, left) if left else R.keep("Code." + H.djb2(en), en, ctx)
                print(f, line, H.djb2(en), ("KEEP" if wanted(f, line, "Code." + H.djb2(en)) else "outside") if kept else reason, ctx, repr(en)[:90])
    else:
        rs, w = source(a)
        for r in rs:
            print(r[2], r[0], repr(r[1])[:80], r[3][:2], r[4][:40])
        print(w)
