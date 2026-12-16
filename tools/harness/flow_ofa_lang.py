"""UADD_OneForAll's «Українська» in OneForAll's own language list (UADD_OneForAll/Language.lua, lesson 101), on the
stand-in's list (tools/harness/ofa/OneForAll/Lang.lua: one list frame for every drop-down, made on the first open, as
the addon's UI.OpenDropDown). English client; the stand-in draws made-up English in every language.

  ofl 1  the list gets our row: one more row, the list one row taller, our tick and not its English one, its button
         reads «Українська», its window ours.
  ofl 2  another language picked: the module steps aside at once (no Cyrillic left), choice "other", its own code saved
         that language and offered its reload; our tick gone, that row's tick.
  ofl 3  «Українська» picked again: its own code saved English, choice "uk", ours again.
  ofl 4  /reload: after another language, inert with the row there; «Українська» picked: its English saved, ours only
         after the next /reload, then on.
  ofl 5  first install: no choice saved and OneForAll English: on; OneForAll saved German: that is the player's pick
         (inert, its saved language untouched, our row there, not ticked).
  ofl 6  combat: another language picked in combat is whole at once; «Українська» picked in combat: chosen at once, its
         reload box (its English saved) only after combat.
  ofl 7  no Cyrillic font takes on our row's name: "Ukrainian" in its own font (never boxes); the row still picks.
  ofl 8  another of its drop-downs on the same list frame: no row of ours there; its language list again: ours back.
Every step: no Lua error.

python3 tools/harness/flow_ofa_lang.py           the checks
python3 tools/harness/flow_ofa_lang.py --prove   each step again with its fix taken out: each must FAIL
"""
import gc
import os
import sys

import flow_ofa as F
from loader import Client, lua_str, read_text, txt

HERE = os.path.dirname(os.path.abspath(__file__))
GERMAN = 'OneForAllDB = { language = "deDE", profiles = { Zorp = {} } }'
ROWS = 5

# step: (file, old text, new text): the fix each step stands on, taken out in memory.
PROOFS = {
    "ofl 1": ("Language.lua", '    hooksecurefunc(UI, "OpenDropDown", function(...) U.SafeCall(Opened, ...) end)\n', ""),
    "ofl 2": ("Language.lua", '    ns.db.choice = "other"                          -- before its own OnClick', "    --"),
    "ofl 3": ("Language.lua", '    pcall(pick, "enUS")\n', ""),
    "ofl 4": ("Module.lua", " and english and db.choice ~= \"other\" end", " and english end"),
    "ofl 5": ("Module.lua", '    if not ofaEnglish and db.choice ~= "other" then db.choice = "other" end\n', ""),
    "ofl 6": ("Language.lua", "    if U.AfterCombat(function() U.SafeCall(Press) end) then return end\n", ""),
    "ofl 7": ("Language.lua", "    fs:SetText(Lg.EN_NAME)\n", ""),
    "ofl 8": ("Language.lua", "        open.lang, open.pick, open.en = false, nil, nil\n        if entry then entry:Hide() end\n",
              "        open.lang, open.pick, open.en = false, nil, nil\n"),
}
# more than one fix under a step: (step, cut)
MORE = [("ofl 1", ("Screen.lua", " or ns.Lang.Label(fs, s)\n", "\n")),
        ("ofl 1", ("Language.lua", "    entry.check:SetShown(on)\n", ""))]


def game(ofa=None, saved=None, cut=None):
    """saved: {addon: Lua source} as dump_saved gives; ofa: OneForAll's saved data alone."""
    s = dict(saved or {})
    if ofa:
        s[F.TARGET] = ofa
    c = Client([F.STAND_IN, F._addon("UADD"), F._addon(F.MODULE)], s or None, "enUS")
    c.lua.execute(F.CUT_LUA)
    if cut:
        box = c.H.ofacut
        box.file, box.old, box.new = (lua_str(x) for x in cut)
    c.lua.execute(read_text(os.path.join(HERE, "flow_ofa.lua")))
    c.lua.execute(read_text(os.path.join(HERE, "flow_ofa_lang.lua")))
    c.start()
    c.H.pump(20)
    M = c.H.ofl
    M.start()
    return c, M


