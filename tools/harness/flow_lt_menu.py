"""Steps 14 and 15 of flow_lt.py (the game's pooled menu its dropdown opens; a tooltip with a forbidden owner).
F is the flow_lt module; run from flow_lt.steps on game A."""
from flow_pawn_game import cyr
from loader import lua_str


def menu_steps(F, check, M):
    """14: the game's pooled menu (not under its window) its dropdown opens; 15: a tooltip with a forbidden owner."""
    menu, lines = F.menu, F.lines

    def ours(m):
        return len(m) >= 3 and all(cyr(t) and f == "1" for t, f, _ in m)

    def english(m):
        return len(m) >= 3 and all(not cyr(t) and f == "0" and o == "1" for t, f, o in m)

    def held(m):                     # the English in our font (owner, 2026-11-27): only the text changes
        return len(m) >= 3 and all(not cyr(t) and f == "1" for t, f, _ in m)
    m = menu(M, True)
    n0 = int(M.menuRecords())
    check("14 its dropdown's menu: our names in our Cyrillic font", ours(m), m)
    M.key(True)
    h, hn = menu(M), int(M.menuRecords())
    M.key(False)
    r, rn = menu(M), int(M.menuRecords())
    check("14 menu, hold key: English in our font, every record kept; released: ours",
          held(h) and ours(r) and n0 >= 3 and hn == n0 and rn == n0, (h, r, n0, hn, rn))
    M.key(True)
    M.uadd("lt off")                 # off while held: the game's font object back, no record left
    oh, on_ = menu(M), int(M.menuRecords())
    M.key(False)
    M.uadd("lt on")
    m = menu(M, True)
    M.key(True)
    M.closeMenu()                    # the game's pooled menu hidden while held: its font object back, no record
    ch = int(M.menuRecords())
    hid = menu(M, True)
    M.key(False)
    check("14 menu, off while held: English, the game's font object, no record; hidden while held: none kept; "
          "opened again held: English", english(oh) and on_ == 0 and ours(m) and ch == 0 and english(hid),
          (oh, on_, m, ch, hid))
    M.closeMenu()
    menu(M, True)
    M.uadd("lt off")
    o = menu(M)
    o2 = menu(M, True)
    check("14 menu, off: English with the game's font object back, also opened again", english(o) and english(o2),
          (o, o2))
    M.closeMenu()
    M.uadd("lt on")
    m = menu(M, True)
    M.closeMenu()
    check("14 menu, on again: ours; hidden: none left in our font", ours(m) and int(M.menuCount()) == 0, m)
    out, reported, faults = M.forbiddenTip(lua_str("Quix plain line"))
    out = lines(out)
    check("15 a tooltip with a forbidden owner: no error, no fault", reported == 0 and faults == 0
          and out == ["Quix plain line"], (out, reported, faults))
