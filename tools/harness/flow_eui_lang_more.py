"""More steps of flow_eui_lang.py (its file is near the size limit): eul 7 no Cyrillic font, eul 8 its own Latin font on
the label, eul 9 rows we do not know, eul 10 its options loaded before the module, eul 11 "/uadd eui on"."""
from loader import txt

OURS = "uadd-ukUA"
UK = "Швидкість плонку"


def run(check, game, errors):
    """game(...) -> (client, M) as flow_eui_lang._game; errors(client, check, where)."""
    # 7: no Cyrillic font
    c, M = game(cyr="none")
    lab, labcyr = M.label()
    key, name, cyr = M.lastItem()
    M.pick("deDE")
    M.pick(OURS)
    lab2, _ = M.label()
    check("eul 7 no Cyrillic font: 'Ukrainian' on the row and in the list, no Cyrillic font on it, the row still picks",
          txt(lab) == "Ukrainian" and not labcyr and txt(name) == "Ukrainian" and not cyr and txt(key) == OURS
          and M.on() and txt(M.choice()) == "uk" and txt(lab2) == "Ukrainian",
          f"{txt(lab)}/{labcyr} {txt(name)}/{cyr} on {M.on()} {txt(lab2)}")
    c, M = game(latin=True, cyr="notake")
    lab, _ = M.label()
    check("eul 7 a font that does not take on its label: 'Ukrainian' there, never boxes", txt(lab) == "Ukrainian", txt(lab))
    errors(c, check, "no font")

    # 8: its own Latin font on the label
    c, M = game(latin=True)
    lab, labcyr = M.label()
    check("eul 8 its builder sets a Latin font on the label: our name in a Cyrillic font",
          txt(lab) == "Українська" and labcyr, f"{txt(lab)}/{labcyr}")
    errors(c, check, "latin")

    # 9: rows we do not know
    c, M = game(shape="ukUA")
    check("eul 9 a list with its own Ukrainian: left as it was, ours not added, the module still on",
          not M.hasOurs() and M.nvalues() == 13 and M.on() and txt(M.pageError()) == "nil", f"{M.nvalues()} {M.on()}")
    c, M = game(shape="noType")
    check("eul 9 a row that is no dropdown: left as it was, no error",
          M.noDd() and not M.cfgHasOurs() and M.on() and txt(M.pageError()) == "nil",
          f"{M.on()} {txt(M.pageError())}")
    errors(c, check, "unknown rows")

    # 10: its options loaded before the module
    c, M = game(first=True)
    check("eul 10 its options loaded before the module: our row there, ours on",
          M.hasOurs() and M.nitems() == 13 and M.on() and txt(M.ticks()) == OURS, f"{M.hasOurs()} {M.on()}")
    errors(c, check, "options first")

    # 11: "/uadd eui on"
    c, M = game()
    M.pick("deDE")
    M.pick("enUS")
    M.uadd("eui on")
    check("eul 11 '/uadd eui on' after its English picked: on, ours, choice 'uk'",
          M.on() and txt(M.choice()) == "uk" and txt(M.word()) == UK, f"{M.on()} {txt(M.choice())}")
    errors(c, check, "eui on")
