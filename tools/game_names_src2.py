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
