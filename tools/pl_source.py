"""Reads Plater's texts for UADD_Plater. Plater has no licence file (all rights reserved): nothing here names its English.

Rows, all keyed "Code." + the hash of the English as drawn, so the runtime only hashes the text it sees:
  - a value of its enUS phrase table (locales/enUS.lua, DF.Language) that a loaded file reads: L["KEY"] / LOC["KEY"]
    (the file's own name for the table), a bare phrase key where DF draws its text (a menu's name=, desc=, a tab's
    text=, DF.Language.GetText), and a literal with an @KEY@ embed (drawn with the phrase in it);
  - a string literal of a loaded file in a place that shows it (tools/pl_rules.py SHOWN_CALLS, SHOWN_FIELDS, and a
    label row's `get = function() return "..." end`);
  - a text the code joins from literals (pl_rules.JOINS) or glues around one (pl_rules.GLUED).
Forever loads Plater_Camelot.toc (Interface 16001). Left out: FILES_OUT, the library texts LIB_PICKS does not
name, tools/pl_rules.py's STAY, and news (lesson 43). `python3 tools/pl_source.py all` prints every text place of its
files and why it is left out (for a look, never into a tracked file); with no argument it prints the rows.
"""
import re
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import hashtext as H  # noqa: E402
import lua_literals as LL  # noqa: E402
import luatok  # noqa: E402
import news_texts as N  # noqa: E402
import pl_rules as R  # noqa: E402

FOLDER, TOC = "Plater", "Plater_Camelot.toc"
LOCALE = "locales/enUS.lua"
LIB = "library (LIB_PICKS only)"
# file or folder prefix -> why its texts are left out
FILES_OUT = {
    "libs/": LIB, "locales/": "locale file (enUS read as the phrase table)",
    "Plater_ChangeLog.lua": "news (lesson 43)",
    "Plater_ScriptLibrary.lua": "script library: names, descriptions, options saved into the profile, matched by name (lesson 14)",
    "Plater_Logs.lua": "logs (developer)", "Plater_Profiling.lua": "profiling report (developer)",
    "Plater_DebugFrames.lua": "debug and test commands (developer)", "Plater_API.lua": "API notes (no window)",
    "Plater_Docs.lua": "API notes (no window)", "Definitions.lua": "type notes",
    "Plater_DefaultSettings.lua": "defaults saved into the profile (lesson 14)", "Plater_Data.lua": "data",
    "Plater_PerformanceUnits.lua": "data", "Plater_Interrupts.lua": "data", "util/": "number abbreviations (plates)",
}
# library files whose texts show in Plater's windows: file -> the contexts kept (pl_source all shows the rest)
LIB_PICKS = {"libs/DF/slider.lua": {"have_tooltip="}, "libs/DF/cooltip.lua": {"AddLine"}, "libs/DF/panel.lua": set(),
             "libs/DF/tabcontainer.lua": set(), "libs/DF/editor.lua": set(), "libs/DF/auras.lua": set(),
             "libs/DF/textentry.lua": set(), "libs/DF/dropdown.lua": set()}
# file -> [(first line's code, group)]: a literal takes the group of the last anchor above it (batches only; a lost
# anchor leaves its rows in the file's group, test_pl_text finds it)
AREAS = {"Plater_OptionsPanel.lua": [("local debuff_options = {", 2), ("local options_table1 = {", 1),
                                     ("local options_table3 = {", 3), ("local experimental_options = {", 1)]}
# the options window's tab list: (file, first line's code, last line's code); its text= are tab buttons (R.TAB)
TABS = ("Plater_OptionsPanel.lua", 'CreateTabContainer (f, "Plater Options"', "frame_options, hookList, languageInfo)")
GETTER = re.compile(r"""\bget\s*=\s*function\s*\(\s*\)\s*return\s*("(?:[^"\\]|\\.)*"|'(?:[^'\\]|\\.)*')""")
WIDTH = re.compile(r"(?:Create|New)Button\s*\([^,()]*,[^,()]*,\s*(\d+)\s*,\s*\d+\s*,\s*$")
SKIP = ("compare", "call ", "table key", "field ")       # a phrase key in such a place is no shown text


def addon_dir(arg=None):
    return LL.addon_dir(arg, FOLDER)


def version(addon):
    """The version line Forever loads (`[AllowLoadGameType camelot]`), else the first."""
    p = Path(addon) / TOC
    text = p.read_text(encoding="utf-8-sig", errors="replace") if p.is_file() else ""
    m = re.search(r"^## Version:\s*(\S+).*camelot", text, re.M) or re.search(r"^## Version:\s*(\S+)", text, re.M)
    return m.group(1) if m else "?"


def out_reason(f):
    return "" if f in LIB_PICKS else next((why for p, why in FILES_OUT.items() if f.startswith(p)), "")


