"""More steps of flow_mc_lang.py (its file is near the size limit): the list Mastercraft makes on the button's
first click (2.4.2), our flag, a /reload, combat, and a list made with the window (before 2.4.2).

  mcl 11 the list not made yet (first install, the button never clicked): the button already reads "UA";
         the first click makes the list, and our row is in it with our tick.
  mcl 12 our flag: blue over yellow, each half as wide as its flag and half as tall, stacked at its place.
  mcl 13 the choice outlives /reload: another language stays inert, «Українська» stays on with "UA".
  mcl 14 a pick in combat: no error; the language picked is whole at once, and stays so after combat.
  mcl 15 a list made with the window (before 2.4.2): our row there before any click.
  mcl 16 no Cyrillic font takes on our row's name: "Ukrainian" in its own font (never boxes); the row still picks.
"""
from loader import txt


def run(check, game, en, uk, de, errors):
    """game(texts, codes, shape, saved, mc_lang) -> (client, M); errors(client, check, where)."""
    def shown(M):
        return [txt(M.shown(i)) for i in range(1, 4)]

    # 11: the list not made yet
    c, M = game(en)
    made, code = M.made(), txt(M.code())
    check("mcl 11 before the first click: no list yet, the button reads UA, ours on",
          not made and code == "UA" and M.on() and shown(M) == uk, f"made {made} code {code} on {M.on()}")
    ours, en_tick, _ = M.ticks(None)
    check("mcl 11 first click makes the list: our row in it, our tick, not its English one, UA",
          M.made() and M.entry() and M.extra() == 1 and ours and not en_tick and txt(M.code()) == "UA",
          f"made {M.made()} entry {M.entry()} extra {M.extra()} ticks {ours}/{en_tick} code {txt(M.code())}")
    # 12: the flag
    f = txt(M.flag())
    check("mcl 12 our flag: blue over yellow, its flags' size, stacked", f == "ok", f)
    errors(c, check, "mcl 11")

    # 13: /reload, after another language and after ours
    M.pick("de")
    saved = c.dump_saved()
    c, M = game(en, saved=saved, mc_lang="de")
    check("mcl 13 /reload after another language: inert, its German whole, DE, choice kept",
          not M.on() and txt(M.choice()) == "other" and shown(M) == de and txt(M.code()) == "DE" and M.cyr() == 0,
          f"on {M.on()} choice {txt(M.choice())} code {txt(M.code())} {shown(M)}")
    M.pick("uk")
    saved = c.dump_saved()
    c, M = game(en, saved=saved, mc_lang="en")
    check("mcl 13 /reload after «Українська»: on, ours, UA before any click, choice kept",
          M.on() and txt(M.choice()) == "uk" and shown(M) == uk and txt(M.code()) == "UA",
          f"on {M.on()} choice {txt(M.choice())} code {txt(M.code())} {shown(M)}")
    errors(c, check, "mcl 13")

    # 14: picks in combat
    M.combat(True)
    M.pick("de")
    mid = shown(M)
    ok_de = not M.on() and mid == de and M.cyr() == 0
    M.pick("uk")
    on_in = M.on() and txt(M.choice()) == "uk" and txt(M.code()) == "UA"
    M.combat(False)
    check("mcl 14 picks in combat: German whole at once, ours chosen, ours shown after combat",
          ok_de and on_in and shown(M) == uk and txt(M.lang()) == "en",
          f"de {mid} on {on_in} after {shown(M)} lang {txt(M.lang())}")
    errors(c, check, "mcl 14")

    # 15: a list made with the window
    c, M = game(en, shape="eager")
    check("mcl 15 list made with the window: our row before any click, UA, flag",
          M.made() and M.entry() and M.extra() == 1 and txt(M.code()) == "UA" and txt(M.flag()) == "ok",
          f"made {M.made()} entry {M.entry()} code {txt(M.code())} flag {txt(M.flag())}")
    errors(c, check, "mcl 15")

    # 16: no Cyrillic font takes on our row's name: plain English there, never boxes; the row still works
    c, M = game(en)
    name, cyr = M.rowName()
    M.noCyrFont()
    M.height()                                  # the first click makes the list (and our row) now
    name2, cyr2 = M.rowName()
    M.pick("uk")
    check("mcl 16 our name: in our Cyrillic font; none takes: 'Ukrainian' in its own font, the row still picks",
          txt(name2) == "Ukrainian" and not cyr2 and M.on() and txt(M.choice()) == "uk",
          f"before {txt(name)}/{cyr} now {txt(name2)}/{cyr2} on {M.on()} choice {txt(M.choice())}")
    errors(c, check, "mcl 16")
