"""H2: the real addon's pieces that steps 14 and 15 of flow_rts_mod.py glue, read by role from the pin at run time.

Each role is named by the hash of its English (the module's keys); the English itself is read from any literal of
the v1 files (rows or format pieces) and never written down. put_pieces(c) hands them to the Lua steps.
"""
from loader import lua_str

# Step 14 (flow_rts_mod3.lua): the pieces Journal.lua reads, by role -> the hash of their English (its keys).
ROLES = {"grouped": "7a31a7d7", "more": "d07f9e74", "killed": "15605f45", "pet": "0b889cce", "mined": "0dabd412",
         "gathered": "42f00b89", "hearth": "3a7e2f4a", "inside": "000eb1e1", "inn": "0b87f7bc", "to": "7c709788",
         "party": "0dddcd95", "raid": "7c8bb125", "short": "7ea310b6", "nothing": "7ed4460f", "level": "399f67fa",
         "mapline": "d16f1ff0", "played": "b0229344", "playing": "6148690d", "seen": "10592050", "ago": "14530d09", "flight": "0c857d3c",
         "datefmt": "66b8a6b8", "dayfmt": "7a3a7d5b"}
# Step 15 (flow_rts_mod4.lua): the tooltip pieces Tips.lua reads (Map.lua's played line, GearScreen.lua's when, worn
# and source lines; the glued source lines are made from these pieces, as tools/rts_source.py GLUED does).
ROLES2 = {"played": "14ff1b04", "thislevel": "cd418c21", "levelat": "a0d33c66", "weekat": "08bce918",
          "wornnext": "e2fa1c2e", "wornuntil": "7308e22f", "wornstart": "1ca21ec9", "got": "0b87efaf",
          "dropby": "a3b91ace", "mob": "0eedb384", "quest": "7382e9dc", "colon": "005971df", "questno": "17f48157",
          "boughtby": "afb67e22", "enchby": "8ce1ba4a"}
_pieces = {}


def pieces():
    """{"en": {role: English}, "at": {role: [(file, line)]}, "dates": [...], "days": [...], "en2": {role: English}}
    or "why" (step 14's pieces) and "why2" (step 15's) with the reason one is missing."""
    if _pieces:
        return _pieces
    try:
        import calendar
        import locale
        import time
        import hashtext as HT
        import lua_literals as LL
        import rts_source as RS
        addon = RS.addon_dir()
        en, at, en2 = {}, {}, {}
        want = {h: role for role, h in ROLES.items()}
        want2 = {h: role for role, h in ROLES2.items()}
        for f in RS.V1:
            if not (addon / f).is_file():
                continue
            for value, line, _, _ in LL.literals(addon / f):
                h = HT.djb2_piece(value)        # pieces: plain djb2, never the twin key (lesson 92)
                role = want.get(h)
                if role:
                    en[role] = value
                    at.setdefault(role, []).append((f, line))
                if h in want2:
                    en2[want2[h]] = value
        gone2 = sorted(set(ROLES2) - set(en2))
        if gone2:
            _pieces["why2"] = f"tooltip pieces gone or changed: {gone2}"
        else:
            _pieces["en2"] = en2
        gone = sorted(set(ROLES) - set(en))
        if gone:
            _pieces["why"] = f"pieces gone or changed: {gone}"
            return _pieces
        was = locale.setlocale(locale.LC_TIME)
        locale.setlocale(locale.LC_TIME, "C")       # the game's date() writes English names
        try:
            dates = [time.strftime(en["datefmt"], time.gmtime(calendar.timegm((2026, m, 5, 14, 7, 0))))
                     for m in range(1, 13)]
            start = calendar.timegm((2026, 11, 30, 12, 0, 0))
            days = [time.strftime(en["dayfmt"], time.gmtime(start + i * 86400)).replace(" 0", " ") for i in range(7)]
        finally:
            locale.setlocale(locale.LC_TIME, was)
        _pieces.update(en=en, at=at, dates=dates, days=days)
    except Exception as e:  # noqa: BLE001
        _pieces["why"] = f"addon not readable ({type(e).__name__}: {str(e)[:80]})"
    return _pieces


def put_pieces(c):
    P, R, lua = pieces(), c.H.rtsmod, c.lua
    if "en2" in P:
        R.EN2 = lua.table_from({k: lua_str(v) for k, v in P["en2"].items()})
    else:
        R.EN2why = P.get("why2") or P.get("why")
    if "why" in P:
        R.ENwhy = P["why"]
        return
    R.EN = lua.table_from({k: lua_str(v) for k, v in P["en"].items() if k not in ("datefmt", "dayfmt")})
    R.DATES = lua.table_from([lua_str(d) for d in P["dates"]])
    R.DAYS = lua.table_from([lua_str(d) for d in P["days"]])


def pieces_real(check):
    """Step 14, on the pin: the move pieces are the two of one glue on one Panel.lua line, and the map's date format
    is Map.lua's."""
    P = pieces()
    if "why" in P:
        return check("14 module: the move pieces and the map's date are the addon's", None, "SKIP: " + P["why"])
    inn, to = set(P["at"]["inn"]), set(P["at"]["to"])
    same = sorted(a for a in inn & to if a[0] == "Panel.lua")
    check("14 module: 'In ' and ' to ' (Code.0b87f7bc, Code.7c709788) are the pieces of one Panel.lua line",
          len(same) == 1, f"In at {sorted(inn)}, to at {sorted(to)}")
    check("14 module: the map's date format and the day header's are Map.lua's and Panel.lua's",
          any(f == "Map.lua" for f, _ in P["at"]["datefmt"]) and any(f == "Panel.lua" for f, _ in P["at"]["dayfmt"]),
          f"{P['at']['datefmt']} {P['at']['dayfmt']}")
