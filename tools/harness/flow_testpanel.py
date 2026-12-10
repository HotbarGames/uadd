"""/uadd test's window (UADD/TestPanel.lua, UADD/WinKit.lua; owner, 2026-12-10), core only.

The tester's one window: recording on or off, a fresh start, the two automatic checks, and «Готово — зберегти»
(ReloadUI writes the data Claude reads after «перевірив»). In the offline client (flow_testwin.py's game):
  1 /uadd test: the panel, not the glyph window; every label as written, in a Cyrillic font, no number; Esc closes
    it, it moves, it fits the screen; the save button is the biggest, at the bottom
  2 the toggle turns the missed recorder on and off, the state line and colour and the label follow; so does
    /uadd missed on|off typed with it open
  3 «Почати заново» asks in the window («Точно очистити?»), the ask ends after 5 s and on Esc, only a second press
    in time clears the records
  4 «Символи у шрифтах» opens the glyph window; «Самоперевірка вікон» runs the selftest
  5 «Готово — зберегти» calls ReloadUI
  6 hidden aliases: /uadd test fonts, /uadd missed on|clear|off, /uadd selftest; /uadd perf and /uadd cpu print
    with no error; the /uadd list names /uadd test and none of the old testing commands
  7 chaos (lesson 21): odd arguments, 100 opens and toggles, combat, UADD off, our code throwing, no ReloadUI:
    UADD reports, the game's handler sees nothing, the window opens again
  8 after /reload (saved variables written and read back) the recording is still on and the panel says so
  9 no Lua errors, no boxes.lua hit
--prove cuts each part (MUTANTS) and wants its step to fail, in its own process.
Alone: python3 tools/harness/flow_testpanel.py [--prove]; run.py runs it (segment "testpanel").
"""
import collections
import json
import os
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)

import flow_testwin  # noqa: E402
import session  # noqa: E402
from loader import read_text, txt  # noqa: E402

Check = collections.namedtuple("Check", "name ok detail")
CAP = 120
OLD = ("/uadd missed", "/uadd selftest", "/uadd perf", "/uadd cpu")

# name: (core file, old text, new text, the step that must fail)
MUTANTS = {
    # the toggle does not switch the recorder
    "toggle": ("TestPanel.lua", '    U.MissedCommand(P.Recording() and "off" or "on")\n', "", 2),
    # the state line always says off
    "state": ("TestPanel.lua", "    Say(win.state, on and L.on or L.off)\n", "    Say(win.state, L.off)\n", 2),
    # /uadd missed typed with the window open: the window does not follow
    "sync": ("Core.lua", "        if U.TestPanel then U.SafeCall(U.TestPanel.Sync) end", "        do end", 2),
    # no confirm: the first press clears
    "confirm": ("TestPanel.lua", "    if sure and Now() <= sure then\n", "    if true then\n", 3),
    # the ask never ends by itself
    "expire": ("TestPanel.lua", "        pcall(C_Timer.After, SURE_S, function() if token == mine and sure then pcall(Unsure) end end)\n", "", 3),
    # the fonts button does nothing
    "fonts": ("TestPanel.lua", "local function Fonts() if U.TestCommand then U.TestCommand() end end\n", "local function Fonts() end\n", 4),
    # the selftest button does nothing
    "selftest": ("TestPanel.lua", 'local function SelfTest() if U.SelfTestCommand then U.SelfTestCommand("") end end\n',
                 "local function SelfTest() end\n", 4),
    # the save button does not reload
    "reload": ("TestPanel.lua", "    reload()                                       -- writes UADD_DB: the recorded data for Claude\n", "", 5),
    # /uadd test fonts opens the panel
    "alias": ("Core.lua", '(rest or ""):lower() == "fonts"', "false", 6),
    # the help lists an old testing command again
    "help": ("Core.lua", "local function TestLine() U.Print(",
             'local function TestLine() U.Print("  /uadd missed — on|off|clear") U.Print(', 6),
    # our words in the game font object, no Cyrillic font put on
    "cyr": ("WinKit.lua", '    if not U.CyrFix(fs, kept) then error("no Cyrillic font for the window", 0) end\n', "", 1),
    # a click's error reaches the game's handler
    "clickpcall": ("WinKit.lua", "function() local ok, err = pcall(fn) if not ok then fail(err) end end", "function() fn() end", 7),
}


