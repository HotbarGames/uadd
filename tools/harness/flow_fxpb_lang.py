"""UADD_ForeverXPBar's «Українська» in ForeverXP Bar's own language menu (UADD_ForeverXPBar/Language.lua, lesson
101), on a stand-in of that menu only (tools/harness/foreverxpbar/Lang.lua: no code or words of ForeverXP Bar's;
its options window made on the first open, the menu with it). One real label of the installed addon that our words
have is put on the window. English client.

  fl 1  before the first open no menu; then our row in it (one more, the menu a row taller), the gold frame on ours
        only, our flag over its button's, ours on its text.
  fl 2  our flag: blue over yellow, each half its flags' width and half their height, stacked; our name in our
        Cyrillic font.
  fl 3  another language picked: the module steps aside at once (its text whole, no Cyrillic), choice "other",
        its own save and reload ask; its gold frame on that row; our flag off its button.
  fl 4  «Українська» picked from there: its English row pressed (it saves "en", asks for the reload), ours on.
  fl 5  its English picked while ours is on: English whole, its gold frame on its English row, nothing saved.
  fl 6  its saved language only ever one of its own, written only by its own code.
  fl 7  /reload: into French (saved "fr") the module stays aside; after ours, ours on.
  fl 8  first install with French saved: aside, its French whole; no choice written.
  fl 9  picks in combat: the choice at once, no error; after the fight that language whole, or ours.
  fl 10 no Cyrillic font takes on our name: "Ukrainian" (never boxes), and the row still picks.
  fl 11 "/uadd fxpb off": its own gold frame back, our flag off its button; ours picked turns the module on.

python3 tools/harness/flow_fxpb_lang.py           the checks
python3 tools/harness/flow_fxpb_lang.py --prove   each step again with its fix taken out: each must FAIL
"""
import collections
import os
import re
import sys

import session
from loader import Addon, Client, lua_str, read_text, txt

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from addons_path import addons_dir  # noqa: E402

HERE = os.path.dirname(os.path.abspath(__file__))
MODULE = "UADD_ForeverXPBar"
CODES = {"auto", "en", "fr", "es", "ko"}
LANG, MOD = "Language.lua", "Module.lua"
CUTS = {        # cut -> (file, the module's exact code, what it becomes, the step it must break)
    "row": (LANG, "        if rows then Add(kid, rows, en) end\n", "", "fl 1"),
    "lazy": (LANG, "or watched[root] then return end", "or true then return end", "fl 1"),
    "paint": (LANG, "local mine = not on and r.code == cur", "local mine = r.code == cur", "fl 1"),
    "flag": (LANG, "bottom:SetColorTexture(L.FLAG_BOTTOM[1], L.FLAG_BOTTOM[2], L.FLAG_BOTTOM[3], 1)",
             "bottom:SetColorTexture(L.FLAG_TOP[1], L.FLAG_TOP[2], L.FLAG_TOP[3], 1)", "fl 2"),
    "other": (LANG, '    ns.db.choice = "other"\n', "", "fl 3"),
    "press": (LANG, '            pcall(fn, en, "LeftButton", false)\n', "", "fl 4"),
    "restore": (LANG, "            pcall(r.sel.SetShown, r.sel, mine)\n",
                "            if on then pcall(r.sel.Hide, r.sel) end\n", "fl 5"),
    "mine": (LANG, '(lang == nil or lang == "en")', "true", "fl 8"),
    "guard": (LANG, "local function Guard(fn)\n    return function(...)", "local function Guard(fn)\n    do return U.Safe(\"fxpb\", fn) end\n    return function(...)", "fl 12"),
    "end": (LANG, "    if was and ns.End then ns.End() end\n", "", "fl 9"),
    "nofont": (LANG, "    if ok and took and U.IsCyrFont((fs:GetFont())) then", "    if true then", "fl 10"),
}


def _texts():
    """Short labels of the installed ForeverXP Bar (read at run time, never stored): candidates for our text."""
    path = os.path.join(str(addons_dir()), "ForeverXPbar", "ForeverXPBar.lua")
    if not os.path.isfile(path):
        return []
    with open(path, encoding="utf-8", errors="replace") as f:
        src = f.read()
    return list(dict.fromkeys(re.findall(r'label\([^,()]+, "([A-Z][A-Za-z ]{2,24})"', src)))[:300]


def _cut_reader(cut):
    import loader
    plain = loader.read_text
    file, old, new, _ = CUTS[cut]
    hit = []

    def read(path):
        text = plain(path)
        if path.replace("\\", "/").endswith("/" + MODULE + "/" + file):
            assert old in text, (cut, old)
            hit.append(1)
            return text.replace(old, new)
        return text
    return plain, read


