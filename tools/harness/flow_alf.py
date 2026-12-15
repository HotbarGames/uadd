"""UADD_AtlasLoot on a stand-in for AtlasLoot Forever (tools/harness/alf: made-up English), steps in flow_alf.lua (1-2),
flow_alf_off.lua (3-5), flow_alf_steps.lua (6-12). The stand-in acts like the addon for our hooks: AtlasLoot.Locales with the real metatable (__index
gives the key, __newindex rawsets into a hidden table), a Loader whose LoadModule loads a LoadOnDemand folder that COPIES
AL at its load (Data: content type, difficulty, boss and zone names; Options), load-time copies of the core (DIFFICULTY, a
minimap header, a slash help line, item words, key bindings, a default list name saved for the player), a main window, a
BiS GUI-like frame with literal labels set by font path, a dropdown whose rows set their font at each open, an item
tooltip that gets BiS lines from a TooltipDataProcessor post-call, and prints with a prefix.

Steps: 1 on: ours in AL and the copies, Options built after us, STAY and the player's text kept, fonts read back
2 a folder loaded after on: ours, game names by the UALL route stubs (known: ours, unknown: English), a glued page title
whole  3 a route that says "not now", and no source at all  4 the hold key  5 off x3 and on (folders loaded while off,
frames built while off)  6 the BiS GUI layer: path fonts, RefreshFonts, dropdown rows  7 the item tooltip's BiS lines
and the minimap tip  8 prints  9 a fight  10 odd values  11 off/on x100  12 5 errors turn it off (after the box cases).
Then up to 5 real texts of the installed addon (read at run time, never written down) and its half-translation check
(halves_alf.py). Boxes: boxes.py watches every step. mutants(check) cuts one fix out of the module in memory and wants its
step to fail; they run with --prove.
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
MODULE, TARGET = "UADD_AtlasLoot", "AtlasLootClassic"
STAND_IN = Addon(TARGET, os.path.join(HERE, "alf", TARGET), session.FLAVOR)
LAST = 12                       # step 12 (errors turn the module off) runs last, after the box cases
LUA = ("flow_alf.lua", "flow_alf_off.lua", "flow_alf_steps.lua")

CUT_LUA = r"""
local H, cut = HARNESS, { wasCut = false }
H.alfcut = cut
local runFile = H.runFile
function H.runFile(addon, path, code)
    if addon == "UADD_AtlasLoot" and cut.file and path:sub(-#cut.file) == cut.file then
        local a, b = code:find(cut.old, 1, true)
        if a then code, cut.wasCut = code:sub(1, a - 1) .. cut.new .. code:sub(b + 1), true end
    end
    return runFile(addon, path, code)
end
"""

# name: (file, old text, new text, the step that must fail): one cut per fix of the module
MUTANTS = {
    "game": ("Words.lua", "local uk = P.Exact(s) or Game(s)", "local uk = P.Exact(s)", 2),
    # No "tiprestore" (drop Tips.Restore in End): U.TipLines asks o.wanted() on every fill and keeps ours on a tip shown at
    # the off by design until it is cleared, and the clear gives each line its font back (Lines.lua Settle "clear"), so
    # nothing a player sees depends on Restore; its cut fails no check (tried 2026-12-12).
    "font": ("Screen.lua", "    font = true,", "    font = false,", 1),
    "remove": ("Module.lua", "    U.SafeCall(Screen.Remove)\n", "", 5),
    "page": ("Words.lua", "then uk = Page(s) end", "then uk = nil end", 2),
    "again": ("Screen.lua", "if ns.Words.Waited() then Again() return uk, false end",
              "if ns.Words.Waited() then return uk, false end", 3),
    "setfont": ("Screen.lua", "    hooksecurefunc(fs, \"SetFont\", OnFont)\n", "", 6),
    "colour": ("Words.lua", "then uk = Colour(s) end", "then uk = nil end", 7),
    "favlist": ("Screen.lua", '    ["AtlasFavListMainFrame"] = true }',
                '}\nROOTS[#ROOTS + 1] = "AtlasFavListMainFrame"', 11),
    "icon": ("Words.lua", "then uk = Icon(s) end", "then uk = nil end", 7),
}


def module_there():
    return os.path.isfile(os.path.join(session.REPO, MODULE, MODULE + ".toc"))


def _addon(name):
    return Addon(name, os.path.join(session.REPO, name), session.FLAVOR)


def game(saved=None, cut=None, real=False):
    """The stand-in, UADD and the module, started. Returns (c, M, cut box)."""
    c = Client([STAND_IN, _addon("UADD"), _addon(MODULE)], {TARGET: saved} if saved else None, "enUS")
    c.lua.execute(CUT_LUA)
    box = c.H.alfcut
    if cut:
        box.file, box.old, box.new = (lua_str(x) for x in cut[:3])
    for f in LUA:
        c.lua.execute(read_text(os.path.join(HERE, f)))
    if real:
        c.H.alf.realData = True
    c.start()
    c.H.pump(20)
    return c, c.H.alf, box


def shown():
    """For the chaos recipe: the game with the made-up Ukrainian on, a data folder, the Options, the BiS frame and a list."""
    c, M, _ = game()
    M.R[1]()
    M.R[2]()
    M.R[4]()
    # Step 4 leaves the item tip and the minimap tip shown. U.TipLines keeps ours on a tip shown at the off by design until
    # it is cleared (Lines.lua Settle "off"), as a player's mouse moving away does: the chaos test's "off gives back the
    # exact English" reads window texts, so the tip is closed here as the game closes it.
    c.lua.execute("GameTooltip:ClearLines() GameTooltip:Hide()")
    M.wait(0.5)
    return c


def results(M, n):
    return [(txt(r[1]), r[2], txt(r[3]) if r[3] is not None else "") for r in M.R[n]().values()]


def box_cases(check, M):
    """Texts with marks the fonts may lack and one 250-character text, through each path the scan found (M.boxcase)."""
    bad = []
    for case in M.BOX_CASES.values():
        for text in list(M.BOX_MARKS.values()) + [case.text]:
            got, ours = M.boxcase(case.path, text)
            if not got or (case.path != "title" and not ours):
                bad.append(f"{txt(case.at)}:{txt(text)[:12]}")
    check("box cases: marks and a long text through a BiS label, a dropdown row and the window's bar are in a Cyrillic font",
          not bad, bad[:3])


def real_keys(check, M):
    name = "real texts of the addon show our data"
    try:
        import alf_source as S
        rows, why = S.source(S.addon_dir())
    except Exception as e:  # noqa: BLE001
        return check(name, None, f"SKIP: addon not readable ({type(e).__name__})")
    n, bad = 0, []
    for row in rows:
        key, en = row[0], row[1]
        if any(ch in en for ch in "%|\n") or not en.strip():
            continue
        shown_, want = M.realText(lua_str(key), lua_str(en))
        if not want:
            continue
        n += 1
        if txt(shown_) != txt(want):
            bad.append(key)
        if n >= 5:
            break
    if not n:
        return check(name, None, f"SKIP: no plain real text ({why})")
    check(name, not bad, f"{n} real texts; wrong: {bad}")


def steps(check):
    c, M, _ = game()
    for n in range(1, LAST + 1):
        if n == LAST:
            box_cases(check, M)
        try:
            res = results(M, n)
        except Exception as e:  # noqa: BLE001
            check(f"{n} the step ran", False, str(e)[:300])
            continue
        for name, ok, detail in res:
            check(f"{n} {name}", ok, detail)
    del c
    gc.collect()
    c, M, _ = game()
    real_keys(check, M)
    import alf_source as S
    halves_mods.alf(check, c if (S.addon_dir() / S.TOC).is_file() else None)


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
        # a step the base already fails (a fault of the module found by this flow) must not hide the cut: the cut wants
        # one more failing check than the base has.
        ok, was, bad = reach(step, (f, old, new))
        more = [b for b in bad if b not in base[step][2]]
        check(f"mutant {name}: {f} fix cut, a check up to step {step} fails that the base passes", was and bool(more),
              f"cut={was}; new failing: {more[:3]}")


def run_checks(prove=False):
    """Every check of this file. Returns (checks, facts)."""
    checks = []

    def check(name, ok, detail=""):
        skip = ok is None
        checks.append(Check("alf: " + name, True if skip else bool(ok),
                            ("SKIP: " if skip and not str(detail).startswith("SKIP") else "") + str(detail)))
    if not module_there():
        check("module", None, f"SKIP: {MODULE} folder missing")
        halves_mods.alf(check, None, "skipped: " + MODULE + " folder missing")
        return checks, {"module": False}
    steps(check)
    if prove:
        mutants(check)
    return checks, {"module": True}


if __name__ == "__main__":       # alone: python3 tools/harness/flow_alf.py [--prove]
    cs, fs = run_checks("--prove" in sys.argv)
    cs += boxes.segment("alf", lambda name, ok, detail="": Check("alf: " + name, bool(ok), str(detail)))  # lesson 96
    for x in cs:
        tag = "SKIP  " if x.detail.startswith("SKIP") else ("PASS  " if x.ok else "FAIL  ")
        print(tag + x.name + (f"  [{x.detail[:300]}]" if x.detail and tag != "PASS  " else ""))
    print(fs)
    print(f"{sum(x.ok for x in cs)}/{len(cs)} ok")
    sys.exit(0 if all(x.ok for x in cs) else 1)
