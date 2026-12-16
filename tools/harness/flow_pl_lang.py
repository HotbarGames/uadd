"""UADD_Plater's «Українська» in Plater's own language list (UADD_Plater/Language.lua, lesson 101), on a stand-in of
that list (tools/harness/pl/Plater/Lang.lua: the framework's selector as its pinned code builds it; made-up English).
The list and its dropdown are made with the options window; its rows are asked at each open.

  pll 1  the row: one more row at the end, our name in our Cyrillic font; ours first on a first install; its rows kept.
  pll 2  another language picked: the module inert, that language whole, no Cyrillic; its saved language is its own pick.
  pll 3  «Українська» picked again: Plater back on its English (its own call), ours on, our name read back in our font.
  pll 4  its own English row picked: inert, English whole, choice other; ours again after it.
  pll 5  /reload: another language stays inert; ours stays on, our name shown before any click.
  pll 6  a first install (nothing saved): ours on, nothing written into Plater's saved settings.
  pll 7  picks in combat: our part at once; our redraw of its dropdown waits for the fight's end.
  pll 8  no Cyrillic font takes: our row's name is "Ukrainian" in its own font; the row still picks.
  pll 9  Plater saved in a language of its own, no choice yet: that is the player's pick; its saved code untouched.
  pll 10 its language set outside the list (a command, a profile): inert; ours picked again takes it back.

python3 tools/harness/flow_pl_lang.py           the checks
python3 tools/harness/flow_pl_lang.py --prove   each step again with its fix taken out: each must FAIL
"""
import collections
import os
import sys

import flow_pl as F
import flow_pl_lang_proofs
import loader
from loader import Client, read_text, txt

HERE = os.path.dirname(os.path.abspath(__file__))
KNOWN = {"nil", "enUS", "deDE", "esES"}          # Plater's saved language: never set, or a code it knows
VALUE = "uadd-ukUA"
NAME = "Українська"


def _cut(cut):
    """cut: (file name in the module, its text with a fix taken out)."""
    name, text = cut
    plain = loader.read_text

    def read(path):
        if path.replace("\\", "/").endswith("/" + F.MODULE + "/" + name):
            return text.encode("utf-8").decode("latin-1")
        return plain(path)
    return plain, read


def _game(saved=None):
    """A game with the stand-in, UADD and the module; the options window and its list made. Returns (c, M).
    saved: what a /reload keeps ({addon: Lua}), or Plater's own saved Lua text."""
    c = Client([F.STAND_IN, F._addon("UADD"), F._addon(F.MODULE)], {"Plater": saved} if isinstance(saved, str) else saved, "enUS")
    c.lua.execute(read_text(os.path.join(HERE, "flow_pl.lua")))
    c.lua.execute(read_text(os.path.join(HERE, "flow_pl_lang.lua")))
    c.start()
    c.H.pump(20)
    M = c.H.pll
    M.open()
    return c, M


def _errors(c, check, where):
    errs = [f"{w}: {m[:100]}" for w, m, _ in c.errors()]
    check(f"pll {where}: no Lua error", not errs, "; ".join(errs[:3]))


