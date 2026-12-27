"""The four sources of tools/coverage_list.py: every text a module's addon can show.

  locale     its locale table (the enUS block only), keys its code uses
  global     game globals its Lua/XML put on screen (tools/scan_addon.py)
  itemclass  the game's item class names, when it calls GetItemClassInfo (names from the harness stand-in)
  code       the module's drift extractor (tools/drift_sources.MODULES): texts built in its code

Rows are (kind, key, English or None, where). The addons are read through tools/addons_path.py (lesson 58).
source_has(word): UALL Forever (its UI strings and name tables, as tools/game_names_src.py reads them) or
ClassicUA has the word. Standard library only.
"""
import functools
import re
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import addons_path as AP  # noqa: E402
import coverage_bbf  # noqa: E402
import luatok  # noqa: E402
import news_texts  # noqa: E402
import scan_addon  # noqa: E402

S, N, Y = luatok.STR, luatok.NAME, luatok.SYM
# extra addon folders whose texts a module covers (suites); modules drift_sources does not list
EXTRA = {"UADD_DBM": ["DBM-GUI", "DBM-StatusBarTimers"],
         "UADD_BigWigs": ["BigWigs_Core", "BigWigs_Options", "BigWigs_Plugins"],
         "UADD_AtlasLoot": ["AtlasLootClassic_Options"],
         "UADD_Bagnon": ["Bagnon", "Bagnon_Config"],
         "UADD_Scrap": ["Scrap_Config", "Scrap_Merchant"],
         "UADD_TellMeWhen": ["TellMeWhen_Options"]}
ALSO = {"UADD_Mastercraft": "Mastercraft", "UADD_ForeverUwU": "ForeverUwU", "UADD_Syndicator": "Syndicator"}
NOT_TEXT = re.compile(r"_CODE$|_CLOSE$|^TEXTURE_|_ATLAS|_ADDON$|FONT_COLOR|^GAMEPAD_|_COLOR$")
LOCALES = {"deDE", "esES", "esMX", "frFR", "itIT", "koKR", "ptBR", "ptPT", "ruRU", "zhCN", "zhTW"}
ENGLISH = {"enUS", "enGB"}
LOCALE_CALLS = {"NewLocale", "GetLocale", "RegisterTranslations", "NewLocaleTable"}
CLASSES_FROM = HERE / "harness" / "flow_auc_sell.lua"   # the harness's GetItemClassInfo stand-in (tracked)
# addon folders whose language table is only read as L["..."]: their L.name = "x" are fields of other tables named L
BRACKET_LOCALE = {"Wuber"}
# addon folders with files per game edition: a reader of their own says which texts the Forever edition can show
EDITIONS = {coverage_bbf.FOLDER: coverage_bbf}


def addons_root():
    return Path(AP.addons_dir())


def module_addons():
    """{module: [addon folder, extra folders...]}: drift_sources.MODULES first, then ALSO."""
    import drift_sources as DS
    out = {m: [spec[0]] + EXTRA.get(m, []) for m, spec in DS.MODULES.items()}
    for m, a in ALSO.items():
        out.setdefault(m, [a] + EXTRA.get(m, []))
    return out


def en_mask(toks):
    """[bool] per token: True inside the enUS part of a file. A locale code compared (== "deDE"), passed to a
    locale call (NewLocale(.., "deDE")) or used as a table key (deDE = {, ["deDE"] = {) starts that locale's
    block; enUS/enGB the same way starts an English one. A file starts English."""
    out, cur = [], True
    for i, (k, v, _) in enumerate(toks):
        code = v if k in (S, N) and (v in LOCALES or v in ENGLISH) else None
        if code:
            prev = toks[i - 1][1] if i else ""   # the tokenizer gives == as two "=" symbols
            prev = toks[i - 2][1] + "=" if prev == "=" and i > 1 and toks[i - 2][1] in ("=", "~") else prev
            nxt = toks[i + 1][1] if i + 1 < len(toks) else ""
            nxt = "==" if nxt == "=" and i + 2 < len(toks) and toks[i + 2][1] == "=" else nxt
            call = any(t[0] == N and t[1] in LOCALE_CALLS for t in toks[max(0, i - 6):i])
            if (k == S and (prev == "==" or (prev in (",", "(") and call) or (prev == "[" and nxt == "]"))) or \
                    (k == N and nxt == "=" and prev != "."):
                cur = code in ENGLISH
        out.append(cur)
    return out


