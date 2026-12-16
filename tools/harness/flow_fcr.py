"""UADD_FitCraft on a stand-in for FitCraft (tools/harness/fcr: made-up English), steps in flow_fcr.lua.
new_module: UADD_FitCraft short=fcr licence=none key=fcr target=FitCraft

Steps: 1 the walk is ours (title, button, count row, link row with "·"), in a Cyrillic font  2 the hold key gives the
English, ours on release  3 off: English, font and print too; on: ours  4 windows made later (options on first open, a
panel built on its tab, the goal bar)  5 chat to the player is ours, a print with an unknown rest and chat to the party
stay English  6 tooltips (from its files ours, other code English, the goal bar's double line, the Inform mirror)
7 combat  8 StaticPopups (late delete, load-time share offer, free names, hold, off)  9 plural counts 1/2-4/5+
10 timed "for N seconds"  11 a title with a game name (known, unknown, wait, Latin)  12 a typed exercise name is free
13 the tutorial 4 s after login  14 fixed boxes: buttons and the link row (lesson 5)  15 5 errors turn the module off, the
English back. Then up to 5 real texts of the installed addon (read at run time, never written down), the box cases and
its half-translation check (halves_fcr.py). Boxes: boxes.py watches every step.
mutants(check) cuts one fix out of the module in memory and wants its step to fail; they run with --prove.
"""
import gc
import os
import re
import sys

import boxes
import halves_mods
import session
from loader import Addon, Client, lua_str, read_text, txt

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from flow import Check  # noqa: E402

HERE = os.path.dirname(os.path.abspath(__file__))
MODULE, TARGET = "UADD_FitCraft", "FitCraft"
STAND_IN = Addon(TARGET, os.path.join(HERE, "fcr", TARGET), session.FLAVOR)
LAST = 15

