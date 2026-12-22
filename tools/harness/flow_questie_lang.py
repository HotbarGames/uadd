"""UADD_Questie's «Українська» in Questie's own language list (its settings, Advanced, "Select UI Locale";
UADD_Questie/Language.lua, lesson 101), on the real Questie and QuestieDB. English client.

Questie lists our language itself (QUESTIE_LOCALES_OVERRIDE.localeName) and asks for a /reload when the language
changes (its popup: here a stand-in that counts; the flow plays each /reload).

  ql 1  first install: our row in its list, «Українська» in our Cyrillic font; Questie speaks ours; module on.
  ql 2  German picked: choice "other", its saved German; after /reload German whole, the module aside, our row still
        there in our font.
  ql 3  ours picked from German: choice "uk", its saved language English (never ours).
  ql 4  its English picked: choice "other"; after /reload English whole, the module aside.
  ql 5  its saved language is never ours, also on picks it applies at once ("Automatic", ours from "Automatic").
  ql 6  /reload after ours: ours holds (Questie on ukUA, the list shows ours, module on).
  ql 7  its tab first opened in combat: our row and the list's face in our font at once (ControlFont acts in combat);
        a pick in combat: our choice at once, no error.
  ql 8  no Cyrillic font: our row reads "Ukrainian", and still picks.
  ql 9  "/uadd questie off": our row still in the list this session, named "Ukrainian" (our font is off: no boxes);
        picking it turns the module on, Questie stays English until the /reload, then ours. Also ours picked over its
        English while aside (its setter applies that at once): on, English until the /reload, then ours.
  ql 10 "/uadd questie on" while another language is picked: ours after /reload.
  ql 11 "/uadd all off": as ql 9 (our row plain, the list's face never Cyrillic without our font), its pick its own.
  ql 7 and 9 also read the list's face (Questie sets it only when the value changes).

python3 tools/harness/flow_questie_lang.py           the checks
python3 tools/harness/flow_questie_lang.py --prove   each step again with its fix taken out: each must FAIL
"""
import collections
import os
import sys

import flow
import session
from flow_questie_coords import Addon, _folder
from loader import lua_str, read_text, txt

HERE = os.path.dirname(os.path.abspath(__file__))
LUA = os.path.join(HERE, "flow_questie_lang.lua")
ORDER = ["QuestieDB", "Questie", "UADD", "UADD_Questie"]
UK = "Українська"
LANG, MOD = "Language.lua", "Module.lua"
# cut -> (file, the module's exact code, what it becomes, the step it must break)
CUTS = {
    "aside": (MOD, "if state == \"on\" and ns.Lang.Aside(db) then return end", "", "ql 2"),
    "rowfont": (LANG, "    if HF then U.SafeCall(HF.Start) end\n", "", "ql 2"),
    "accept": (LANG, "    if pick ~= nil then Took(pick) end\n", "", "ql 2"),
    "english": (LANG, "pcall(set, mine and \"enUS\" or lang, ...)", "pcall(set, lang, ...)", "ql 5"),
    "init": (LANG, "            if Lc.state == \"on\" and G.Mine() then pcall(l10n.SetUILocale, l10n, Lc.LOCALE) end\n",
             "", "ql 6"),
    "shown": (LANG, "            if ok and yes then return Lc.LOCALE end\n", "", "ql 1"),
    "direct": (LANG, "    if asked then return end\n    Took(lang)\n", "    if asked then return end\n", "ql 9"),
    "name": (LANG, "    if ok and path and U.IsCyrFont(path) then return Lc.LOCALE_NAME end\n",
             "    do return Lc.LOCALE_NAME end\n", "ql 8"),
    "offname": (LANG, "if not (HF and HF.Active()) then return G.EN_NAME end\n", "", "ql 9"),
    "want": (LANG, "    if db then db.choice = \"uk\" end\n", "", "ql 10"),
    # its tab first opened in combat: ControlFont waits for the fight's end (docs/OPEN-BOXES.md, 2026-12-16)
    "combatface": ("ControlFont.lua", "        rescan = true\n        Wait()\n", "        rescan = true\n        return Wait()\n",
                   "ql 7"),
}

def game(saved=None, cut=None):
    import loader

    class Client(loader.Client):
        def start(self):
            self.lua.execute(read_text(LUA))
            if cut:
                file, old, new, _ = CUTS[cut]
                self.H.qlang.addCut(lua_str(cut), lua_str(file), lua_str(old), lua_str(new))
                self.H.qlang.cut = lua_str(cut)
                self.H.boxQuiet = True
            return super().start()

    was_addons, was_client = session._ADDONS, session.Client
    session._ADDONS = [Addon(n, _folder(n), session.FLAVOR) for n in ORDER]
    session.Client = Client
    try:
        c = flow.Flow().start(saved)
    finally:
        session._ADDONS, session.Client = was_addons, was_client
    if cut and not c.H.qlang.wasCut:
        raise AssertionError(f"cut {cut}: its code not found")
    return c, c.H.qlang


