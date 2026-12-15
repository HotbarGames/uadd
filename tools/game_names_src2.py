"""More module readers for tools/test_game_names.py (docs/LESSONS.md, lesson 9), split from tools/game_names_src.py
for its size: each gives (rows [(key, English, our Ukrainian or "")], own words), or None without its addon. The
English is read from the installed (or pinned) addon, never kept here. MODULES in game_names_src.py lists them.
"""
import re
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import addons_path as AP  # noqa: E402
import fxpb_words as FW  # noqa: E402


def _ranks():
    import game_names_src
    return game_names_src.glossary_ranks()


def litemount():
    """(rows, own words) for UADD_LiteMount, or None without LiteMount. Keyed by its L key: the English is the enUS
    part of its Localization.lua (before the first locale block), our Ukrainian is data/uk.lua (KEY = "...")."""
    loc = Path(AP.addons_dir()) / "LiteMount" / "Localization.lua"
    if not loc.is_file():
        return None
    en = {}
    for line in loc.read_text(encoding="utf-8", errors="replace").split("\nif locale ==")[0].splitlines():
        m = re.match(r'^L\["(\w+)"\]\s*=\s*("(?:[^"\\]|\\.)*")\s*$', line)
        if m:
            en[m.group(1)] = FW.unlua(m.group(2))
    uk = {}
    for line in (HERE.parent / "UADD_LiteMount" / "data" / "uk.lua").read_text(encoding="utf-8").splitlines():
        m = re.match(r'^\s*(\w+)\s*=\s*("(?:[^"\\]|\\.)*"),\s*$', line)
        if m:
            uk[m.group(1)] = FW.unlua(m.group(2))
    rows = [(k, e, uk.get(k, "")) for k, e in sorted(en.items())]
    # Its Title Case labels, pages and macros ("Delete Flag", "Advanced Options"), read 2026-11-21: no game name.
    own = {"LiteMount", "Blizzard", "WoW", "Shift", "Ctrl", "Alt", "Flag", "Advanced", "Click", "View", "Display",
           "Unavailable", "AddOn", "Issue", "Options"}
    return rows, own | _ranks()


def shortestpathforever():
    """(rows, own words) for UADD_ShortestPathForever, or None without Shortest Path Forever. Keyed Code.<hash> of
    its L key (tools/spf_source.py); our Ukrainian: data/text*.lua, T["Code.<hash>"] = "..." (a plural {a|b|c}: its
    first form)."""
    import spf_source as S
    rows_en, _ = S.source(S.addon_dir())
    if not rows_en:
        return None
    uk = {}
    for path in sorted((HERE.parent / "UADD_ShortestPathForever" / "data").glob("*.lua")):
        for line in path.read_text(encoding="utf-8").splitlines():
            m = re.match(r'T\["(Code\.[0-9a-f]{8})"\] = ("(?:[^"\\]|\\.)*")$', line)
            if m:
                uk[m.group(1)] = re.sub(r"\{([^{}|]*)\|[^{}|]*\|[^{}|]*\}", r"\1", FW.unlua(m.group(2)))
    rows = [(k, en, uk.get(k, "")) for k, en, _, _, _ in rows_en]
    # A key with a drag, and a settings label quoted in a line ("Enable ..."), read 2026-12-03: no game name.
    return rows, {"Shift-drag", "Enable"} | _ranks()


