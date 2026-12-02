"""Step 17 of flow_wp.py: the map pin's tooltip (UADD_WaypointUI/Tooltip.lua). Waypoint UI fills GameTooltip itself
when the mouse is over its pin; its remove hint (p["hint"], read from the installed addon) is ours in UADD's Cyrillic
font, the pin's name ("Quix") and a line we have no word for stay as they are. A frame not of its pins that fills
GameTooltip the same way costs no look-up and stays English. The hold key (lesson 32 again): held, the English in
our font, its record kept; a tooltip shown while held is English, ours on the release. Off, and off while held: the
English in its own font, no record. Mutants pintip, pinhold, pinoff (flow_wp.lua CUTS) want this step to fail."""
from flow_wp_steps import w
from loader import lua_str, txt

STEP = "17 map pin tooltip"


def _line(M, i): return txt(M.tipText(i) or "")  # noqa: E704
def _st(M): return _line(M, 3), M.tipCyr(3), M.tipRec(3)  # noqa: E704


def tip(check, M, p):
    M.feed("pinHint", lua_str(p["hint"]))
    uk, en = w(M, p["hint"]), p["hint"]
    M.pinTip(False)
    shown = _st(M) + (_line(M, 1), _line(M, 2))
    ok_show = bool(uk) and shown == (uk, True, True, "Quix", "Zorp blatter quix")
    check(f"{STEP}: on the pin, the remove hint ours in our font; its name and an unknown line kept", ok_show, shown)

    M.key(True)
    held = _st(M)
    M.key(False)
    rel = _st(M)
    M.tipHide()
    M.key(True)
    M.pinTip(False)
    newheld = _st(M)
    M.key(False)
    newrel = _st(M)
    ok_hold = held == (en, True, True) and rel == (uk, True, True) and newheld[0] == en and newrel == (uk, True, True)
    check(f"{STEP}: held, the English in our font, record kept; released, ours; shown while held, ours on release",
          ok_hold, (held, rel, newheld, newrel))

    M.uadd(lua_str("waypointui off"))
    off = _st(M)
    M.pinTip(False)
    offnew = _st(M)
    M.uadd(lua_str("waypointui on"))
    M.pinTip(False)
    again = _st(M)
    M.key(True)
    M.uadd(lua_str("waypointui off"))
    offheld = _st(M)
    M.key(False)
    M.uadd(lua_str("waypointui on"))
    gone = (en, False, False)
    ok_off = off == gone and offnew == gone and again == (uk, True, True) and offheld == gone
    check(f"{STEP}: off, and off while held: the English in its own font, no record; on again ours", ok_off,
          (off, offnew, again, offheld))

    M.tipHide()
    hidden = (M.tipCyr(3), M.tipRec(3))
    calls = M.pinTip(True)
    other = _st(M)
    M.tipHide()
    ok_other = hidden == (False, False) and calls == 0 and other == gone
    check(f"{STEP}: hidden, the line's own font back; another frame's tooltip: no look-up, English", ok_other,
          (hidden, calls, other))
    return ok_show and ok_hold and ok_off and ok_other