def errors(c, check, step):
    errs = c.errors()
    check(f"{step}: no Lua errors", not errs, "; ".join(f"{w}: {m[:160]}" for w, m, _ in errs[:3]))


def _cyr(s):
    return any(0x400 <= ord(ch) <= 0x4FF for ch in s)


def run(check, cut=None):
    # 1, 2, 3 in one game: a first install with OneForAll on English.
    c, M = game(cut=cut)
    title = txt(M.title())
    check("ofl 5 first install, OneForAll English: on, its window ours, no choice saved",
          M.on() and _cyr(title) and txt(M.choice()) == "nil", f"on {M.on()} choice {txt(M.choice())} {title}")
    ours, en_tick, _ = M.ticks(None)
    M.open()
    entry, h = M.entry(), M.height()
    M.close()
    label = txt(M.label())
    check("ofl 1 its list: our row, one row taller, our tick not its English one, its button reads ours in our font",
          entry and h == (ROWS + 1) * 22 + 8 and ours and not en_tick and label.startswith("Українська")
          and M.labelCyr(), f"entry {entry} height {h} ticks {ours}/{en_tick} label {label} cyr {M.labelCyr()}")
    M.pick("deDE")
    ours, _, de_tick = M.ticks("deDE")
    check("ofl 2 another language: module off at once, no Cyrillic, choice other, saved by its code, its reload offered",
          not M.on() and M.cyr() == 0 and txt(M.choice()) == "other" and txt(M.saved()) == "deDE"
          and txt(M.writes()) == "deDE" and M.confirms() == 1 and not ours and de_tick,
          f"on {M.on()} cyr {M.cyr()} choice {txt(M.choice())} saved {txt(M.saved())} writes {txt(M.writes())} "
          f"confirms {M.confirms()} ticks {ours}/{de_tick}")
    M.pick("uk")
    ours, en_tick, _ = M.ticks(None)
    check("ofl 3 ours again: its own code saved English, choice uk, ours on its window, our tick",
          M.on() and txt(M.choice()) == "uk" and txt(M.writes()) == "deDE,enUS" and _cyr(txt(M.title()))
          and ours and not en_tick,
          f"on {M.on()} choice {txt(M.choice())} writes {txt(M.writes())} ticks {ours}/{en_tick} {txt(M.title())}")
    errors(c, check, "ofl 1-3")

    # 4: /reload
    M.pick("deDE")
    saved = c.dump_saved()
    c, M = game(saved=saved, cut=cut)
    M.open()
    entry = M.entry()
    M.close()
    check("ofl 4 /reload after another language: inert, choice kept, our row there, no Cyrillic",
          not M.on() and txt(M.choice()) == "other" and entry and M.cyr() == 0,
          f"on {M.on()} choice {txt(M.choice())} entry {entry} cyr {M.cyr()}")
    M.pick("uk")
    mid_on, writes = M.on(), txt(M.writes())
    saved = c.dump_saved()
    c, M = game(saved=saved, cut=cut)
    check("ofl 4 «Українська» picked then: its English saved by its code; ours after the /reload, choice kept",
          not mid_on and writes == "enUS" and M.on() and txt(M.choice()) == "uk" and _cyr(txt(M.title())),
          f"before reload on {mid_on} writes {writes}; after on {M.on()} choice {txt(M.choice())}")
    # its own English row picked while ours (it saves nothing: English is saved already), then /reload
    c, M = game(cut=cut)
    M.pick("enUS")
    mid = (M.on(), M.cyr(), txt(M.choice()), txt(M.writes()))
    saved = c.dump_saved()
    c, M = game(saved=saved, cut=cut)
    check("ofl 4 its English row picked, then /reload: English whole before and after, choice kept",
          mid == (False, 0, "other", "") and not M.on() and M.cyr() == 0 and txt(M.choice()) == "other",
          f"before {mid}; after on {M.on()} cyr {M.cyr()} choice {txt(M.choice())}")
    errors(c, check, "ofl 4")

    # 5: OneForAll saved German, nothing of ours saved
    c, M = game(GERMAN, cut=cut)
    ours, _, de_tick = M.ticks("deDE")
    M.open()
    entry = M.entry()
    M.close()
    check("ofl 5 first install, OneForAll German: the player's pick, inert, its language untouched, our row unticked",
          not M.on() and txt(M.choice()) == "other" and txt(M.saved()) == "deDE" and txt(M.writes()) == ""
          and entry and not ours and de_tick and M.cyr() == 0,
          f"on {M.on()} choice {txt(M.choice())} saved {txt(M.saved())} writes {txt(M.writes())} entry {entry}")
    errors(c, check, "ofl 5")

    # 6: combat
    c, M = game(cut=cut)
    M.combat(True)
    M.pick("deDE")
    de_ok = not M.on() and M.cyr() == 0 and txt(M.choice()) == "other"
    M.pick("uk")
    mid = (txt(M.choice()), txt(M.writes()), M.confirms())
    M.combat(False)
    check("ofl 6 in combat: another language whole at once; ours chosen at once, its reload box only after combat",
          de_ok and mid == ("uk", "deDE", 1) and txt(M.writes()) == "deDE,enUS" and M.confirms() == 2,
          f"de {de_ok} in combat {mid} after {txt(M.writes())}/{M.confirms()}")
    errors(c, check, "ofl 6")

    # 7: no Cyrillic font for our name (before the list is first made)
    c, M = game(cut=cut)
    M.noCyrFont()
    M.open()
    name, cyr = M.rowName()
    M.close()
    M.pick("deDE")
    M.pick("uk")
    check("ofl 7 no Cyrillic font: our row reads 'Ukrainian' in its own font, the row still picks",
          txt(name) == "Ukrainian" and not cyr and txt(M.choice()) == "uk",
          f"name {txt(name)} cyr {cyr} choice {txt(M.choice())}")
    errors(c, check, "ofl 7")

    # 8: another drop-down on the same frame
    c, M = game(cut=cut)
    M.open()
    M.close()
    M.otherList()
    other = M.entry()
    h = M.height()
    M.close()
    M.open()
    back = M.entry()
    M.close()
    check("ofl 8 another of its lists: no row of ours there, its own height; the language list: ours back",
          not other and h == 2 * 22 + 8 and back, f"other {other} height {h} back {back}")
    errors(c, check, "ofl 8")
    del c
    gc.collect()


def run_checks(cut=None):
    checks = []

    def check(name, ok, detail=""):
        checks.append(F.Check("ofa: " + name, bool(ok), str(detail)))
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
            failed = [x.name for x in cs if x.name.startswith("ofa: " + step) and not x.ok]
        except Exception as e:  # noqa: BLE001
            failed = []
            print(f"  flow stopped: {e!r}"[:300])
        print(("proof ok  " if failed else "PROOF BAD ") + step + ": " + "; ".join(failed)[:300])
        bad += not failed
    return bad


if __name__ == "__main__":       # alone: python3 tools/harness/flow_ofa_lang.py [--prove]
    if "--prove" in sys.argv:
        sys.exit(1 if prove() else 0)
    cs, fs = run_checks()
    for x in cs:
        print(("ok    " if x.ok else "FAIL  ") + x.name + (f"  [{x.detail}]" if x.detail else ""))
    print(f"{sum(x.ok for x in cs)}/{len(cs)} passed")
    sys.exit(0 if all(x.ok for x in cs) else 1)
