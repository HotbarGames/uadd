"""Reads the pinned AtlasLoot Forever for tools/make_alf_text.py: every AL key of every AtlasLoot* folder (the files of
BOTH TOCs, plain and _Forever: the union), the literal English the map lists (LITERALS here and the spec
words of AtlasBIStooltips), where each key sits, and the Russian hint of constants.ru.lua (a meaning hint for the
git-ignored review files only: never copied, never written into a tracked file). AtlasLoot Forever is GPL-2.0.
Classes (own word / STAY / GAME): tools/alf_rules.py.

AL is `AtlasLoot.Locales`; every file names it `AL` (a few also `AtlasLocales`). Keys are read as the code shows
them (escapes decoded, \\n kept; lesson 42). Rows: "Code.<hash of the English as shown>" (an AL key is its own
English; a literal of the code the same: the module matches English on AtlasLoot's frames, it writes no AL).

  python3 tools/alf_source.py            print the own-word rows (batch, row key, note, English start)
  python3 tools/alf_source.py classes    every key with its class (own / stay / game kind) and where it sits
  python3 tools/alf_source.py slots      own-word keys with a %s slot nobody sorted yet
  python3 tools/alf_source.py lits       the literal places, with a check that each is still in the pin
"""
import re
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import alf_rules as R  # noqa: E402
import hashtext as H  # noqa: E402
import key_text as K  # noqa: E402
import lua_literals as LL  # noqa: E402
import luatok  # noqa: E402

FOLDER, TOC = "AtlasLootClassic", "AtlasLootClassic.toc"
S, N, Y = luatok.STR, luatok.NAME, luatok.SYM
AL_NAMES = ("AL", "AtlasLocales")
SKIP_PARTS = ("Libs", "libs", "Locales")      # libraries and the locale files (they set keys, they are no place of use)
BIS_TIPS = "AtlasBIStooltips"
SHOWN = {"SetText", "UIDropDownMenu_SetText", "AddLine", "AddDoubleLine", "print", "AddCategory", "Check", "Btn",
         "text=", "name=", "Print", "SetTitle", "SetTooltip"}

# Literal English that never goes through AL: folder-relative file -> the texts (exactly as one Lua string of that file,
# escapes decoded). A text of a place gone from the pin is reported (`lits`, test_alf_text); a NEW shown text in these
# files is found by `unlisted` (the test lists it) so drift can not hide it (lesson 42).
LITERALS = {
    "AtlasLootClassic/AtlasLoot_BiS_GUI.lua": [
        "|cFF00FF00Phase 0|r", "|cFF00FF00Phase 1|r", "|cFFFF8000Phase 2|r", "|cFFFF0000Phase 3|r",
        "Phase 0", "Phase 1", "Phase 2", "Phase 3",
        " Show BiS Tooltips", "My Class only", "Honor Calculator", "Item Source Tooltip", "Honor: ",
        "Merchant's Favor: ", "Reals: ", " Point Calculator:", "Include my current\nPoints in result",
        "Hide\nFrame", "Improve\nContrast", " Current Honor:\n", " Highest this Week:\n", " Highest this Week:\n|cffff0000",
        " Rank Next Week:\n",
        " overcapped|r)", "Work in Progress!|r", "Show Honor\nPrediction", "Use Point Calculator\nto run prediction",
        "Select Item...", "|cffff0000Never|r", "|cff54ff54This week|r", "Hide\nPrediction", "- None -", "Calculator",
        "1h Weapon", "1h Caster", "2h Weapon", "Ranged", "Offhand", "Relic", "Shield", "Gloves", "Head", "Legs",
        "Shoulders", "Chest",
    ],
    "AtlasLootClassic/GUI/GUI.lua": [
        "Select Module", "Select Subcategory", " |cff00ff00*NEW*|r", "Forever Best in Slot Lists",
        "TBC Phase 0 Pre-BiS", "Forever Phase 0 Pre-BiS |cff00ff00*NEW*|r",
    ],
    "AtlasLootClassic/Advanced/Core.lua": [
        "Sort: required skill", "Sort: equip level", "Sort: item level", "Sort: original layout",
        "Sort: level to eat", "Sort: buff strength", "Sort: buff, then health",
        "Combat Potions", "Oils", "Neck", "Staves & Orbs", "Relics", "Armor Kits", "Fist Weapons", "Remedies",
        "One-Handed Axes", "Two-Handed Axes", "One-Handed Maces", "Two-Handed Maces", "One-Handed Swords",
        "Two-Handed Swords", "Fishing Foods", "Campsite Features", "Veins & Deposits", "Miscellaneous Cuisines",
        "Show loot.", "Show bonus loot.", "Picked from...", " slots", "Bait", "Order: high to low",
        "Order: low to high", "BoP crafts: remove", "BoP crafts: fade out",
        "Items needing a profession you lack: remove", "Items needing a profession you lack: show",
        "Items needing a profession you lack: fade out", "Advanced Settings",
        "Forever recipes in normal categories", "Act on BoP crafts if you lack the profession",
        "Show [ilvl L / slots / food buff] tags", "Mouse wheel changes pages",
        "AtlasLoot Forever Tweaks: internal error (shown once): ",
        "AtlasLoot Forever Tweaks: %d recipe(s) whose item the client has no data for%s.", ", first ", " shown",
        "  (open a few crafting pages and try again first: item data can still be loading)",
        "AtlasLoot Forever Tweaks: Cooking is not loaded yet.", "  unread: ",
        "AtlasLoot Forever Tweaks: %d item(s) on this page.", "AtlasLoot Forever Tweaks: item cache cleared.",
        "AtlasLoot Forever Tweaks: use the Tweaks button on a crafting page. /alt reset clears the item cache; "
        "/alt missing lists recipes with an empty slot; /alt cooking shows how the foods were read; "
        "/alt req shows what the profession option sees for this page.",
        "AtlasLoot Forever Tweaks: %d foods read from the game's tooltips, %d from the saved copy, %d unread.",
        "All %d recipe%s in this category are hidden by your Tweaks settings (bind-on-pickup crafts, or items that "
        "need a profession you don't know).\nCheck %s and the BoP / profession options under Tweaks.",
        "|cff00ccffQuest|r ",
    ],
    "AtlasBIStooltips/AtlasBIStooltips.lua": [
        "|cFF00FF00Phase 0|r", "|cFF00FF00Phase 1|r", "|cFFFF8000Phase 2|r", "|cFFFF0000Phase 3|r",
        "AtlasForever %s BiS for", "Rank:",
    ],
}
SPEC_DIR = "AtlasBIStooltips/ClassDataBase"
SPEC_CALL = re.compile(r'\)\("([A-Za-z]+)"\s*,\s*"([A-Za-z]+?)(?:_P\d+)?"')