def game(texts, saved=None, fx_lang=None):
    stand = Addon("ForeverXPbar", os.path.join(HERE, "foreverxpbar"), session.FLAVOR)
    stand.files = ["Lang.lua"]
    addons = [stand] + [Addon(n, os.path.join(session.REPO, n), session.FLAVOR) for n in ("UADD", MODULE)]
    c = Client(addons, saved, "enUS")
    c.lua.execute(read_text(os.path.join(HERE, "flow_fxpb_lang.lua")))
    if fx_lang:
        c.lua.execute(f'ForeverXPBarDB = {{ language = "{fx_lang}" }}')
    M = c.H.fxl
    for t in texts:
        M.cand(lua_str(t))
    c.start()
    c.H.pump(20)
    M.pickText()
    return c, M


def _errors(c, check, step):
    errs = c.errors()
    check(f"{step}: no Lua errors", not errs, "; ".join(f"{w}: {m[:160]}" for w, m, _ in errs[:3]))


def _run(check, texts):
    c, M = game(texts)
    en, ua = txt(M.en or ""), txt(M.ua or "")
    if not en:
        check("fl: a real label our words have (none found)", False, len(texts))
        return
    made = M.made()
    M.open()
    check("fl 1 the menu made with its window on the first open: our row, one row taller, the gold frame and its "
          "button's flag ours, ours on its text",
          not made and M.entry() and M.rows() == 6 and M.height() == 6 * 28 + 8 and txt(M.ticks()) == "uk"
          and M.buttonFlag() is True and txt(M.shown()) == ua and M.on(),
          f"made {made} entry {M.entry()} rows {M.rows()} h {M.height()} ticks {txt(M.ticks())} "
          f"btn {M.buttonFlag()} shown {txt(M.shown())!r} on {M.on()}")
    name, cyr = M.rowName()
    check("fl 2 our flag blue over yellow at its flags' size, our name «Українська» in our Cyrillic font",
          txt(M.flag()) == "ok" and txt(name) == "Українська" and cyr, f"{txt(M.flag())} {txt(name)} {cyr}")
    M.pick("fr")
    check("fl 3 French picked: aside at once, its text whole, choice other, its save and reload ask, its frame",
          not M.on() and txt(M.shown()) == en and txt(M.choice()) == "other" and txt(M.lang()) == "fr"
          and M.asks() == 1 and txt(M.ticks()) == "fr" and M.buttonFlag() is False,
          f"on {M.on()} shown {txt(M.shown())!r} choice {txt(M.choice())} lang {txt(M.lang())} asks {M.asks()} "
          f"ticks {txt(M.ticks())} btn {M.buttonFlag()}")
    M.pick("uk")
    check("fl 4 ours picked from French: its English row pressed (saved en, reload asked), ours on",
          M.on() and txt(M.lang()) == "en" and txt(M.inForce()) == "en" and M.asks() == 2 and txt(M.choice()) == "uk"
          and txt(M.shown()) == ua and txt(M.ticks()) == "uk" and M.buttonFlag() is True,
          f"on {M.on()} lang {txt(M.lang())} asks {M.asks()} shown {txt(M.shown())!r} ticks {txt(M.ticks())}")
    M.pick("en")
    check("fl 5 its English picked while ours: English whole, its frame on its English row, nothing saved",
          not M.on() and txt(M.shown()) == en and txt(M.ticks()) == "en" and M.asks() == 2 and txt(M.choice()) == "other",
          f"on {M.on()} shown {txt(M.shown())!r} ticks {txt(M.ticks())} asks {M.asks()}")
    M.pick("uk")
    check("fl 5 ours again over its English: ours, nothing saved", M.on() and txt(M.shown()) == ua and M.asks() == 2,
          f"asks {M.asks()}")
    # 11: off and on
    M.uadd("fxpb off")
    check("fl 11 off: its own frame back on its English, our flag off its button, its text English",
          txt(M.ticks()) == "en" and M.buttonFlag() is False and txt(M.shown()) == en,
          f"ticks {txt(M.ticks())} btn {M.buttonFlag()} {txt(M.shown())!r}")
    M.pick("uk")
    check("fl 11 ours picked while off: module on, ours", M.enabled() and M.on() and txt(M.shown()) == ua, M.enabled())
    # 9: combat
    M.combat(True)
    M.pick("fr")
    ch = txt(M.choice())
    M.combat(False)
    check("fl 9 French picked in combat: choice at once; after the fight its text whole",
          ch == "other" and not M.on() and txt(M.shown()) == en, f"choice {ch} shown {txt(M.shown())!r}")
    M.combat(True)
    M.pick("uk")
    ch = txt(M.choice())
    M.combat(False)
    check("fl 9 ours picked in combat: choice at once; after the fight ours",
          ch == "uk" and M.on() and txt(M.shown()) == ua, f"choice {ch} shown {txt(M.shown())!r}")
    _errors(c, check, "fl game")
    writes = txt(M.writes()).split(",")
    check("fl 6 its saved language only ever one of its own", all(w in CODES for w in writes) and txt(M.lang()) in CODES,
          f"writes {writes}")
    # 7: /reload into French, and after ours
    M.pick("fr")
    saved = c.dump_saved()
    c, M = game(texts, saved, "fr")
    M.open()
    check("fl 7 /reload into French: aside, no Cyrillic on its text, choice kept",
          not M.on() and txt(M.shown()) == en and txt(M.choice()) == "other" and txt(M.ticks()) == "fr",
          f"on {M.on()} shown {txt(M.shown())!r} ticks {txt(M.ticks())}")
    M.pick("uk")
    saved = c.dump_saved()
    c, M = game(texts, saved, "en")
    M.open()
    check("fl 7 /reload after ours: ours on", M.on() and txt(M.shown()) == ua and txt(M.ticks()) == "uk",
          f"{txt(M.shown())!r} {txt(M.ticks())}")
    _errors(c, check, "fl reload")
    # 8: first install with French saved
    c, M = game(texts, None, "fr")
    M.open()
    check("fl 8 first install with French saved: aside, its text whole, no choice written",
          not M.on() and txt(M.shown()) == en and txt(M.choice()) == "nil" and txt(M.ticks()) == "fr",
          f"on {M.on()} choice {txt(M.choice())} ticks {txt(M.ticks())}")
    # 12: five faults of ours, then French picked: the pick still reaches ours (a Guard, not U.Safe: lesson 19)
    c, M = game(texts)
    M.open()
    M.faults(5)
    M.pick("fr")
    check("fl 12 after 5 faults of ours, French picked: choice other still set", txt(M.choice()) == "other",
          f"choice {txt(M.choice())}")
    # 10: no Cyrillic font
    c, M = game(texts)
    M.noCyrFont()
    M.open()
    name, cyr = M.rowName()
    M.pick("fr")
    M.pick("uk")
    check("fl 10 no Cyrillic font: 'Ukrainian' (never boxes), the row still picks",
          txt(name) == "Ukrainian" and not cyr and M.on(), f"{txt(name)} {cyr} on {M.on()}")
    _errors(c, check, "fl no font")


