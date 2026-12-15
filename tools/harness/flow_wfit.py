"""UADD_WoWFitness on a stand-in for WoW Fitness (tools/harness/wfit: made-up English), steps in flow_wfit.lua.
new_module: UADD_WoWFitness short=wfit licence=none key=wfit target=WoWFitness

Steps (run order ORDER; 8 is last): 1 the set-once texts (window made lazily, English first) are ours by the walk alone,
in a Cyrillic font, also after SetFontObject  2 the hold key gives the English in our font, ours on release  3 off:
English, the exact old font, redraw and print English; on: ours  4 a page built later  5 prints with the prefix, bare
help lines  6 tooltips (from its files only), minimap tooltip  7 combat  9 quick panel and its glued line  10 alert
(3 huge lines)  11 glued line shapes, a player's custom name  12 player text: custom name equal to a word of ours (its
row and a plain label), a line asked again once its custom name is added, edit box, saved preset name  13 the popup  14 the menu (compositor)  15 off/on x40, odd values, no Lua error  8 5 errors turn
the module off. Then box cases per risk, up to 5 real texts of the installed addon (read at run time, never written
down) and its half-translation check (halves_wfit.py). Boxes: boxes.py watches every step.
mutants(check) cuts one fix out of the module in memory and wants its step to fail; they run with --prove.
"""
import gc
import os
import sys

import boxes
import halves_mods
import session
from loader import Addon, Client, lua_str, read_text, txt

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from flow import Check  # noqa: E402

HERE = os.path.dirname(os.path.abspath(__file__))
MODULE, TARGET = "UADD_WoWFitness", "WoWFitness"
STAND_IN = Addon(TARGET, os.path.join(HERE, "wfit", TARGET), session.FLAVOR)
LAST = 15
# Run order: step 8 (5 planted errors turn the module off) is last, as it ends the module's life.
ORDER = [1, 2, 3, 4, 5, 6, 7, 9, 10, 11, 12, 13, 14, 15, 8]

CUT_LUA = r"""
local H, cut = HARNESS, { wasCut = false }
H.wfitcut = cut
local runFile = H.runFile
function H.runFile(addon, path, code)
    if addon == "UADD_WoWFitness" and cut.file and path:sub(-#cut.file) == cut.file then
        local a, b = code:find(cut.old, 1, true)
        if a then code, cut.wasCut = code:sub(1, a - 1) .. cut.new .. code:sub(b + 1), true end
    end
    return runFile(addon, path, code)
end
"""

# name: (file, old text, new text, the step that must fail)
MUTANTS = {
    "font": ("Screen.lua", "font = true,", "font = false,", 1),
    "remove": ("Module.lua", "    U.SafeCall(Screen.Remove)\n", "", 3),
    "prints": ("Chat.lua", "    U.SafeCall(prints.Start)\n", "", 5),
    "from": ("Chat.lua", "from = FROM,", "", 6),
    "roots": ("Screen.lua", '"WoWFitnessQuickPanel", "WoWFitnessAlertAnchor" }', "}", 9),
    "hints": ("Screen.lua", "hints = true,", "hints = false,", 1),
    "help": ("Chat.lua", "    return Help(s)\n", "    return nil\n", 5),
    "usage": ("Words.lua", "P.Exact(s) or Duration(s) or Usage(s)", "P.Exact(s) or Duration(s)", 5),
    "splitter": ("Words.lua", "            uk = Gl.Exercises(s)\n", "            uk = nil\n", 9),
    "playerlabel": ("Screen.lua", "if where then return PlayerLabel(en, where) end", "", 12),
    "custom": ("Words.lua", "    if Custom(s) then return nil end", "", 12),
    "custcache": ("Words.lua", "        cache, ncache = {}, 0\n        if P and P.Forget", "        if P and P.Forget", 12),
    "changed": ("Screen.lua", "ns.Words.Changed = function() W.Forget() end", "", 12),
    "popups": ("Chat.lua", "    WOWFITNESS_RESET = true,", "   ", 13),
    "menu": ("Module.lua", "    U.SafeCall(Mn.Install)\n", "", 14),
    # our Cyrillic font on the box cases' labels: without it the case texts draw in a file with no Cyrillic.
    # Step BOX: box_cases and the game-wide "no boxes on screen" (boxes.segment) must both fail (lesson 96).
    "boxfont": ("Screen.lua", "font = true,", "font = false,", "box"),
}
BOX = "box"


def module_there():
    return os.path.isfile(os.path.join(session.REPO, MODULE, MODULE + ".toc"))


def _addon(name):
    return Addon(name, os.path.join(session.REPO, name), session.FLAVOR)


def game(saved=None, cut=None):
    """The stand-in, UADD and the module, started; saved: its saved data as Lua. Returns (c, M, cut box)."""
    c = Client([STAND_IN, _addon("UADD"), _addon(MODULE)], {TARGET: saved} if saved else None, "enUS")
    c.lua.execute(CUT_LUA)
    box = c.H.wfitcut
    if cut:
        box.file, box.old, box.new = (lua_str(x) for x in cut[:3])
    for name in ("flow_wfit.lua", "flow_wfit_more.lua"):              # one file split for the size budget
        c.lua.execute(read_text(os.path.join(HERE, name)))
    for name in ("menu_compositor.lua", "flow_rts_menu.lua"):    # the game's menu (its Pause, preset and Share menus)
        c.lua.execute(read_text(os.path.join(HERE, name)))
    c.start()
    c.H.pump(20)
    return c, c.H.wfit, box


def shown():
    """For the chaos recipe: the game with the made-up Ukrainian shown in its windows."""
    c, M, _ = game()
    M.inject()
    M.late()
    M.wait(0.5)
    return c