def addon_dir(arg=None):
    return LL.addon_dir(arg, FOLDER)


def version(addon):
    return LL.toc_version(addon, TOC)


def root_of(addon):
    return Path(addon).parent


def folders(addon):
    """The AtlasLoot* folders next to `addon` (the core, Options, the data folders) and AtlasBIStooltips, by name."""
    return sorted(d for d in root_of(addon).iterdir()
                  if d.is_dir() and (d.name.startswith("AtlasLootClassic") or d.name == BIS_TIPS))


def files(folder):
    """Lua files of the union of every TOC of `folder` (plain and _Forever), minus libraries and locale files."""
    out = set()
    for toc in sorted(Path(folder).glob("*.toc")):
        out |= set(LL.toc_files(folder, toc.name))
    return sorted(f for f in out if not any(p in SKIP_PARTS for p in Path(f).parts[:-1]))


def ctx_kind(prev):
    """Where an AL use sits, from the tokens before it: N a `name = ` field, D AddDifficulty, C AddContentType,
    J glued with `..` (a name piece), R a row of a loot table (`nil,` before it), o any other."""
    c = " ".join(prev)
    if re.search(r"name\s*=\s*(format\s*\(\s*)?$", c):
        return "N"
    if c.endswith("AddDifficulty ("):
        return "D"
    if c.endswith("AddContentType ("):
        return "C"
    if c.endswith(". ."):
        return "J"
    if "nil ," in c[-8:] or c.endswith("nil ,"):
        return "R"
    return "o"


def al_uses(addon):
    """{AL key: [(folder name, file, line, ctx kind)]} over every AtlasLoot* folder, in folder/file/line order."""
    out = {}
    for d in folders(addon):
        for f in files(d):
            t = list(luatok.tokens(luatok.read(d / f)))
            for i in range(len(t) - 3):
                if t[i][0] == N and t[i][1] in AL_NAMES and t[i + 1][:2] == (Y, "[") and t[i + 2][0] == S \
                        and t[i + 3][:2] == (Y, "]"):
                    prev = [x[1] for x in t[max(0, i - 4):i]]
                    out.setdefault(t[i + 2][1], []).append((d.name, f, t[i][2], ctx_kind(prev)))
    return out


def string_tokens(path):
    return {t[1] for t in luatok.tokens(luatok.read(path)) if t[0] == S}


def spec_words(addon):
    """{spec word: [(file, line)]} of AtlasBIStooltips' class data: the second argument of each record call, without
    its _P0 style suffix."""
    out = {}
    d = root_of(addon) / SPEC_DIR
    for p in sorted(d.glob("*.lua")) if d.is_dir() else []:
        for n, line in enumerate(p.read_text(encoding="utf-8-sig", errors="replace").splitlines(), 1):
            for m in SPEC_CALL.finditer(line):
                out.setdefault(m.group(2), []).append((f"{SPEC_DIR}/{p.name}", n))
    return out


