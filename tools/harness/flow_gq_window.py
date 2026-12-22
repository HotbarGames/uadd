"""UADD_GearQuestForever's Window.lua on the GearQuest Forever stand-in: texts its window writes past its locale
table (1.4.5). No English of GearQuest here: the stand-in gets it from flow_gq.feed() at run time.

  * heads: its simulator page's headings (set once, when made): ours in a Cyrillic face when made; the hold key gives
    its English exactly, our face kept; let go, ours; off, its English in its own font; on, ours again. No box.
  * context: its context line with the selected spec's label: ours with the source's word for the spec; a spec no
    source has, the whole line its English; held and off its English exactly, ours again on the release and on.
  * faction: its simulator's faction buttons: ours with Cyrillic in every button state (lesson 46); held and off
    its English; ours again.
  * specbtn: its spec buttons: the sources' word for a whole label (lesson 52); none, or too long for the button
    (lesson 5): its English; held and off its English; its refresh again: ours.
  * prof: its profession filter rows: the sources' word (lessons 17, 20), else English; each row's click area and
    the branch's width measured on what shows (lesson 5), both ways and on a refill.
  * filterwin: its filter window (a named panel under its log window, 1.5): its texts ours when made, held and off
    its English exactly, ours again on the release and on; a Cyrillic face on its calmed headings, its own at off;
    its small labels on a game font family; no box.
  * Mutants (--prove): each step fails with its fix cut out.
"""
import os
import sys

import flow_gq as Q
from flow_pawn_game import cyr, errors
from flow_gq_width import widthroom
from loader import lua_str, read_text, txt

HERE = os.path.dirname(os.path.abspath(__file__))
HEADS = ["simTitle", "simFactionHeader", "simSpecHeader", "simLevelHeader"]
SPEC, UK, NOWORD = "Zorpish", "Зорпівська", "Wobbly"


def game(cut=None, cuts=None):
    c, M = Q.game(cut=cut, cuts=cuts)
    c.lua.execute(read_text(os.path.join(HERE, "flow_gq_window.lua")))
    W = c.H.gqw
    W.setup()
    return c, M, W


def read(W):
    t, f = W.read()
    return {txt(k): txt(v) for k, v in t.items()}, {txt(k): txt(v) for k, v in f.items()}


def heads(check, c, M, W):
    en = [txt(x) for x in W.heads().values()]
    W.sim(lua_str(SPEC))
    bad = []
    for how in ("made", "hold", "release", "off", "on"):
        if how in ("hold", "release"):
            M.key(how == "hold")
        elif how in ("off", "on"):
            M.uadd("gq " + how)
        t, f = read(W)
        english = how in ("hold", "off")
        for i, n in enumerate(HEADS):
            if english and t[n] != en[i] or not english and not cyr(t[n]):
                bad.append((how, n, t[n]))
            if f[n] != ("own" if how == "off" else "cyr"):
                bad.append((how, n, "face " + f[n]))
        if W.boxes():
            bad.append((how, "boxes", W.boxes()))
    check("window 1 simulator headings: ours when made, English held and off, ours again; Cyrillic face, no box",
          not bad, bad[:4])
    return not bad


def context(check, c, M, W):
    bad = []
    W.sim(lua_str(SPEC))
    t, f = read(W)
    if not (cyr(t["contextStatus"]) and UK in t["contextStatus"] and f["contextStatus"] == "cyr"):
        bad.append(("spec with a word", t["contextStatus"], f["contextStatus"]))
    W.sim(lua_str(NOWORD))
    t, _ = read(W)
    if t["contextStatus"] != txt(W.english(lua_str(NOWORD))):
        bad.append(("spec with no word: whole English", t["contextStatus"]))
    W.sim(lua_str(SPEC))
    want = txt(W.english(lua_str(SPEC)))
    for how in ("hold", "release", "off", "on"):
        if how in ("hold", "release"):
            M.key(how == "hold")
        else:
            M.uadd("gq " + how)
        t, f = read(W)
        s = t["contextStatus"]
        if (s != want) if how in ("hold", "off") else not (cyr(s) and UK in s and f["contextStatus"] == "cyr"):
            bad.append((how, s, f["contextStatus"]))
        if how == "off" and f["contextStatus"] != "own":
            bad.append(("off face", f["contextStatus"]))
        if W.boxes():
            bad.append((how, "boxes", W.boxes()))
    check("window 2 context line: the spec's source word, whole English with none; English held and off, ours "
          "again", not bad, bad[:4])
    return not bad


