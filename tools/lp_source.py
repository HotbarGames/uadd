"""Reads Leatrix Plus's texts for UADD_LeatrixPlus: a thin config over tools/lua_literals.py. Leatrix Plus has no licence file: all rights reserved.

Nothing here names its English. A row is one string literal of Leatrix_Plus.lua that the player sees: a plain
literal in a shown call (its helpers MakeCB, MakeTx, CreateButton, Print ... do L[arg] themselves), or the
literal inside an `L["..."]` lookup (lua_literals.py calls those "table key"; here they count as texts).
Left out: FILES_OUT (other languages, the music player's zone and track names, libraries, flight data, minimap
effects, the mute data), EXCLUDE (line ranges: developer /ltp commands, admin test notes, the tooltip body ClassicUA
translates, the music player's page, report data), tools/lp_rules.py's keep (STAY, game-name slots, machine words),
and news (lesson 43, tools/news_texts.py).
`python3 tools/lp_source.py all` prints every literal of its files and why it is left out (for a look, never into a
tracked file); `python3 tools/lp_source.py keep` only the kept ones; with no argument it prints the rows.
"""
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import hashtext as H  # noqa: E402
import lua_literals as LL  # noqa: E402
import luatok  # noqa: E402
import news_texts as N  # noqa: E402
import lp_rules as R  # noqa: E402

FOLDER, TOC = "Leatrix_Plus", "Leatrix_Plus.toc"
MAIN = "Leatrix_Plus.lua"
# Files that show nothing of ours (map C, section 6):
#   _Locale.lua   the other languages (deDE ... zhTW blocks); English is the key itself
#   _Media.lua    the music player's zone, dungeon, track and movie names: game names (lesson 9), and its list
#                 heads the player page compares (lesson 14)
#   _Library.lua  LibStub, CallbackHandler, LibDataBroker, LibDBIcon: errors and library names only
#   _Flight_*.lua flight time data (node names = game names)
#   _Minimap.lua  minimap effect code: no shown text (the effect names live in Leatrix_Plus.lua)
#   _Mute.lua     sound file names and IDs (the Mute panel's labels live in Leatrix_Plus.lua)
FILES_OUT = ("Libs/", "libs/", "Leatrix_Plus_Locale.lua", "Leatrix_Plus_Media.lua", "Leatrix_Plus_Library.lua",
             "Leatrix_Plus_Flight_", "Leatrix_Plus_Minimap.lua", "Leatrix_Plus_Mute.lua")
# Line ranges of Leatrix_Plus.lua (1.60.39, the pin) left out, each with why. Checked again on each update
# (tools/test_lp_text.py Ranges: each range still starts and ends where its anchor says).
EXCLUDE = {MAIN: R.EXCLUDE}


def addon_dir(arg=None):
    return LL.addon_dir(arg, FOLDER)


def version(addon):
    return LL.toc_version(addon, TOC)


def files(addon):
    return [f for f in LL.toc_files(addon, TOC) if not f.startswith(FILES_OUT)]


def wanted(f, line):
    return not any(a <= line <= b for a, b, *_ in EXCLUDE.get(f, []))


def l_keys(path):
    """{(line, literal)} of every `L["..."]` lookup in one file (its private locale table: the text is the key)."""
    t = list(luatok.tokens(luatok.read(path)))
    out = set()
    for i in range(2, len(t) - 1):
        if t[i][0] == luatok.STR and t[i - 1][:2] == (luatok.SYM, "[") and t[i - 2][:2] == (luatok.NAME, "L") \
                and t[i + 1][:2] == (luatok.SYM, "]"):
            out.add((t[i][2], t[i][1]))
    return out


def literals(path):
    """lua_literals.literals, with each L["..."] key counted as a shown text (context "L")."""
    lk = l_keys(path)
    for en, line, left, ctx in LL.literals(path):
        if (line, en) in lk and left in ("table key", "key-like"):
            yield en, line, "", "L"
        else:
            yield en, line, left, ctx


def source(addon):
    """(rows, why). rows: (key, English, batch, [(file, line)], note) in batch order; why: {reason: count}."""
    addon = Path(addon)
    if not (addon / TOC).is_file():
        return [], {}
    found, why = {}, {}
    for f in files(addon):
        for en, line, left, ctx in literals(addon / f):
            key = "Code." + H.djb2(en)
            kept, reason = False, "line left out"
            if wanted(f, line):
                kept, reason = (False, left.split(" ")[0]) if left else R.keep(key, en, ctx)
            if kept and (lim := R.box_limit(ctx, en)):
                R.BOX.add(key)
                R.LONG[key] = min(R.LONG.get(key, lim), lim)
            if not kept:
                why[reason] = why.get(reason, 0) + 1
            elif key in found:
                found[key][3].append((f, line))
            else:
                found[key] = [key, en, R.batch_of(f, line), [(f, line)], R.note(key, f, line, ctx)]
    rows = N.drop(list(found.values()))
    if len(rows) < len(found):
        why["news"] = len(found) - len(rows)
    return R.split(sorted(rows, key=lambda r: (r[2], r[3][0][1]))), why


if __name__ == "__main__":
    a = addon_dir(sys.argv[2] if len(sys.argv) > 2 else None)
    if len(sys.argv) > 1 and sys.argv[1] in ("all", "keep"):
        for f in files(a):
            for en, line, left, ctx in literals(a / f):
                kept, reason = (False, left) if left else R.keep("Code." + H.djb2(en), en, ctx)
                state = ("KEEP" if wanted(f, line) else "outside") if kept else reason
                if sys.argv[1] == "all" or state == "KEEP":
                    print(f, line, H.djb2(en), state, ctx, repr(en)[:90])
    else:
        rs, w = source(a)
        for r in rs:
            print(r[2], r[0], repr(r[1])[:80], r[3][:2], r[4][:40])
        print(w)
