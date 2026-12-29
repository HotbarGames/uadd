"""More steps of flow_eui_lang.py (its file is near the size limit): eul 7 no Cyrillic font, eul 8 its own Latin font on
the label, eul 9 a Ukrainian of its own in the list and a row we do not know,
eul 10 its options loaded before the module, eul 11 "/uadd eui on"."""
from loader import txt

OURS = "uadd-ukUA"
UK = "Швидкість плонку"
EN = "Plonk speed"
OURS_NAME = "Українська (UADD)"
SAVED = 'EllesmereUIDB = { displayLocale = "%s" }'


def own_ukrainian(check, game, errors):
    """eul 9: its list has a Ukrainian of its own."""
    c, M = game(shape="ukUA")
    key, name, cyr = M.lastItem()
    okey, oname, _ = M.lastItem("ukUA")
    lab, labcyr = M.label()
    check("eul 9 a Ukrainian of its own: ours last of 14 with '(UADD)' in a Cyrillic font, ours on and ticked, its row kept",
          M.nitems() == 14 and txt(key) == OURS and txt(name) == OURS_NAME and cyr and txt(okey) == "ukUA"
          and txt(oname) == "Українська" and txt(lab) == OURS_NAME and labcyr and txt(M.ticks()) == OURS and M.on()
          and txt(M.writes()) == "" and txt(M.pageError()) == "nil",
          f"{M.nitems()} {txt(name)} {cyr} own {txt(oname)} label {txt(lab)}/{labcyr} ticks {txt(M.ticks())} {M.on()}")
    M.pick("ukUA")
    lab, _ = M.label()
    check("eul 9 its own Ukrainian picked: inert, our words gone, one write of its code, its name and tick",
          not M.on() and txt(M.choice()) == "other" and txt(M.word()) == EN and txt(M.writes()) == "ukUA"
          and txt(lab) == "Українська" and txt(M.ticks()) == "ukUA" and M.hasOurs(),
          f"{M.on()} {txt(M.choice())} w {txt(M.writes())} {txt(lab)} {txt(M.ticks())}")
    c, M = game(c.dump_saved(), shape="ukUA")
    was = (M.on(), txt(M.ticks()), txt(M.disp()), txt(M.writes()))
    M.pick(OURS)
    check("eul 9 /reload after its own: still inert, its tick; ours picked again: on, its English written",
          was == (False, "ukUA", "ukUA", "") and M.on() and txt(M.word()) == UK and txt(M.disp()) == "enUS"
          and txt(M.ticks()) == OURS, f"{was} on {M.on()} {txt(M.disp())} {txt(M.ticks())}")
    c, M = game(c.dump_saved(), shape="ukUA")
    lab, _ = M.label()
    check("eul 9 a pick of ours saved before its list had a Ukrainian: still ours",
          M.on() and txt(M.choice()) == "uk" and txt(M.word()) == UK and txt(lab) == OURS_NAME
          and txt(M.ticks()) == OURS and txt(M.writes()) == "", f"{M.on()} {txt(M.choice())} {txt(lab)}")
    c, M = game(db=SAVED % "ukUA", shape="ukUA")
    check("eul 9 its own Ukrainian saved by its setup, no choice of ours: inert, its tick, nothing written",
          not M.on() and txt(M.word()) == EN and txt(M.ticks()) == "ukUA" and txt(M.writes()) == ""
          and txt(M.disp()) == "ukUA", f"{M.on()} {txt(M.ticks())} {txt(M.writes())}")
    c, M = game(shape="ukUA", cyr="none")
    lab, labcyr = M.label()
    _, name, _ = M.lastItem()
    c2, M2 = game(shape="ukUA", latin=True, cyr="notake")
    lab2, _ = M2.label()
    check("eul 9 no Cyrillic font takes: 'Ukrainian (UADD)', never boxes",
          txt(lab) == txt(name) == txt(lab2) == "Ukrainian (UADD)" and not labcyr, f"{txt(lab)} {txt(name)} {txt(lab2)}")
    c, M = game(shape="ukUA", latin=True)
    lab, labcyr = M.label()
    check("eul 9 a Latin font on the label: our '(UADD)' name in a Cyrillic font",
          txt(lab) == OURS_NAME and labcyr, f"{txt(lab)}/{labcyr}")
    errors(c, check, "a Ukrainian of its own")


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

    # 9: a Ukrainian of its own in the list (10.2.7), then a row we do not know
    own_ukrainian(check, game, errors)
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
