"""UADD_WhatTheWhisper's «Українська» in WhatTheWhisper's own language list (UADD_WhatTheWhisper/Language.lua, lesson
101), on the WhatTheWhisper stand-in (tools/harness/whatthewhisper: its Options.Get, Set, LocaleOptions and the
language row its settings page builds each time it opens, S.langRow). English client.

  wl 1  first install: the list has our row last (one more), named «Українська» in our Cyrillic font file, shown as
        the one in use; ours on its texts.
  wl 2  another language picked: the module steps aside, that language whole (none of ours), choice "other".
  wl 3  its English picked: English whole, its enUS table exact, the list shows English.
  wl 4  «Українська» picked: its saved language English, ours on, the list shows ours.
  wl 5  its saved language is only ever one of its own (never our row's value), also picked from another language.
  wl 6  /reload: the choice holds (English stays English, ours stays ours).
  wl 7  a pick in combat: our choice at once, no error; after the fight that language whole, or ours.
  wl 8  no Cyrillic font: our row reads "Ukrainian" with no font of ours, and still picks.
  wl 9  "/uadd wtw off": the list shows its own value, our row still there; picking it turns the module on.

python3 tools/harness/flow_wtw_lang.py           the checks
python3 tools/harness/flow_wtw_lang.py --prove   each step again with its fix taken out: each must FAIL
"""
import collections
import os
import sys

import flow_wtw as F
import session
from flow_pawn_game import errors
from loader import Addon, lua_str, read_text, txt

HERE = os.path.dirname(os.path.abspath(__file__))
TAG = "ukUA"
LANG, MOD = "Language.lua", "Module.lua"
# cut -> (file, the module's exact code, what it becomes, the step it must break)
CUTS = {
    "row": (LANG, "    if en then out[#out + 1] = L.Row() end\n", "", "wl 1"),
    "font": (LANG, "label = L.NAME, font = path }", "label = L.NAME }", "wl 1"),
    "shown": (LANG, "        if ok and yes then return L.TAG end\n", "", "wl 4"),
    "other": (LANG, '    if ns.db then ns.db.choice = "other" end\n', "", "wl 3"),
    "mine": (MOD, "    if not ns.Lang.Mine() then return false end", "    if false then return false end", "wl 3"),
    "tag": (LANG, "pcall(set, L.PATH, \"enUS\")", "pcall(set, L.PATH, L.TAG)", "wl 5"),
    "saved": (LANG, '    return not (db and db.choice == "other")\n', "    return true\n", "wl 6"),
    "redo": (LANG, "    set(L.PATH, value, ...)\n    Redo()\n", "    set(L.PATH, value, ...)\n", "wl 7"),
    "nofont": (LANG, "    if ok and path and U.IsCyrFont(path) then", "    if true then", "wl 8"),
    "begin": (LANG, "if not was and ns.Begin then ns.Begin() else Redo() end",
              "if not was then db.enabled = was end Redo()", "wl 9"),
}


def game(saved=None, locale=None, cut=None):
    addons = [Addon(F.TARGET, os.path.join(HERE, "whatthewhisper", F.TARGET), session.FLAVOR)]
    addons += [Addon(n, os.path.join(session.REPO, n), session.FLAVOR) for n in ("UADD", F.MODULE)]
    c = F.WtwClient(addons, saved, "enUS")
    c.lua.execute(read_text(os.path.join(HERE, "flow_wtw.lua")))
    c.lua.execute(read_text(os.path.join(HERE, "flow_wtw_lang.lua")))
    W, M = c.H.wtw, c.H.wtwl
    code, _ = F.feed()
    W.feed(lua_str(code))
    if locale:
        c.lua.execute(f'WhatTheWhisperStandInLocale = "{locale}"')
    if cut:
        file, old, new, _ = CUTS[cut]
        W.addCut(lua_str(cut), lua_str(file), lua_str(old), lua_str(new))
        W.cut = lua_str(cut)
    c.start()
    if cut and not W.wasCut:
        raise AssertionError(f"cut {cut}: its code not found")
    c.H.pump(20)
    W.wait(0.3)
    return c, W, M


def row(M):
    label, font, value, n, at = txt(M.row()).split("|")
    return {"label": label, "font": font, "value": value, "n": int(n), "at": int(at)}


