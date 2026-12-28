"""What tools/test_game_names.py reads for more modules (docs/LESSONS.md, lesson 9), as tools/game_names_src2.py does:
each module's texts as [(key, English, our Ukrainian or "")], the English read from the installed addon, never kept.
"""
import re
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import fxpb_words as FW  # noqa: E402

DATA = re.compile(r'T\["(Code\.[0-9a-f]{8})"\] = ("(?:[^"\\]|\\.)*")$')


def _code_rows(source, folder):
    """[(key, English, ours or "")] of a module keyed Code.<hash> (its *_source.py), or None without the addon."""
    addon = source.addon_dir()
    rows_en = source.source(addon)[0] if addon else []
    if not rows_en:
        return None
    uk = {}
    for path in sorted((HERE.parent / folder / "data").glob("text*.lua")):
        for line in path.read_text(encoding="utf-8").splitlines():
            m = DATA.match(line)
            if m:
                uk[m.group(1)] = FW.unlua(m.group(2))
    return [(k, en, uk.get(k, "")) for k, en, *_ in rows_en]


def baganator():
    """(rows, own words) for UADD_Baganator, or None without Baganator (tools/bgt_source.py). Item class and
    subclass headers come from U.UALL.Text at runtime (Words.lua Game), never from our rows."""
    import bgt_source as S
    from game_names_src2 import _ranks, _tmw_own
    rows = _code_rows(S, "UADD_Baganator")
    if rows is None:
        return None
    return rows, _tmw_own(rows) | {"Baganator", "Syndicator", "WoW", "Forever"} | _ranks()   # Title Case labels


def syndicator():
    """(rows, own words) for UADD_Syndicator, or None without Syndicator (tools/syn_source.py). Item, character
    and realm names in its tooltip and /syns lines are kept as the game gives them, never from our rows."""
    import syn_source as S
    from game_names_src2 import _ranks, _tmw_own
    rows = _code_rows(S, "UADD_Syndicator")
    if rows is None:
        return None
    return rows, _tmw_own(rows) | {"Syndicator", "Baganator", "WoW", "Forever"} | _ranks()   # Title Case labels


def pricehead():
    """(rows, own words) for UADD_PriceHead, or None without PriceHead (tools/ph_source.py). Item names in its rows
    and chat lines come from U.NameText at runtime (Words.lua Items), never from our rows."""
    import ph_source as S
    from game_names_src2 import _ranks, _tmw_own
    rows = _code_rows(S, "UADD_PriceHead")
    if rows is None:
        return None
    return rows, _tmw_own(rows) | {"PriceHead", "PH", "AH", "WoW", "Forever"} | _ranks()   # Title Case labels


def wuber():
    """(rows, own words) for UADD_Wuber, or None without Wuber (tools/wub_source.py). Keyed by Wuber's own English
    (GPL-3.0). Place, item and spell names come from the UADD.UALL routes at runtime (Names.lua), never our rows."""
    import drift_wub as D
    import wub_source as S
    from game_names_src2 import _ranks, _tmw_own
    addon = S.addon_dir()
    rows_en = S.source(addon)[0] if addon else []
    if not rows_en:
        return None
    uk = {}
    for path in sorted((HERE.parent / "UADD_Wuber" / "data").glob("text*.lua")):
        uk.update(D.data_table(path.read_text(encoding="utf-8")))
    rows = [(k, en, uk.get(en, "")) for k, en, *_ in rows_en]
    return rows, _tmw_own(rows) | {"Wuber", "Eats", "OpenMap", "WoW", "Forever"} | _ranks()   # Title Case labels


def last_target():
    """(rows, own words) for UADD_LastTarget, or None without Last Target (tools/ltg_source.py). Keyed by its own locale
    keys. NPC and mob names come from U.UALL.Npc at runtime (Module.lua), never from our rows."""
    import ltg_source as S
    from game_names_src2 import _ranks, _tmw_own
    addon = S.addon_dir()
    if not addon:
        return None
    uk = S.ours()
    rows = [(k, en, uk.get(k, "")) for k, en in S.english(addon).items()]
    return rows, _tmw_own(rows) | {"Last", "Target", "English", "WoW", "Forever"} | _ranks()   # Title Case labels
