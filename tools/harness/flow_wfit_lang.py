"""UADD_WoWFitness's «Українська» in WoW Fitness's own language list (UADD_WoWFitness/Language.lua, lesson 101), on the
stand-in's Settings dropdown (tools/harness/wfit/WoWFitness/Lang.lua: a game dropdown, WowStyle1DropdownTemplate, one
radio per LANGUAGE_OPTIONS row, a pick applies after a reload) and a client-shaped dropdown (flow_wfit_lang.lua: every
build through Menu.PopulateDescription, rows lent out locked). English client; made-up English.

  wfl 1  first install, WoW Fitness English: on; its list gets our radio (one more row, our name in a Cyrillic font),
         our tick the only one, its shown text "Ukrainian"; no forbidden call on a menu row.
  wfl 2  another language picked: the module steps aside at once (no Cyrillic left), choice "other", its own code saved
         that language and offered its reload; our tick gone, that row's tick.
  wfl 3  «Українська» picked again: its own code saved English, choice "uk", ours again, our tick only.
  wfl 4  /reload: after another language, inert with the row there; «Українська» picked: its English saved, ours only
         after the next /reload; its own English row picked while ours, then /reload: English whole, choice kept.
  wfl 5  first install with WoW Fitness saved German: the player's pick (inert, its saved language untouched, our row
         there, not ticked).
  wfl 6  combat: another language picked in combat is whole at once; «Українська» picked in combat: chosen at once, its
         reload box (its English saved) only after combat.
  wfl 7  no Cyrillic font takes on our row's name: "Ukrainian" in its own font (never boxes); the row still picks.
  wfl 8  another of its dropdowns: no row of ours; WoW Fitness with a Ukrainian of its own: its list left as it is.
Every step: no Lua error.

python3 tools/harness/flow_wfit_lang.py           the checks
python3 tools/harness/flow_wfit_lang.py --prove   each step again with its fix taken out: each must FAIL
"""
import gc
import os
import sys

import flow_wfit as F
from loader import Client, lua_str, read_text, txt

HERE = os.path.dirname(os.path.abspath(__file__))
GERMAN = 'WoWFitnessDB = { settings = { language = "deDE" } }'
ROWS = 5

# step: (file, old text, new text): the fix each step stands on, taken out in memory.
PROOFS = {
    "wfl 1": ("Language.lua", '    hooksecurefunc(Menu, "PopulateDescription", ns.Guard(OnMenu))\n', ""),
    "wfl 2": ("Language.lua", '    ns.db.choice = "other"                          -- before its own responder', "    --"),
    "wfl 3": ("Language.lua", '    pcall(enPick, "enUS")\n', ""),
    "wfl 4": ("Module.lua", 'AddonEnglish() and db.choice ~= "other" end', "AddonEnglish() end"),
    "wfl 5": ("Module.lua", '    if not AddonEnglish() and db.choice ~= "other" then db.choice = "other" end\n', ""),
    "wfl 6": ("Language.lua", "    if U.AfterCombat(function() U.SafeCall(Press) end) then return end\n", ""),
    "wfl 7": ("Language.lua", "local mine = root:CreateRadio(Lg.EN_NAME,", "local mine = root:CreateRadio(Lg.NAME,"),
    "wfl 8": ("Language.lua", ' or v == Lg.VALUE or v:find("^uk") then', " or v == Lg.VALUE then"),
}
# more than one fix under a step: (step, cut)
MORE = [("wfl 1", ("Language.lua", "            if Lg.Wanted() then return false end\n", ""))]


def game(saved=None, cut=None):
    """saved: its saved data as Lua (WoWFitnessDB), or {addon: Lua} as dump_saved gives."""
    if isinstance(saved, str):
        saved = {F.TARGET: saved}
    c = Client([F.STAND_IN, F._addon("UADD"), F._addon(F.MODULE)], saved or None, "enUS")
    c.lua.execute(F.CUT_LUA)
    if cut:
        box = c.H.wfitcut
        box.file, box.old, box.new = (lua_str(x) for x in cut)
    for name in ("flow_wfit.lua", "flow_wfit_more.lua", "menu_compositor.lua", "flow_wfit_lang.lua"):
        c.lua.execute(read_text(os.path.join(HERE, name)))
    c.start()
    c.H.pump(20)
    M = c.H.wfl
    M.start()
    return c, M


