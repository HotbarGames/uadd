"""UADD_DialogueUI next to UALL Forever's own Dialogue UI layer (docs/LESSONS12.md "Lesson 3 again").

UALL Forever 1.0.23 translates Dialogue UI itself (UALLF/DialogueUIHooks.lua, the real pinned file runs here): it
wraps the option buttons' SetButtonText and the quest type frame's SetRightText to put its Ukrainian in BEFORE
Dialogue UI sets the text, puts Dialogue UI's Cyrillic file (frizqt___cyr.ttf) on every DUIFont_* object, and on its
hold key asks Dialogue UI to build the page again (OnSettingsChanged). It stays out only when the old addon
DialogueUI_UALL is loaded; this flow has it not loaded, as players who turned that one off.

  * Game G0: the stand-in, UADD, the real UALLF, no UADD_DialogueUI: what UALLF alone shows (the baseline).
  * Game G1: the same with UADD_DialogueUI:
      - no Lua errors, no boxes;
      - each text UALLF made Ukrainian is exactly UALLF's (UADD leaves it); each text UALLF left English has our
        Ukrainian;
      - no font record of ours and no font change on a FontString whose DUIFont_* object UALLF made Cyrillic;
      - the hold key (UALLF's, which UADD/Original.lua follows): every shown text Dialogue UI's English; let go:
        as before the hold;
      - "/uadd dialogueui off": every text and font exactly as in G0, also after Dialogue UI sets them again;
        "on": as before the off; the hold key again after that.
  * --prove (python3 tools/harness/flow_dialogueui.py --prove runs these too): each cut takes one fix out of the
    module in memory and wants the step to fail.
Alone: python3 tools/harness/flow_dialogueui_uallf.py [--prove]. Run by flow_dialogueui.py as game G.
"""
import gc
import os

import boxes
import session
from loader import Addon, Client, lua_str, read_text, txt

CUTS = {
    # Fonts.lua: a font that already has Cyrillic (UALLF's file on the DUIFont_* objects) gets ours all the same.
    "hascyr": ("Fonts.lua", "    if HasCyr(p) then\n        if not UADD.OwnCyr", "    if false then\n        if not UADD.OwnCyr"),
    # Words.lua: a text with Ukrainian letters (UALLF's) is looked up all the same.
    "cyrskip": ("Words.lua", ' or t == "" or t:find(CYR) then return nil end', ' or t == "" then return nil end'),
    # Texts.lua: a text UALLF sets that equals our own last word is taken for ours (off then writes English over it).
    "theirs": ("Texts.lua", "local en = now ~= nil and not Theirs(fs, now) and", "local en = now ~= nil and"),
}


def uallf_dir():
    d = os.path.join(session.addons_dir(), "UALLF")
    return d if os.path.isfile(os.path.join(d, "DialogueUIHooks.lua")) else None


def _game(F, with_module, cut=None):
    addons = [F.STAND_IN, F._uadd()] + ([F._module()] if with_module else [])
    addons.append(Addon("UALLF", uallf_dir(), session.FLAVOR))     # the client's order: UADD_DialogueUI < UALLF
    c = Client(addons, None, "enUS")
    c.lua.execute(read_text(os.path.join(F.HERE, "flow_dialogueui.lua")))
    c.lua.execute(read_text(os.path.join(F.HERE, "flow_dialogueui_uallf.lua")))
    c.lua.execute("DUI_STANDIN_FOOTER = true")      # the type frame and the complete button (Footer.lua)
    M = c.H.dui
    if cut:
        file, old, new = CUTS[cut]
        M.addCut(lua_str(cut), lua_str(file), lua_str(old), lua_str(new))
        M.cut = lua_str(cut)
    c.start()
    c.H.pump(60)
    M.showAll()
    M.wait(F.WAIT)
    return c, M