def files(addon):
    """Files the client loads (TOC order) plus the library files of LIB_PICKS."""
    return LL.toc_files(addon, TOC) + [f for f in LIB_PICKS if (Path(addon) / f).is_file()]


def locale(addon):
    """{KEY: English} of the enUS table (the last of a key's two lines wins, as in the client)."""
    p = Path(addon) / LOCALE
    if not p.is_file():
        return {}
    t, out = list(luatok.tokens(luatok.read(p))), {}
    for i in range(len(t) - 5):
        if (t[i][:2] == (luatok.NAME, "L") and t[i + 1][1] == "[" and t[i + 2][0] == luatok.STR and t[i + 3][1] == "]"
                and t[i + 4][1] == "=" and t[i + 5][0] == luatok.STR):
            out[t[i + 2][1]] = t[i + 5][1]
    return out


def loc_uses(path):
    """[(KEY, line)] of each L["KEY"] / LOC["KEY"] (or the file's own name for the phrase table)."""
    text = luatok.read(path)
    names = set(re.findall(r"local\s+(\w+)\s*=\s*[\w.]*Language\.GetLanguageTable", text)) | {"L", "LOC"}
    t = list(luatok.tokens(text))
    return [(t[i + 2][1], t[i + 2][2]) for i in range(len(t) - 3)
            if t[i][0] == luatok.NAME and t[i][1] in names and t[i + 1][1] == "[" and t[i + 2][0] == luatok.STR
            and t[i + 3][1] == "]"]


def anchored(lines, a, b=None, after=0):
    first = next((i + 1 for i, ln in enumerate(lines) if i >= after and a in ln), None)
    if b is None or first is None:
        return first, None
    return first, next((i + 1 for i, ln in enumerate(lines) if i + 1 >= first and b in ln), None)


def getters(line):
    """The texts of a label row's `get = function() return "..." end` on one source line (escapes decoded)."""
    return {v for m in GETTER.finditer(line) for _k, v, _l in luatok.tokens(m.group(1))}


def nth(lines, a, n, b=None):
    """(first, end) lines of the n-th place whose first line holds a (end: the next line holding b, else None)."""
    at = 0
    for _ in range(n):
        first, _e = anchored(lines, a, None, at)
        if first is None:
            return None, None
        at = first
    return (first, anchored(lines, b, None, first - 1)[0]) if b else (first, None)


def join_text(text):
    """One joined text from Lua lines of `x = "..."` / `x = x .. "..." .. expr`: literals as they are, an
    expression %s (the accumulator itself is skipped)."""
    out, var = [], None
    for ln in text.split("\n"):
        t = list(luatok.tokens(ln))
        eq = next((i for i, k in enumerate(t) if k[1] == "="), None)
        if eq is None:
            continue
        var = var or t[eq - 1][1]
        seg, segs = [], []
        for k in t[eq + 1:] + [(luatok.SYM, ".", 0), (luatok.SYM, ".", 0)]:
            seg.append(k)
            if len(seg) >= 2 and seg[-1][1] == seg[-2][1] == "." and seg[-1][0] == seg[-2][0] == luatok.SYM:
                segs.append(seg[:-2])
                seg = []
        for s in segs:
            if len(s) == 1 and s[0][0] == luatok.STR:
                out.append(s[0][1].replace("%", "%%"))
            elif s and not (len(s) == 1 and s[0][1] == var):
                out.append("%s")
    return "".join(out)


def joined(addon, f, lines):
    """Places of the texts pl_rules.JOINS makes in file f."""
    out = []
    for jf, a, b, n, letters in R.JOINS:
        if jf != f:
            continue
        first, end = nth(lines, a, n, b)
        if first is None or end is None:
            raise SystemExit(f"JOINS anchor not found in {f}: the addon changed (lesson 60)")
        whole = join_text("\n".join(lines[first - 1:end - 1]))
        whole = whole if "%s" in whole else whole.replace("%%", "%")
        key = "Code." + H.djb2(whole)
        R.SORTS[key] = letters
        out.append((f, first, whole, key, "", "joined", "lit"))
    return out


def lists(lines, f):
    """[(first, last)] line ranges of pl_rules.LISTS in file f."""
    out = []
    for lf, a in R.LISTS:
        if lf == f:
            first, last = anchored(lines, a, "}")
            if first is None or last is None:
                raise SystemExit(f"LISTS anchor not found in {f}: the addon changed (lesson 60)")
            out.append((first, last))
    return out


