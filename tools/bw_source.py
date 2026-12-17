"""Reads BigWigs's texts for UADD_BigWigs. BigWigs is all rights reserved (its TOC says so): nothing here names its
English; it is read from the pinned addons (tools/addons_path.py) and goes only to local/bw/.

Seven addons, siblings in the AddOns folder: BigWigs (the folder passed in: loader, API, tools, locale files),
BigWigs_Core, BigWigs_Plugins, BigWigs_Options, BigWigs_Forever, and the dungeon boss pack LittleWigs (no file loads
on Forever, all gated "standard") with LittleWigs_Forever (boss files like BigWigs_Forever's). Only the files the Forever client loads: the TOC's
own list with its per-file gates read for game type "camelot" of family "mainline" (GAMES: `[AllowLoadGameType ...]`
must name one, `[ExcludeLoadGameType ...]` none; `[TextLocale]` lines are other locales; `Init_[Game].lua` is
Init_Camelot.lua),
less FILES_OUT. Two kinds of places, both keyed "Code." + UADD.Hash of the text AS DRAWN (lesson 42):
  - a value of its English locale tables (L: Locales/enUS.lua, CL: enUS_common.lua; tools/bw_locale.py) that a
    loaded file reads (L.key, L["key"], CL.key, GetLocale("BigWigs").key; in BOSS_PACKS `L` is the boss file's
    own locale: its boss name is a game name, never a row), or one read by a name built at run time (R.DYNAMIC);
  - a string literal of a loaded file in a place that draws it (bw_rules.SHOWN_CALLS, SHOWN_FIELDS).
The drawn form (bw_rules.shown): a texture `|T...|t` or atlas `|A...|a` stays inside the key as it is.
Russian hints: BigWigs's own ruRU.lua / ruRU_common.lua by the same path (local/bw review files only).
`python3 tools/bw_source.py all` prints every place and its verdict (for a look, never into a tracked file);
`... slots` the templates with an unsorted slot; `python3 tools/bw_source.py` prints the rows.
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
import bw_rules as R  # noqa: E402
from bw_locale import locales, uses  # noqa: E402

FOLDER, TOC = "BigWigs", "BigWigs.toc"
ADDONS = ("BigWigs", "BigWigs_Core", "BigWigs_Plugins", "BigWigs_Options", "BigWigs_Forever",
          "LittleWigs", "LittleWigs_Forever")
# Boss packs: each boss file's own `L` holds its boss names (game names, never rows); only CL reads count.
BOSS_PACKS = ("BigWigs_Forever/", "LittleWigs_Forever/")
GAME = "camelot"
# The names a gate may give Forever by: its own and its family's. The game showed it (2026-12-14): Forever loads the
# files gated `[AllowLoadGameType mainline]` (the Auras page, the aura sounds tab), not those gated "classic" or
# "standard" (no auto-reply, nameplates or timeline page).
GAMES = (GAME, "mainline")
FILES_OUT = {"Libs/": "library", "Locales/": "locale file (read as a table)", "!Locales/": "boss names' locales"}
TAG = re.compile(r"\[(\w+) ([^\]]*)\]")


def addon_dir(arg=None):
    return LL.addon_dir(arg, FOLDER)


def version(addon):
    return LL.toc_version(addon, TOC)


def toc_files(folder, toc):
    """[relative .lua path] one TOC loads on Forever, in TOC order (gates read for camelot; [TextLocale] out)."""
    p = Path(folder) / toc
    if not p.is_file():
        return []
    out = []
    for line in p.read_text(encoding="utf-8-sig", errors="replace").split("\n"):
        line = line.strip()
        if not line or line.startswith("#"):
            continue
        tags = {a: [x.strip() for x in b.split(",")] for a, b in TAG.findall(line)}
        rel = TAG.sub("", line).strip().replace("\\", "/").replace("[Game]", "Camelot")
        if not rel.endswith(".lua") or "[" in rel:
            continue
        allow, deny = tags.get("AllowLoadGameType", [GAME]), tags.get("ExcludeLoadGameType", [])
        if not any(g in allow for g in GAMES) or any(g in deny for g in GAMES):
            continue
        out.append(rel)
    return out


def files(addon):
    """[(addon/relative, path)] the client loads, BigWigs first."""
    root, out = Path(addon).parent, []
    for name in ADDONS:
        out += [(f"{name}/{f}", root / name / f) for f in toc_files(root / name, name + ".toc")]
    return out


def out_reason(rel):
    inner = rel.split("/", 1)[1]
    return next((why for p, why in FILES_OUT.items() if inner.startswith(p)), "")


def glued(path):
    """{(line, literal)} of the literals joined with `..` to anything: pieces of a line built at run time."""
    t, out = list(luatok.tokens(luatok.read(path))), set()
    dots = lambda j: 0 <= j < len(t) - 1 and t[j][:2] == (luatok.SYM, ".") and t[j + 1][:2] == (luatok.SYM, ".")  # noqa: E731
    for i, (kind, val, line) in enumerate(t):
        if kind == luatok.STR and (dots(i - 2) or dots(i + 1)):
            out.add((line, val))
    return out


def places(addon):
    """Every text place: (file, line, English as drawn, key, why left out or "", ctx, kind, path). kind "loc" (ctx
    the locale path) or "lit" (ctx the call or field)."""
    addon = Path(addon)
    loc = locales(addon)
    R.PATHS.clear()
    out, seen = [], set()

    def add_loc(rel, line, path):
        en = loc.get(path)
        why = "not in the English file" if path not in loc else "built at run time" if en is None else ""
        shown = R.shown(path, en) if isinstance(en, str) else ""
        out.append((rel, line, shown, "Code." + H.djb2(shown) if shown else "", why, path, "loc", path))

    for rel, p in files(addon):
        whole = out_reason(rel)
        if whole or not p.is_file():
            continue
        for use, line in uses(p, own_l=rel.startswith(BOSS_PACKS)):
            for path in [k for k in loc if k == use or k.startswith(use + ".")] or [use]:
                if path not in seen:
                    seen.add(path)
                    add_loc(rel, line, path)
        pieces = glued(p)
        for en, line, left, ctx in LL.literals(p, R.SKIP_CALLS):
            why = left.split(" ")[0] if left else ("glued to a name in code (a piece, never drawn alone)"
                                                    if (line, en) in pieces else "")
            out.append((rel, line, en, "Code." + H.djb2(en), why, ctx, "lit", ""))
    for rx, rel in R.DYNAMIC.items():            # keys read through a name built at run time
        for k in [k for k in loc if re.fullmatch(rx, k) and k not in seen]:
            seen.add(k)
            add_loc(rel, 0, k)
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
    """{key: Russian} for rows read from a locale path (BigWigs's own Russian by the same path; review files only)."""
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