def game(cut=None, saved=None):
    c = flow_testwin.game(cut, saved)
    c.lua.execute(read_text(os.path.join(HERE, "flow_testpanel.lua")))
    return c


def steps(c, cut=None):
    """Yields (step, name, ok, detail) in order."""
    M = c.H.testpanel
    names = {1: "/uadd test: the panel, its labels in a Cyrillic font, no number, Esc, save button biggest",
             2: "the toggle and /uadd missed switch the recorder; state line and label follow",
             3: "«Почати заново» asks first; the ask ends after 5 s and on Esc; two presses clear",
             4: "«Символи у шрифтах» opens the glyph window; «Самоперевірка вікон» runs the selftest",
             5: "«Готово — зберегти» calls ReloadUI"}
    for n in sorted(names):
        ok, detail = M.run(n)
        flow_testwin.pump(c)
        yield n, names[n], bool(ok), txt(detail)
    errs0 = len(c.errors())
    ok, detail = M.run(6)
    bad = [txt(detail)] if not ok else []
    for cmd in ("perf", "cpu"):
        before = len(c.chat())
        c.slash(cmd)
        if len(c.chat()) == before:
            bad.append(f"/uadd {cmd} printed nothing")
    before = len(c.chat())
    c.slash("")
    help_ = c.chat()[before:]
    if not any("/uadd test" in x for x in help_):
        bad.append("the list lacks /uadd test")
    bad += [f"the list names {x.strip()[:60]}" for x in help_ if any(o in x for o in OLD)]
    bad += [txt(m) for _, m, _ in c.errors()[errs0:]]
    yield 6, "hidden aliases work; the /uadd list names only /uadd test for testing", not bad, "; ".join(bad[:4])
    errs0 = len(c.errors())
    ok, detail = M.run(7)
    flow_testwin.pump(c)
    leaked = [txt(m) for _, m, _ in c.errors()[errs0:]]
    yield 7, "chaos: odd input, 100x, combat, off, throws: reported, never the game's handler", \
        bool(ok) and not leaked, f"{txt(detail)}; to the handler: {leaked[:2]}"
    on = bool(M.recordOn())
    saved = c.dump_saved()
    c2 = game(cut, saved)
    ok, detail = c2.H.testpanel.afterReload()
    errs2 = [txt(m) for _, m, _ in c2.errors()]
    yield 8, "after /reload the recording is on and the panel says so", on and bool(ok) and not errs2, \
        f"{txt(detail)}; errors {errs2[:2]}"
    del c2
    errs = [(txt(w), txt(m)) for w, m, _ in c.errors()]
    errs += [f"box: {txt(h.name)} {txt(h.path)}: {txt(h.sample)}" for h in c.lines(c.H.boxHits)]
    yield 9, "no Lua errors, no boxes.lua hit", not errs, errs[:4]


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
    from concurrent.futures import ThreadPoolExecutor
    todo = []
    for name, (f, old, new, step) in MUTANTS.items():
        src = read_text(os.path.join(session.REPO, "UADD", f))
        if src.count(old) != 1:
            check(f"mutant {name}: its part is in UADD/{f} once", False, f"found {src.count(old)} times")
        else:
            todo.append((name, f, step))
    broke = 0
    with ThreadPoolExecutor(max_workers=6) as ex:
        for (name, f, step), got in zip(todo, ex.map(lambda t: capped(t[0], t[2]), todo)):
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
        checks.append(Check("testpanel: " + name, bool(ok), str(detail)))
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
