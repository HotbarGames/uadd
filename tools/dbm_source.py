"""Reads Deadly Boss Mods's texts for UADD_DBM. Deadly Boss Mods is all rights reserved (DBM-Core/LICENSE): nothing
here names its English; it is read from the pinned addons (tools/addons_path.py) and goes only to local/dbm/.

Three addons, siblings in the AddOns folder: DBM-Core (the folder passed in), DBM-GUI and DBM-StatusBarTimers. Two
kinds of rows, both keyed "Code." + UADD.Hash of the text AS SHOWN (lesson 42):
  - a value of its English locale tables (DBM-Core localization.en.lua: L, commonlocal.en.lua: CL, DBM-GUI
    localization.en.lua: G; read by tools/dbm_locale.py) that a file the Forever client loads reads (L.KEY,
    L["KEY"], a table of them). Values are joined the way Lua joins them at load (`"a " .. L.DBM`); a value built
    from a call stays out.
  - a string literal of such a file in a place that draws it (dbm_rules.SHOWN_CALLS, SHOWN_FIELDS).
The shown form (dbm_rules.shown): a two-level template (DBM formats it once with the spell, then with the target or
count) is keyed as the line looks after the first format: `%%s` -> `%s`; `$spell:%s` and `$spell:<id>` (drawn as a
spell link) -> `%s`; the `>`/`<` marks around a target slot dropped (DBM draws the name in its class colour).
Files: the TOC's own list (a line with a game-type or locale gate is not loaded on Forever), less FILES_OUT.
Russian hints: DBM's own localization.ru.lua / commonlocal.ru.lua by the same path (local/dbm review files only).
`python3 tools/dbm_source.py all` prints every locale use and literal and why it is left out (for a look, never into
a tracked file); `... slots` the templates with an unsorted slot; `python3 tools/dbm_source.py` prints the rows.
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
import dbm_rules as R  # noqa: E402
from dbm_locale import LOCALES, GLOBALS, locale, locales, aliases, uses  # noqa: E402,F401

FOLDER, TOC = "DBM-Core", "DBM-Core.toc"
ADDONS = (("DBM-Core", "DBM-Core.toc"), ("DBM-GUI", "DBM-GUI.toc"), ("DBM-StatusBarTimers", "DBM-StatusBarTimers.toc"))
# file (addon/relative) prefix -> why its literals and locale uses are left out
FILES_OUT = {
    "DBM-Core/Libs/": "library", "DBM-Core/localization.": "locale file (read as a table)",
    "DBM-Core/commonlocal.": "locale file (read as a table)", "DBM-GUI/localization.": "locale file (read as a table)",
    "DBM-Core/modules/DevTools.lua": "developer tools (/dbm debug)",
    "DBM-Core/modules/UpdateReminder.lua": "update reminder (news, lesson 43)",
    "DBM-Core/VoicePackSounds.lua": "sound data",
}


def addon_dir(arg=None):
    return LL.addon_dir(arg, FOLDER)


def version(addon):
    return LL.toc_version(addon, TOC)


def files(addon):
    """[(addon/relative, path)] the client loads, in TOC order, DBM-Core first."""
    root, out = Path(addon).parent, []
    for name, toc in ADDONS:
        a = root / name
        if (a / toc).is_file():
            out += [(f"{name}/{f}", a / f) for f in LL.toc_files(a, toc)]
    return out


def out_reason(rel):
    return next((why for p, why in FILES_OUT.items() if rel.startswith(p)), "")


# ── Places and rows ─────────────────────────────────────────────────────────────────────────────

def glued(path):
    """{(line, literal)} of the literals joined with `..` to anything: pieces of a line built at run time."""
    t, out = list(luatok.tokens(luatok.read(path))), set()
    dots = lambda j: 0 <= j < len(t) - 1 and t[j][:2] == (luatok.SYM, ".") and t[j + 1][:2] == (luatok.SYM, ".")  # noqa: E731
    for i, (kind, val, line) in enumerate(t):
        if kind == luatok.STR and (dots(i - 2) or dots(i + 1)):
            out.add((line, val))
    return out


def places(addon):
    """Every text place: (file, line, English as shown, key, why left out or "", ctx, kind, path). kind "loc" (ctx
    the locale path) or "lit" (ctx the call or field)."""
    addon = Path(addon)
    loc = locales(addon)
    R.PATHS.clear()
    out, seen = [], set()
    for rel, p in files(addon):
        whole = out_reason(rel)
        if not p.is_file():
            continue
        if not rel.split("/", 1)[1].startswith(("localization.", "commonlocal.")):
            for use, line in uses(p):
                for path in [k for k in loc if k == use or k.startswith(use + ".")] or [use]:
                    if (path, whole) in seen:
                        continue
                    seen.add((path, whole))
                    en = loc.get(path)
                    why = whole or ("not in the English file" if path not in loc else
                                    "built at run time" if en is None else "")
                    shown = R.shown(path, en) if isinstance(en, str) else ""
                    key = "Code." + H.djb2(shown) if shown else ""
                    out.append((rel, line, shown, key, why, path, "loc", path))
        if whole or rel.endswith(".xml"):
            continue
        pieces = glued(p)
        for en, line, left, ctx in LL.literals(p):
            why = left.split(" ")[0] if left else ("glued to a name in code (a piece, never drawn alone)"
                                                    if (line, en) in pieces else "")
            out.append((rel, line, en, "Code." + H.djb2(en), why, ctx, "lit", ""))
    for path in R.DYNAMIC:                       # keys read through a name built at run time (dbm_rules.DYNAMIC)
        for k in [k for k in loc if re.fullmatch(path, k)]:
            if (k, "") not in seen and isinstance(loc[k], str):
                seen.add((k, ""))
                shown = R.shown(k, loc[k])
                out.append(("DBM-GUI/DBM-GUI.lua", 0, shown, "Code." + H.djb2(shown), "", k, "loc", k))
    return out


def source(addon):
    """(rows, why). rows: (key, English, batch, [(file, line)], note) in batch order; why: {reason: count}."""
    addon = Path(addon)
    if not (addon / TOC).is_file():
        return [], {}
    found, why = {}, {}
    for f, line, en, key, left, ctx, kind, path in places(addon):
        kept, reason = (False, left) if left else R.keep(key, en, ctx, kind, f)
        if not kept:
            why[reason] = why.get(reason, 0) + 1
            continue
        if path:
            R.PATHS.setdefault(key, path)
        group = R.group_of(f, path)
        if key in found:
            found[key][3].append((f, line))
            found[key][2] = min(found[key][2], group)
        else:
            found[key] = [key, en, group, [(f, line)], R.note(key, f, ctx, path)]
    rows = N.drop(list(found.values()))
    if len(rows) < len(found):
        why["news"] = len(found) - len(rows)
    return R.split(sorted(rows, key=lambda r: r[2])), why


def ru_hints(addon):
    """{key: Russian} for rows read from a locale path (DBM's own Russian by the same path; review files only)."""
    ru = locales(addon, ru=True)
    return {key: ru[path] for key, path in R.PATHS.items() if isinstance(ru.get(path), str)}


if __name__ == "__main__":
    a = addon_dir(sys.argv[2] if len(sys.argv) > 2 else None)
    if len(sys.argv) > 1 and sys.argv[1] == "all":
        for f, line, en, key, left, ctx, kind, path in places(a):
            kept, reason = (False, left) if left else R.keep(key, en, ctx, kind, f)
            print(f, line, key[5:], "KEEP" if kept else reason, ctx, repr(en)[:90])
    elif len(sys.argv) > 1 and sys.argv[1] == "slots":       # templates whose slots are not sorted yet
        rs, _ = source(a)
        todo = [r for r in rs if None in R.sorts(r[0], r[1])]
        for r in todo:
            print(R.PATHS.get(r[0], r[0]), "|", " ".join(x or "?" for x in R.sorts(r[0], r[1])), "|",
                  r[1][:110].replace("\n", " / "))
        print(len(todo), "templates with an unsorted slot")
    else:
        rs, w = source(a)
        for r in rs:
            print(r[2], r[0], " ".join(x or "?" for x in R.sorts(r[0], r[1])), repr(r[1])[:80], r[4][:50])
        print(len(rs), w)
