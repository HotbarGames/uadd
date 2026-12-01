"""Reads Leatrix Maps's texts for UADD_LeatrixMaps: a thin config over tools/lua_literals.py. Leatrix Maps has no licence file: all rights reserved.

Nothing here names its English. A row is one string literal of Leatrix_Maps.lua or Leatrix_Maps_Icons.lua that the
player sees: a plain literal in a shown call (its helpers MakeCB, MakeTx, MakeWD, MakeSL, CreateButton, CreatePanel,
CreateDropdown, Print ... do L[arg] themselves), or the literal inside an `L["..."]` lookup (lua_literals.py calls
those "table key"; here they count as texts, context "L").
Left out: FILES_OUT (other languages, libraries, map data), EXCLUDE (line ranges: the Games theme, dungeon level and
boss names, the Settings canvas, developer /ltm commands, the arrow tool ... each with why, in tools/lm_rules.py),
tools/lm_rules.py's keep (STAY, GAME names, game-name slots, machine words), and news (lesson 43, tools/news_texts.py).
`python3 tools/lm_source.py all` prints every literal of its files and why it is left out (for a look, never into a
tracked file); `python3 tools/lm_source.py keep` only the kept ones; with no argument it prints the rows.
"""
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import hashtext as H  # noqa: E402
import lua_literals as LL  # noqa: E402
import luatok  # noqa: E402
import news_texts as N  # noqa: E402
import lm_rules as R  # noqa: E402

FOLDER, TOC = "Leatrix_Maps", "Leatrix_Maps.toc"
MAIN, ICONS = "Leatrix_Maps.lua", "Leatrix_Maps_Icons.lua"
# Files that show nothing of ours (map C, section 6):
#   _Locale.lua     the other languages (deDE ... zhTW blocks); English is the key itself
#   _Library.lua    LibStub, CallbackHandler, LibDBIcon, LibDataBroker: no text of its own
#   _Reveal.lua     map tile keys and file numbers
#   _Discovery.lua  area numbers by map (the names come from the game's map API: game names)
# Leatrix_Maps.xml holds two templates with no text; Changelog.txt stays English (lesson 43).
FILES_OUT = ("Libs/", "libs/", "Leatrix_Maps_Locale.lua", "Leatrix_Maps_Library.lua", "Leatrix_Maps_Reveal.lua",
             "Leatrix_Maps_Discovery.lua")
# Line ranges of Leatrix_Maps.lua (1.60.38, the pin) left out, each with why. Checked again on each update
# (tools/test_lm_text.py Rules: PIN, and each range's anchor).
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
    """lua_literals.literals, with each L["..."] key counted as a shown text (context "L"), whatever call it sits in
    (an L lookup inside a SetScript body reads as that call's argument to lua_literals.py)."""
    lk = l_keys(path)
    for en, line, left, ctx in LL.literals(path):
        if (line, en) in lk:
            yield en, line, "", "L"
        else:
            yield en, line, left, ctx


def judge(f, en, line, left, ctx):
    """(key, kept, reason left out) of one literal."""
    key = "Code." + H.djb2(en)
    if not wanted(f, line):
        return key, False, "line left out"
    if left:
        return key, False, left.split(" ")[0]
    return (key, *R.keep(key, en, ctx, f))


def source(addon):
    """(rows, why). rows: (key, English, batch, [(file, line)], note) in batch order; why: {reason: count}."""
    addon = Path(addon)
    if not (addon / TOC).is_file():
        return [], {}
    found, why = {}, {}
    for f in files(addon):
        for en, line, left, ctx in literals(addon / f):
            key, kept, reason = judge(f, en, line, left, ctx)
            if kept and (cap := R.cap_of(key, ctx, en)):
                R.CAP.setdefault(key, cap)
            if not kept:
                why[reason] = why.get(reason, 0) + 1
            elif key in found:
                found[key][3].append((f, line))
            else:
                found[key] = [key, en, R.batch_of(f, line), [(f, line)], None, ctx]
    for r in found.values():
        r[4] = R.note(r[0], *r[3][0], r.pop())
    rows = N.drop(list(found.values()))
    if len(rows) < len(found):
        why["news"] = len(found) - len(rows)
    return R.split(sorted(rows, key=lambda r: (r[2], r[3][0][0] != MAIN, r[3][0][1]))), why


if __name__ == "__main__":
    a = addon_dir(sys.argv[2] if len(sys.argv) > 2 else None)
    if len(sys.argv) > 1 and sys.argv[1] in ("all", "keep"):
        for f in files(a):
            for en, line, left, ctx in literals(a / f):
                key, kept, reason = judge(f, en, line, left, ctx)
                state = "KEEP" if kept else reason
                if sys.argv[1] == "all" or kept:
                    print(f, line, key[5:], state, ctx, repr(en)[:90])
    else:
        rs, w = source(a)
        for r in rs:
            print(r[2], r[0], repr(r[1])[:80], r[3][:2], r[4][:60])
        print(w)