def _run(check, facts):
    c, M = _game()
    en_label = txt(c.ev("PlaterStandIn.T.label"))
    uk_label = txt(M.wantUk())

    def ours(M):
        return M.on() and txt(M.label()) == uk_label

    def english(M):
        return not M.on() and txt(M.label()) == en_label and M.cyr() == 0

    def dd(M):
        t, cyr = M.dd()
        return txt(t), cyr

    def known(M):
        return txt(M.saved()) in KNOWN and all(w in KNOWN for w in txt(M.writes()).split(",") if w)

    # 6: a first install, nothing saved
    d = dd(M)
    check("pll 6 first install: ours on, its dropdown shows ours in our font, nothing written to its saved settings",
          ours(M) and txt(M.choice()) == "nil" and d == (NAME, True) and txt(M.saved()) == "nil" and txt(M.writes()) == "",
          f"on {M.on()} choice {txt(M.choice())} dd {d} saved {txt(M.saved())} writes {txt(M.writes())}")
    # 1: the row
    rows = txt(M.rows()).split(",")
    name, cyr = M.ours()
    check("pll 1 the list: its three rows as they were, ours one more at the end, our name in our font",
          len(rows) == 4 and rows[:3] == ["enUS=English", "deDE=Deutsch", "esES=Espanol"] and rows[3] == f"{VALUE}={NAME}"
          and txt(name) == NAME and cyr, f"{rows} {txt(name)} {cyr}")
    # 2: another language
    M.pick("deDE")
    d = dd(M)
    check("pll 2 another language picked: module inert, its texts whole English, no Cyrillic, German in its dropdown",
          english(M) and txt(M.choice()) == "other" and txt(M.cur()) == "deDE" and d[0] == "Deutsch",
          f"on {M.on()} choice {txt(M.choice())} cur {txt(M.cur())} cyr {M.cyr()} dd {d} {txt(M.label())}")
    check("pll 2 its saved language after another one picked: its own pick", txt(M.saved()) == "deDE" and known(M),
          f"{txt(M.saved())} writes {txt(M.writes())}")
    # 3: ours again
    M.pick(VALUE)
    d = dd(M)
    check("pll 3 ours again: Plater on its English by its own call, ours on, our name in our font, choice uk",
          ours(M) and txt(M.choice()) == "uk" and txt(M.cur()) == "enUS" and d == (NAME, True),
          f"on {M.on()} choice {txt(M.choice())} cur {txt(M.cur())} dd {d} {txt(M.label())}")
    check("pll 3 its saved language after ours picked: its own English, never our code",
          txt(M.saved()) == "enUS" and known(M), f"{txt(M.saved())} writes {txt(M.writes())}")
    # 4: its English row
    M.pick("enUS")
    check("pll 4 its English row picked: module inert, its English whole, choice other",
          english(M) and txt(M.choice()) == "other" and dd(M)[0] == "English",
          f"on {M.on()} choice {txt(M.choice())} cyr {M.cyr()} dd {dd(M)} {txt(M.label())}")
    M.pick(VALUE)
    check("pll 4 ours again with Plater already on English", ours(M) and txt(M.cur()) == "enUS" and known(M),
          f"on {M.on()} cur {txt(M.cur())} writes {txt(M.writes())}")
    # off and on from the command
    M.cmd("pl off")
    off = english(M)
    M.cmd("pl on")
    check("pll 4 off: its English; on: ours again, its dropdown shows ours", off and ours(M) and dd(M) == (NAME, True),
          f"off {off} on {M.on()} dd {dd(M)}")
    _errors(c, check, "game")
    facts["pll: its saved languages"] = txt(M.writes())

    # 10: its language set outside the list
    M.set("deDE")
    check("pll 10 its language set outside the list (a command, a profile): inert, English whole",
          english(M) and txt(M.choice()) == "other", f"on {M.on()} choice {txt(M.choice())} cyr {M.cyr()}")
    M.pick(VALUE)
    check("pll 10 ours again after it: on, Plater on its English", ours(M) and txt(M.cur()) == "enUS",
          f"on {M.on()} cur {txt(M.cur())}")
    _errors(c, check, "10")

    # 5: /reload after another language, then after ours
    c, M = _game()
    M.pick("deDE")
    c, M = _game(c.dump_saved())
    check("pll 5 /reload after another language: inert, English whole, German in its dropdown, choice kept",
          english(M) and txt(M.choice()) == "other" and dd(M)[0] == "Deutsch" and txt(M.saved()) == "deDE",
          f"on {M.on()} choice {txt(M.choice())} dd {dd(M)} saved {txt(M.saved())}")
    M.pick(VALUE)
    c, M = _game(c.dump_saved())
    check("pll 5 /reload after ours: on, ours, our name in its dropdown before any click, choice kept",
          ours(M) and txt(M.choice()) == "uk" and dd(M) == (NAME, True) and txt(M.saved()) == "enUS",
          f"on {M.on()} choice {txt(M.choice())} dd {dd(M)} saved {txt(M.saved())}")
    _errors(c, check, "5")

    # 7: picks in combat
    c, M = _game()
    M.combat(True)
    M.pick("deDE")
    mid = english(M)
    M.pick(VALUE)
    on_in = M.on() and txt(M.choice()) == "uk" and txt(M.cur()) == "enUS"
    M.resetSelects()
    M.pick(VALUE)
    waited = M.selects() == 0
    # its Selected set the language's Latin file over our row's (Plater's language changed since the label's last
    # pick): our name in our font at once, in the fight too (lesson 36 again: our font never waits; else boxes)
    fight = dd(M)
    M.combat(False)
    check("pll 7 picks in combat: German whole at once, ours chosen, no redraw of its dropdown in the fight, ours after",
          mid and on_in and waited and ours(M) and dd(M) == (NAME, True),
          f"de {mid} on {on_in} waited {waited} ({M.selects()}) after {M.on()} dd {dd(M)}")
    check("pll 7 ours picked again in the fight: its dropdown shows our name in our font at once (no boxes)",
          fight[1] or fight[0] != NAME, f"in the fight {fight}")
    _errors(c, check, "7")

    # 8: no Cyrillic font for our name
    c, M = _game()
    M.noCyrFont()
    name, cyr = M.ours()
    M.pick("deDE")
    M.pick(VALUE)
    check("pll 8 our name: none takes the Cyrillic font: 'Ukrainian' in its own font, the row still picks",
          txt(name) == "Ukrainian" and not cyr and M.on() and txt(M.choice()) == "uk" and txt(M.cur()) == "enUS",
          f"{txt(name)}/{cyr} on {M.on()} choice {txt(M.choice())} dd {dd(M)}")
    _errors(c, check, "8")

    # 9: Plater saved in a language of its own, no choice yet
    c, M = _game('PlaterLanguage = { language = "deDE" }')
    check("pll 9 Plater saved in German: inert, choice other, English whole, its saved code untouched",
          english(M) and txt(M.choice()) == "other" and txt(M.saved()) == "deDE" and txt(M.writes()) == "",
          f"on {M.on()} choice {txt(M.choice())} saved {txt(M.saved())} writes {txt(M.writes())}")
    M.pick(VALUE)
    check("pll 9 ours picked from it: on, Plater on its English", ours(M) and txt(M.cur()) == "enUS" and txt(M.saved()) == "enUS",
          f"on {M.on()} cur {txt(M.cur())}")
    _errors(c, check, "9")


