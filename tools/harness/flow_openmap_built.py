"""UADD_OpenMap on lines OpenMap builds from L's words (ours) and its own parts, on the stand-in
(tools/harness/openmap/Built.lua): the note and pin editors'
titles, a row of the pin list and the dock's tooltip, each with a zone name the game gives in English.

With a zone UALL saved, each line is whole Ukrainian (the version and the player's note kept as they
are); with one nobody saved, whole English; the hold key gives OpenMap's English back. The player's
own note stays exactly as written in the pin list row and the pin tooltips, on, held and off. Then the World
Map's hover label (flow_openmap_label.py). Called from flow_openmap.in_game; the Lua helpers are in flow_openmap.lua.
"""
import re

import flow_openmap_label
from loader import lua_str, txt

ZONE, NOWHERE = "Razorfen Kraul", "Zorp Blatter"   # a zone the journal saved; a made-up one
CYR = re.compile("[Ѐ-ӿ]")
HELD = 0.3


def _texts(M, s, version, zone):
    M.built(lua_str(version), lua_str(zone))
    M.wait(1.2)                          # the next look finds the new windows and hooks their texts
    M.built(lua_str(version), lua_str(zone))   # OpenMap sets them again: through the hook
    s.pump(5)
    return {txt(k): txt(v) for k, v in M.builtTexts().items()}


def _want(L, zone, dot=" — "):
    """Our Ukrainian joins with " — " (UADD's file has no "·"); OpenMap's English held in our file: ", " (U.Glue)."""
    pin = "%s%s%s  45.2, 30.1  |cff99ccff%s|r" % (L("Map pin"), dot, zone, L("Shared by %s").replace("%s", "Quix"))
    return {"new": f"{L('New note')}{dot}{zone}", "old": f"{L('Note')} #3{dot}{zone}", "pin": pin,
            "row": f"{zone}{dot}|cffffffffmy note|r |cffe6c27a({L('drawing')})|r |cff80f070({L('followed')})|r"}


def run(s, M, check):
    L = lambda k: txt(M.L(lua_str(k)))  # noqa: E731
    zone_uk = txt(M.cached("zones", ZONE))
    got = _texts(M, s, "v0.8.9", ZONE)
    want = _want(L, zone_uk)
    check("built lines: note and pin titles, pin row all Ukrainian",
          zone_uk and got == want and not any(ZONE in v for v in got.values()), {"got": got, "want": want})

    _texts(M, s, "v0.8.9", ZONE)
    M.key(True)
    M.wait(HELD)
    held = {txt(k): txt(v) for k, v in M.builtTexts().items()}
    M.key(False)
    M.wait(0.1)
    en = _want(lambda k: k, ZONE, ", ")
    check("built lines, hold key: OpenMap's English back, whole (its dot swapped in our file)", held == en,
          {"got": held, "want": en})
    back = {txt(k): txt(v) for k, v in M.builtTexts().items()}
    check("built lines, hold key released: Ukrainian again", back == want, back)

    odd = _texts(M, s, "v0.8.9", NOWHERE)
    mixed = [v for v in odd.values() if CYR.search(v)]
    check("built lines, a zone nobody saved: whole English, never half", not mixed, odd)

    tip = txt(M.dockTip(lua_str(ZONE)))
    check("dock tooltip: L[\"To\"] and the zone, all Ukrainian", tip == f"{L('To')} {zone_uk}", tip)
    tip = txt(M.dockTip(lua_str(NOWHERE)))
    check("dock tooltip, a zone nobody saved: whole English", tip == f"To {NOWHERE}", tip)
    _notes(s, M, check)
    M.closeBuilt()
    flow_openmap_label.run(s, M, check)   # the World Map's hover label: OpenMap's levels and fishing


# Notes a player might write (or get from another player): our words, English, names, a long one.
NOTES = ("малюнок", "Нотатка", "Поділився: Вася", "Скриня біля Orgrimmar", "Квест на Level 20",
         "Нотатка for raid", "Позначка Hogger", "my note Orgrimmar", "ж" * 80)


def _note_lines(s, M, note):
    """The note as the pin list row and both pin tooltips show it: [(where, what is shown)]."""
    M.built(lua_str("v0.8.9"), lua_str(ZONE), lua_str(note))
    s.pump(5)
    row = txt(M.builtTexts()["row"])
    note_at = row.find("|cffffffff")   # after " · ", " — " or ", " (the dot's form depends on the font drawn)
    got = [("row", row[note_at:].split("|r", 1)[0] + "|r" if note_at >= 0 else row)]
    for how in ("data", "pin"):
        got.append((how + " tip", txt(M.pinTip(lua_str(note), lua_str(ZONE), how)[1])))
    return got


def _notes(s, M, check):
    """The player's own text is never changed: in the pin list row and the pin tooltips, on and off."""
    bad = []
    for state in ("on", "held", "off"):
        if state == "held":
            M.key(True)
            M.wait(HELD)
        if state == "off":
            s.uadd("openmap off")
        for note in NOTES:
            want = {"row": f"|cffffffff{note}|r", "data tip": note, "pin tip": note}
            bad += [(state, where, note, shown) for where, shown in _note_lines(s, M, note) if shown != want[where]]
        if state == "held":
            M.key(False)
            M.wait(0.1)
    s.uadd("openmap on")
    check(f"player text untouched: {len(NOTES)} notes in the pin row and pin tooltips, on, held and off",
          not bad, bad[:4] or "all as written")
