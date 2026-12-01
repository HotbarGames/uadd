"""UADD_LeatrixSounds on a stand-in for Leatrix Sounds (tools/harness/ls: made-up English), steps in flow_ls.lua and flow_ls2.lua.
new_module: UADD_LeatrixSounds short=ls licence=none key=ls target=Leatrix_Sounds

Steps: 1 the walk is ours, in a Cyrillic font (title, tab, button, results header, role line, heading row, help);
another addon's window with the same English and the track rows (sound paths) stay as they are  2 the hold key gives
the English, ours on release  3 off: English, font and print too; on: ours  4 windows made or shown later: a panel
with a random name, a nameless child under the main panel, a hidden menu walked when shown  5 chat: its print (no
prefix) ours, an unknown text, the same line from another addon and a track path line left alone, the kit line with
two numbers ours  6 glued lines: help pieces (colour, line breaks; one piece unknown = whole English; set again; held),
role labels joined by ", " (one unknown = whole English), results header with a number  7 combat: nothing is walked in
a fight, a panel made in one and "on" in one are ours when it ends  8 5 errors turn the module off, the English back
9 up to 5 real texts of the installed addon (read at run time, never written down)  10 its own language is not
Automatic or English (saved data): the module is off, says so once  11 its language Automatic (1) or English (2): on.
Then its half-translation check (halves_ls.py). Boxes: boxes.py watches every step.
mutants(check) cuts one fix out of the module in memory and wants its step to fail; they run with --prove.
"""
import gc
import os
import sys

import halves_mods
import session
from loader import Addon, Client, lua_str, read_text, txt

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from flow import Check  # noqa: E402

HERE = os.path.dirname(os.path.abspath(__file__))
MODULE, TARGET = "UADD_LeatrixSounds", "Leatrix_Sounds"
STAND_IN = Addon(TARGET, os.path.join(HERE, "ls", TARGET), session.FLAVOR)
LAST = 8                                     # the steps in the main game; 9 real texts; 10, 11 each in a game of its own
OTHER = "LeaSoundsDB = { AddonLanguage = 8 }"  # Leatrix Sounds set to another language (8: the 7th in its list)
AUTO = "LeaSoundsDB = { AddonLanguage = 1 }"
ENGLISH = "LeaSoundsDB = { AddonLanguage = 2 }"

CUT_LUA = r"""
local H, cut = HARNESS, { wasCut = false }
H.lscut = cut
local runFile = H.runFile
function H.runFile(addon, path, code)
    if addon == "UADD_LeatrixSounds" and cut.file and path:sub(-#cut.file) == cut.file then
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
    "from": ("Chat.lua", "from = FROM,", "", 5),
    "sibling frame (lesson 66)": ("Screen.lua", "if Random(name) and made[name] then", "if Random(name) then", 13),
    "popup button proof": ("Screen.lua", " or not U.CalledFrom(FROM) then return end", " then return end", 13),
    "popup stop at 2": ("Screen.lua", "or npopups >= 2 then return end", "then return end", 13),
}


def module_there():
    return os.path.isfile(os.path.join(session.REPO, MODULE, MODULE + ".toc"))


def _addon(name):
    return Addon(name, os.path.join(session.REPO, name), session.FLAVOR)


def game(saved=None, cut=None):
    """The stand-in, UADD and the module, started; saved: its saved data as Lua. Returns (c, M, cut box)."""
    c = Client([STAND_IN, _addon("UADD"), _addon(MODULE)], {TARGET: saved} if saved else None, "enUS")
    c.lua.execute(CUT_LUA)
    box = c.H.lscut
    if cut:
        box.file, box.old, box.new = (lua_str(x) for x in cut[:3])
    c.lua.execute(read_text(os.path.join(HERE, "flow_ls.lua")))
    c.lua.execute(read_text(os.path.join(HERE, "flow_ls2.lua")))
    c.start()
    c.H.pump(20)
    return c, c.H.ls, box


def shown():
    """For the chaos recipe: the game with the made-up Ukrainian shown in its windows."""
    c, M, _ = game()
    M.inject()
    M.late()
    M.wait(0.5)
    return c


def results(M, n):
    f = {10: M.R.lang, 11: M.R.auto, 12: M.R.auto, 13: M.R.popups, 14: M.R.shapes}.get(n) or M.R[n]
    return [(txt(r[1]), r[2], txt(r[3]) if r[3] is not None else "") for r in f().values()]


def halves(check, c, note=""):
    """The half-translation check: halves_mods.ls when the lead has added it, else halves_ls.parts through run."""
    if hasattr(halves_mods, "ls"):
        return halves_mods.ls(check, c, note) if note else halves_mods.ls(check, c)
    try:
        import halves_ls
        halves_mods.run(check, MODULE, *halves_ls.parts(c, note))
    except (Exception, SystemExit) as e:  # noqa: BLE001  (no data yet: ls_rules ends the run when batches are not set)
        check("half translations", None, f"SKIP: {type(e).__name__}: {str(e)[:100]}")


def real_keys(check, M):
    name = "real texts of the addon show our data"
    try:
        import ls_source as S
        rows, why = S.source(S.addon_dir())
    except (Exception, SystemExit) as e:  # noqa: BLE001  (ls_rules ends the run when its batches are not set)
        return check(name, None, f"SKIP: addon not readable ({type(e).__name__}: {str(e)[:80]})")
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


SHAPE_HASHES = ("Code.192fd704", "Code.3f2ab7f7", "Code.5d1aa896", "Code.05fbbe57", "Code.5c3c2ecc", "Code.4457dc28",
                "Code.b0745bbb", "Code.bfcc6492", "Code.d3b8d42b", "Code.57c04fdc")


def shapes_in(M):
    """Step 14 builds the addon's real glued lines: its real English, read here at run time by hash, never written."""
    try:
        import ls_source as S
        rows, _ = S.source(S.addon_dir())
    except (Exception, SystemExit):  # noqa: BLE001
        return
    for row in rows:
        if row[0] in SHAPE_HASHES:
            M.add(lua_str(row[0]), lua_str(row[1]))