def cycle(M):
    """The switches every step goes through: (how, English expected)."""
    for how in ("made", "hold", "release", "off", "on"):
        if how in ("hold", "release"):
            M.key(how == "hold")
        elif how in ("off", "on"):
            M.uadd("gq " + how)
        yield how, how in ("hold", "off")


def faction(check, c, M, W):
    en = [txt(x) for x in W.factions().values()]
    W.sim(lua_str(SPEC))
    bad = []
    for how, english in cycle(M):
        t, f, _ = (dict((txt(k), v if isinstance(v, bool) else txt(v)) for k, v in x.items()) for x in W.buttons())
        for i, k in enumerate(("faction1", "faction2")):
            if english and t[k] != en[i] or not english and not cyr(t[k]):
                bad.append((how, k, t[k]))
            if f[k] == "half" or not english and f[k] != "cyr":
                bad.append((how, k, "face " + f[k]))
        if W.boxes():
            bad.append((how, "boxes", W.boxes()))
    check("window 3 faction buttons: ours with Cyrillic in every button state, English held and off, ours again",
          not bad, bad[:4])
    return not bad


def specbtn(check, c, M, W):
    bad = []
    for how, english in cycle(M):
        if how == "made":
            W.sim(lua_str(SPEC))
        t, f, fit = (dict((txt(k), v if isinstance(v, bool) else txt(v)) for k, v in x.items()) for x in W.buttons())
        if english and t[SPEC] != SPEC or not english and not (t[SPEC] == UK and f[SPEC] == "cyr"):
            bad.append((how, SPEC, t[SPEC], f[SPEC]))
        if t[NOWORD] != NOWORD:
            bad.append((how, "no source word: English", t[NOWORD]))
        if t["Longspec"] != "Longspec":
            bad.append((how, "too long for its button: English", t["Longspec"]))
        if not all(fit.values()) or "half" in f.values():
            bad.append((how, "fit/face", fit, f))
        if W.boxes():
            bad.append((how, "boxes", W.boxes()))
    W.sim(lua_str(SPEC))                                   # its refresh again: ours again
    t, _, _ = W.buttons()
    if txt(t[SPEC]) != UK:
        bad.append(("refresh", txt(t[SPEC])))
    check("window 4 spec buttons: the source's word when it fits, else English; English held and off, ours again",
          not bad, bad[:4])
    return not bad


PROF, PROF_UK, PROF_NO = "Zorpcraft", "Зорпівництво та ковальство усіх земель", "Wobblyworking"


def prof(check, c, M, W):
    bad = []
    for how, english in cycle(M):
        if how == "made":
            W.prof(lua_str(PROF + "," + PROF_NO))
        t, f, ok = (dict((txt(k), v if isinstance(v, bool) else txt(v)) for k, v in x.items()) for x in W.rows())
        if english and t[PROF] != PROF or not english and not (t[PROF] == PROF_UK and f[PROF] == "cyr"):
            bad.append((how, PROF, t[PROF], f[PROF]))
        if t[PROF_NO] != PROF_NO:
            bad.append((how, "no source word: English", t[PROF_NO]))
        if not all(ok.values()):
            bad.append((how, "click area or branch width not measured on the text", ok))
        if W.boxes():
            bad.append((how, "boxes", W.boxes()))
    W.prof(lua_str(PROF + "," + PROF_NO))                   # filled again: ours again, measured again
    t, _, ok = (dict((txt(k), v if isinstance(v, bool) else txt(v)) for k, v in x.items()) for x in W.rows())
    if t[PROF] != PROF_UK or not all(ok.values()):
        bad.append(("refill", t[PROF], ok))
    check("window 5 profession rows: the source's word, else English; click area and width fit; English held and off",
          not bad, bad[:4])
    return not bad


def filterwin(check, c, M, W):
    en, T = Q.english()[0], Q.ours()
    bad, boxes = [], []
    for how, english in cycle(M):
        if how == "made":
            W.filter()
        t, f = W.filters()
        for i, k in enumerate(Q.FILTER, 1):
            s, face = txt(t[i]), txt(f[i])
            if s != (en[k] if english else T[k]):
                bad.append((how, k, s))
            head = i % 2 == 1                              # calmed by file; the others: a game family (no box)
            if face == "half" or head and not english and face != "cyr" or how == "off" and face != "own":
                bad.append((how, k, "face " + face))
        if W.boxes():
            boxes.append((how, W.boxes()))
    check("window 7 filter window (under its log window): ours when made, English held and off, ours again; "
          "Cyrillic face on its headings", not bad, bad[:4])
    check("window 7b filter window: no box (its small labels on a game font, with no font call)", not boxes, boxes)
    return not bad and not boxes


