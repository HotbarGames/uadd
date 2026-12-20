"""UADD_GearQuestForever/Window.lua, step "window 6" of flow_gq_window.py (lesson 5 again, 2026-12-20): a button's room.
  * a room not known yet (width 0, before its layout): never a final no: its English now, ours once it is laid out,
    asked again within 2 s (not on a lost row);
  * ours wider than the room but no wider than its English x1.05 + 2: ours (never worse than the English);
  * ours wider than both: its English, and /uadd missed on says why (U.Lost "width", module "gq").
"""
from loader import lua_str, txt

SPEC, UK = "Zorpish", "Зорпівська"


def _t(W, k):
    return txt(W.text(lua_str(k)))


def widthroom(check, c, M, W):
    bad = []
    M.uadd("missed on")
    W.sim(lua_str(SPEC))
    fac_en = txt(W.factions()[1])
    # 1: a room not known yet
    W.setWidth(lua_str(SPEC), 0)
    M.uadd("gq off")
    M.uadd("gq on")
    now = _t(W, SPEC)
    lost = txt(W.lost())
    if now != SPEC or "width|gq|" + SPEC in lost:
        bad.append(("unknown room: English now, no lost row", now, lost))
    W.setWidth(lua_str(SPEC), 150)
    M.wait(2.5)
    later = _t(W, SPEC)
    if later != UK:
        bad.append(("unknown room: ours once laid out", later))
    # 2: wider than the room, no wider than its English x1.05 + 2
    M.uadd("gq off")
    en_w = W.width(lua_str("faction1"))
    W.setWidth(lua_str("faction1"), 50)
    M.uadd("gq on")
    ours_w = W.width(lua_str("faction1"))
    got = _t(W, "faction1")
    if not (ours_w > 50 - 16 and ours_w <= en_w * 1.05 + 2) or got == fac_en:
        bad.append(("wider than room, not than its English: ours", got, ours_w, en_w))
    # 3: wider than both: English, a row
    M.uadd("gq off")
    en_s = W.width(lua_str(SPEC))
    W.setWidth(lua_str(SPEC), 70)
    M.uadd("gq on")
    got = _t(W, SPEC)
    lost = txt(W.lost())
    if got != SPEC or "width|gq|" + SPEC not in lost:
        bad.append(("wider than both: English and a width row", got, lost, en_s))
    check("window 6 button room: not known yet is asked again; ours up to the English x1.05+2; else English with a "
          "width row", not bad, bad[:4])
    return not bad
