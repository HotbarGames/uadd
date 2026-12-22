"""UADD_Syndicator on a stand-in for Syndicator (tools/harness/syn: made-up English), steps in flow_syn.lua.
new_module: UADD_Syndicator short=syn licence=arr key=syn target=Syndicator

The stand-in (tools/harness/syn/Syndicator/Stand.lua) is shaped as the addon draws: a FROZEN locale table (the module
never writes it), item-tooltip lines from a TooltipDataProcessor post-call ("<word>: <number>" joined by ", ", names free),
a nameless options canvas in the Settings window, /syns prints, a search builder made late and its context menu.
Steps: 1 the options page and the tooltip lines are ours, names kept, Cyrillic fonts  2 the hold key gives the English,
ours on release  3 off: English, font, print and tooltip too; on: ours  4 the builder window made later  5 a print with its
prefix and /syns results  6 other code's tooltip lines stay English, a hover tip, a currency tip  7 combat  8 a tooltip filled
again (lesson 53): no look-ups, no cache growth  9 odd counts and names, an unknown entry: whole English or whole ours
10 the builder menu (a locked row): headings ours, search word English, held, off  11 the frozen table untouched, search
words English  12 5 errors turn the module off, the English back. Then up to 5 real texts of the installed addon (read at
run time, never written down) and its half-translation check (halves_syn.py). Boxes: boxes.py watches every step.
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
MODULE, TARGET = "UADD_Syndicator", "Syndicator"
STAND_IN = Addon(TARGET, os.path.join(HERE, "syn", TARGET), session.FLAVOR)
LAST = 12

CUT_LUA = r"""
local H, cut = HARNESS, { wasCut = false }
H.syncut = cut
local runFile = H.runFile
function H.runFile(addon, path, code)
    if addon == "UADD_Syndicator" and cut.file and path:sub(-#cut.file) == cut.file then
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
    "late": ("Screen.lua", "prefix = HOST,", 'prefix = "NoSuchPrefix",', 4),
    "menu": ("Module.lua", "    U.SafeCall(Menu.Install)\n", "", 10),
    "prints": ("Chat.lua", "    U.SafeCall(prints.Start)\n", "", 5),
    "from": ("Chat.lua", "from = FROM,", "", 1),
    "combat": ("Module.lua", "        if ns.On() then U.SafeCall(Screen.Install) end\n", "", 7),
    # lesson 53: U.TipLines keeps its answers by text (memo = the words table)
    "memo": ("Chat.lua", "memo = W,", "", 8),
    # lesson 12: a menu is tried only when its owner is under the builder's host
    "owner": ("Menu.lua", "\n        or not Owned(owner) then", " then", 10),
    # the owner's check of 2026-12-21: a builder group's operator glued to its bracket
    "bracket": ("Words.lua", '            if uk then return uk .. "( " end\n', "", 11)}


def module_there():
    return os.path.isfile(os.path.join(session.REPO, MODULE, MODULE + ".toc"))


def _addon(name):
    return Addon(name, os.path.join(session.REPO, name), session.FLAVOR)


def game(saved=None, cut=None, both=False):
    """The stand-in, UADD and the module, started; saved: its saved data as Lua. both: Baganator's stand-in and module too
    (step 13). Returns (c, M, cut box)."""
    addons = [STAND_IN, _addon("UADD"), _addon(MODULE)]
    if both:
        import flow_bgt
        addons = [flow_bgt.STAND_IN] + addons + [_addon(flow_bgt.MODULE)]
    c = Client(addons, {TARGET: saved} if saved else None, "enUS")
    if cut:
        c.H.boxQuiet = True        # a mutant's boxes are wanted (its step fails), not a finding (lesson 45)
    c.lua.execute(CUT_LUA)
    box = c.H.syncut
    if cut:
        box.file, box.old, box.new = (lua_str(x) for x in cut[:3])
    c.lua.execute(read_text(os.path.join(HERE, "menu_compositor.lua")))      # the game's menu, rows lent out locked (lesson 38)
    for f in (("flow_bgt.lua", "flow_bgt_steps.lua") if both else ()) + ("flow_syn.lua", "flow_syn_steps.lua"):
        c.lua.execute(read_text(os.path.join(HERE, f)))      # (Baganator's helpers first), then ours: helpers and steps 1-4, 5-13
    c.start()
    c.H.pump(20)
    return c, c.H.syn, box


def shown():
    """For the chaos recipe: the game with the made-up Ukrainian shown in its windows."""
    c, M, _ = game()
    M.inject()
    M.late()
    c.lua.execute("SyndicatorStandIn.ItemTip() SyndicatorStandIn.OpenMenu()")
    M.wait(0.5)
    return c


def results(M, n):
    return [(txt(r[1]), r[2], txt(r[3]) if r[3] is not None else "") for r in M.R[n]().values()]


def real_keys(check, M):
    name = "real texts of the addon show our data"
    try:
        import syn_source as S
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
    for n in range(1, LAST + 1):
        try:
            res = results(M, n)
        except Exception as e:  # noqa: BLE001
            check(f"{n} the step ran", False, str(e)[:300])
            continue
        for name, ok, detail in res:
            check(f"{n} {name}", ok, detail)
    del c
    gc.collect()
    c, M, _ = game(both=True)
    try:
        for name, ok, detail in results(M, 13):
            check(f"13 {name}", ok, detail)
    except Exception as e:  # noqa: BLE001
        check("13 the step ran", False, str(e)[:300])
    del c
    gc.collect()
    c, M, _ = game()
    real_keys(check, M)
    import syn_source as S
    halves_mods.syn(check, c if (S.addon_dir() / S.TOC).is_file() else None)


def reach(step, cut=None):
    """Steps 1..step on a fresh game; returns (all passed, cut applied, failing names)."""
    c, M, box = game(None, cut)
    bad = []
    try:
        for n in range(1, step + 1):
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
        checks.append(Check("syn: " + name, True if skip else bool(ok),
                            ("SKIP: " if skip and not str(detail).startswith("SKIP") else "") + str(detail)))
    if not module_there():
        check("module", None, f"SKIP: {MODULE} folder missing")
        halves_mods.syn(check, None, "skipped: " + MODULE + " folder missing")
        return checks, {"module": False}
    steps(check)
    if prove:
        mutants(check)
    return checks, {"module": True}


if __name__ == "__main__":       # alone: python3 tools/harness/flow_syn.py [--prove]
    cs, fs = run_checks("--prove" in sys.argv)
    # run.py turns the box hits into "no boxes on screen" per segment (pool.py); alone, this file does it (lesson 96)
    cs += boxes.segment("syn", lambda name, ok, detail="": Check("syn: " + name, bool(ok), str(detail)))
    for x in cs:
        tag = "SKIP  " if x.detail.startswith("SKIP") else ("PASS  " if x.ok else "FAIL  ")
        print(tag + x.name + (f"  [{x.detail[:300]}]" if x.detail and tag != "PASS  " else ""))
    print(fs)
    print(f"{sum(x.ok for x in cs)}/{len(cs)} ok")
    sys.exit(0 if all(x.ok for x in cs) else 1)