def results(M, n):
    return [(txt(r[1]), r[2], txt(r[3]) if r[3] is not None else "") for r in M.R[n]().values()]


def box_cases(check, M):
    """Texts with marks the fonts may lack and one 250-character text, through the stand-in's place of each risk of
    scan_addon --kind boxes (M.boxcase): whole, and in a Cyrillic font; the menu cases go through the module's Menu.lua."""
    bad, n = [], 0
    for case in M.BOX_CASES.values():
        for text in list(M.BOX_MARKS.values()) + [case.text]:
            n += 1
            got, ours = M.boxcase(case.risk, text)
            if txt(got) != txt(text) or not ours:
                bad.append(f"{case.risk} {txt(case.at)}:{txt(text)[:12]}")
    check("box cases: marks and a long text through each risk's place are whole and in a Cyrillic font",
          not bad, f"{n} cases; wrong: {bad[:4]}")


def real_keys(check, M):
    name = "real texts of the addon show our data"
    try:
        import wfit_source as S
        rows, why = S.source(S.addon_dir())
    except Exception as e:  # noqa: BLE001
        return check(name, None, f"SKIP: addon not readable ({type(e).__name__})")
    n, bad = 0, []
    for row in rows:
        en = row[1]
        if any(ch in en for ch in "%|\n") or not en.strip():
            continue
        shown_, want = M.real(lua_str(en))
        if not want:
            continue
        n += 1
        if txt(shown_) != txt(want):
            bad.append(row[0])
        if n >= 5:
            break
    M.real(None)
    if not n:
        return check(name, None, f"SKIP: no plain real text ({why})")
    check(name, not bad, f"{n} real texts; wrong: {bad}")


def steps(check):
    c, M, _ = game()
    for n in ORDER:
        try:
            res = results(M, n)
        except Exception as e:  # noqa: BLE001
            check(f"{n} the step ran", False, str(e)[:300])
            continue
        for name, ok, detail in res:
            check(f"{n} {name}", ok, detail)
    del c
    c, M, _ = game()
    real_keys(check, M)
    box_cases(check, M)
    import wfit_source as S
    halves_mods.wfit(check, c if (S.addon_dir() / S.TOC).is_file() else None)


def _boxes(M):
    """Step BOX: box_cases, then the game-wide box check on what this game drew (boxes.segment); their failing names."""
    out = []
    box_cases(lambda name, ok, detail="": out.append((name, ok)), M)
    boxes.segment("wfit " + BOX, lambda name, ok, detail="": out.append((name, ok)))
    return [name for name, ok in out if ok is False]


def reach(step, cut=None):
    """Steps 1..step (or step BOX) on a fresh game; returns (all passed, cut applied, failing names). The game-wide box
    hits it makes stay its own: the run's segment gets back what it had before (lesson 45, as H.boxQuiet)."""
    before = boxes.take()
    c, M, box = game(None, cut)
    bad = []
    try:
        if step == BOX:
            boxes.take()                                  # only what the box cases draw
            bad += _boxes(M)
        for n in ([] if step == BOX else [x for x in ORDER if x <= step and x != 8 or x == step]):
            bad += [f"{n} {name}" for name, ok, _ in results(M, n) if ok is False]
    except Exception as e:  # noqa: BLE001
        bad.append(str(e)[:120])
    was = bool(box.wasCut)
    del c
    gc.collect()
    boxes.take()
    boxes.STATE.update(boxes.merge([before]))
    return not bad, was, bad


def mutants(check):
    base = {}
    for name, (f, old, new, step) in MUTANTS.items():
        n = read_text(os.path.join(session.REPO, MODULE, f)).count(old)
        if n != 1:
            check(f"mutant {name}: its fix is in {f} once", False, f"found {n} times")
            continue
        if step not in base:
            base[step] = reach(step)
        if not base[step][0]:
            check(f"mutant {name}: the base passes to step {step}", False, base[step][2][:3])
            continue
        ok, was, bad = reach(step, (f, old, new))
        caught = not ok
        if step == BOX:      # both: the flow's own box cases and the game-wide check
            caught = any(b.startswith("box cases") for b in bad) and any("no boxes on screen" in b for b in bad)
        check(f"mutant {name}: {f} fix cut, step {step} fails", was and caught, f"cut={was}; failing: {bad[:3]}")


def run_checks(prove=False):
    """Every check of this file. Returns (checks, facts)."""
    checks = []

    def check(name, ok, detail=""):
        skip = ok is None
        checks.append(Check("wfit: " + name, True if skip else bool(ok),
                            ("SKIP: " if skip and not str(detail).startswith("SKIP") else "") + str(detail)))
    if not module_there():
        check("module", None, f"SKIP: {MODULE} folder missing")
        halves_mods.wfit(check, None, "skipped: " + MODULE + " folder missing")
        return checks, {"module": False}
    steps(check)
    if prove:
        mutants(check)
    return checks, {"module": True}


if __name__ == "__main__":       # alone: python3 tools/harness/flow_wfit.py [--prove]
    cs, fs = run_checks("--prove" in sys.argv)
    # run.py turns the box hits into "no boxes on screen" per segment (pool.py); alone, this file does it (mutants' hits
    # are kept out by reach)
    cs += boxes.segment("wfit", lambda name, ok, detail="": Check("wfit: " + name, bool(ok), str(detail)))
    for x in cs:
        tag = "SKIP  " if x.detail.startswith("SKIP") else ("PASS  " if x.ok else "FAIL  ")
        print(tag + x.name + (f"  [{x.detail[:300]}]" if x.detail and tag != "PASS  " else ""))
    print(fs)
    print(f"{sum(x.ok for x in cs)}/{len(cs)} ok")
    sys.exit(0 if all(x.ok for x in cs) else 1)