STEPS = [heads, context, faction, specbtn, prof, widthroom, filterwin]


def run(check):
    if not Q.module_there() or not Q.installed():
        return
    for step in STEPS:
        c, M, W = game()
        step(check, c, M, W)
        errors(c, check, "window game " + step.__name__)


CUTS = {
    "simhook": ("Window.lua", "EnsureSimulatorPage = OnSim, RefreshSimulator = OnSim, ", "", "heads"),
    "headsync": ("Window.lua", "    Heads(f, on)\n", "", "heads"),
    "ctxhook": ("Window.lua", " UpdateContextStatus = OnContext ", " ", "context"),
    "promote": ("Window.lua", "            ns.Loc.Spec(en)\n", "", "context"),
    "faction": ("Window.lua", "Switch(Label(btn), on, HeadOther, btn)", "local _ = btn", "faction"),
    "specbtn": ("Window.lua", "Switch(Label(btn), on, SpecOther(btn), btn)", "local _ = btn", "specbtn"),
    # the new-word path (the adopt path's check above it is the first match, so the cut names the second)
    "fit": ("Window.lua", "if face then fit = Fits(fs, box, enW) end", "if face then fit = true end",
            "specbtn"),
    "waitnil": ("Room.lua", "    if waiting or waitN >= 5", "    if true or waiting or waitN >= 5", "widthroom"),
    "enbound": ("Room.lua", "    if enW and s <= enW * 1.05 + 2 then return true end\n", "", "widthroom"),
    "lostcall": ("Room.lua", "    if fit == false then U.Lost(\"gq\", en, \"width\", fs) end", "", "widthroom"),
    "unknownno": ("Room.lua", "    Later()\n    return nil\n", "    return false\n", "widthroom"),
    "profhook": ("Window.lua", "hooksecurefunc(log, \"PopulateProfessionBranch\", G.Guard(OnProf))", "local _ = OnProf",
                 "prof"),
    "refit": ("Window.lua", "    Refit(branch)\n", "", "prof"),
    "adopt": ("Window.lua", "            if not box then return end\n", "            do return end\n", "specbtn"),
    "after": ("Module.lua", "    if on then U.SafeCall(ns.Window.Sync, on) end\n", "", "specbtn"),
    "offrefit": ("Module.lua", "    if not on then U.SafeCall(ns.Window.Refit) end", "", "prof"),
    # the walk stops at its roots' own texts: the filter window, a named child of its log window, is never reached
    "filterwalk": ("Screen.lua", "    for _, c in ipairs(U.Children(f)) do Walk(c, toEnglish, depth + 1, seen) end\n",
                   "", "filterwin"),
    # its small labels with no font call of their own: no Cyrillic face, so boxes (Filter.lua; OPEN-BOXES 2026-12-22)
    "filterfont": ("Filter.lua", "    if p then Walk(p, 1, { n = 0 }) end\n", "", "filterwin"),
    # a label its refresh makes (its side rows): only the refresh hook gives it our face when made
    "filterrefresh": ("Filter.lua", '{ "EnsureFilterWindow", "RefreshFilterWindow" }', '{ "EnsureFilterWindow" }',
                      "filterwin"),
}   # no cut of W.Sync's context line: Screen.lua's walk switches it too once its template is learned


def prove():
    cuts = {k: v[:3] for k, v in CUTS.items()}
    bad = []
    for name, (_, _, _, step) in CUTS.items():
        c, M, W = game(cut=name, cuts=cuts)
        ok = globals()[step](lambda *_: None, c, M, W)
        cut = bool(M.wasCut)
        print(("ok    " if cut and ok is False else "FAIL  ") + f"cut {name}: cut={cut}, step {step} ok={ok}")
        if not (cut and ok is False):
            bad.append(name)
    print(f"{len(CUTS) - len(bad)}/{len(CUTS)} cuts break their step")
    return 1 if bad else 0


if __name__ == "__main__":       # alone: python3 tools/harness/flow_gq_window.py [--prove]
    if "--prove" in sys.argv:
        sys.exit(prove())
    out = []
    run(lambda name, ok, detail="": out.append((name, bool(ok), str(detail))))
    for name, ok, detail in out:
        print(("ok    " if ok else "FAIL  ") + name + (f"  [{detail[:400]}]" if detail else ""))
    print(f"{sum(x[1] for x in out)}/{len(out)} passed")
    sys.exit(0 if out and all(x[1] for x in out) else 1)