def snap(M):
    """name -> (text, file, size, flags, record) of every shown named widget."""
    out = {}
    for line in (txt(M.snap()) or "").split("\x1e"):
        if line:
            name, text, path, size, flags, rec = line.split("\x1f")
            out[name] = (text, path, size, flags, rec == "1")
    return out


def boxes_now(c):
    """session.cyr_boxes, less the texts in an addon's own file that has Ukrainian letters (boxes.file_cyr reads
    the pinned file: Dialogue UI's frizqt___cyr.ttf, which UALL Forever puts on its font objects)."""
    out = []
    for line in session.cyr_boxes(c):
        head = line.split(": ", 1)[0]
        font = head.rsplit(" ", 1)[-1]
        if not (font.lower().startswith("interface/addons/") or font.lower().startswith("interface\\addons\\")) \
                or not boxes.file_cyr(font):
            out.append(line)
    return out


def cyr(t):
    return any("Ѐ" <= ch <= "ӿ" for ch in t or "")


def diff(a, b, fonts=True):
    """The names whose text (and font: file, size, flags) differ between two snaps, as short lines."""
    bad = []
    for name in sorted(set(a) | set(b)):
        x, y = a.get(name), b.get(name)
        if x is None or y is None or x[0] != y[0] or (fonts and x[1:4] != y[1:4]):
            bad.append(f"{name}: {x and x[:4]} | want {y and y[:4]}")
    return bad


def baseline(F):
    c, M = _game(F, False)
    base, objects = snap(M), txt(M.objectFiles())
    errs = c.errors()
    del c, M
    gc.collect()
    return base, objects, errs


def steps(F, c, M, base, check):
    """The checks of game G1. Returns True when all passed."""
    ok = [True]

    def chk(name, good, detail=""):
        ok[0] = ok[0] and bool(good)
        check(name, good, detail)

    on = snap(M)
    theirs = [n for n, v in base.items() if cyr(v[0])]
    bad = [f"{n}: {on.get(n, ('',))[0]!r} | UALLF {base[n][0]!r}" for n in theirs if on.get(n, ("",))[0] != base[n][0]]
    chk("uallf: on: each text UALL Forever made Ukrainian is exactly its own", theirs and not bad,
        f"{len(theirs)} of UALLF; " + "; ".join(bad[:3]))
    ours = [n for n, v in base.items() if not cyr(v[0])]
    bad = []
    for n in ours:
        want = txt(M.want(n, "uk"))
        if on.get(n, ("",))[0] != want:
            bad.append(f"{n}: {on.get(n, ('',))[0]!r} | want {want!r}")
    filled = [n for n in ours if cyr(on.get(n, ("",))[0])]
    chk("uallf: on: each text UALL Forever left English has our Ukrainian", filled and not bad,
        f"{len(filled)} filled; " + "; ".join(bad[:3]))
    moved = [f"{n}: {on[n][1]} {on[n][2]} | UALLF's {base[n][1]} {base[n][2]}"
             for n in on if n in base and "_cyr" in base[n][1].lower() and on[n][1:4] != base[n][1:4]]
    recs = int(M.records())
    chk("uallf: on: no font record or font change on a FontString UALL Forever made Cyrillic",
        not moved and recs == 0, f"{recs} records; " + "; ".join(moved[:3]))
    hits = boxes_now(c)
    chk("uallf: on: no Ukrainian in a font without Ukrainian letters", not hits, hits[:3])
    # Words.lua's own answer for a text that has Ukrainian of another layer in it: UALLF's whole words, and one of
    # Dialogue UI's lines with a quest title UALLF made Ukrainian in its slot. None may change.
    samples = [base[n][0] for n in theirs] + ["Quest accepted: Злодії Вестфолу", "Злодії Вестфолу completed."]
    changed = [f"{t!r} -> {txt(M.words(lua_str(t), False))!r}" for t in samples if M.words(lua_str(t), False) is not None]
    chk("uallf: words: a text with another layer's Ukrainian in it is left as it is", not changed,
        "; ".join(changed[:3]))

    def held(step):
        M.hold(True, F.HELD)
        M.wait(0.2)
        bad_, n = M.compare("en")
        bad_ = [txt(x) for x in c.lines(bad_)]
        chk(f"uallf: {step}: key held, every shown text Dialogue UI's English", not bad_ and n > 0,
            f"{n} looked at; " + "; ".join(bad_[:3]))
        b = boxes_now(c)
        chk(f"uallf: {step}: key held, no boxes", not b, b[:3])
        M.hold(False, F.HELD)
        M.wait(0.2)
        d = diff(snap(M), on, fonts=False)
        chk(f"uallf: {step}: let go, every text as before the hold", not d, "; ".join(d[:3]))

    held("hold")
    M.uadd("dialogueui off")
    M.wait(0.3)
    d = diff(snap(M), base)
    chk("uallf: off: every text and font as with UALL Forever alone", not d, "; ".join(d[:3]))
    M.showAll()
    M.wait(F.WAIT)
    d = diff(snap(M), base)
    chk("uallf: off, Dialogue UI sets its texts again: as with UALL Forever alone", not d, "; ".join(d[:3]))
    M.uadd("dialogueui on")
    M.showAll()
    M.wait(F.WAIT)
    d = diff(snap(M), on)
    chk("uallf: on again: as before the off", not d, "; ".join(d[:3]))
    held("hold after off and on")
    errs = c.errors()
    chk("uallf: no Lua errors", not errs, "; ".join(f"{w}: {m[:160]}" for w, m, _ in errs[:3]))
    return ok[0]