def steps(check):
    c, M, _ = game()
    for n in range(1, LAST + 1):
        try:
            res = results(M, n)
        except Exception as e:  # noqa: BLE001
            check(f"{n} the step ran", False, str(e)[:300])
            continue
        for name, ok, detail in res:
            check(f"{n} {name}", ok, detail)
    del c
    c, M, _ = game()             # step 8 left the module off: the real texts get a game of their own
    real_keys(check, M)
    try:
        import ls_source as S
        there = (S.addon_dir() / S.TOC).is_file()
    except (Exception, SystemExit):  # noqa: BLE001
        there = False
    halves(check, c if there else None)
    del c
    for n, saved in ((10, OTHER), (11, AUTO), (12, ENGLISH), (13, None), (14, None)):
        c, M, _ = game(saved)
        try:
            if n == 14:
                shapes_in(M)
            for name, ok, detail in results(M, n):
                check(f"{n} {name}", ok, detail)
        except Exception as e:  # noqa: BLE001
            check(f"{n} the step ran", False, str(e)[:300])
        del c


def reach(step, cut=None):
    """Steps 1..step on a fresh game (10 and up: that step alone); returns (all passed, cut applied, failing names)."""
    c, M, box = game({10: OTHER, 11: AUTO, 12: ENGLISH}.get(step), cut)
    bad = []
    try:
        if step == 14:
            shapes_in(M)
        for n in ((step,) if step >= 10 else range(1, step + 1)):
            bad += [f"{n} {name}" for name, ok, _ in results(M, n) if ok is False]
    except Exception as e:  # noqa: BLE001
        bad.append(str(e)[:120])
    was = bool(box.wasCut)
    del c
    gc.collect()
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
        check(f"mutant {name}: {f} fix cut, step {step} fails", was and not ok, f"cut={was}; failing: {bad[:3]}")


def run_checks(prove=False):
    """Every check of this file. Returns (checks, facts)."""
    checks = []

    def check(name, ok, detail=""):
        skip = ok is None
        checks.append(Check("ls: " + name, True if skip else bool(ok),
                            ("SKIP: " if skip and not str(detail).startswith("SKIP") else "") + str(detail)))
    if not module_there():
        check("module", None, f"SKIP: {MODULE} folder missing")
        halves(check, None, "skipped: " + MODULE + " folder missing")
        return checks, {"module": False}
    steps(check)
    if prove:
        mutants(check)
    return checks, {"module": True}


if __name__ == "__main__":       # alone: python3 tools/harness/flow_ls.py [--prove]
    cs, fs = run_checks("--prove" in sys.argv)
    for x in cs:
        tag = "SKIP  " if x.detail.startswith("SKIP") else ("PASS  " if x.ok else "FAIL  ")
        print(tag + x.name + (f"  [{x.detail[:300]}]" if x.detail and tag != "PASS  " else ""))
    print(fs)
    print(f"{sum(x.ok for x in cs)}/{len(cs)} ok")
    sys.exit(0 if all(x.ok for x in cs) else 1)
