"""Step 7 of flow_wtw_steps.py (UADD_WhatTheWhisper): five errors turn the module off for the session; then on
again. Imported by flow_wtw_steps, which re-exports faults and refaults."""
import flow_wtw as F
from flow_pawn_game import diff
from flow_wtw_texts import STEPS
from loader import lua_str, txt


def faults(check, c, M, E, A=None):
    M.wait(4)
    M.throw(5)
    for _ in range(3):
        M.key(True)
        M.key(False)
    left = int(M.thrown())
    M.throw(0)
    M.wait(0.3)
    d = diff(E, F.snap(M))
    said = "\n".join(c.chat()[-8:])
    M.key(True)
    M.key(False)
    d2 = diff(E, F.snap(M))
    ok = left == 0 and not M.on() and "вимкнено до кінця сесії" in said and not d and not d2 and F.enus_exact(M)
    check(STEPS["faults"], ok, (left, M.on(), d[:3], d2[:2], said[-200:]))
    return ok


def refaults(check, c, M, E, A):
    """After faults (run here first on a fresh game): on again, then another language picked in its list."""
    from flow_pawn_game import cyr
    if M.on():
        faults(lambda *a: None, c, M, E)
    turned = not M.on()
    M.uadd("wtw on")
    M.wait(0.3)
    on = diff(A, F.snap(M))
    code = txt(M.locale(lua_str("deDE")))
    n, first = M.cyrL()
    exact, drawn = F.enus_exact(M), [k for k, v in F.snap(M).items() if k.startswith("L:") and cyr(v)]
    back = txt(M.locale(lua_str("auto")))
    d = diff(A, F.snap(M))
    ok = turned and not on and code == "deDE" and int(n) == 0 and exact and not drawn and back == "enUS" and not d
    check(STEPS["refaults"], ok, (turned, on[:2], code, int(n), first and txt(first), exact, drawn[:2], back, d[:2]))
    return ok