def places(addon):
    """Every text place: (file, line, English, key, why left out or "", ctx, kind) in TOC order."""
    addon, loc = Path(addon), locale(addon)
    out = []
    for f in files(addon):
        p = addon / f
        if not p.is_file():
            continue
        whole, lines = out_reason(f), p.read_text(encoding="utf-8", errors="replace").split("\n")
        tabs = anchored(lines, *TABS[1:]) if f == TABS[0] else (None, None)
        ranges = lists(lines, f)
        areas = sorted((anchored(lines, a)[0] or 0, g) for a, g in AREAS.get(f, []))
        group = lambda ln: next((g for at, g in reversed(areas) if at and at <= ln), None)  # noqa: E731
        for key, line in ([] if whole == LIB or f.startswith("locales/") else loc_uses(p)):
            en = loc.get(key)
            out.append((f, line, en or "", "Code." + H.djb2(en or key), whole or ("" if en else "not in enUS"),
                        "Loc:" + key, "loc", group(line)))
        for en, line, left, ctx in LL.literals(p):
            if not left and not ctx and en in getters(lines[line - 1]):
                ctx = "get="
            if not left and any(a <= line <= b for a, b in ranges):
                ctx = "list="
            why = whole or (left.split(" ")[0] if left else "")
            if f in LIB_PICKS and not why and ctx not in LIB_PICKS[f]:
                why = "library, not shown by Plater"
            code = "Code." + H.djb2(en)
            if code in R.PICKED:
                why = ""
            if (not whole or f in LIB_PICKS) and not left.startswith(SKIP) and (en in loc or "@" in en):
                out += embeds(f, line, en, loc, ctx, why if why != "key-like" else "", group(line))
                if en in loc:
                    if tabs[0] and tabs[0] <= line <= tabs[1] and ctx == "text=":
                        R.box_of("Code." + H.djb2(loc[en]), loc[en], ctx, tab=True)
                    continue
            if tabs[0] and tabs[0] <= line <= tabs[1] and ctx == "text=":
                R.box_of(code, en, ctx, tab=True)
            m = WIDTH.search(lines[line - 1].split('"')[0]) if ctx in R.BOX_CALLS else None
            if not why and ctx in R.BOX_CALLS:
                R.box_of(code, en, ctx, int(m.group(1)) if m else None)
            out.append((f, line, en, code, why, ctx, "lit", group(line)))
            if code in R.GLUED:
                out.append(glued(f, line, en, group(line)))
        out += [(*j, None) for j in joined(addon, f, lines)]
    return out


def embeds(f, line, en, loc, ctx, why, group):
    """A bare phrase key DF draws (a phrase value) or a literal with @KEY@ in it (drawn with the phrase put in)."""
    if en in loc:
        return [(f, line, loc[en], "Code." + H.djb2(loc[en]), why, "Loc:" + en, "loc", group)]
    shown = re.sub(r"@(\w+)@", lambda m: loc.get(m.group(1), m.group(0)), en)
    return [] if shown == en else [(f, line, shown, "Code." + H.djb2(shown), why, ctx or "embed", "embed", group)]


def glued(f, line, en, group):
    """The place of the whole line the code glues around literal `en` (pl_rules.GLUED): its own key and slot sorts."""
    shape, letters = R.GLUED["Code." + H.djb2(en)]
    whole = shape.replace("{}", en)
    key = "Code." + H.djb2(whole)
    R.SORTS[key] = letters
    return (f, line, whole, key, "", "glued", "lit", group)


def verdict(place, stay):
    f, _line, en, key, left, ctx, kind, _g = place
    kept, reason = (False, left) if left else R.keep(key, en, ctx, "lit" if kind == "lit" else "loc", f)
    if kept and key in stay:
        kept, reason = False, "stays English (the same English as a STAY_LOC phrase)"
    return kept, reason


def source(addon):
    """(rows, why). rows: (key, English, batch, [(file, line)], note) in batch order; why: {reason: count}."""
    addon = Path(addon)
    if not (addon / TOC).is_file():
        return [], {}
    found, why, every = {}, {}, places(addon)
    stay = R.stay_keys(every)
    for place in every:
        f, line, en, key, _l, ctx, _k, group = place
        kept, reason = verdict(place, stay)
        if not kept:
            why[reason] = why.get(reason, 0) + 1
        elif key in found:
            found[key][3].append((f, line))
            found[key][2] = min(found[key][2], R.batch_of(f, group))
        else:
            found[key] = [key, en, R.batch_of(f, group), [(f, line)], R.note(key, f, ctx, en)]
    rows = N.drop(list(found.values()))
    if len(rows) < len(found):
        why["news"] = len(found) - len(rows)
    return R.split(sorted(rows, key=lambda r: r[2])), why


if __name__ == "__main__":
    a = addon_dir(sys.argv[2] if len(sys.argv) > 2 else None)
    if len(sys.argv) > 1 and sys.argv[1] == "all":
        every = places(a)
        stay = R.stay_keys(every)
        for place in every:
            kept, reason = verdict(place, stay)
            print(place[0], place[1], place[3][5:], "KEEP" if kept else reason, place[5], repr(place[2])[:90])
    else:
        rs, w = source(a)
        for r in rs:
            print(r[2], r[0], repr(r[1])[:80], r[3][:2], r[4][:40])
        print(len(rs), w)
