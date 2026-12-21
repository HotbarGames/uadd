"""/uadd audit with the real Road to Sixty recipe (UADD_RoadToSixty/SelfTest.lua) on the Road to Sixty stand-in
(tools/harness/rts, started by flow_rts.game with the module); steps in flow_selftest_rts.lua, in order, one game:

  1  the window closed: /uadd audit rts opens it by "/rts map", visits the panel's 3 tabs and the gear, stats and social
     modes by their own tabs, lists options and the compare window as not opened, lists the planted English (panel tab
     2) and flags the planted cut Ukrainian (social), clicks neither trap (a mode Button that is no tab, a reset
     Button on the panel), and puts back the hidden window, map mode and the panel's 1st tab.
  2  the window open in gear mode on the panel's 3rd tab: all three as they were after.
  3  an error mid-run: all put back all the same.
  4  a protected tab is never clicked; in a fight nothing opens.

python3 tools/harness/flow_selftest_rts.py           the checks
python3 tools/harness/flow_selftest_rts.py --prove   each fix cut in memory (MUTANTS): its step must FAIL
"""
import gc
import os
import sys

import session
from loader import lua_str, read_text, txt

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from flow import Check  # noqa: E402

HERE = os.path.dirname(os.path.abspath(__file__))
MODULE = "UADD_RoadToSixty"
LAST = 4

CUT_LUA = r"""
local H, cut = HARNESS, { wasCut = false }
H.rtsauditcut = cut
local runFile = H.runFile
function H.runFile(addon, path, code)
    if cut.file and addon == "UADD_RoadToSixty" and path:sub(-#cut.file) == cut.file then
        local a, b = code:find(cut.old, 1, true)
        if a then code, cut.wasCut = code:sub(1, a - 1) .. cut.new .. code:sub(b + 1), true end
    end
    return runFile(addon, path, code)
end
"""

# name: (file, its fix, the fix cut, the step that must fail)
MUTANTS = {
    # no restore of socialSeen: the social screen's OnHide write stays in the player's saved data
    "no seen back": ("SelfTest.lua", "pcall(PutSeen, state)", "", 1),
    # no restore: the window left shown, the mode left on social, the panel tab left on the 3rd
    "no hide": ("SelfTest.lua", "if not state.shown and Shown(f) then pcall(f.Hide, f) end", "", 1),
    "no mode back": ("SelfTest.lua",
                     "if state.mode and modes[state.mode] and ActiveMode() ~= state.mode then Click(modes[state.mode]) end",
                     "", 3),
    "no tab back": ("SelfTest.lua",
                    "if state.tab and tabs[state.tab] and ActivePanel() ~= state.tab then Click(tabs[state.tab]) end",
                    "", 3),
    # a click outside the allow-list: a Button with only a mode field taken for the gear tab
    "allow-list": ("SelfTest.lua", 'and type(b.text) == "table"\n            and type(b.bg) == "table"', "", 1),
    # the recipe skips a page: the panel's later tabs; the modes after gear
    "skip panel tab": ("SelfTest.lua", "for i = 1, #PanelTabs() do", "for i = 1, math.min(1, #PanelTabs()) do", 1),
    "skip mode": ("SelfTest.lua", 'if key ~= "map" and modes[key] then', 'if key == "gear" and modes[key] then', 1),
    # a protected tab clicked
    "protected": ("SelfTest.lua", "if Fight() or not Free(b) then return false end", "if Fight() then return false end", 4),
}


def module_there():
    return os.path.isfile(os.path.join(session.REPO, MODULE, "SelfTest.lua"))


def game(cut=None):
    import flow_rts as F
    import flow_rts_mod
    real, box = F.Client, {}

    def client(*a, **k):
        cl = real(*a, **k)
        cl.lua.execute(CUT_LUA)
        t = box["t"] = cl.H.rtsauditcut
        if cut:
            t.file, t.old, t.new = (lua_str(x) for x in cut[:3])
        return cl
    F.Client = client
    try:
        c, _ = F.game(True)
    finally:
        F.Client = real
    c.lua.execute(read_text(os.path.join(HERE, "flow_rts_mod.lua")))
    c.lua.execute(read_text(os.path.join(HERE, "flow_selftest_rts.lua")))
    del flow_rts_mod
    return c, box["t"]


def results(c, n):
    return [(txt(r[1]), r[2], txt(r[3])) for r in c.H.rtsaudit.R[n]().values()]


def reach(step, cut=None):
    """Steps 1..step on a fresh game; returns (cut applied, failing names)."""
    c, t = game(cut)
    bad = []
    try:
        for n in range(1, step + 1):
            bad += [f"{n} {name}" for name, ok, _ in results(c, n) if not ok]
    except Exception as e:  # noqa: BLE001
        bad.append(str(e)[:160])
    was = bool(t.wasCut)
    del c
    gc.collect()
    return was, bad


def steps(check):
    c, _ = game()
    for n in range(1, LAST + 1):
        try:
            res = results(c, n)
        except Exception as e:  # noqa: BLE001
            check(f"{n} the step ran", False, str(e)[:300])
            continue
        for name, ok, detail in res:
            check(f"{n} {name}", ok, detail)
    del c
    gc.collect()


def mutants(check):
    src = read_text(os.path.join(session.REPO, MODULE, "SelfTest.lua"))
    base = {}
    for name, (f, old, new, step) in MUTANTS.items():
        if src.count(old) != 1:
            check(f"mutant {name}: its fix is in {f} once", False, f"found {src.count(old)} times")
            continue
        if step not in base:
            base[step] = reach(step)[1]
        was, bad = reach(step, (f, old, new))
        new_bad = [b for b in bad if b not in base[step]]
        check(f"mutant {name}: {f} fix cut, step {step} fails", was and bool(new_bad),
              f"cut={was}; new failing: {new_bad[:3]}; base failing: {base[step][:3]}")


def run_checks(prove=False):
    """Every check of this file. Returns (checks, facts)."""
    checks = []

    def check(name, ok, detail=""):
        skip = ok is None
        checks.append(Check("rts audit: " + name, True if skip else bool(ok),
                            ("SKIP: " if skip else "") + str(detail)))
    if not module_there():
        check("module", None, f"{MODULE}/SelfTest.lua missing")
        return checks, {"module": False}
    steps(check)
    if prove:
        mutants(check)
    return checks, {"module": True}


if __name__ == "__main__":       # alone: python3 tools/harness/flow_selftest_rts.py [--prove]
    cs, fs = run_checks("--prove" in sys.argv)
    for x in cs:
        tag = "SKIP  " if x.detail.startswith("SKIP") else ("PASS  " if x.ok else "FAIL  ")
        print(tag + x.name + (f"  [{x.detail[:300]}]" if x.detail and tag != "PASS  " else ""))
    print(fs)
    n = sum(1 for x in cs if x.name.startswith("rts audit: mutant") and x.ok)
    m = sum(1 for x in cs if x.name.startswith("rts audit: mutant"))
    if m:
        print(f"{n}/{m} cuts break their step")
    print(f"{sum(x.ok for x in cs)}/{len(cs)} ok")
    sys.exit(0 if all(x.ok for x in cs) else 1)
