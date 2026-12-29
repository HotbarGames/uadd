"""UADD_EllesmereUI's «Українська» in EllesmereUI's own language row (UADD_EllesmereUI/Language.lua, lesson 101), on a
stand-in of its General page row (tools/harness/eui/EllesmereUIOptionsLang: a DualRow, a dropdown whose menu is made on
the first click, EllesmereUIDB.displayLocale written by its own setter as given). English client.

  eul 1  the row: ours last in its list (13 rows), our name in a Cyrillic font, our tick, ours on, nothing written.
  eul 2  another language picked (German, its English, Automatic): module inert, its text English, its setter wrote
         that one code, its reload asked once, its tick.
  eul 3  ours picked again: on, ours; its English written first when it was on another language (a code it knows); our
         value is never written; no reload asked when it already was English.
  eul 4  /reload (saved data kept): another language stays inert, ours stays on; a language saved by its own setup
         (no choice of ours yet) is the player's pick: inert, nothing written by us.
  eul 5  first install (nothing saved, or its English saved): ours, no choice written yet.
  eul 6  picks in combat: not refused, the module follows at once; its page is built again only after the fight.
  eul 7  no Cyrillic font takes: "Ukrainian" on the row and in its list (never boxes); the row still picks.
  eul 8  a builder that sets its own Latin font on the label: our name still in a Cyrillic font (or "Ukrainian").
  eul 9  a list with a Ukrainian of its own: ours still there, named with "(UADD)"; its own picked or saved = another
         language (inert); an old pick of ours holds. A row that is not a dropdown: left as it was, no error.
  eul 10 its options loaded before the module: the row has ours too.
  eul 11 "/uadd eui on" takes back another language picked in the row.
  eul 12 no Lua error of UADD's in any of these.

python3 tools/harness/flow_eui_lang.py           the checks
python3 tools/harness/flow_eui_lang.py --prove   each step again with its fix taken out: each must FAIL
"""
import collections
import os
import sys

import flow_eui as F
import flow_eui_lang_more
import flow_eui_lang_proofs
import loader
from loader import Addon, Client, lua_str, read_text, txt

HERE = os.path.dirname(os.path.abspath(__file__))
OURS = "uadd-ukUA"
KNOWN = {"nil", "auto", "enUS", "deDE", "frFR", "esES", "esMX", "itIT", "ptBR", "ruRU", "koKR", "zhCN", "zhTW"}
SAVED = 'EllesmereUIDB = { displayLocale = "%s" }'


def _cut(cut):
    name, text = cut
    plain = loader.read_text

    def read(path):
        if path.replace("\\", "/").endswith("/" + F.MODULE + "/" + name):
            return text.encode("utf-8").decode("latin-1")
        return plain(path)
    return plain, read


def _game(saved=None, db=None, first=False, shape="", latin=False, pre=None, cyr="ok"):
    """saved: {addon: saved Lua} from an earlier session; db: EllesmereUIDB's Lua (a fresh one when none)."""
    parent = Addon("EllesmereUI", os.path.join(HERE, "eui", "EllesmereUI"), F.session.FLAVOR)
    parent.meta["SavedVariables"] = "EllesmereUIDB"
    opts = Addon("EllesmereUIOptions", os.path.join(HERE, "eui", "EllesmereUIOptionsLang"), F.session.FLAVOR)
    mod = [F._addon("UADD"), F._addon(F.MODULE)]
    order = [parent, opts] + mod if first else [parent] + mod + [opts]
    s = dict(saved or {})
    if db is not None or "EllesmereUI" not in s:
        s["EllesmereUI"] = db if db is not None else "EllesmereUIDB = {}"
    c = Client(order, s, "enUS")
    c.lua.execute(read_text(os.path.join(HERE, "flow_eui_lang.lua")))
    if pre:
        c.lua.execute(pre)
    c.start()
    c.H.pump(20)
    M = c.H.eul
    M.inject()
    if cyr == "none":
        M.noCyrFont()
    elif cyr == "notake":
        M.noTake()
    M.build(shape, latin)
    return c, M


def _errors(c, check, step):
    errs = [(w, m) for w, m, tb in c.errors() if "UADD" in (w + m + tb)]
    check(f"eul 12 {step}: no UADD Lua errors", not errs, "; ".join(f"{w}: {m[:140]}" for w, m in errs[:3]))


