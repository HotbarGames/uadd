"""UADD_Baganator on a stand-in for Baganator (tools/harness/bgt: made-up English), steps in flow_bgt.lua (1-9) and flow_bgt_steps.lua (10-14).
new_module: UADD_Baganator short=bgt licence=arr key=bgt target=Baganator

Steps: 1 the walk is ours, in a Cyrillic font  2 the hold key gives the English, ours on release  3 off: English,
font and print too; on: ours  4 a window made later  5 a print with its prefix  6 a tooltip line from its files, the
same line from other code stays English  7 turned on in a fight: ours when it ends  8 glued category headers (colour
code and count kept, one unknown part = whole line English, held)  9 the options window: the lock checkbox is found by
comparing its drawn text to English (Main.lua:1076) while ours is on, held, off, built first and its Layout tab picked
later  10 the toolbar tooltip fed by a BAGANATOR_L_* global, the key binding global  11 odd texts and values  12 a window
made in a fight  13 off/on 25 times  14 5 errors turn the module off, the English back  15 (flow_bgt_audit.lua, a
game of its own) /uadd audit with the real recipe (UADD_Baganator/SelfTest.lua): both bag views and each options tab
opened, bank and guild bank listed as not opened, a planted English and a planted cut flagged, all closed and the view
swapped back  16 (flow_bgt_shown.lua, a game of its own) the owner's check of 2026-12-21: a "<name>'s" title,
indented and icon rows, a comma list, the game's SEARCH word, the hearthstone header through the name route (asked
again while not ready), a gold line with its value left out, an options tab sized again to our word. Then the box cases (one per
risk kind), up to 5 real texts of the installed addon (read at run time, never written down) and its half-translation
check (halves_bgt.py). Boxes: boxes.py watches every step.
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
MODULE, TARGET = "UADD_Baganator", "Baganator"
STAND_IN = Addon(TARGET, os.path.join(HERE, "bgt", TARGET), session.FLAVOR)
LAST = 16
ALONE = {15, 16}     # steps that run in a game of their own (step 14 leaves the module off)
BOX = "box"

CUT_LUA = r"""
local H, cut = HARNESS, { wasCut = false }
H.bgtcut = cut
local runFile = H.runFile
function H.runFile(addon, path, code)
    if addon == "UADD_Baganator" and cut.file and path:sub(-#cut.file) == cut.file then
        local a, b = code:find(cut.old, 1, true)
        if a then code, cut.wasCut = code:sub(1, a - 1) .. cut.new .. code:sub(b + 1), true end
    end
    return runFile(addon, path, code)
end
"""

# The wrong way to meet CustomiseDialog/Main.lua:1076: swap each new text in its own SetText, when the font string is made,
# so a compare of the drawn text to the English (the lock checkbox) finds nothing. Step 9 must fail with it.
EAGER = r'''S.W = W
do
    local make = CreateFrame
    CreateFrame = function(...)
        local f = make(...)
        local mk = type(f) == "table" and f.CreateFontString
        if mk then
            f.CreateFontString = function(self, ...)
                local fs = mk(self, ...)
                hooksecurefunc(fs, "SetText", function(s, t)
                    local uk = ns.On() and ns.Words.Translate(t)
                    if uk then s:SetText(uk) end
                end)
                return fs
            end
        end
        return f
    end
end
'''

# name: (file, old text, new text, the step that must fail)
MUTANTS = {
    "glue": ("Screen.lua", "Lookup = function(en) return ns.Words.Screen(en) end,", "Lookup = function(en) return ns.Words.Translate(en) end,", 8),
    "lock": ("Screen.lua", "S.W = W\n", EAGER, 9),
    "regen": ("Module.lua", "        if ns.On() then U.SafeCall(Screen.Install) end\n", "", 7),
    "font": ("Screen.lua", "font = true,", "font = false,", 1),
    # without our font on the walked labels the box cases draw Cyrillic in the addon's Latin font: both box checks must fail
    "fontbox": ("Screen.lua", "font = true,", "font = false,", BOX),
    "remove": ("Module.lua", "    U.SafeCall(Screen.Remove)\n", "", 3),
    "late": ("Screen.lua", 'prefix = "Baganator",', 'prefix = "NoSuchPrefix",', 4),
    "prints": ("Chat.lua", "    U.SafeCall(prints.Start)\n", "", 5),
    "from": ("Chat.lua", "from = FROM,", "", 6),
    "owner": ("Tips.lua", "function() return over and ns.WordsWanted() end", "function() return ns.WordsWanted() end", 6),
    # the selftest/audit recipe: the view not swapped back at close; the bank and guild bank not listed
    "recipe swap back": ("SelfTest.lua", "if state.back.swapped and Swap() then state.back.swapped = false end", "", 15),
    "recipe unopened": ("SelfTest.lua", 'return { "bank (opens only at a banker)", "guild bank (opens only at a guild banker)" }',
                        "return {}", 15),
    "recipe tab": ("SelfTest.lua", 'if type(dd) == "table" and type(dd.SetIndex) == "function" then pcall(dd.SetIndex, dd, i) end',
                   "", 15),
    # the owner's check of 2026-12-21 (Shown.lua, Screen.lua Refit): each shape cut out alone
    "possessive": ("Shown.lua", "or Possessive(s) ", "", 16),
    "list": ("Shown.lua", "or List(s) ", "", 16),
    "peel": ("Shown.lua", "or Peel(s)\n", "\n", 16),
    "global": ("Shown.lua", "return Global(s) or ", "return ", 16),
    "global cyr": ("Shown.lua", "if en == s and not find(s, CYR) then", "if en == s or en ~= s then", 16),
    "tail": ("Shown.lua", "or Tail(s) ", "", 16),
    "tail gate": ("Tips.lua", "    if ns.Shown and ns.Shown.Maybe(s) then return true end", "", 16),
    "hearth": ("Words.lua", "return ns.Shown.Item(s) end", "return nil end", 16),
    "hearth wait": ("Shown.lua", "        if wait ~= nil or Sh.IsItem(s) then P().asked = true end\n", "", 16),
    "class": ("Words.lua", "return not wait and ns.Shown and ns.Shown.Class(s) or nil, wait == true", "return nil, wait == true", 16),
    "class wait": ("Words.lua", "return not wait and ns.Shown and", "return ns.Shown and", 16),
    "hint term": ("Shown.lua", "        if ns.SORT[k] == \"f\" and i < #s then", "        if false then", 16),
    "hints": ("Screen.lua", "    hints = true,", "    hints = false,", 16),
    "refit": ("Screen.lua", "    if uk then Tab(fs) end\n", "", 16),
    "refit gate": ("Screen.lua", 'name:find("BaganatorCustomiseDialogFrame", 1, true) ~= 1 then', "false then", 16),
    "editor busy": ("SelfTest.lua", '    if not ok or name ~= "" then return false end\n', "", 15),
    "editor profile": ("SelfTest.lua", "    for _, v in ipairs(order) do if v == EDIT then return true end end\n", "    do return true end\n", 15),
    "editor close": ("SelfTest.lua", "            if e then pcall(e.Return) end\n", "", 15),
}


def module_there():
    return os.path.isfile(os.path.join(session.REPO, MODULE, MODULE + ".toc"))


def _addon(name):
    return Addon(name, os.path.join(session.REPO, name), session.FLAVOR)


def game(saved=None, cut=None):
    """The stand-in, UADD and the module, started; saved: its saved data as Lua. Returns (c, M, cut box)."""
    c = Client([STAND_IN, _addon("UADD"), _addon(MODULE)], {TARGET: saved} if saved else None, "enUS")
    c.lua.execute(CUT_LUA)
    box = c.H.bgtcut
    if cut:
        box.file, box.old, box.new = (lua_str(x) for x in cut[:3])
    for f in ("flow_bgt.lua", "flow_bgt_steps.lua", "flow_bgt_audit.lua", "flow_bgt_shown.lua"):   # 1-9, 10-14, 15, 16
        c.lua.execute(read_text(os.path.join(HERE, f)))
    c.start()
    c.H.pump(20)
    return c, c.H.bgt, box


def shown():
    """For the chaos recipe: the game with the made-up Ukrainian shown in its windows."""
    c, M, _ = game()
    M.inject()
    M.late()
    M.wait(0.5)
    return c


def results(M, n):
    return [(txt(r[1]), r[2], txt(r[3]) if r[3] is not None else "") for r in M.R[n]().values()]


def real_keys(check, M):
    name = "real texts of the addon show our data"
    try:
        import bgt_source as S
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


def box_cases(check, M):
    """Each seeded box case (one per risk kind): the marks and the 250-character text through the real draw (M.boxcase).
    A drawn text is judged by the game-wide check's own glyph test (boxes.lua H.boxGlyph): any character the file it is
    drawn in lacks is a box, look-alike or not (lesson 96)."""
    bad = []
    for case in M.BOX_CASES.values():
        for text in list(M.BOX_MARKS.values()) + [M.BOX_LONG]:
            r = M.boxcase(text, case.risk)
            got, ours, want = r[0], r[1], r[2]
            box = r[3] if len(r) > 3 else False
            if case.risk in ("input", "cut"):
                if txt(got) != txt(want):
                    bad.append(f"{case.risk}: the player's text changed")
            elif box:
                bad.append(f"{case.risk}: {txt(box)} in {txt(got)[:20]}")
            elif not ours or not got or txt(want) not in txt(got):
                bad.append(f"{case.risk}@{txt(case.at)[:30]}: {txt(text)[:12]}")
    check("box cases: marks and a long text through the real draw are whole and in a Cyrillic font", not bad, bad[:3])


def steps(check):
    c, M, _ = game()
    for n in range(1, LAST + 1):
        if n in ALONE:
            del c, M
            gc.collect()
            c, M, _ = game()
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
    try:
        import bgt_source as S
        halves_mods.bgt(check, c if (S.addon_dir() / S.TOC).is_file() else None)
    except Exception as e:  # noqa: BLE001  the code agent's reader (bgt_source/bgt_rules) is not whole yet: say so, keep the steps
        check("half translations", False, f"{type(e).__name__}: {str(e)[:200]}")


def _boxes(M):
    """Step BOX: box_cases, then the game-wide box check on what this game drew (boxes.segment); their failing names."""
    out = []
    box_cases(lambda name, ok, detail="": out.append((name, ok)), M)
    boxes.segment("bgt " + BOX, lambda name, ok, detail="": out.append((name, ok)))
    return [name for name, ok in out if ok is False]


def reach(step, cut=None):
    """Steps 1..step (or step BOX) on a fresh game; returns (all passed, cut applied, failing names). The game-wide box
    hits it makes stay its own: the run's segment gets back what it had before (lesson 45, as H.boxQuiet)."""
    before = boxes.take()
    c, M, box = game(None, cut)
    bad = []
    try:
        if step == BOX:
            M.R[1]()
            boxes.take()                                  # only what the box cases draw
            bad += _boxes(M)
        for n in ([step] if step in ALONE else range(1, (0 if step == BOX else step) + 1)):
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
        ok, was, bad = reach(step, (f, old, new))
        # a step the module's code does not pass yet fails on the base too: only a NEW failure counts
        new_bad = [b for b in bad if b not in base[step][2]]
        caught = bool(new_bad)
        if step == BOX:      # both: the flow's own box cases and the game-wide check
            caught = any(b.startswith("box cases") for b in new_bad) and any("no boxes on screen" in b for b in new_bad)
        check(f"mutant {name}: {f} fix cut, step {step} fails", was and caught,
              f"cut={was}; new failing: {new_bad[:3]}; base failing: {len(base[step][2])}")


def run_checks(prove=False):
    """Every check of this file. Returns (checks, facts)."""
    checks = []

    def check(name, ok, detail=""):
        skip = ok is None
        checks.append(Check("bgt: " + name, True if skip else bool(ok),
                            ("SKIP: " if skip and not str(detail).startswith("SKIP") else "") + str(detail)))
    if not module_there():
        check("module", None, f"SKIP: {MODULE} folder missing")
        halves_mods.bgt(check, None, "skipped: " + MODULE + " folder missing")
        return checks, {"module": False}
    steps(check)
    if prove:
        mutants(check)
    return checks, {"module": True}


if __name__ == "__main__":       # alone: python3 tools/harness/flow_bgt.py [--prove]
    cs, fs = run_checks("--prove" in sys.argv)
    # run.py turns the box hits into "no boxes on screen" per segment (pool.py); alone, this file does it (mutants' hits
    # are kept out by reach)
    cs += boxes.segment("bgt", lambda name, ok, detail="": Check("bgt: " + name, bool(ok), str(detail)))
    for x in cs:
        tag = "SKIP  " if x.detail.startswith("SKIP") else ("PASS  " if x.ok else "FAIL  ")
        print(tag + x.name + (f"  [{x.detail[:300]}]" if x.detail and tag != "PASS  " else ""))
    print(fs)
    print(f"{sum(x.ok for x in cs)}/{len(cs)} ok")
    sys.exit(0 if all(x.ok for x in cs) else 1)