def run(check, facts, cut=None):
    plain = None
    if cut is not None:
        plain, loader.read_text = _cut(cut)
    try:
        _run(check, facts)
    finally:
        if plain:
            loader.read_text = plain


Check = collections.namedtuple("Check", "name ok detail")


def run_checks(cut=None):
    """Every check of this file. Returns (checks, facts)."""
    checks, facts = [], {}

    def check(name, ok, detail=""):
        checks.append(Check(name if name.startswith("pll") else "pll: " + name, bool(ok), str(detail)))
    run(check, facts, cut)
    return checks, facts


if __name__ == "__main__":       # alone: python3 tools/harness/flow_pl_lang.py [--prove]
    if "--prove" in sys.argv:
        bad = 0
        for step, cut in flow_pl_lang_proofs.proofs():
            try:
                cs, _ = run_checks(cut)
                failed = [x.name for x in cs if x.name.startswith(step) and not x.ok]
            except Exception as e:
                failed = []
                print(f"  flow stopped: {e!r}"[:300])
            print(("proof ok  " if failed else "PROOF BAD ") + step + ": " + "; ".join(failed)[:300])
            bad += not failed
        sys.exit(1 if bad else 0)
    cs, fs = run_checks()
    for x in cs:
        print(("ok    " if x.ok else "FAIL  ") + x.name + (f"  [{x.detail}]" if x.detail else ""))
    print(fs)
    print(f"{sum(x.ok for x in cs)}/{len(cs)} passed")
    sys.exit(0 if all(x.ok for x in cs) else 1)