def ellesmereui():
    """(rows, own words) for UADD_EllesmereUI, or None without EllesmereUI. Keyed Code.<hash> of its string literals
    (tools/eui_source.py); our Ukrainian: data/text*.lua, T["Code.<hash>"] = "..." (a plural {a|b|c}: its first
    form). Whole-name rows (data/names.lua) have no Ukrainian of ours: U.NameText gives the sources' at runtime."""
    import eui_source as S
    rows_en, _ = S.source(S.addon_dir())
    if not rows_en:
        return None
    uk = {}
    for path in sorted((HERE.parent / "UADD_EllesmereUI" / "data").glob("text*.lua")):
        for line in path.read_text(encoding="utf-8").splitlines():
            m = re.match(r'T\["(Code\.[0-9a-f]{8})"\] = ("(?:[^"\\]|\\.)*")$', line)
            if m:
                uk[m.group(1)] = re.sub(r"\{([^{}|]*)\|[^{}|]*\|[^{}|]*\}", r"\1", FW.unlua(m.group(2)))
    rows = [(k, en, uk.get(k, "")) for k, en, *_ in rows_en]
    return rows, _eui_own(S, rows) | _ranks()


def _eui_own(S, rows):
    """EllesmereUI has no locale table: its texts are code literals, and its labels are in Title Case. The words it
    writes in small letters are read from all literals of its shown files (option values, keys, paths), not only
    the rows; a capital word of a row that the addon writes small there, or whose hyphen parts it does ("Non-X"),
    is its own word. Never a one-word name of UALL Forever's: an own word skips that check (an item said in a label).
    Measured 2026-12-07 on the pin: 578 findings, under 270 left after this; those were read (ALLOW,
    tools/game_names_allow_eui.py)."""
    import eui_reach as RE
    import luatok
    import test_game_names as T
    from game_names_src import uallf_names
    names = uallf_names() or {}
    base = Path(S.addon_dir()).parent
    lits = []
    for folder, rel, _, _ in RE.shown_files(base):
        lits += [en for kind, en, _ in luatok.tokens(luatok.read(base / folder / rel)) if kind == luatok.STR]
    small = T.vocabulary(lits) | T.vocabulary(en for _, en, _ in rows)
    own = set()
    for _, en, _ in rows:
        for w in T.WORD.findall(en):
            parts = [p for p in re.split(r"[-'’]", w) if p]
            if w[0].isupper() and parts and w not in names and all(T._known(p, small) or p.isupper() for p in parts):
                own.add(w)
    return own


def tellmewhen():
    """(rows, own words) for UADD_TellMeWhen, or None without TellMeWhen. Keyed L.<hash of its locale key>
    (tools/tmw_source.py); our Ukrainian: data/text*.lua, T["L.<hash>"] = "...". The spell names of its
    StaticFormats lines come from UADD.UALL.Spell at runtime (UADD_TellMeWhen/Static.lua), never from our rows."""
    import tmw_source as S
    rows_en, _ = S.source(S.addon_dir())
    if not rows_en:
        return None
    uk = {}
    for path in sorted((HERE.parent / "UADD_TellMeWhen" / "data").glob("text*.lua")):
        for line in path.read_text(encoding="utf-8").splitlines():
            m = re.match(r'T\["(L\.[0-9a-f]{8})"\] = ("(?:[^"\\]|\\.)*")$', line)
            if m:
                uk[m.group(1)] = FW.unlua(m.group(2))
    rows = [(k, en, uk.get(k, "")) for k, en, *_ in rows_en]
    return rows, _tmw_own(rows) | {"TellMeWhen", "TMW"} | _ranks()


def _tmw_own(rows):
    """TellMeWhen's labels are in Title Case ("Border Thickness", "Unit Reaction"): each word of a short label with
    every word capital is its own word, never a one-word name of UALL Forever's. Measured 2026-12-08 on the pin:
    136 findings, 49 left after this; those were read (ALLOW, tools/game_names_allow_tmw.py)."""
    import test_game_names as T
    from game_names_src import uallf_names
    names = uallf_names() or {}
    own = set()
    for _, en, _ in rows:
        ws = T.WORD.findall(T.COLOR.sub("", en))
        if ws and len(ws) <= T.LONGEST and not re.search(r"[.!?:]\s|[.!?:]$", T.COLOR.sub("", en)) \
                and all(w[0].isupper() or not w[0].isalpha() for w in ws):
            own |= {w for w in ws if w not in names}
    return own