def game_g(F, check):
    if not uallf_dir():
        check("uallf: real UALL Forever (skipped: UALLF with DialogueUIHooks.lua is not installed)", True, "")
        return
    base, objects, errs = baseline(F)
    check("uallf: UALL Forever alone: no Lua errors", not errs, "; ".join(f"{w}: {m[:160]}" for w, m, _ in errs[:3]))
    lines = objects.split("\n")
    check("uallf: UALL Forever alone: every DUIFont_* object on Dialogue UI's Cyrillic file",
          lines and all("frizqt___cyr" in x.lower() for x in lines), lines[:3])
    mine = sorted(n for n, v in base.items() if cyr(v[0]))
    check("uallf: UALL Forever alone: its layer translates the complete button and the quest type tag",
          {"complete", "difficulty"} <= set(mine), mine)
    c, M = _game(F, True)
    steps(F, c, M, base, check)
    del c, M
    gc.collect()


def prove(F):
    """Each cut: a fresh game without that fix; the steps must fail. Returns the exit code."""
    if not uallf_dir():
        print("skipped: UALLF with DialogueUIHooks.lua is not installed, nothing to prove")
        return 0
    base, _, _ = baseline(F)
    bad = []
    for name in CUTS:
        c, M = _game(F, True, name)
        ok = steps(F, c, M, base, lambda *_: None)
        cut = bool(M.wasCut)
        print(("ok    " if cut and ok is False else "FAIL  ") + f"cut {name}: cut={cut}, steps uallf ok={ok}")
        if not (cut and ok is False):
            bad.append(name)
        del c, M
        gc.collect()
    print(f"{len(CUTS) - len(bad)}/{len(CUTS)} cuts break their step")
    return 1 if bad else 0


if __name__ == "__main__":
    import sys
    import flow_dialogueui as F_
    if "--prove" in sys.argv:
        sys.exit(prove(F_))
    res = []
    game_g(F_, lambda n, ok, d="": res.append((n, bool(ok), str(d))))
    for n, ok, d in res:
        print(("ok    " if ok else "FAIL  ") + n + (f"  [{d}]" if d and not ok else ""))
    print(f"{sum(ok for _, ok, _ in res)}/{len(res)} passed")
    sys.exit(0 if all(ok for _, ok, _ in res) else 1)
