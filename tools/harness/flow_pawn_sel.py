"""UADD_Pawn/Scales.lua, step 13 of flow_pawn_scales.py: the scale selector's lines (W.Selector). Split out of
flow_pawn_scales.py (size budget); it is called from there and runs on that file's game (the `g` it builds).
"""
from loader import lua_str, txt

# Step 13's scales: key -> (name, provider). A Pawn "Class: Spec" with both words; one with a part missing; a player's
# scale with the same name (as typed, lesson 13); one whose word is too wide for the row (lesson 5); one whose word
# is "not now" at first (lesson 34). Short words: they fit the 150-wide row at 6 per byte (no glyph table) too.
SEL = {"zzA": ("Qd: Qb", "Starter"), "zzB": ("Qd: Quixwob", "Starter"), "zzC": ("Qd: Qb", None),
       "zzD": ("Qd: Quixlong", "Starter"), "zzE": ("Qd: Ql", "Starter")}
SHORT = {"Qd": "Кд", "Qb": "Кб"}
LONG = "Квіксдовгийпредовгийнадзвичайнодовгийспек"
LATE = "Кл"


def _sel(g):
    out = {}
    for row in (txt(g.M.selector()) or "").split("\n"):
        if row.count("\t") == 2:
            k, t, f = row.split("\t")
            out[k] = (t, f == "1")
    return {k: v for k, v in out.items() if k in SEL}


def s13(check, g):
    M, P = g.M, g.P
    for en_, uk_ in SHORT.items():
        M.say(lua_str(en_), lua_str(uk_))
    M.say(lua_str("Quixlong"), lua_str(LONG))
    M.say(lua_str("Ql"), lua_str(LATE), True)
    for k, (name, prov) in SEL.items():
        M.scale(lua_str(k), lua_str(name), lua_str(prov) if prov else None, 11, 1)
    uk = " " + SHORT["Qd"] + ": " + SHORT["Qb"]
    en = {k: (" " + n, False) for k, (n, _) in SEL.items()}
    ours = dict(en, zzA=(uk, True))
    texts = lambda d: {k: v[0] for k, v in d.items()}
    P.open()
    P.refresh()                                   # as Pawn on a click: every line made anew
    first = _sel(g)
    P.key(True)
    held = _sel(g)
    P.key(False)
    released = _sel(g)
    P.uadd("pawn off")
    off = _sel(g)
    P.uadd("pawn on")
    on = _sel(g)
    P.refresh()
    again = _sel(g)
    M.say(lua_str("Ql"), lua_str(LATE))            # the source is ready now: asked again within 3 s
    P.wait(3.5)
    late = _sel(g).get("zzE")
    fbad = list(P.fonts(False)[0].values())
    hits = [txt(x) for x in P.boxes().values()]
    stored = {k: M.stored(lua_str(k)) for k in SEL}
    P.close()
    ok = (first == ours and texts(held) == texts(en) and released == ours and off == en and on == ours
          and again == ours and late == (" " + SHORT["Qd"] + ": " + LATE, True) and not fbad and not hits
          and stored == {k: n for k, (n, _) in SEL.items()})
    check("scales 13: the selector line of Pawn's own 'Class: Spec' scale is ours, in a Cyrillic font; a part "
          "missing, the player's scale of the same name, a word too wide for the row: English; held and off "
          "English, back on release and on; after 'not now', ours a little later; Pawn's stored names kept",
          ok, {"first": first, "held": held, "released": released, "off": off, "on": on, "again": again,
               "late": late, "fonts": fbad[:3], "boxes": hits[:3], "stored": stored})
    return ok
