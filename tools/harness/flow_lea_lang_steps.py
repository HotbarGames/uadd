"""The steps of flow_lea_lang.py: «Українська» in the Language drop-down of Leatrix Plus, Maps and Sounds
(Lang.lua in each module, lesson 101). Each step is s(G, ck, kind): G(saved=, uadd=, rows=, combat=) starts a game
-> (client, M); G.reload(c, M) is a /reload of it; ck(name, ok, detail).

  1 the row: first install is ours (button «Українська», our font); the first click gives our row once, our tick,
    the list one row taller each time it is opened, our flag; off gives its own button text back
  2 ours picked from another language: its own English row pressed (value 2, never above 12), choice ours, the
    button ours; after /reload on and ours (Sounds: its own reload at once)
  3 another picked (its row, or the row of the value it has): the module off at once, its text whole English
  4 the mouse wheel over the open list picks without a click: the same
  5 /reload: another language stays, ours stays (the button reads «Українська» before any click)
  6 its saved language 3 or more at login: that is the player's pick (module off, its own button text)
  7 combat: its window found only after the fight; a pick in a fight is not refused
  8 no Cyrillic font takes: «Ukrainian» (never boxes), the row still picks
  9 a list that is not its 12 rows is left as it is
"""
from loader import txt

UK = "Українська"
BASE = 12 * 20 + 10                      # the stand-in's list height (LeaLang.lua)


def _db(addon, v):
    return f"{addon} = {{ AddonLanguage = {v} }}"


def _errs(c):
    return [m[:100] for w, m, tb in c.errors() if "UADD" in (w + m + tb)]


def _face(M):
    return txt(M.face()), M.faceCyr()


def s1(G, ck, kind):
    c, M = G()
    ck("1 first install: on, choice unset, nothing written to its saved data",
       M.on() and txt(M.choice()) == "nil" and txt(M.writes()) == "", f"on {M.on()} {txt(M.choice())}")
    ck("1 first install: the button reads «Українська» in a Cyrillic font before any click",
       _face(M) == (UK, True), str(_face(M)))
    M.press()
    ours, its = M.ticks()
    ck("1 list opened: our row once, our tick, not its own tick", M.extra() == 1 and ours and not its,
       f"extra {M.extra()} ticks {ours}/{its}")
    ck("1 list one row taller", M.height() == BASE + 20, str(M.height()))
    ck("1 our flag: blue over yellow, our name in a Cyrillic font", txt(M.flag()) == "ok", txt(M.flag()))
    M.press()
    M.press()
    ck("1 opened again: still one row, the list one row taller (not twice)",
       M.extra() == 1 and M.height() == BASE + 20, f"extra {M.extra()} height {M.height()}")
    M.uadd("off")
    ck("1 off: the button has its own text and font back", _face(M) == ("Automatic", False), str(_face(M)))
    M.uadd("on")
    ck("1 on again: ours", _face(M) == (UK, True), str(_face(M)))
    ck("1 no Lua error of ours", not _errs(c), str(_errs(c)))


def s2(G, ck, kind):
    c, M = G(saved=5)
    ck("2 its language 5: module off, choice other, the button its own",
       not M.on() and txt(M.choice()) == "other" and _face(M) == ("Cobalt", False), f"{M.on()} {_face(M)}")
    M.pickOurs()
    w = txt(M.writes())
    ck("2 ours picked: its own English row pressed (value 2, one write, nothing above 12)",
       M.value() == 2 and w == "2", f"value {M.value()} writes {w}")
    ck("2 ours picked: choice ours, the button ours", txt(M.choice()) == "uk" and _face(M) == (UK, True),
       f"{txt(M.choice())} {_face(M)}")
    ck("2 its reload: Sounds reloads at once, Plus and Maps leave it to the player",
       M.reloaded() == (kind == "sounds"), f"reloaded {M.reloaded()}")
    c, M = G.reload(c, M)
    M.inject()
    ck("2 after /reload: on, choice ours, its text ours, the button ours",
       M.on() and txt(M.choice()) == "uk" and M.titleUk() and _face(M) == (UK, True),
       f"{M.on()} {txt(M.choice())} {txt(M.title())} {_face(M)}")
    ck("2 no Lua error of ours", not _errs(c), str(_errs(c)))


def s3(G, ck, kind):
    c, M = G()
    M.inject()
    ck("3 first: its text ours", M.titleUk(), txt(M.title()))
    M.pickRow(5)
    ck("3 another picked: choice other, module off, its text whole English, no Cyrillic",
       txt(M.choice()) == "other" and not M.on() and M.titleEn() and M.cyr() == 0,
       f"{txt(M.choice())} {M.on()} {txt(M.title())}")
    ck("3 its value saved, the button its own name, not ours ticked", M.value() == 5 and _face(M) == ("Cobalt", False)
       and not M.ticks()[0], f"{M.value()} {_face(M)}")
    M.pickOurs()
    ck("3 ours again: choice ours, its English row pressed", txt(M.choice()) == "uk" and txt(M.writes()) == "5,2",
       f"{txt(M.choice())} {txt(M.writes())}")
    c, M = G()
    M.inject()
    M.pickRow(1)                                   # the row of the value it has: its own code writes nothing
    ck("3 its row of the value it has: still another language picked, English whole",
       txt(M.choice()) == "other" and not M.on() and M.titleEn(), f"{txt(M.choice())} {M.on()} {txt(M.title())}")
    ck("3 no Lua error of ours", not _errs(c), str(_errs(c)))