def errors(c, check, step):
    errs = c.errors()
    check(f"{step}: no Lua errors", not errs, "; ".join(f"{w}: {m[:160]}" for w, m, _ in errs[:3]))


def _cyr(s):
    return any(0x400 <= ord(ch) <= 0x4FF for ch in s)


def run(check, cut=None):
    # 1, 2, 3 in one game: a first install with WoW Fitness on English.
    c, M = game(cut=cut)
    title = txt(M.title())
    check("wfl 5 first install, WoW Fitness English: on, its window ours, no choice saved",
          M.on() and _cyr(title) and txt(M.choice()) == "nil", f"on {M.on()} choice {txt(M.choice())} {title}")
    n, ours, _, ticked = M.ticks(None)
    name, cyr, _ = M.rowName()
    shown = txt(M.shown())
    check("wfl 1 its list: our row, one row more, our name in a Cyrillic font, our tick the only one, shown 'Ukrainian'",
          n == ROWS + 1 and ours and ticked == 1 and txt(name) == "Українська" and cyr and shown == "Ukrainian"
          and M.bad() == 0,
          f"rows {n} ours {ours} ticked {ticked} name {txt(name)} cyr {cyr} shown {shown} bad {M.bad()}")
    M.pick("deDE")
    _, ours, de_tick, _ = M.ticks("deDE")
    check("wfl 2 another language: module off at once, no Cyrillic, choice other, saved by its code, its reload offered",
          not M.on() and M.cyr() == 0 and txt(M.choice()) == "other" and txt(M.saved()) == "deDE"
          and txt(M.writes()) == "deDE" and M.confirms() == 1 and not ours and de_tick,
          f"on {M.on()} cyr {M.cyr()} choice {txt(M.choice())} saved {txt(M.saved())} writes {txt(M.writes())} "
          f"confirms {M.confirms()} ticks {ours}/{de_tick}")
    M.pick("uadd")
    _, ours, _, ticked = M.ticks(None)
    check("wfl 3 ours again: its own code saved English, choice uk, ours on its window, our tick only",
          M.on() and txt(M.choice()) == "uk" and txt(M.writes()) == "deDE,enUS" and _cyr(txt(M.title()))
          and ours and ticked == 1,
          f"on {M.on()} choice {txt(M.choice())} writes {txt(M.writes())} ticks {ours}/{ticked} {txt(M.title())}")
    errors(c, check, "wfl 1-3")

    # 4: /reload
    M.pick("deDE")
    saved = c.dump_saved()
    c, M = game(saved=saved, cut=cut)
    n, ours, _, _ = M.ticks(None)
    check("wfl 4 /reload after another language: inert, choice kept, our row there, no Cyrillic",
          not M.on() and txt(M.choice()) == "other" and n == ROWS + 1 and M.cyr() == 0 and txt(M.lang()) == "deDE",
          f"on {M.on()} choice {txt(M.choice())} rows {n} cyr {M.cyr()} lang {txt(M.lang())}")
    M.pick("uadd")
    mid_on, writes = M.on(), txt(M.writes())
    saved = c.dump_saved()
    c, M = game(saved=saved, cut=cut)
    check("wfl 4 «Українська» picked then: its English saved by its code; ours after the /reload, choice kept",
          not mid_on and writes == "enUS" and M.on() and txt(M.choice()) == "uk" and _cyr(txt(M.title())),
          f"before reload on {mid_on} writes {writes}; after on {M.on()} choice {txt(M.choice())}")
    c, M = game(cut=cut)
    M.pick("enUS")
    mid = (M.on(), M.cyr(), txt(M.choice()), txt(M.writes()))
    saved = c.dump_saved()
    c, M = game(saved=saved, cut=cut)
    check("wfl 4 its English row picked, then /reload: English whole before and after, choice kept",
          mid == (False, 0, "other", "enUS") and not M.on() and M.cyr() == 0 and txt(M.choice()) == "other",
          f"before {mid}; after on {M.on()} cyr {M.cyr()} choice {txt(M.choice())}")
    errors(c, check, "wfl 4")

    # 5: WoW Fitness saved German, nothing of ours saved
    c, M = game(GERMAN, cut=cut)
    n, ours, de_tick, _ = M.ticks("deDE")
    check("wfl 5 first install, WoW Fitness German: the player's pick, inert, its language untouched, our row unticked",
          not M.on() and txt(M.choice()) == "other" and txt(M.saved()) == "deDE" and txt(M.writes()) == ""
          and n == ROWS + 1 and not ours and de_tick and M.cyr() == 0,
          f"on {M.on()} choice {txt(M.choice())} saved {txt(M.saved())} writes {txt(M.writes())} rows {n}")
    errors(c, check, "wfl 5")

    # 6: combat
    c, M = game(cut=cut)
    M.combat(True)
    M.pick("deDE")
    de_ok = not M.on() and M.cyr() == 0 and txt(M.choice()) == "other"
    M.pick("uadd")
    mid = (txt(M.choice()), txt(M.writes()), M.confirms())
    M.combat(False)
    check("wfl 6 in combat: another language whole at once; ours chosen at once, its reload box only after combat",
          de_ok and mid == ("uk", "deDE", 1) and txt(M.writes()) == "deDE,enUS" and M.confirms() == 2,
          f"de {de_ok} in combat {mid} after {txt(M.writes())}/{M.confirms()}")
    errors(c, check, "wfl 6")

    # 7: no Cyrillic font for our name
    c, M = game(cut=cut)
    M.noCyrFont()
    name, cyr, _ = M.rowName()
    M.pick("deDE")
    M.pick("uadd")
    check("wfl 7 no Cyrillic font: our row reads 'Ukrainian' in its own font, the row still picks",
          txt(name) == "Ukrainian" and not cyr and txt(M.choice()) == "uk" and txt(M.shown()) == "Ukrainian",
          f"name {txt(name)} cyr {cyr} choice {txt(M.choice())} shown {txt(M.shown())}")
    errors(c, check, "wfl 7")

    # 8: another dropdown; its own Ukrainian
    c, M = game(cut=cut)
    other = M.otherDD()
    M.ownUk()
    n, ours, _, _ = M.ticks(None)
    check("wfl 8 another of its dropdowns: no row of ours; its own Ukrainian in its list: its list left as it is",
          other == 2 and n == ROWS + 1 and not ours, f"other rows {other}; with its own Ukrainian rows {n}")
    errors(c, check, "wfl 8")
    del c
    gc.collect()