def locale_rows(root, ctx, own):
    rows, seen = [], set()
    used = set().union(*ctx.lused.values()) if ctx.lused and root.name not in EDITIONS else set()
    for low, rel in sorted(own.items()):
        if not low.endswith(".lua"):
            continue
        text = scan_addon.read(root, rel, ctx)
        if scan_addon.is_lang(rel, text):
            continue
        try:
            t = list(luatok.tokens(text))
        except Exception:  # noqa: BLE001 - a file the tokenizer cannot read gives no locale rows
            continue
        mask = en_mask(t)
        for i in range(len(t) - 5):
            a = t[i]
            if not mask[i] or a[0] != N or a[1] not in ctx.locale or (i and t[i - 1][:2] in ((Y, "."), (Y, ":"))):
                continue
            if t[i + 1][:2] == (Y, "[") and t[i + 2][0] == S and t[i + 3][:2] == (Y, "]") and t[i + 4][:2] == (Y, "="):
                k, v = t[i + 2][1], t[i + 5]
            elif t[i + 1][:2] == (Y, ".") and t[i + 2][0] == N and t[i + 3][:2] == (Y, "=") \
                    and root.name not in BRACKET_LOCALE:
                k, v = t[i + 2][1], t[i + 4]
            else:
                continue
            en = v[1] if v[0] == S else k if v[:2] == (N, "true") else None
            if en is None or (used and k not in used) or (a[1], k) in seen or not en.strip():
                continue
            seen.add((a[1], k))
            rows.append(("locale", k, en, "%s:%d" % (rel, a[2]) + (" NEWSFILE" if news_texts.is_news(rel) else "")))
    return rows


@functools.lru_cache(maxsize=None)
def item_classes():
    """The item class names of the harness's GetItemClassInfo stand-in (the game's English, tracked there)."""
    text = CLASSES_FROM.read_text(encoding="utf-8")
    block = re.search(r"local CLASS_NAME = \{(.*?)\}\n", text, re.S)
    return re.findall(r'\]\s*=\s*"([^"]+)"', block.group(1)) if block else []


def addon_items(root):
    """[(kind, key, english, where)] for one addon folder: its globals, enUS locale rows and item classes."""
    edition = EDITIONS.get(root.name)
    ctx = scan_addon.scan(root, edition.TOC if edition else None)
    items = []
    for kind, rel, line, tag in ctx.found:
        if kind == "global":
            name = tag.split()[0]
            if not NOT_TEXT.search(name):
                items.append(("global", name, None, "%s:%d %s" % (rel, line, tag.split(" ", 1)[-1])))
    own, _ = scan_addon.files_of(ctx)
    items += locale_rows(root, ctx, own)
    if any("GetItemClassInfo" in scan_addon.read(root, rel, ctx) for low, rel in own.items() if low.endswith(".lua")):
        items += [("itemclass", c, c, "GetItemClassInfo") for c in item_classes()]
    return edition.mark(root, items) if edition else items


def code_items(mod, cache):
    """The module's drift extractor rows (news rows dropped, lesson 43) via drift_sources.scan and its cache
    dict; [] for a module with none. A failed extractor raises: never a silent pass (lesson 63)."""
    import drift_sources as DS
    spec = DS.MODULES.get(mod)
    if not spec:
        return [], None
    folder = addons_root() / spec[0]
    got = DS.scan(mod, folder, cache, None)
    bad = [r for r in got["rows"] if r[0] == "!"]
    if bad:
        raise RuntimeError("%s: drift extractor: %s" % (mod, bad[0][2]))
    out = []
    for r in got["rows"]:
        key, en, where = r[1], r[2], r[3] if len(r) > 3 else ""
        k = key.split(".", 1)[1] if isinstance(key, str) and "." in key else key
        out.append(("code", k, en, str(where)[:80]))
    return out, got["stamp"]


def _keys(path, rx=re.compile(r'\["((?:[^"\\]|\\.)*)"\]\s*=')):
    try:
        return set(rx.findall(path.read_text(encoding="utf-8", errors="replace")))
    except OSError:
        return set()


@functools.lru_cache(maxsize=None)
def game_names():
    """Every game name UALL Forever's name tables (tools/game_names_src.py) or ClassicUA's entries have."""
    import game_names_src as G
    words = set(G.uallf_names())
    cua = addons_root() / "ClassicUA" / "entries"
    for p in (sorted(cua.rglob("*.lua")) if cua.is_dir() else []):
        words |= _keys(p)
    return frozenset(words)


@functools.lru_cache(maxsize=None)
def ui_words():
    """UALL Forever's UI strings (the game's own words it translates: item classes among them)."""
    return frozenset(_keys(addons_root() / "UALLF" / "UI.lua"))


CUA_GLOBAL = re.compile(r'\{\s*"(\w+)",\s*"(?:[^"\\]|\\.)*"\s*\},?[ \t]*(?:--[ \t]*"((?:[^"\\]|\\.)*)")?')


@functools.lru_cache(maxsize=None)
def cua_globals():
    """{global name: its English from the comment, or None}: ClassicUA's global_strings (written into the game's
    globals on the classic clients, so the game shows them wherever it uses the global)."""
    out = {}
    for sub in ("classic", "forever"):
        p = addons_root() / "ClassicUA" / "entries" / sub / "string.lua"
        text = p.read_text(encoding="utf-8", errors="replace") if p.is_file() else ""
        block = re.search(r"local global_strings = \{(.*?)\n\}", text, re.S)
        for name, en in CUA_GLOBAL.findall(block.group(1) if block else ""):
            out[name] = en or out.get(name)
    return out


def global_has(name):
    """A source translates game global `name`: ClassicUA's global_strings has it, or UALL Forever's UI strings
    have its English (known from ClassicUA's comment; offline there is no other way to know a global's English)."""
    g = cua_globals()
    return name in g or (g.get(name) or "\0") in ui_words()


def is_game_name(word):
    return word in game_names()


def source_has(word):
    return word in ui_words() or word in game_names()
