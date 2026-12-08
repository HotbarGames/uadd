"""Road to Sixty's half-translation check (halves.py): every real template of the installed addon (read at run
time by tools/rts_source.py, never kept), sent through the module's own Words.Translate in a game with the
stand-in, UADD and UADD_RoadToSixty (flow_rts.game). What each slot holds comes from the module's data
(ns.SORT): f a free name ("Quix"), t a link (a gear bar's "when" in WHEN_T), v and n a value (WHEN_T's item: a
made-up name a stubbed route knows). Run alone: python3 tools/harness/flow_rts_halves.py
"""
import os
import re
import sys

import flow_rts
import halves_mods

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import hashtext  # noqa: E402
import rts_source  # noqa: E402
from flow import Check  # noqa: E402
from loader import lua_str, txt  # noqa: E402

LINK = "|cff1eff00|Hitem:6948::::::::|h[Quix]|h|r"
# Templates whose t slot the addon fills with a chart's name in small letters (StatsScreen.lua: its CURVES
# table, each name put through :lower()): fed that real name, read from the installed addon, never kept.
LOWERED = {"Code.9207f3ad"}
# Gear bar lines whose t slot the addon fills with a "when" (GearScreen.lua's When: "level N"; Tips.lua reads it):
# fed the real one, made from the installed addon's piece (flow_rts_pieces.ROLES2 "levelat"), never kept; their n slot
# (an item) a made-up name only a stubbed UADD.UALL.Item route knows (lesson 20).
WHEN_T = {"Code.1ca21ec9", "Code.e2fa1c2e", "Code.7308e22f"}
# A level and the map's date (Tips.lua LevelDate: a path's first and last trip, a scrub point): the date slot (sort u
# in ns.SORT, so the shapes reader leaves it) fed a made-up date in the map's form.
DATE_U, MAPDATE = {"Code.83a6ef2d", "Code.667eca79", "Code.16a2068b"}, "05 Nov 2026, 14:07"
ITEM, ITEM_UK = "Zorp Ore", "Зорпова руда"
# Another player's tooltip (UADD_RoadToSixty/People.lua): a head whose t slot holds a list the addon builds of its own
# parts; fed a real one, made from the installed addon's count row ("<n> <times word>" with 3), never kept.
PEOPLE_T, PEOPLE_PART = {"Code.e585be8a", "Code.dc16df9d"}, "Code.88b3f8bf"
STUB = """function(item, uk)
    local UA = UADD.UALL
    local old = UA.Item
    UA.Item = function(en, ...) if en == item then return uk end return old(en, ...) end
end"""


def when_text():
    """A real "when" of the installed addon ("level 30" made from its piece), or None."""
    try:
        import flow_rts_pieces
        p = flow_rts_pieces.pieces()
        return p["en2"]["levelat"] % 30 if "en2" in p else None
    except Exception:  # noqa: BLE001
        return None


def chart_word(addon):
    """The first chart name of the installed addon, in small letters, or None."""
    try:
        with open(os.path.join(addon, "StatsScreen.lua"), encoding="utf-8", errors="replace") as f:
            src = f.read()
    except OSError:
        return None
    m = re.search(r"local CURVES = \{(.*?)\n\}", src, re.S)
    names = re.findall(r'\{\s*"\w+",\s*"([^"]+)"', m.group(1)) if m else []
    return names[0].lower() if names else None


def templates(sorts):
    """[tpl] for each real template; ([], why) when the addon is not installed."""
    addon = rts_source.addon_dir()
    rows, why = rts_source.source(addon) if addon else ([], "not installed")
    low = chart_word(addon) if addon else None
    when = when_text() if addon else None
    part = next((en for key, en, *_ in rows if key == PEOPLE_PART), None)
    people = part.replace("%s", "3", 1) if part else None
    tps = []
    for key, en, *_ in rows:
        if not hashtext.is_template(en):
            continue
        s = sorts.get(key) or ""
        free = {i: halves_mods.NAME for i, c in enumerate(s, 1) if c == "f"}
        t = low if key in LOWERED and low else when if key in WHEN_T and when else LINK
        t = people if key in PEOPLE_T and people else t
        good = {i: t for i, c in enumerate(s, 1) if c == "t"}
        if key in WHEN_T:
            good.update({i: ITEM for i, c in enumerate(s, 1) if c == "n"})
        if key in DATE_U:
            good.update({i: MAPDATE for i, c in enumerate(s, 1) if c == "u"})
        tps.append(halves_mods.tpl(key, en, free, good, sorts=s))
    return tps, why


def run_checks():
    checks = []

    def check(name, ok, detail=""):
        checks.append(Check("rtsh: " + name, bool(ok), str(detail)))
    if not flow_rts.module_there():
        halves_mods.rts(check, None, [], "skipped: " + flow_rts.MODULE + " folder missing")
        return checks, {}
    c, _ = flow_rts.game(True)
    c.lua.eval(STUB)(lua_str(ITEM), lua_str(ITEM_UK))
    ns = c.H.ns.UADD_RoadToSixty
    sorts = {txt(k): txt(v) for k, v in ns.SORT.items() if isinstance(v, (str, bytes))}
    tps, why = templates(sorts)
    halves_mods.rts(check, ns.Words, tps, "" if tps else halves_mods.SKIP)
    return checks, {"templates": len(tps), "source": why if not tps else ""}


if __name__ == "__main__":
    cs, fs = run_checks()
    for x in cs:
        print(("PASS  " if x.ok else "FAIL  ") + x.name + (f"  [{str(x.detail)[:400]}]" if not x.ok else ""))
    print(fs)
    print(f"{sum(x.ok for x in cs)}/{len(cs)} ok")
    sys.exit(0 if all(x.ok for x in cs) else 1)