Check = collections.namedtuple("Check", "name ok detail")


def run_checks(cut=None):
    """For run.py (jobs.segment_job, pool.py: `checks, facts = fn()`): (checks, facts)."""
    checks = []

    def check(name, ok, detail=""):
        checks.append(Check(name, bool(ok), str(detail)))
    if not os.path.isfile(os.path.join(session.REPO, MODULE, MODULE + ".toc")):
        return checks, {}
    texts = _texts()
    if not texts:
        check("fl checks (skipped: ForeverXP Bar is not installed)", True)
        return checks, {}
    import loader
    plain = None
    if cut:
        plain, loader.read_text = _cut_reader(cut)
    try:
        _run(check, texts)
    finally:
        if plain:
            loader.read_text = plain
    return checks, {}


def run(check, facts):
    for x in run_checks()[0]:
        check(x.name, x.ok, x.detail)


def prove():
    bad = 0
    for name, (_, _, _, step) in CUTS.items():
        try:
            failed = [x.name for x in run_checks(name)[0] if x.name.startswith(step + " ") and not x.ok]
        except Exception as e:
            failed = []
            print(f"  flow stopped: {e!r}"[:300])
        print(("proof ok  " if failed else "PROOF BAD ") + f"{name} -> {step}: " + "; ".join(failed)[:300])
        bad += not failed
    return 1 if bad else 0


if __name__ == "__main__":
    if "--prove" in sys.argv:
        sys.exit(prove())
    cs = run_checks()[0]
    for x in cs:
        print(("ok    " if x.ok else "FAIL  ") + x.name + (f"  [{x.detail[:300]}]" if x.detail else ""))
    print(f"{sum(x.ok for x in cs)}/{len(cs)} passed")
    sys.exit(0 if all(x.ok for x in cs) else 1)