def s4(G, ck, kind):
    c, M = G()
    M.inject()
    M.wheel(-1)
    ck("4 mouse wheel (no click): another language, module off, English whole, no Cyrillic",
       txt(M.choice()) == "other" and not M.on() and M.titleEn() and M.cyr() == 0 and M.value() == 2,
       f"{txt(M.choice())} {M.on()} {txt(M.title())} {M.value()}")
    for _ in range(14):
        M.wheel(-1)
    ws = [int(x) for x in txt(M.writes()).split(",") if x]
    ck("4 wheel to the end: its last name, nothing written above 12", _face(M) == ("Jasper", False) and ws
       and max(ws) <= 12, f"{_face(M)} {ws}")
    M.wheel(1)
    ck("4 wheel back: still another language, not ours", txt(M.choice()) == "other" and not M.on(), txt(M.choice()))
    ck("4 no Lua error of ours", not _errs(c), str(_errs(c)))


def s5(G, ck, kind):
    c, M = G()
    M.pickRow(5)
    c, M = G.reload(c, M)
    M.inject()
    ck("5 /reload after another language: off, choice other, English whole, its button name",
       not M.on() and txt(M.choice()) == "other" and M.titleEn() and M.cyr() == 0 and _face(M) == ("Cobalt", False),
       f"{M.on()} {txt(M.choice())} {txt(M.title())} {_face(M)}")
    c, M = G()
    M.pickOurs()
    c, M = G.reload(c, M)
    M.inject()
    ck("5 /reload after ours: on, ours, the button reads «Українська» before any click",
       M.on() and txt(M.choice()) == "uk" and M.titleUk() and _face(M) == (UK, True) and not (M.made() and kind != "sounds"),
       f"{M.on()} {txt(M.choice())} {_face(M)} made {M.made()}")
    ck("5 no Lua error of ours", not _errs(c), str(_errs(c)))


def s6(G, ck, kind):
    c, M = G(saved=8)
    M.inject()
    ck("6 saved language 8 at login (no data of ours): the player's pick, module off, English whole",
       not M.on() and txt(M.choice()) == "other" and M.titleEn() and _face(M) == ("Fjord", False),
       f"{M.on()} {txt(M.choice())} {txt(M.title())} {_face(M)}")
    M.press()
    ours, its = M.ticks()
    ck("6 its list: our row there, not ticked; its own row ticked", M.extra() == 1 and not ours and its,
       f"{M.extra()} {ours}/{its}")
    ck("6 no Lua error of ours", not _errs(c), str(_errs(c)))


def s7(G, ck, kind):
    c, M = G(combat=True)
    n = M.drops()
    M.combat(False)
    ck("7 started in a fight: its window not walked, hooked after the fight", n == 0 and M.drops() == 1,
       f"in fight {n} after {M.drops()}")
    c, M = G()
    M.inject()
    M.combat(True)
    M.pickRow(5)
    ck("7 a pick in a fight is not refused: other language, English whole at once",
       txt(M.choice()) == "other" and M.titleEn() and M.value() == 5, f"{txt(M.choice())} {txt(M.title())}")
    M.pickOurs()
    ck("7 ours picked in a fight: choice ours, its English row pressed", txt(M.choice()) == "uk" and M.value() == 2,
       f"{txt(M.choice())} {M.value()}")
    M.combat(False)
    ck("7 the fight ends: ours is shown", M.titleUk() and _face(M) == (UK, True), f"{txt(M.title())} {_face(M)}")
    ck("7 no Lua error of ours", not _errs(c), str(_errs(c)))


def s8(G, ck, kind):
    c, M = G()
    M.noCyrFont()
    M.uadd("off")
    M.uadd("on")
    ck("8 no Cyrillic font: the button reads «Ukrainian» (never boxes)", _face(M) == ("Ukrainian", False), str(_face(M)))
    M.press()
    name, cyr = M.rowName()
    ck("8 no Cyrillic font: our row «Ukrainian» in its own font", txt(name) == "Ukrainian" and not cyr, f"{txt(name)} {cyr}")
    M.pickRow(5)
    M.pickOurs()
    ck("8 the row still picks", txt(M.choice()) == "uk" and M.value() == 2, f"{txt(M.choice())} {M.value()}")
    ck("8 no Lua error of ours", not _errs(c), str(_errs(c)))


def s9(G, ck, kind):
    c, M = G(rows=11)
    M.inject()
    M.press()
    ck("9 a list of 11 rows is left as it is: no row of ours, height unchanged",
       not M.entry() and M.height() == BASE, f"entry {M.entry()} height {M.height()}")
    M.pickRow(5)
    ck("9 its pick still works, no error of ours", M.value() == 5 and not _errs(c), f"{M.value()} {_errs(c)}")


STEPS = {1: s1, 2: s2, 3: s3, 4: s4, 5: s5, 6: s6, 7: s7, 8: s8, 9: s9}
