"""/uadd test fonts' check window (UADD/TestWindow.lua, section «Символи» in UADD/TestSymbols.lua), core only.

The owner checks in the game that UADD's fonts draw each symbol the core fixes (lessons 51, 75, 76, 77); the window
shows them all at once. It opens from /uadd test's «Символи у шрифтах» button (TestPanel.lua, flow_testpanel.py) or
alone by /uadd test fonts. In the offline client (flow_testwin.lua adds the game's font objects the harness lacks):
  1 /uadd test fonts: shown; every cell holds its sample in a Cyrillic font, none red; the summary counts every cell;
    it fits a 1365x768 screen; Esc closes it (UISpecialFrames). UADD Sans measures as in the client
    (flow_testwin.lua clientSans: its box is its U+FFFD, widths snap to pixels), so — № ← → tie with the box.
  2 a char the font lacks is fixed through the core hook: ☠ in GameFontNormal drawn by UADD Sans and kept, " · "
    swapped; each U.CharFix.SYMBOLS lacked by our main file, drawn by UADD Sans, and a row of the window
  3 opened twice more: the same grid and count, nothing red
  4 in combat: not shown; shown once the fight ends (PLAYER_REGEN_ENABLED)
  5 /uadd all off with it open, /uadd test fonts, /uadd all on: shown, no error
  6 the samples leave no trace in UADD's health record (charfix, boxchars); after /reload (saved variables
    written and read back) /uadd test fonts works
  7 an error inside (the core hook throws): the window closes, UADD reports it; it opens again after
  8 no Lua errors, no boxes.lua hit
  9 a real fault is found: CharFix cut, ☠ in GameFontNormal red, «Проблем: K», K the red cells
--prove cuts each part (MUTANTS) and wants its step to fail, in its own process.
Alone: python3 tools/harness/flow_testwin.py [--prove]; run.py runs it (segment "testwin").
"""
import collections
import json
import os
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)

import session  # noqa: E402
from loader import Addon, Client, lua_str, read_text, txt  # noqa: E402

Check = collections.namedtuple("Check", "name ok detail")
CAP = 120

# name: (core file, old text, new text, the step that must fail)
MUTANTS = {
    # the cells skip the core's SetText hook: the window shows nothing of the real path
    "hook": ("TestSymbols.lua", "    U.Hooks.Watch(fs)\n", "", 2),
    # UADD Sans's cmap does not settle a tie with its box (its U+FFFD): — № ← → red, as in the game on 2026-12-11
    "owncmap": ("BoxChars.lua", "    if src.own and U.GlyphHas", "    if false and U.GlyphHas", 1),
    # a judge that passes everything
    "judge": ("TestSymbols.lua", "local function Judge(fs, row)\n", "local function Judge(fs, row)\n    do return true end\n", 9),
    # the summary does not count bad cells
    "summary": ("TestWindow.lua", "                    g.bad = g.bad + 1\n", "", 9),
    # no pcall around the build: an error leaves the window up
    "pcall": ("TestWindow.lua", "    local ok, err = pcall(Open, i)\n", "    local ok, err = true, Open(i)\n", 7),
    # no combat gate
    "combat": ("TestWindow.lua", "    if InCombat() then\n", "    if false then\n", 4),
    # the health record not put back
    "health": ("TestWindow.lua", "    Restore(snap)\n", "", 6),
    # Esc does not close it
    "esc": ("WinKit.lua", "        if not there then table.insert(sf, name) end\n", "", 1),
}


def game(cut=None, saved=None):
    c = Client([Addon("UADD", os.path.join(session.REPO, "UADD"), session.FLAVOR)], saved, "enUS")
    c.lua.execute(read_text(os.path.join(HERE, "flow_testwin.lua")))
    if cut:
        box = c.H.twcut
        box.file, box.old, box.new = (lua_str(x) for x in cut[:3])
        c.H.boxQuiet = True
    c.start()
    c.lua.execute("HARNESS.testwin.clientWidths() HARNESS.testwin.clientFiles()")
    assert c.lua.eval("HARNESS.testwin.clientSans()"), "no UADD Sans in the glyph table"
    c.lua.execute("HARNESS.pump(20, function() return false end, 0.05)")
    return c


def pump(c):
    c.lua.execute("HARNESS.pump(5, function() return false end, 0.05)")