def literal_places(addon):
    """[(English, [(file, line)], found)]: the curated literals (and the spec words) with the line of their first
    place in the pin (0 when the text is gone: found False)."""
    out, root = [], root_of(addon)
    for f, texts in LITERALS.items():
        path = root / f
        have = string_tokens(path) if path.is_file() else set()
        lines = {}
        if path.is_file():
            for t in luatok.tokens(luatok.read(path)):
                if t[0] == S:
                    lines.setdefault(t[1], t[2])
        for en in texts:
            out.append((en, [(f, lines.get(en, 0))], en in have))
    for w, where in sorted(spec_words(addon).items()):
        out.append((w, where[:3], True))
    seen, res = set(), []
    for en, where, ok in out:
        if (en, where[0][0]) not in seen:
            seen.add((en, where[0][0]))
            res.append((en, where, ok))
    return res


def unlisted(addon):
    """Shown-looking literals of the files in LITERALS that no list names (a new text: add it to LITERALS or to
    alf_rules.LITERAL_OUT with a reason). [(file, line, English)]."""
    out, root = [], root_of(addon)
    listed = {f: set(t) for f, t in LITERALS.items()}
    for f in LITERALS:
        path = root / f
        if not path.is_file():
            continue
        for en, line, left, ctx in LL.literals(path):
            if left or en in listed[f] or R.literal_out(f, en):
                continue
            shown = ctx in SHOWN or (" " in en.strip() and en[:1].isupper())
            if not shown or len(en.strip()) < 4 or re.search(r"[/_]|^[a-z ]+$", en) or en in R.NOT_SHOWN:
                continue
            out.append((f, line, en))
    return out


def ru_hints(addon):
    """{AL key: Russian text}: a meaning hint for the review files (local only), from every constants.ru.lua."""
    out = {}
    for d in folders(addon):
        for p in sorted((d / "Locales").glob("constants.ru.lua")):
            t = list(luatok.tokens(luatok.read(p)))
            for i in range(len(t) - 5):
                if t[i][0] == N and t[i][1] == "AL" and t[i + 1][:2] == (Y, "[") and t[i + 2][0] == S \
                        and t[i + 3][:2] == (Y, "]") and t[i + 4][:2] == (Y, "=") and t[i + 5][0] == S:
                    out.setdefault(t[i + 2][1], t[i + 5][1])
    return out


def classes(addon):
    """{AL key: (class, detail, uses)}: class own / stay / game, detail: '' / the why / the kind letter."""
    out = {}
    for key, uses in al_uses(addon).items():
        cls, detail = R.classify(key, [(u[0], u[3]) for u in uses])
        out[key] = (cls, detail, uses)
    return out


def source(addon):
    """(rows, why). rows: (key, English, batch, [(file, line)], note) in batch order; why: {reason: count} of what is
    left out (stay, game, ...). Every row is "Code.<hash of its English>" (AL key or literal)."""
    addon = Path(addon)
    if not (addon / TOC).is_file():
        return [], {}
    rows, why, seen = [], {}, {}

    def add(key, en, where, note, group):
        if key in seen and seen[key][0] != en:
            raise SystemExit(f"hash clash: {key} is {seen[key][0]!r} and {en!r}")
        if key in seen:                   # the same English as an AL key and as a literal of the code: one row
            seen[key][1].extend(where)
            return
        seen[key] = (en, where)
        rows.append((key, en, group, where, note))

    for lk, (cls, detail, uses) in classes(addon).items():
        if cls != "own":
            why[cls] = why.get(cls, 0) + 1
            continue
        kept, reason = R.keep(lk, "")
        where = [(f"{d}/{f}", n) for d, f, n, _ in uses]
        add("Code." + H.djb2(lk), lk, where, R.note(lk, uses), R.group_of([u[0] for u in uses], False))
    for en, where, ok in literal_places(addon):
        kept, reason = R.keep_literal(en)
        if not kept or not ok:
            why[reason or "gone"] = why.get(reason or "gone", 0) + 1
            continue
        add("Code." + H.djb2(en), en, list(where), R.note_literal(en, where), R.group_of([where[0][0]], True))
    return R.split(rows), why


def _show(addon, what):
    if what == "classes":
        for k, (cls, detail, uses) in sorted(classes(addon).items(), key=lambda kv: (kv[1][0], kv[1][1], kv[0])):
            ds = ",".join(sorted({u[0].replace("AtlasLootClassic", "").strip("_") or "core" for u in uses}))
            ks = "".join(sorted({u[3] for u in uses}))
            print(cls, detail[:20], ds, ks, repr(k)[:70])
    elif what == "slots":
        todo = 0
        for key, en, _, where, note in source(addon)[0]:
            if None in R.sorts(key, en):
                todo += 1
                print(f"{key} {K.slots(en)} {repr(en)[:70]} {where[0]}")
        print(f"{todo} unsorted")
    elif what == "lits":
        for en, where, ok in literal_places(addon):
            print("ok  " if ok else "GONE", where[0], repr(en)[:70])
        for f, line, en in unlisted(addon):
            print("NEW ", f, line, repr(en)[:70])
    else:
        rows, why = source(addon)
        for r in rows:
            print(r[2], r[0], r[4][:40], repr(r[1])[:60], r[3][:1])
        print(len(rows), "rows;", why)


if __name__ == "__main__":
    _show(addon_dir(None), sys.argv[1] if len(sys.argv) > 1 else "")