def _saved_ok(M):
    """Its saved language is only ever a code it knows, and only its own setter writes it."""
    return txt(M.disp()) in KNOWN and OURS not in txt(M.writes())


def run(check):
    EN, UK = "Plonk speed", "Швидкість плонку"
    # 1: the row
    c, M = _game()
    key, name, cyr = M.lastItem()
    lab, labcyr = M.label()
    check("eul 1 row: ours last of 13, our name in a Cyrillic font, our tick only, ours on, nothing written",
          M.hasOurs() and M.nvalues() == 13 and M.nitems() == 13 and txt(key) == OURS and txt(name) == "Українська" and cyr
          and txt(lab) == "Українська" and labcyr and txt(M.ticks()) == OURS and M.on() and txt(M.word()) == UK
          and txt(M.writes()) == "" and txt(M.pageError()) == "nil",
          f"{M.nvalues()} {txt(key)} {txt(name)} {cyr} label {txt(lab)}/{labcyr} ticks {txt(M.ticks())} {txt(M.word())}")
    _errors(c, check, "row")

    # 2: another language, its English, Automatic
    M.pick("deDE")
    lab, labcyr = M.label()
    check("eul 2 German picked: inert, its text English, its tick, one write, one reload asked, no Cyrillic",
          not M.on() and txt(M.choice()) == "other" and txt(M.word()) == EN and txt(lab) == "Deutsch" and not labcyr
          and txt(M.ticks()) == "deDE" and txt(M.writes()) == "deDE" and M.popups() == 1 and txt(M.disp()) == "deDE"
          and M.cyrOnRow() == 0, f"on {M.on()} choice {txt(M.choice())} {txt(M.word())} w {txt(M.writes())} p {M.popups()}")
    M.pick("enUS")
    check("eul 2 its English row picked: inert, its text English, its tick",
          not M.on() and txt(M.choice()) == "other" and txt(M.word()) == EN and txt(M.ticks()) == "enUS"
          and txt(M.disp()) == "enUS" and txt(M.writes()) == "deDE,enUS", f"{txt(M.ticks())} w {txt(M.writes())}")
    M.pick("auto")
    check("eul 2 Automatic picked: inert, its text English, its tick",
          not M.on() and txt(M.word()) == EN and txt(M.ticks()) == "auto" and txt(M.disp()) == "nil",
          f"{txt(M.ticks())} {txt(M.disp())}")

    # 2, the panel closed (a refresh builds nothing): the module steps aside at once, by itself
    c2, M2 = _game()
    M2.closed(True)
    M2.pick("deDE")
    lab2, _ = M2.label()
    check("eul 2 German picked with the panel closed (no page built again): inert at once, English, its label",
          not M2.on() and txt(M2.choice()) == "other" and txt(M2.word()) == EN and txt(lab2) == "Deutsch",
          f"on {M2.on()} {txt(M2.choice())} {txt(lab2)}")
    M2.pick(OURS)
    check("eul 3 ours picked with the panel closed: on, ours at once",
          M2.on() and txt(M2.choice()) == "uk" and txt(M2.word()) == UK, f"on {M2.on()} {txt(M2.choice())}")

    # 3: ours again
    M.pick("deDE")
    n = M.popups()
    M.pick(OURS)
    lab, labcyr = M.label()
    check("eul 3 ours after German: on, ours, its English written first, our value never written, ours ticked",
          M.on() and txt(M.choice()) == "uk" and txt(M.word()) == UK and txt(M.disp()) == "enUS"
          and txt(M.writes()).endswith("deDE,enUS") and _saved_ok(M) and txt(lab) == "Українська" and labcyr
          and txt(M.ticks()) == OURS and M.popups() == n + 1,
          f"on {M.on()} {txt(M.choice())} disp {txt(M.disp())} w {txt(M.writes())} p {M.popups()}/{n}")
    M.pick("enUS")
    w, n = txt(M.writes()), M.popups()
    M.pick(OURS)
    check("eul 3 ours after its English: on, nothing written, no reload asked",
          M.on() and txt(M.writes()) == w and M.popups() == n and txt(M.disp()) == "enUS" and txt(M.word()) == UK,
          f"w {txt(M.writes())} p {M.popups()}/{n}")
    _errors(c, check, "picks")

    # 4: /reload
    M.pick("deDE")
    c, M = _game(c.dump_saved())
    lab, _ = M.label()
    check("eul 4 /reload after German: inert, its text English, German on the row, nothing written by us",
          not M.on() and txt(M.choice()) == "other" and txt(M.word()) == EN and txt(lab) == "Deutsch"
          and txt(M.ticks()) == "deDE" and txt(M.writes()) == "" and txt(M.disp()) == "deDE",
          f"on {M.on()} {txt(M.choice())} {txt(lab)} w {txt(M.writes())}")
    M.pick(OURS)
    c, M = _game(c.dump_saved())
    lab, labcyr = M.label()
    check("eul 4 /reload after ours: on, ours, our name on the row, our tick",
          M.on() and txt(M.choice()) == "uk" and txt(M.word()) == UK and txt(lab) == "Українська" and labcyr
          and txt(M.ticks()) == OURS and txt(M.writes()) == "", f"on {M.on()} {txt(M.choice())} {txt(lab)}")
    M.pick("enUS")
    c, M = _game(c.dump_saved())
    check("eul 4 /reload after its English row: inert, English, its tick",
          not M.on() and txt(M.word()) == EN and txt(M.ticks()) == "enUS" and txt(M.choice()) == "other",
          f"on {M.on()} {txt(M.ticks())}")
    c, M = _game(db=SAVED % "deDE")
    check("eul 4 German saved by its own setup, no choice of ours: inert, its text English, nothing written",
          not M.on() and txt(M.choice()) == "other" and txt(M.word()) == EN and txt(M.ticks()) == "deDE"
          and txt(M.writes()) == "" and txt(M.disp()) == "deDE", f"on {M.on()} {txt(M.choice())} {txt(M.ticks())}")
    _errors(c, check, "reload")

    # 5: first install
    c, M = _game(db=SAVED % "enUS")
    check("eul 5 first install, its English saved: on, ours on the row, no choice written, nothing written",
          M.on() and txt(M.choice()) == "nil" and txt(M.word()) == UK and txt(M.ticks()) == OURS
          and txt(M.writes()) == "" and txt(M.disp()) == "enUS", f"on {M.on()} {txt(M.choice())} {txt(M.ticks())}")
    c, M = _game()
    check("eul 5 first install, nothing saved: on, ours ticked, its own row not",
          M.on() and txt(M.ticks()) == OURS and txt(M.disp()) == "nil", f"on {M.on()} {txt(M.ticks())}")

    # 6: combat
    c, M = _game()
    M.combat(True)
    p = M.pages()
    M.pick("deDE")
    mid = (M.on(), txt(M.word()), txt(M.disp()))
    M.pick(OURS)
    during = (M.on(), txt(M.choice()), txt(M.word()), M.pages() == p)
    M.combat(False)
    check("eul 6 picks in combat: German whole at once, ours chosen, its page built again only after the fight",
          mid == (False, EN, "deDE") and during == (True, "uk", UK, True) and M.pages() > p and txt(M.disp()) == "enUS"
          and M.on() and txt(M.word()) == UK, f"{mid} {during} pages {M.pages()}/{p}")
    _errors(c, check, "combat")

    flow_eui_lang_more.run(check, _game, _errors)            # eul 7-11