def _run(check, facts, cut=None):
    if not F.module_there() or not F.installed():
        check("wl checks (skipped: WhatTheWhisper or the module not there)", True)
        return
    c, W, M = game(cut=cut)
    n_own = len(c.lua.eval("WhatTheWhisper.LOCALES")) + 1           # "auto" and each of its locales
    r = row(M)
    cyr, _ = W.cyrL()
    check("wl 1 first install: our row last, «Українська» in our Cyrillic file, shown as in use, ours on",
          r["n"] == n_own + 1 and r["at"] == n_own + 1 and txt(M.ours()).split("|")[0] == "Українська"
          and M.isCyr(txt(M.ours()).split("|")[1]) and r["value"] == TAG and r["label"] == "Українська"
          and M.words() and int(cyr) > 0 and txt(M.choice()) == "nil", f"{r} ours {txt(M.ours())} cyr {cyr}")
    M.pick("deDE")
    cyr, first = W.cyrL()
    r = row(M)
    check("wl 2 German picked: module aside, German whole (none of ours), choice other, the list shows it",
          not M.words() and int(cyr) == 0 and txt(M.active()) == "deDE" and txt(M.choice()) == "other"
          and r["value"] == "deDE", f"words {M.words()} cyr {cyr} {txt(first)} {r} choice {txt(M.choice())}")
    M.pick(TAG)
    r = row(M)
    check("wl 4 ours picked from German: its saved English, ours on, the list shows ours",
          M.words() and txt(M.saved()) == "enUS" and txt(M.choice()) == "uk" and r["value"] == TAG and M.on(),
          f"words {M.words()} saved {txt(M.saved())} choice {txt(M.choice())} {r}")
    M.pick("enUS")
    cyr, first = W.cyrL()
    r = row(M)
    check("wl 3 its English picked: English whole, enUS table exact, the list shows English",
          not M.words() and int(cyr) == 0 and F.enus_exact(W) and txt(M.choice()) == "other" and r["value"] == "enUS",
          f"words {M.words()} cyr {cyr} {txt(first)} {r}")
    M.pick(TAG)
    check("wl 4 ours picked again over its English: ours on", M.words() and int(W.cyrL()[0]) > 0, txt(M.choice()))
    writes = txt(M.writes()).split(",")
    known = {"auto"} | {txt(e.code) for e in c.lua.eval("WhatTheWhisper.LOCALES").values()}
    check("wl 5 its saved language only ever one of its own", all(w in known for w in writes) and TAG not in writes
          and txt(M.saved()) in known, f"writes {writes}")
    # 9: off and on through the list
    W.uadd("wtw off")
    r = row(M)
    check("wl 9 off: the list shows its own value, our row still there, English whole",
          r["value"] == "enUS" and r["at"] > 0 and not M.words() and int(W.cyrL()[0]) == 0, f"{r}")
    M.pick(TAG)
    check("wl 9 ours picked while off: module on, ours", M.enabled() and M.on() and M.words(), f"{M.enabled()}")
    # 7: combat
    W.combat(True)
    M.pick("enUS")
    ch = txt(M.choice())
    W.combat(False)
    check("wl 7 English picked in combat: choice at once, after the fight English whole",
          ch == "other" and not M.words() and int(W.cyrL()[0]) == 0, f"choice {ch} words {M.words()}")
    W.combat(True)
    M.pick(TAG)
    ch, sv = txt(M.choice()), txt(M.saved())
    W.combat(False)
    check("wl 7 ours picked in combat: choice at once, its English kept, after the fight ours",
          ch == "uk" and sv == "enUS" and M.words(), f"choice {ch} saved {sv} words {M.words()}")
    errors(c, check, "wl game")
    check("wl: its own soft errors none", int(M.errors()) == 0, M.errors())
    # 6: /reload after its English was picked, then after ours
    M.pick("enUS")
    saved = c.dump_saved()
    c, W, M = game(saved, "enUS", cut)
    check("wl 6 /reload after its English: English whole, the list shows English, choice kept",
          not M.words() and txt(M.choice()) == "other" and row(M)["value"] == "enUS", f"{txt(M.choice())} {row(M)}")
    M.pick(TAG)
    saved = c.dump_saved()
    c, W, M = game(saved, "enUS", cut)
    check("wl 6 /reload after ours: ours on, the list shows ours", M.words() and row(M)["value"] == TAG, f"{row(M)}")
    errors(c, check, "wl reload")
    # 8: no Cyrillic font
    c, W, M = game(cut=cut)
    M.noFont()
    o = txt(M.ours()).split("|")
    M.pick("enUS")
    M.pick(TAG)
    check("wl 8 no Cyrillic font: our row 'Ukrainian', no font of ours, and it still picks",
          o == ["Ukrainian", "nil"] and M.words(), f"{o} words {M.words()}")
    errors(c, check, "wl no font")


Check = collections.namedtuple("Check", "name ok detail")


def run_checks(cut=None):
    checks, facts = [], {}

    def check(name, ok, detail=""):
        checks.append(Check(name if name.startswith("wl") else "wl: " + name, bool(ok), str(detail)))
    _run(check, facts, cut)
    return checks, facts


def run(check, facts):
    """For run.py and others: every check of this file."""
    for x in run_checks()[0]:
        check(x.name, x.ok, x.detail)


def prove():
    bad = 0
    for name, (_, _, _, step) in CUTS.items():
        try:
            cs, _ = run_checks(name)
            failed = [x.name for x in cs if x.name.startswith(step + " ") and not x.ok]
        except Exception as e:
            failed = []
            print(f"  flow stopped: {e!r}"[:300])
        print(("proof ok  " if failed else "PROOF BAD ") + f"{name} -> {step}: " + "; ".join(failed)[:300])
        bad += not failed
    return 1 if bad else 0


if __name__ == "__main__":
    if "--prove" in sys.argv:
        sys.exit(prove())
    cs, fs = run_checks()
    for x in cs:
        print(("ok    " if x.ok else "FAIL  ") + x.name + (f"  [{x.detail[:300]}]" if x.detail else ""))
    print(f"{sum(x.ok for x in cs)}/{len(cs)} passed")
    sys.exit(0 if all(x.ok for x in cs) else 1)
