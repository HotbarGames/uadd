"""UADD_Pawn/ScaleSelector.lua, step 14 of flow_pawn_scales.py (lesson 5 again, 2026-12-20): a scale line's room.
  * a row not laid out yet (width 0): never a final no: its English now, ours once it has its width (asked again
    within 3 s), no lost row;
  * ours wider than the row but no wider than its English x1.05 + 2: ours;
  * ours wider than both: its English, and /uadd missed on says why (U.Lost "width", module "pawn").
"""
from flow_pawn_sel import LONG, SEL, SHORT
from loader import lua_str, txt

MID = "Квіксдовгийспек"                     # wider than its English x1.05+2, inside a 150-wide row


def _sel(g):
    out = {}
    for row in (txt(g.M.selector()) or "").split("\n"):
        if row.count("\t") == 2:
            k, t, f = row.split("\t")
            out[k] = (t, f == "1")
    return out


def s14(check, g):
    M, P = g.M, g.P
    for en_, uk_ in SHORT.items():
        M.say(lua_str(en_), lua_str(uk_))
    M.say(lua_str("Quixlong"), lua_str(LONG))
    M.say(lua_str("Qw"), lua_str(MID))
    for k, (name, prov) in dict(SEL, zzF=("Qd: Qw", "Starter")).items():
        M.scale(lua_str(k), lua_str(name), lua_str(prov) if prov else None, 11, 1)
    uk = " " + SHORT["Qd"] + ": " + SHORT["Qb"]
    bad = []
    P.uadd("missed on")
    P.open()
    # 1: rows not laid out yet
    M.makeWidth(0)
    P.refresh()
    M.makeWidth(None)
    first = _sel(g).get("zzF")
    lost = txt(M.lost())
    if first != (" Qd: Qw", False) or "width|pawn| Qd: Qw" in lost:
        bad.append(("unknown room: English, no row", first, lost))
    M.lineWidth(150)
    P.wait(3.5)
    late = _sel(g).get("zzF")
    if late != (" " + SHORT["Qd"] + ": " + MID, True):
        bad.append(("unknown room: ours once it has its width", late))
    # 2: wider than the row, no wider than its English x1.05 + 2
    M.lineWidth(10)
    P.refresh()
    M.lineWidth(10)
    P.uadd("pawn off")
    P.uadd("pawn on")
    near = _sel(g).get("zzA")
    if near != (uk, True):
        bad.append(("wider than the row, not than its English: ours", near))
    # 3: wider than both
    M.makeWidth(150)
    P.refresh()
    wide = _sel(g).get("zzD")
    lost = txt(M.lost())
    if wide != (" Qd: Quixlong", False) or "width|pawn| Qd: Quixlong" not in lost:
        bad.append(("wider than both: English and a width row", wide, lost))
    P.close()
    check("scales 14: a row not laid out is asked again; ours up to the English x1.05+2; else English with a width "
          "row", not bad, bad[:4])
    return not bad
