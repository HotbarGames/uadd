"""Reads Details! Damage Meter's texts for UADD_Details. Details! Damage Meter is all rights reserved (its TOC says
so): nothing here names its English.

Two kinds of rows, both keyed "Code." + the hash of the English, so the runtime only hashes the text it sees drawn:
  - a value of its enUS locale table (locales/Details-enUS.lua) that a file the client loads reads as Loc["KEY"]
    (or L["KEY"] where the file names the table L);
  - a string literal of such a file in a place that shows it (tools/dt_rules.py SHOWN_CALLS, SHOWN_FIELDS).
Forever loads Details_Camelot.toc (Interface 16001), the retail file list. Left out: FILES_OUT (libraries, other
locales, windows this client never opens, developer windows, the news window: lesson 43), the few library texts
LIB_PICKS does not name, slash.lua outside its player commands (KEEP_RANGES), tools/dt_rules.py's STAY, and news.
`python3 tools/dt_source.py all` prints every locale use and literal of its files and why it is left out (for a
look, never into a tracked file); with no argument it prints the rows.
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
import dt_rules as R  # noqa: E402

FOLDER, TOC = "Details", "Details_Camelot.toc"
LOCALE = "locales/Details-enUS.lua"
# file or folder prefix -> why its texts are left out
FILES_OUT = {
    "Libs/": "library (LIB_PICKS only)", "libs/": "library", "locales/": "locale file (enUS read as the table)",
    "frames/window_deathrecap.lua": "unreachable: returns at once on this client",
    "frames/window_mythicplus/": "unreachable: needs a keystone run", "functions/mythicdungeon/": "unreachable: keystone runs",
    "frames/window_mythickeys": "unreachable: keystones", "frames/window_arenasummary.lua": "unreachable: arena",
    "frames/window_news.lua": "news (lesson 43)",
    "frames/window_statistics.lua": "reads its dropdown labels back into a sent report (lesson 14); the runtime leaves it out",
    "frames/window_dump.lua": "developer window", "frames/window_debug.lua": "developer window",
    "frames/window_runcode.lua": "developer window", "frames/window_profiler.lua": "developer window",
    "frames/window_benchmark.lua": "developer window", "frames/window_api.lua": "developer window (API docs)",
    "frames/window_transcriptor.lua": "developer window", "frames/window_pro_file.lua": "developer window",
    "frames/window_wa.lua": "aura export (technical text)",
"functions/warcraftlogs.lua": "data, no window",
    "core/plugins_raid.lua": "announcements sent to other players (Loc stays English; a spell name in each)",
    "functions/api2.lua": "API notes (no window)", "indent.lua": "code tool", "luaserver.lua": "code tool", "Definitions.lua": "type notes", "API.lua": "API notes",
}
# library files whose texts show in Details' windows: file -> the contexts kept (dt_source all shows the rest)
LIB_PICKS = {"Libs/DF/slider.lua": {"have_tooltip="}, "Libs/DF/cooltip.lua": {"AddLine"},
             # only the literals of dt_rules.PICKED: the tools window's scale bar and close hint, the code editor's
             # buttons, a search box's hint
             "Libs/DF/panel.lua": set(), "Libs/DF/tabcontainer.lua": set(), "Libs/DF/editor.lua": set(),
             "Libs/DF/textentry.lua": set()}
# file -> [(first line's code, last line's code)]: only literals between them are kept (anchored by code, lesson 60)
KEEP_RANGES = {"functions/slash.lua": [('command == "erasesegment"', 'msg == "tr"')]}
LOC_GET = re.compile(r'^\s*local\s+(\w+)\s*=.*GetLocale\s*\(\s*"Details"\s*[,)]', re.M)


def addon_dir(arg=None):
    return LL.addon_dir(arg, FOLDER)


def version(addon):
    return LL.toc_version(addon, TOC).lstrip("#").replace("Details.", "")


def out_reason(f):
    if f in LIB_PICKS:
        return ""
    return next((why for p, why in FILES_OUT.items() if f.startswith(p)), "")


def files(addon):
    """Files the client loads (TOC order) plus the library files of LIB_PICKS."""
    return LL.toc_files(addon, TOC) + [f for f in LIB_PICKS if (Path(addon) / f).is_file()]


def locale(addon):
    """{KEY: English} of the enUS table, in file order."""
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
    """[(KEY, line)] of each Loc["KEY"] (the file's own name for the table) in one file."""
    text = luatok.read(path)
    names = set(LOC_GET.findall(text)) | {"Loc"}
    t = list(luatok.tokens(text))
    return [(t[i + 2][1], t[i + 2][2]) for i in range(len(t) - 3)
            if t[i][0] == luatok.NAME and t[i][1] in names and t[i + 1][1] == "[" and t[i + 2][0] == luatok.STR
            and t[i + 3][1] == "]"]


def ranges(addon, f):
    """[(first, last)] line ranges of KEEP_RANGES for file f, or None when the whole file counts."""
    if f not in KEEP_RANGES:
        return None
    lines, out = (Path(addon) / f).read_text(encoding="utf-8", errors="replace").split("\n"), []
    for a, b in KEEP_RANGES[f]:
        first = next((i + 1 for i, ln in enumerate(lines) if a in ln), None)
        last = next((i + 1 for i, ln in enumerate(lines) if b in ln and first and i + 1 > first), None)
        if first is None or last is None:
            raise SystemExit(f"KEEP_RANGES anchor not found in {f}: the addon changed (lesson 60)")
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
        whole = out_reason(f)
        for key, line in ([] if f.startswith(("Libs/", "locales/")) else loc_uses(p)):
            en = loc.get(key)
            why = whole or ("not in enUS" if en is None else "")
            out.append((f, line, en or "", "Code." + H.djb2(en or key), why, "Loc:" + key, "loc"))
        rng = None if whole else ranges(addon, f)
        for en, line, left, ctx in LL.literals(p):
            why = whole or (left.split(" ")[0] if left else "")
            if not why and rng is not None and not any(a <= line <= b for a, b in rng):
                why = "slash command outside the player's (developer output)"
            if not why and f in LIB_PICKS and ctx not in LIB_PICKS[f]:
                why = "library, not shown by Details"
            if "Code." + H.djb2(en) in R.PICKED:     # picked by hand where it shows (dt_rules.PICKED)
                why = ""
            out.append((f, line, en, "Code." + H.djb2(en), why, ctx, "lit"))
            if "Code." + H.djb2(en) in R.GLUED:      # the line the code glues around it (dt_rules.GLUED)
                out.append(glued(f, line, en))
    return out


def glued(f, line, en):
    """The place of the whole line the code glues around literal `en` (dt_rules.GLUED): its own key and slot sorts."""
    shape, letters = R.GLUED["Code." + H.djb2(en)]
    whole = shape.replace("{}", en)
    key = "Code." + H.djb2(whole)
    R.SORTS[key] = letters
    return (f, line, whole, key, "", "glued", "lit")


def source(addon):
    """(rows, why). rows: (key, English, batch, [(file, line)], note) in batch order; why: {reason: count}."""
    addon = Path(addon)
    if not (addon / TOC).is_file():
        return [], {}
    found, why, every = {}, {}, places(addon)
    stay = R.stay_keys(every)
    for f, line, en, key, left, ctx, kind in every:
        kept, reason = (False, left) if left else R.keep(key, en, ctx, kind, f)
        if kept and key in stay:
            kept, reason = False, "stays English (the same English as a STAY_LOC word)"
        if not kept:
            why[reason] = why.get(reason, 0) + 1
        elif key in found:
            found[key][3].append((f, line))
            found[key][2] = min(found[key][2], R.batch_of(f))
        else:
            found[key] = [key, en, R.batch_of(f), [(f, line)], R.note(key, f, ctx, en)]
    rows = N.drop(list(found.values()))
    if len(rows) < len(found):
        why["news"] = len(found) - len(rows)
    return R.split(sorted(rows, key=lambda r: r[2])), why


if __name__ == "__main__":
    a = addon_dir(sys.argv[2] if len(sys.argv) > 2 else None)
    if len(sys.argv) > 1 and sys.argv[1] == "all":
        every = places(a)
        stay = R.stay_keys(every)
        for f, line, en, key, left, ctx, kind in every:
            kept, reason = (False, left) if left else R.keep(key, en, ctx, kind, f)
            if kept and key in stay:
                kept, reason = False, "stays English (the same English as a STAY_LOC word)"
            print(f, line, key[5:], "KEEP" if kept else reason, ctx, repr(en)[:90])
    else:
        rs, w = source(a)
        for r in rs:
            print(r[2], r[0], repr(r[1])[:80], r[3][:2], r[4][:40])
        print(len(rs), w)