def row(M):
    label, cyr, n, value = txt(M.row()).split("|")
    return {"label": label, "cyr": cyr == "true", "n": int(n), "value": value}


def face(M):
    """The dropdown's face: (its text, fine). Fine: no Cyrillic, or in our font and no box suspect (boxes.lua)."""
    text, cyr, suspect = txt(M.face()).split("|")
    plain = not any("Ѐ" <= ch <= "ӿ" for ch in text)
    return text, plain or (cyr == "true" and suspect == "false")


def _errors(check, c, step):
    errs = c.errors()
    check(f"ql: {step}: no Lua errors", not errs, "; ".join(f"{w}: {m}" for w, m, _ in errs[:3]))


def _run(check, cut=None):
    if not os.path.isdir(os.path.join(session.addons_dir(), "Questie")):
        check("ql checks (skipped: Questie not there)", True)
        return
    savedv = []

    def saved(M):
        s = txt(M.saved())
        savedv.append(s)
        return s

    # A: first install
    c, M = game(cut=cut)
    r = row(M)
    check("ql 1 first install: «Українська» in its list in our Cyrillic font, shown as in use, Questie speaks ours, "
          "module on", r["label"] == UK and r["cyr"] and r["value"] == "ukUA" and txt(M.locale()) == "ukUA" and txt(M.state()) == "on"
          and M.cyrGeneral() and txt(M.choice()) != "other", f"{r} {txt(M.locale())} {txt(M.state())} {txt(M.choice())}")
    saved(M)
    # 5: picks Questie applies at once
    a1 = txt(M.pick("ukUA"))
    s1 = saved(M)
    a2 = txt(M.pick("auto"))
    s2 = saved(M)
    check("ql 5 picks applied at once (ours, Automatic): ours stays, its saved language never ours",
          a1 == a2 == "at once" and txt(M.locale()) == "ukUA" and txt(M.choice()) == "uk"
          and not any(s.startswith("ukUA") for s in (s1, s2)), f"{a1} {s1}; {a2} {s2}; choice {txt(M.choice())}")
    # 9: off, then ours picked while off (its popup: the language in force changes)
    c.slash("questie off")
    r = row(M)
    shown, fine = face(M)
    check("ql 9 off: the list's face (set before off, kept by Questie's lastValue) never Cyrillic without our font",
          fine, shown)
    a = txt(M.pick("ukUA"))
    check("ql 9 off: our row still in the list ('Ukrainian': our font is off); picking it turns the module on, "
          "Questie English until /reload", r["label"] == "Ukrainian" and a == "accepted" and M.enabled() and txt(M.choice()) == "uk" and not M.cyrGeneral()
          and not txt(saved(M)).startswith("ukUA"), f"{r} {a} enabled {M.enabled()} general {txt(M.general())}")
    _errors(check, c, "first install")
    c, M, kept = None, None, c.dump_saved()     # the old game goes before the next one starts (90 MB each)
    c, M = game(kept, cut)
    check("ql 9 off, ours picked, /reload: ours", txt(M.state()) == "on" and M.cyrGeneral(), txt(M.general()))
    # 2: German
    a = txt(M.pick("deDE"))
    check("ql 2 German picked: its popup accepted, choice other, its saved German",
          a == "accepted" and txt(M.choice()) == "other" and saved(M).startswith("deDE"), f"{a} {txt(M.choice())}")
    c, M, kept = None, None, c.dump_saved()
    c, M = game(kept, cut)
    r = row(M)
    check("ql 2 /reload after German: German whole, module aside, our row there in our font",
          txt(M.locale()) == "deDE" and txt(M.general()) == txt(M.german()) and txt(M.state()) == "aside"
          and r["label"] == UK and r["cyr"] and r["value"] == "deDE",
          f"{txt(M.locale())} {txt(M.general())!r} {txt(M.state())} {r}")
    # 3: ours from German
    a = txt(M.pick("ukUA"))
    s = saved(M)
    check("ql 3 ours picked from German: choice uk, its saved English (never ours)",
          a == "accepted" and txt(M.choice()) == "uk" and s.startswith("enUS"), f"{a} {txt(M.choice())} {s}")
    _errors(check, c, "German")
    c, M, kept = None, None, c.dump_saved()
    c, M = game(kept, cut)
    r = row(M)
    check("ql 6 /reload after ours: Questie on ours, the list shows ours, module on",
          txt(M.locale()) == "ukUA" and r["value"] == "ukUA" and txt(M.state()) == "on" and M.cyrGeneral(),
          f"{txt(M.locale())} {r} {txt(M.state())}")
    # 4: its English
    a = txt(M.pick("enUS"))
    check("ql 4 its English picked: choice other", a == "accepted" and txt(M.choice()) == "other"
          and saved(M).startswith("enUS"), f"{a} {txt(M.choice())}")
    c, M, kept = None, None, c.dump_saved()
    c, M = game(kept, cut)
    check("ql 4 /reload after English: English whole, module aside",
          txt(M.general()) == "General" and txt(M.state()) == "aside" and row(M)["value"] == "enUS",
          f"{txt(M.general())} {txt(M.state())}")
    # 9: ours picked while aside on its English: Questie applies its English at once (no popup)
    before = len(c.chat())
    a = txt(M.pick("ukUA"))
    told = any("/reload" in x for x in c.chat()[before:])
    check("ql 9 ours picked over its English (applied at once): module on, choice uk, English until /reload",
          a == "at once" and txt(M.choice()) == "uk" and M.enabled() and txt(M.general()) == "General" and told
          and not saved(M).startswith("ukUA"), f"{a} {txt(M.choice())} {txt(M.general())} told {told}")
    c, M, kept = None, None, c.dump_saved()
    c, M = game(kept, cut)
    check("ql 9 then /reload: ours", txt(M.state()) == "on" and txt(M.locale()) == "ukUA", txt(M.state()))
    M.pick("enUS")
    c, M, kept = None, None, c.dump_saved()
    c, M = game(kept, cut)
    # 10: /uadd questie on while another language is picked
    c.slash("questie on")
    c, M, kept = None, None, c.dump_saved()
    c, M = game(kept, cut)
    check("ql 10 /uadd questie on while English was picked: ours after /reload",
          txt(M.state()) == "on" and txt(M.locale()) == "ukUA" and not saved(M).startswith("ukUA"),
          f"{txt(M.state())} {txt(M.locale())}")
    # 7: combat
    M.combat(True)
    r = row(M)
    shown, fine = face(M)
    check("ql 7 its tab first opened in combat: our row «Українська» in our font at once, the list's face never "
          "Cyrillic without our font", fine and r["label"] == UK and r["cyr"], f"{r}; face {shown}")
    a = txt(M.pick("deDE"))
    ch = txt(M.choice())
    b = txt(M.pick("ukUA"))
    ch2 = txt(M.choice())
    M.combat(False)
    check("ql 7 picks in combat: our choice at once, no error", ch == "other" and ch2 == "uk", f"{a} {ch}; {b} {ch2}")
    _errors(check, c, "combat")
    check("ql 5 its saved language never ours, over every step", not any(s.startswith("ukUA") for s in savedv),
          ", ".join(savedv))
    # 8: no Cyrillic font
    c = M = None
    c, M = game(cut=cut)
    # Its tab built first, while our font opens: a client never loses it in a session (U.CyrFontPath: the client's
    # own files and UADD's UADDSans.ttf, found once). Built after the stand-in, Questie's Ukrainian would be in its
    # own fonts: boxes the game-wide check counts, from a state no player can reach.
    row(M)
    M.noFont()
    r = row(M)
    a = txt(M.pick("deDE"))
    b = txt(M.pick("ukUA"))
    check("ql 8 no Cyrillic font: our row 'Ukrainian', and it still picks",
          r["label"] == "Ukrainian" and txt(M.choice()) == "uk", f"{r} {a} {b} {txt(M.choice())}")
    _errors(check, c, "no font")
    # 11: "/uadd all off" (every module's own off, AllModules.lua): as "/uadd questie off"
    c = M = None
    c, M = game(cut=cut)
    before, _ = face(M)                         # built while on, no menu opened: the face names ours
    c.slash("all off")
    shown, fine = face(M)                       # Questie sets it again only when the value changes (here: off)
    r = row(M)
    a = txt(M.pick("deDE"))
    check("ql 11 /uadd all off: our row 'Ukrainian', the face it showed (ours) never Cyrillic without our font, its "
          "own pick goes through (its popup, its saved German)", before == UK and fine
          and r["label"] == "Ukrainian" and a == "accepted" and saved(M).startswith("deDE") and txt(M.state()) == "off",
          f"face {before} -> {shown}; {r}; {a} {txt(M.state())}")
    _errors(check, c, "all off")


Check = collections.namedtuple("Check", "name ok detail")


def _checks(cut=None):
    checks = []

    def check(name, ok, detail=""):
        checks.append(Check(name if name.startswith("ql") else "ql: " + name, bool(ok), str(detail)))
    _run(check, cut)
    return checks


def run_checks():
    """For run.py (jobs.segment_job): (checks, facts): every step, then the chaos shake (chaos_questie_lang.py:
    UADD_Questie has no chaos.py recipe, chaos_mods.SKIPPED). The mutants: --prove."""
    checks = _checks()
    if os.path.isdir(os.path.join(session.addons_dir(), "Questie")):
        import chaos_questie_lang
        bad = chaos_questie_lang.shake()
        checks.append(Check("ql chaos: random picks, off/on, combat, no font, errors: all whole", not bad,
                            "; ".join(bad)))
    return checks, {}


def run(check, facts):
    for x in run_checks()[0]:
        check(x.name, x.ok, x.detail)


def prove():
    bad = 0
    for name, (_, _, _, step) in CUTS.items():
        try:
            failed = [x.name for x in _checks(name) if x.name.startswith(step + " ") and not x.ok]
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
