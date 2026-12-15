"""UADD_FlightPathFitness on the INSTALLED Flight Path Fitness (all rights reserved: its files are read from the pin at run
time and never written down here), with tools/harness/fpf/FPFSupport for the game API the harness lacks (taxi map, dropdown
menus and the shared DropDownList1, check box labels, a text height that follows the text). Steps in flow_fpf.lua:

  1 each of the 8 pages of the main window: ours present, whole lines, our font
  2 the workout popup at a flight start (a late frame), the timer ticking every frame (cost per frame), Reroll
  3 the library toggle 30 times (the rows are drawn again each click; time and frames made do not grow)
  4 the settings dropdowns: rows ours while our list is open, a pick saves the English key, the game's list untouched after
  5 route lines: real taxi names "Place, Zone", one half unknown; the saved keys stay English
  6 chat lines of each prefix shape (/fpf commands): whole Ukrainian or whole English, the player's workout text as typed
  7 the hold key (English back, our font kept), off (English, the addon's fonts), on
  8 GetStringHeight right after SetText sees the Ukrainian text: the popup's scroll child
  9 a custom exercise the player typed stays as typed (popup, library, custom list)
  10 the boxes fix: a Library row with the player's typed Cyrillic is in a Cyrillic font, its own font back at off
Then box cases (one per risk kind), up to 5 real texts of the addon through the module's data, and its half-translation check
(halves_fpf.py). mutants(check) cuts one fix out of the module in memory and wants its step to fail; they run with --prove.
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
MODULE, TARGET = "UADD_FlightPathFitness", "FlightPathFitness"
SUPPORT = Addon("FPFSupport", os.path.join(HERE, "fpf", "FPFSupport"), session.FLAVOR)
LAST = 10
LUA_FILES = ("flow_fpf.lua", "flow_fpf_menu.lua", "flow_fpf_late.lua")   # helpers + steps 1-3; 4-6; 7-10, box cases
MAIN = "FlightPathFitness.lua"
# role -> the line of the installed addon's main file where the text is set (English read from there at run time)
ROLES = {"title": 776,"optdesc": 1820, "disclaimer": 1599, "dumbbells": 930, "upper": 1122, "enable": 1046, "disable": 1045,
         "name": 1254}

CUT_LUA = r"""
local H, cut = HARNESS, { wasCut = false }
H.fpfcut = cut
local runFile = H.runFile
function H.runFile(addon, path, code)
    if addon == "UADD_FlightPathFitness" and cut.file and path:sub(-#cut.file) == cut.file then
        local a, b = code:find(cut.old, 1, true)
        if a then code, cut.wasCut = code:sub(1, a - 1) .. cut.new .. code:sub(b + 1), true end
    end
    return runFile(addon, path, code)
end
"""

# name: (file, old text, new text, the step that must fail)
MUTANTS = {
    "font": ("Screen.lua", "font = true,", "font = false,", 1),
    "remove": ("Module.lua", "    U.SafeCall(Screen.Remove)\n", "", 7),
    "prints": ("Chat.lua", "    U.SafeCall(prints.Start)\n", "", 6),
    # the boxes fix: typed Cyrillic in the Library rows gets UADD's font (Follow), and its own font back at off (B.Remove)
    "follow": ("Born.lua", "local function Follow(fs)\n    if busy then return end\n",
               "local function Follow(fs)\n    do return end\n", 10),
    "bremove": ("Born.lua", "    for fs in pairs(kept) do pcall(U.FontsForced, U.CyrUnfix, fs, kept) end\n", "", 10),
    # the birth hook: the walker's hook on a new popup text, so its GetStringHeight sees ours
    "birth": ("Born.lua", "            W.Hook(g)\n", "", 8),
    # our words around the player's typed Cyrillic ("<name> — beginner", "<n>. <name> — 8 reps"): whole lines
    "around": ("Born.lua", "local uk = ns.WordsWanted() and G.Text(s) or nil", "local uk = nil", 9),
    # a custom exercise named like a built-in one, in the Library's colour: as typed (lesson 13)
    "typedcolour": ("Glued.lua", "return inner ~= nil and set[inner] == true", "return false", 9),
    # a route miss that asked a taxi name is not kept by the walker: the Routes page is ours once the names are known
    "asked": ("Screen.lua", "if uk == nil and Wd.P.asked then return nil, false end", "", 5),
    # a source's answer with an English word left ("<Ukrainian> Plains") is no answer: the whole route line stays English
    "mixed": ("Routes.lua", "    if Latin(uk) then return nil end\n", "", 5),
    # the kept route hits follow the name sources' signature (lesson 40)
    "psig": ("Routes.lua", "    Fresh()                                          -- the name sources changed: the kept hits go\n", "", 5),
    # a dropdown frame is judged at each open, never kept: a frame moved to another addon gets no words of ours
    "mine": ("Menu.lua", "local function Ours(frame)\n",
             "local Walk\nlocal seen = {}\nlocal function Ours(frame)\n    if seen[frame] == nil then seen[frame] = Walk(frame) end\n"
             "    return seen[frame]\nend\nfunction Walk(frame)\n", 4),
    # a dropdown row's word through the core's mark fix (lesson 76): without it ʼ · − draw as boxes in our file.
    # Step BOX: box_cases and the game-wide "no boxes on screen" (boxes.segment) must both fail.
    "menumark": ("Menu.lua", "    local CF = U.CharFix\n    if not CF then return uk end\n",
                 "    do return uk end\n", "box"),
}
BOX = "box"


def module_there():
    return os.path.isfile(os.path.join(session.REPO, MODULE, MODULE + ".toc"))


def _addon(name):
    return Addon(name, os.path.join(session.REPO, name), session.FLAVOR)


def installed():
    import fpf_source as S
    return (S.addon_dir() / S.TOC).is_file()


def feed():
    """FPFEN: the English of a few roles, by line of the installed addon (never written down)."""
    import fpf_source as S
    rows, _ = S.source(S.addon_dir())
    en = {}
    for role, line in ROLES.items():
        hit = [r[1] for r in rows if (MAIN, line) in r[3]]
        en[role] = hit[0] if hit else ""
    return "FPFEN = {" + ",".join("%s=%s" % (k, _q(v)) for k, v in en.items()) + "}"


def _q(s):
    """A Lua string literal (every byte outside plain ASCII as a decimal escape)."""
    return '"' + "".join(chr(b) if 32 <= b < 127 and b not in (34, 92) else "\\%03d" % b for b in s.encode("utf-8")) + '"'


def game(saved=None, cut=None, module=True):
    """Support, the installed addon, UADD and the module, started; saved: its saved data as Lua. Returns (c, M, cut box)."""
    import fpf_source as S
    real = Addon(TARGET, str(S.addon_dir()), session.FLAVOR)
    c = Client([SUPPORT, real, _addon("UADD")] + ([_addon(MODULE)] if module else []), {TARGET: saved} if saved else None, "enUS")
    c.lua.execute(CUT_LUA)
    box = c.H.fpfcut
    if cut:
        box.file, box.old, box.new = (lua_str(x) for x in cut[:3])
    c.lua.execute(feed())
    for f in LUA_FILES:
        c.lua.execute(read_text(os.path.join(HERE, f)))
    c.start()
    c.H.pump(20)
    return c, c.H.fpf, box


def shown():
    """For the chaos recipe: the game with the popup and the windows open."""
    c, M, _ = game()
    M.R[1]()
    M.fly(lua_str("Orgrimmar, Durotar"), lua_str("Thunder Bluff, Mulgore"), None, True)
    return c


def results(M, n):
    return [(txt(r[1]), r[2], txt(r[3]) if r[3] is not None else "") for r in M.R[n]().values()]


def real_keys(check, M):
    name = "real texts of the addon show our data"
    try:
        import fpf_source as S
        rows, why = S.source(S.addon_dir())
    except Exception as e:  # noqa: BLE001
        return check(name, None, f"SKIP: addon not readable ({type(e).__name__})")
    n, bad = 0, []
    for row in rows:
        en = row[1]
        if any(ch in en for ch in "%|\n") or not en.strip() or not any(f == MAIN for f, _ in row[3]):
            continue
        shown_, want = M.real(lua_str(en))
        if not want:
            continue
        n += 1
        if txt(shown_) != txt(want):
            bad.append(row[0])
        if n >= 5:
            break
    if not n:
        return check(name, None, f"SKIP: no plain real text ({why})")
    check(name, not bad, f"{n} real texts; wrong: {bad}")


def box_cases(check, M):
    """Each seeded box case (one per risk kind): the marks and the 250-character text through the real draw (M.boxcase).
    A drawn text is judged first by the game-wide check's own glyph test (boxes.lua H.boxGlyph): any character the file
    it is drawn in lacks is a box, look-alike or not (the dropdown rows drew ʼ · − unswapped, 2026-12-15)."""
    bad = []
    for case in M.BOX_CASES.values():
        for text in list(M.BOX_MARKS.values()) + [M.BOX_LONG]:
            r = M.boxcase(text, case.risk)
            got, ours, want = r[0], r[1], r[2]
            box = r[3] if len(r) > 3 else False
            if case.risk == "input":
                if txt(got) != txt(want):
                    bad.append(f"{case.risk}: the typed text changed")
            elif box:
                bad.append(f"{case.risk}: {txt(box)} in {txt(got)[:20]}")
            elif not ours or not got or txt(want) not in txt(got):
                bad.append(f"{case.risk}@{txt(case.at)[:30]}: {txt(text)[:12]}")
    check("box cases: marks and a long text through the real draw are whole and in a Cyrillic font", not bad, bad[:3])


def steps(check):
    if not installed():
        return check("the installed addon", None, "SKIP: Flight Path Fitness is not in the pin")
    c, M, _ = game()
    for n in range(1, LAST + 1):
        try:
            res = results(M, n)
        except Exception as e:  # noqa: BLE001
            check(f"{n} the step ran", False, str(e)[:300])
            continue
        for name, ok, detail in res:
            check(f"{n} {name}", ok, detail)
    errs = [txt(e["msg"]) if hasattr(e, "get") else str(e) for e in c.H.errors.values()]
    check("no Lua errors in the whole run", not errs, errs[:2])
    del c
    c, M, _ = game()
    M.R[1]()
    real_keys(check, M)
    box_cases(check, M)
    if hasattr(halves_mods, "fpf"):
        halves_mods.fpf(check, c)
    else:     # its line in the shared halves_mods.py lands with the module (the lead's): a named skip until then
        check("half translations", None, "SKIP: halves_mods.fpf not in halves_mods.py yet")


def _boxes(M):
    """Step BOX: box_cases, then the game-wide box check on what this game drew (boxes.segment); their failing names."""
    out = []
    box_cases(lambda name, ok, detail="": out.append((name, ok)), M)
    boxes.segment("fpf " + BOX, lambda name, ok, detail="": out.append((name, ok)))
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
        for n in range(1, (0 if step == BOX else step) + 1):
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
        # steps that need real Ukrainian fail on the base too while data/text02..05 are unbuilt: only a NEW failure counts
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
        checks.append(Check("fpf: " + name, True if skip else bool(ok),
                            ("SKIP: " if skip and not str(detail).startswith("SKIP") else "") + str(detail)))
    if not module_there():
        check("module", None, f"SKIP: {MODULE} folder missing")
        if hasattr(halves_mods, "fpf"):
            halves_mods.fpf(check, None, "skipped: " + MODULE + " folder missing")
        return checks, {"module": False}
    steps(check)
    if prove and installed():
        mutants(check)
    return checks, {"module": True}


if __name__ == "__main__":       # alone: python3 tools/harness/flow_fpf.py [--prove]
    cs, fs = run_checks("--prove" in sys.argv)
    # run.py turns the box hits into "no boxes on screen" per segment (pool.py); alone, this file does it (mutants' hits
    # are kept out by reach)
    cs += boxes.segment("fpf", lambda name, ok, detail="": Check("fpf: " + name, bool(ok), str(detail)))
    for x in cs:
        tag = "SKIP  " if x.detail.startswith("SKIP") else ("PASS  " if x.ok else "FAIL  ")
        print(tag + x.name + (f"  [{x.detail[:300]}]" if x.detail and tag != "PASS  " else ""))
    print(fs)
    print(f"{sum(x.ok for x in cs)}/{len(cs)} ok")
    sys.exit(0 if all(x.ok for x in cs) else 1)