def liminalpassage():
    """(rows, own words) for UADD_LiminalPassage, or None without Liminal Passage. Keyed Code.<hash of one code
    literal> (tools/lim_source.py); our Ukrainian: data/text*.lua, T["Code.<hash>"] = "...". Zone, area, class and
    inn names come from U.NameText (UALL Forever / ClassicUA routes) at runtime, never from our rows."""
    import lim_source as S
    rows_en, _ = S.source(S.addon_dir())
    if not rows_en:
        return None
    uk = {}
    for path in sorted((HERE.parent / "UADD_LiminalPassage" / "data").glob("text*.lua")):
        for line in path.read_text(encoding="utf-8").splitlines():
            m = re.match(r'T\["(Code\.[0-9a-f]{8})"\] = ("(?:[^"\\]|\\.)*")$', line)
            if m:
                uk[m.group(1)] = FW.unlua(m.group(2))
    rows = [(k, en, uk.get(k, "")) for k, en, *_ in rows_en]
    return rows, {"Liminal", "Passage", "WoW", "Forever"} | _ranks()


def dbm():
    """(rows, own words) for UADD_DBM, or None without Deadly Boss Mods. Keyed Code.<hash of the text as DBM draws it>
    (tools/dbm_source.py); our Ukrainian: data/text*.lua, T["Code.<hash>"] = "...". Spell, boss, zone and item names
    come from the UADD.UALL routes at runtime, never from our rows."""
    import dbm_source as S
    rows_en, _ = S.source(S.addon_dir())
    if not rows_en:
        return None
    uk = {}
    for path in sorted((HERE.parent / "UADD_DBM" / "data").glob("text*.lua")):
        for line in path.read_text(encoding="utf-8").splitlines():
            m = re.match(r'T\["(Code\.[0-9a-f]{8})"\] = ("(?:[^"\\]|\\.)*")$', line)
            if m:
                uk[m.group(1)] = FW.unlua(m.group(2))
    rows = [(k, en, uk.get(k, "")) for k, en, *_ in rows_en]
    return rows, _tmw_own(rows) | {"DBM", "Deadly", "Boss", "Mods", "WoW", "Forever"} | _ranks()   # Title Case labels, as TMW's


def details():
    """(rows, own words) for UADD_Details, or None without Details! Damage Meter. Keyed Code.<hash of one code
    literal> (tools/dt_source.py); our Ukrainian: data/text*.lua, T["Code.<hash>"] = "...". Spell, NPC and zone
    names in its rows and segments menu come from U.NameText (the UADD.UALL routes) at runtime
    (UADD_Details/Names.lua), never from our rows."""
    import dt_source as S
    rows_en, _ = S.source(S.addon_dir())
    if not rows_en:
        return None
    uk = {}
    for path in sorted((HERE.parent / "UADD_Details" / "data").glob("text*.lua")):
        for line in path.read_text(encoding="utf-8").splitlines():
            m = re.match(r'T\["(Code\.[0-9a-f]{8})"\] = ("(?:[^"\\]|\\.)*")$', line)
            if m:
                uk[m.group(1)] = FW.unlua(m.group(2))
    rows = [(k, en, uk.get(k, "")) for k, en, *_ in rows_en]
    return rows, _tmw_own(rows) | {"Details", "Damage", "Meter", "WoW", "Forever"} | _ranks()   # Title Case labels