def run_checks(cut=None):
    checks = []

    def check(name, ok, detail=""):
        checks.append(F.Check("wfit: " + name, bool(ok), str(detail)))
    if not F.module_there():
        return checks, {"module": False}
    run(check, cut)
    return checks, {"module": True}


def prove():
    bad = 0
    for step, cut in list(PROOFS.items()) + MORE:
        src = read_text(os.path.join(F.session.REPO, F.MODULE, cut[0]))
        if src.count(cut[1]) != 1:
            print(f"PROOF BAD {step}: its fix is in {cut[0]} {src.count(cut[1])} times")
            bad += 1
            continue
        try:
            cs, _ = run_checks(cut)
            failed = [x.name for x in cs if x.name.startswith("wfit: " + step) and not x.ok]
        except Exception as e:  # noqa: BLE001
            failed = []
            print(f"  flow stopped: {e!r}"[:300])
        print(("proof ok  " if failed else "PROOF BAD ") + step + ": " + "; ".join(failed)[:300])
        bad += not failed
    return bad


if __name__ == "__main__":       # alone: python3 tools/harness/flow_wfit_lang.py [--prove]
    if "--prove" in sys.argv:
        sys.exit(1 if prove() else 0)
    cs, fs = run_checks()
    for x in cs:
        print(("ok    " if x.ok else "FAIL  ") + x.name + (f"  [{x.detail}]" if x.detail else ""))
    print(f"{sum(x.ok for x in cs)}/{len(cs)} passed")
    sys.exit(0 if all(x.ok for x in cs) else 1)