CUT_LUA = r"""
local H, cut = HARNESS, { wasCut = false }
H.fcrcut = cut
local runFile = H.runFile
function H.runFile(addon, path, code)
    if addon == "UADD_FitCraft" and cut.file and path:sub(-#cut.file) == cut.file then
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
    "late": ("Screen.lua", 'prefix = "FitCraft",', 'prefix = "NoSuchPrefix",', 4),
    "prints": ("Chat.lua", "    U.SafeCall(prints.Start)\n", "", 5),
    "from": ("Chat.lua", "from = FROM,", "", 6),                                     # tooltips: only lines its files wrote
    "plural": ("Words.lua", "return U.Plural(uk, true)", "return uk", 9),             # 1 / 2-4 / 5+ forms of a count
    "waitkept": ("Words.lua", "if uk or not P.asked then", "if true then", 11),        # a game name's "not now" is never kept
    "mirror": ("Chat.lua", "if Mirror(s) then return nil end", "", 6),               # the Inform tip's party line stays EN
    "popup": ("Chat.lua", "or W.Popup(s, Templates())", "", 8),                      # a popup with a free name read by its template
    "callout": ("Screen.lua", "box:SetHeight(now + d)", "return", 13),               # the callout's box grows with our text
    "refit": ("Screen.lua", "if r.fit then return r.parent:Fit() end", "", 14),      # link buttons as wide as their text
}


def module_there():
    return os.path.isfile(os.path.join(session.REPO, MODULE, MODULE + ".toc"))


def _addon(name):
    return Addon(name, os.path.join(session.REPO, name), session.FLAVOR)


def game(saved=None, cut=None):
    """The stand-in, UADD and the module, started; saved: its saved data as Lua. Returns (c, M, cut box)."""
    c = Client([STAND_IN, _addon("UADD"), _addon(MODULE)], {TARGET: saved} if saved else None, "enUS")
    c.lua.execute(CUT_LUA)
    box = c.H.fcrcut
    if cut:
        box.file, box.old, box.new = (lua_str(x) for x in cut[:3])
    for part in ("flow_fcr.lua", "flow_fcr_steps.lua", "flow_fcr_more.lua"):     # helpers and steps 1-3, 4-9, 10-15
        c.lua.execute(read_text(os.path.join(HERE, part)))
    c.start()
    c.H.pump(20)
    return c, c.H.fcr, box


def shown():
    """For the chaos recipe: the game with the made-up Ukrainian shown in its windows."""
    c, M, _ = game()
    M.inject()
    M.late()
    c.lua.execute("local S = FitCraftStandIn S.Open() S.OpenTab(2)")
    M.wait(4.6)                       # the tutorial is made 4 s after login
    return c


def results(M, n):
    return [(txt(r[1]), r[2], txt(r[3]) if r[3] is not None else "") for r in M.R[n]().values()]


def real_keys(check, M):
    name = "real texts of the addon show our data"
    try:
        import fcr_source as S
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


TIP_CALL = ("GameTooltip", "extraTip", "AddLine", "AddDoubleLine")


def tip_gate(check, M):
    """Every real template a tooltip shows whose slots are only values and our texts (`v`, `t`), filled as the addon
    fills it (a number; a real workout type of ours), must come out ours and pass the tooltip gate (Words.Maybe): a line
    the gate keeps out stays English in the game (2026-12-16: "Current: <type>", "Active (<type>)", "... on <type>;
    ...", and "day <n> of 7", where one number is the slot and the other is written in the template)."""
    name = "real tooltip templates with ours pass the tooltip gate"
    try:
        import fcr_source as S
        addon = S.addon_dir()
        rows, why = S.source(addon)
    except Exception as e:  # noqa: BLE001
        return check(name, None, f"SKIP: addon not readable ({type(e).__name__})")
    word = next((r[1] for r in rows if r[0] == "Code.e0b24476"), None)    # a workout type of ours (FitCraft.lua label=)
    if not word:
        return check(name, None, "SKIP: no workout type in the addon")
    lines = {}
    n, bad = 0, []
    for key, en, _b, places, _note in rows:
        if "%s" not in en and "%d" not in en:
            continue
        tip = False
        for f, line in places:
            if f not in lines:
                lines[f] = (addon / f).read_text(encoding="utf-8", errors="replace").split("\n")
            if 0 < line <= len(lines[f]) and any(w in lines[f][line - 1] for w in TIP_CALL):
                tip = True
        sorts = M.sorts(lua_str(en))
        if not tip or not sorts or set(sorts) - set("tv"):
            continue
        it = iter(sorts)
        filled = re.sub(r"%[sd]", lambda m: "12" if next(it, "v") == "v" else word, en)
        ok, ours = M.gate(lua_str(filled))
        n += 1
        if not ok or ours is None:
            bad.append(f"{key} {'gate' if ok else 'kept out'} {'ours' if ours is not None else 'English'}")
    if not n:
        return check(name, None, f"SKIP: no real tooltip template ({why})")
    check(name, not bad, f"{n} lines; wrong: {bad}")


def box_cases(check, M):
    """Every seeded box case (M.BOX_CASES: marks and a 250-character text) through the prompt's title (M.boxcase).
    Whole means the case as the core's char fix gives it for the line's font (lesson 76: ʼ · − swapped or dropped)."""
    bad = []
    for case in M.BOX_CASES.values():
        for text in list(M.BOX_MARKS.values()) + [case.text]:
            got, ours, want = M.boxcase(text)
            if not ours or not got or not want or txt(want) not in txt(got):
                bad.append(f"{case.risk}@{txt(case.at)}: {txt(text)[:12]}")
    check("box cases: marks and a long text on the prompt are whole and in a Cyrillic font", not bad, bad[:3])

TIP_CUTS = {        # name: (file, old text, new text), each wants tip_gate to fail
    "gate": ("Words.lua", "return #s <= MAXPROBE and OneSlot(s)", "return false"),       # the gate's one-slot shapes
    "word": ("Words.lua", "P.Shapes(s) or Word(s) or OneNum(s)", "P.Shapes(s) or OneNum(s)"),   # a word slot mid-line
    "onenum": ("Words.lua", "P.Shapes(s) or Word(s) or OneNum(s)", "P.Shapes(s) or Word(s)"),   # one number the slot
}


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
    c, M, _ = game()
    real_keys(check, M)
    tip_gate(check, M)
    box_cases(check, M)
    import fcr_source as S
    halves_mods.fcr(check, c if (S.addon_dir() / S.TOC).is_file() else None)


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
    # the tooltip lines' fixes (2026-12-16) cut one at a time: the real tooltip templates check fails
    for name, cut in TIP_CUTS.items():
        got = []
        c, M, box = game(None, cut)
        tip_gate(lambda _n, ok, detail="": got.append((ok, detail)), M)
        was = bool(box.wasCut)
        del c
        gc.collect()
        check(f"mutant {name}: {cut[0]} fix cut, the tooltip templates check fails",
              was and bool(got) and got[0][0] is False, f"cut={was}; {got[:1]}")


def run_checks(prove=False):
    """Every check of this file. Returns (checks, facts)."""
    checks = []

    def check(name, ok, detail=""):
        skip = ok is None
        checks.append(Check("fcr: " + name, True if skip else bool(ok),
                            ("SKIP: " if skip and not str(detail).startswith("SKIP") else "") + str(detail)))
    if not module_there():
        check("module", None, f"SKIP: {MODULE} folder missing")
        halves_mods.fcr(check, None, "skipped: " + MODULE + " folder missing")
        return checks, {"module": False}
    steps(check)
    if prove:
        mutants(check)
    return checks, {"module": True}


if __name__ == "__main__":       # alone: python3 tools/harness/flow_fcr.py [--prove]
    cs, fs = run_checks("--prove" in sys.argv)
    cs += boxes.segment("fcr", lambda name, ok, detail="": Check("fcr: " + name, bool(ok), str(detail)))  # lesson 96
    for x in cs:
        tag = "SKIP  " if x.detail.startswith("SKIP") else ("PASS  " if x.ok else "FAIL  ")
        print(tag + x.name + (f"  [{x.detail[:300]}]" if x.detail and tag != "PASS  " else ""))
    print(fs)
    print(f"{sum(x.ok for x in cs)}/{len(cs)} ok")
    sys.exit(0 if all(x.ok for x in cs) else 1)