def spellactivationoverlay():
    """(rows, own words) for UADD_SpellActivationOverlay, or None without SpellActivationOverlay. Keyed Code.<hash of
    one code literal> (tools/sao_source.py); our Ukrainian: data/text*.lua, T["Code.<hash>"] = "...". The spell and
    item names of its option lists come from UADD.UALL.Spell and .Item at runtime (UADD_SpellActivationOverlay/
    Labels.lua), never from our rows."""
    import sao_source as S
    rows_en, _ = S.source(S.addon_dir())
    if not rows_en:
        return None
    uk = {}
    for path in sorted((HERE.parent / "UADD_SpellActivationOverlay" / "data").glob("text*.lua")):
        for line in path.read_text(encoding="utf-8").splitlines():
            m = re.match(r'T\["(Code\.[0-9a-f]{8})"\] = ("(?:[^"\\]|\\.)*")$', line)
            if m:
                uk[m.group(1)] = FW.unlua(m.group(2))
    rows = [(k, en, uk.get(k, "")) for k, en, *_ in rows_en]
    return rows, _tmw_own(rows) | {"SpellActivationOverlay", "SAO", "WoW"} | _ranks()   # Title Case labels


def dialogueui():
    """(rows, own words) for UADD_DialogueUI, or None without Dialogue UI. Keyed by its L key: the English is its
    Locales/enUS.lua (tools/make_dui_data.py read_enus), our Ukrainian is ui/locale.lua (read_locale; "text" or
    G"id", false = kept English). Quest titles, the NPC's quest list and reward items come from U.NameText (the
    UADD.UALL routes) at runtime (UADD_DialogueUI/Names.lua), never from our rows."""
    import glossary
    import make_dui_data as M
    src = M.DEFAULT / "Locales" / "enUS.lua"
    if not src.is_file():
        return None
    enus, _ = M.read_enus(src)
    gl = glossary.Glossary()
    uk = {k: FW.text_of(v, gl) or "" for k, v in M.read_locale() if v != "false"}
    rows = [(M.unlua(k), en, uk.get(k, "")) for k, (_, en) in enus.items()]
    return rows, _tmw_own(rows) | {"DialogueUI", "Dialogue", "UI", "WoW", "Forever"} | _ranks()   # Title Case labels


def bigwigs():
    """(rows, own words) for UADD_BigWigs, or None without BigWigs. Keyed Code.<hash of the text as BigWigs draws it>
    (tools/bw_source.py); our Ukrainian: data/text*.lua, T["Code.<hash>"] = "...". Boss, spell, zone and item names
    come from the UADD.UALL routes at runtime, never from our rows."""
    import bw_source as S
    rows_en, _ = S.source(S.addon_dir())
    if not rows_en:
        return None
    uk = {}
    for path in sorted((HERE.parent / "UADD_BigWigs" / "data").glob("text*.lua")):
        for line in path.read_text(encoding="utf-8").splitlines():
            m = re.match(r'T\["(Code\.[0-9a-f]{8})"\] = ("(?:[^"\\]|\\.)*")$', line)
            if m:
                uk[m.group(1)] = FW.unlua(m.group(2))
    rows = [(k, en, uk.get(k, "")) for k, en, *_ in rows_en]
    return rows, _tmw_own(rows) | {"BigWigs", "WoW", "Forever"} | _ranks()   # Title Case labels


def fitcraft():
    """(rows, own words) for UADD_FitCraft, or None without FitCraft. Keyed Code.<hash of the text as FitCraft draws
    it> (tools/fcr_source.py); our Ukrainian: data/text*.lua. Zone, boss, item, spell and quest names come from the
    UADD.UALL routes at runtime (Words.lua NAMES), never from our rows."""
    import fcr_source as S
    addon = S.addon_dir()
    rows_en = S.source(addon)[0] if addon else []
    if not rows_en:
        return None
    uk = {}
    for path in sorted((HERE.parent / "UADD_FitCraft" / "data").glob("text*.lua")):
        for line in path.read_text(encoding="utf-8").splitlines():
            m = re.match(r'T\["(Code\.[0-9a-f]{8})"\] = ("(?:[^"\\]|\\.)*")$', line)
            if m:
                uk[m.group(1)] = FW.unlua(m.group(2))
    rows = [(k, en, uk.get(k, "")) for k, en, *_ in rows_en]
    return rows, _tmw_own(rows) | {"FitCraft", "WoW", "Forever"} | _ranks()   # Title Case labels