def steps(c, cut=None):
    """Yields (step, name, ok, detail) in order."""
    M = c.H.testwin
    names = {1: "rows render, summary counts every cell, fits the screen, Esc closes it",
             2: "a char the font lacks is fixed through the core hook; SYMBOLS drawn by UADD Sans",
             3: "opened twice more: same grid and count",
             4: "combat: not shown; shown after the fight",
             5: "UADD off with it open, /uadd test fonts, on: shown, no error"}
    before = txt(M.healthKeys())
    for n in sorted(names):
        ok, detail = M[f"step{n}"]()
        pump(c)
        yield n, names[n], bool(ok), txt(detail)
    after = txt(M.healthKeys())
    saved = c.dump_saved()
    c2 = game(cut, saved)
    c2.slash("test fonts")
    shown = bool(c2.lua.eval("UADD.TestWindow.Frame() and UADD.TestWindow.Frame():IsShown()"))
    errs2 = [txt(m) for _, m, _ in c2.errors()]
    yield 6, "no trace in health; after /reload it works", before == after and shown and not errs2, \
        f"health before {before!r} after {after!r}; shown after reload {shown}; errors {errs2[:2]}"
    del c2
    chat0 = len(c.chat())
    ok, detail = M.step7()
    pump(c)
    said = any("помилка" in x and "testwin boom" in x for x in c.chat()[chat0:])
    yield 7, "an error inside: window closes, UADD reports it, opens again", bool(ok) and said, \
        f"{txt(detail)}; reported {said}"
    errs = [(txt(w), txt(m)) for w, m, _ in c.errors()]
    errs += [f"box: {txt(h.name)} {txt(h.path)}: {txt(h.sample)}" for h in c.lines(c.H.boxHits)]
    yield 8, "no Lua errors, no boxes.lua hit", not errs, errs[:4]
    ok, detail = M.step9()
    yield 9, "a real fault found: red cell, «Проблем: K»", bool(ok), txt(detail)


def reach(step, cut=None):
    """(the step passed, the cut was made, the failing steps up to it)."""
    c = game(cut)
    ok_step, bad = True, []
    for n, name, ok, detail in steps(c, cut):
        if not ok:
            bad.append(f"{n} {name}: {detail}")
        if n == step:
            ok_step = ok
            break
    return ok_step, bool(c.H.twcut.wasCut), bad


def capped(name, step):
    cmd = [sys.executable, os.path.abspath(__file__), "--reach", str(step), name]
    try:
        out = subprocess.run(cmd, capture_output=True, text=True, timeout=CAP).stdout
    except subprocess.TimeoutExpired:
        return None
    line = [x for x in out.splitlines() if x.startswith("REACH ")]
    return json.loads(line[-1][6:]) if line else (False, False, ["no result: " + out[-300:]])


def mutants(check):
    broke = 0
    for name, (f, old, new, step) in MUTANTS.items():
        src = read_text(os.path.join(session.REPO, "UADD", f))
        if src.count(old) != 1:
            check(f"mutant {name}: its part is in UADD/{f} once", False, f"found {src.count(old)} times")
            continue
        got = capped(name, step)
        if got is None:
            check(f"mutant {name}: UADD/{f} part cut, step {step} loops (over {CAP}s): caught", True)
            broke += 1
            continue
        ok, was, bad = got
        good = was and not ok
        broke += good
        check(f"mutant {name}: UADD/{f} part cut, step {step} fails", good, f"cut={was}; failing: {bad[:3]}")
    return broke


def run_checks(prove=False):
    """Every check of this file. Returns (checks, facts)."""
    checks, facts = [], {}

    def check(name, ok, detail=""):
        checks.append(Check("testwin: " + name, bool(ok), str(detail)))
    c = game()
    for n, name, ok, detail in steps(c):
        check(f"{n} {name}", ok, "" if ok else detail)
    del c
    if prove:
        facts["cuts"] = (mutants(check), len(MUTANTS))
    return checks, facts


if __name__ == "__main__":
    if sys.argv[1:2] == ["--reach"]:      # one mutant's game for capped()
        m = MUTANTS[sys.argv[3]]
        print("REACH " + json.dumps(reach(int(sys.argv[2]), m[:3]), default=str))
        sys.exit(0)
    cs, fs = run_checks("--prove" in sys.argv)
    for x in cs:
        print(("PASS  " if x.ok else "FAIL  ") + x.name + (f"  [{x.detail[:900]}]" if x.detail and not x.ok else ""))
    if "cuts" in fs:
        print(f"{fs['cuts'][0]}/{fs['cuts'][1]} cuts break their step")
    print(f"{sum(x.ok for x in cs)}/{len(cs)} passed")
    sys.exit(0 if all(x.ok for x in cs) else 1)