Check = collections.namedtuple("Check", "name ok detail")


def run_checks(cut=None):
    checks = []

    def check(name, ok, detail=""):
        checks.append(Check(name if name.startswith("eul") else "eul: " + name, bool(ok), str(detail)))
    plain = None
    if cut is not None:
        plain, loader.read_text = _cut(cut)
    try:
        run(check)
    finally:
        if plain:
            loader.read_text = plain
    return checks, {}


if __name__ == "__main__":
    if "--prove" in sys.argv:
        bad = 0
        for step, cut in flow_eui_lang_proofs.proofs():
            try:
                cs, _ = run_checks(cut)
                failed = [x.name for x in cs if x.name.startswith(step + " ") and not x.ok]
            except Exception as e:  # noqa: BLE001
                failed = []
                print(f"  flow stopped: {e!r}"[:300])
            print(("proof ok  " if failed else "PROOF BAD ") + step + ": " + "; ".join(failed)[:200])
            bad += not failed
        sys.exit(1 if bad else 0)
    cs, _ = run_checks()
    for x in cs:
        print(("ok    " if x.ok else "FAIL  ") + x.name + (f"  [{x.detail}]" if not x.ok and x.detail else ""))
    print(f"{sum(x.ok for x in cs)}/{len(cs)} passed")
    sys.exit(0 if all(x.ok for x in cs) else 1)
