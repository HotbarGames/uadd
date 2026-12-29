"""UADD_SpellActivationOverlay on a stand-in for SpellActivationOverlay 3.1.5 (tools/harness/sao: made-up English), steps in flow_sao.lua.
new_module: UADD_SpellActivationOverlay short=sao licence=mit key=sao target=SpellActivationOverlay

The stand-in (tools/harness/sao) is the options panel of the addon: named header, slider and button, class checkboxes
built on the first open (label = icon + spell name + " (" words ")", set again on each toggle), a dropdown, two popups
made on the first ask, Info and Warn print lines. Its namespace is private, so the module works on those screen objects.
Spell names come from a stub of UADD.UALL.Spell (a spell with no source keeps its whole label English).

Steps: 1 the walk is ours, in a Cyrillic font  2 the hold key gives the English, ours on release  3 labels ours;
off: English, font and print too; on: ours  4 the first open (late checkboxes, dropdown, fonts)  5 prints: Info with
its colour and prefix, Warn stays English  6 a tooltip line from its files, the same line from other code stays English
7 combat  8 a toggle sets a label again; a waiting source  9 the two popups  10 the countdown NumberFont untouched
11 labels left English on purpose  12 glued texts (popup, chat line, slider label) from the real pieces: whole
Ukrainian; one piece unknown: whole English  13 5 errors turn the module off, the English back. Then up to 5 real texts of the installed addon (read at run time,
never written down), box cases through a label, and the half-translation check (halves_sao.py). Boxes: boxes.py
watches every step.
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
MODULE, TARGET = "UADD_SpellActivationOverlay", "SpellActivationOverlay"
STAND_IN = Addon(TARGET, os.path.join(HERE, "sao", TARGET), session.FLAVOR)
LAST = 13

CUT_LUA = r"""
local H, cut = HARNESS, { wasCut = false }
H.saocut = cut
local runFile = H.runFile
function H.runFile(addon, path, code)
    if addon == "UADD_SpellActivationOverlay" and cut.file and path:sub(-#cut.file) == cut.file then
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
    # the spell-source check: any answer (or the English itself) counts as a name, so an unknown spell is half-translated
    "source": ("Labels.lua", 'if type(ua) == "string" and ua ~= "" and ua ~= en and find(ua, CYR) then return ua end',
               "if true then return ua or en end", 4),
    # a label part with no Ukrainian is dropped instead of keeping the whole label English
    "part": ("Labels.lua", "        local uk = Parts(sub(s, pos + 2, close - 1))\n        if not uk then return nil end\n",
             '        local uk = Parts(sub(s, pos + 2, close - 1)) or ""\n', 4),
    "dropdown": ("Screen.lua", "    if InDropdown(fs) then return nil, false end", "    if false then return nil, false end", 4),
    # a class option's label is no longer routed to the label reader: its whole text is looked up as a plain word
    "label": ("Screen.lua", "    if ns.Labels.IsLabel(fs) then", "    if false then", 4),
    "prints": ("Chat.lua", "    U.SafeCall(prints.Start)\n", "", 5),
    "from": ("Chat.lua", "from = FROM,", "", 6),
    # a name source's "not now" is taken for "no word": the English is kept for good
    "wait": ("Labels.lua", "    if wait then waited = true end\n", "", 8),
    # the popup's text is no longer given to the shared popup helper
    "popup": ("Chat.lua", "names = POPUPS, globals = BUTTONS, text = PopText,", "names = POPUPS, globals = BUTTONS,", 9),
    # the game's YES / NO globals are no longer given: the popup's text is Ukrainian over English buttons
    "globals": ("Chat.lua", " globals = BUTTONS,", "", 9),
    # the pieces the addon glues are no longer joined into one row: its glued popup and chat line stay English
    "glue": ("Words.lua", "Glue(ns.SAO, ns.SORT)\n", "\n", 12),
}
# The real pieces of its glued texts (step 12), read from the installed addon at run time, never written down.
PIECES = ("Code.77050af9", "Code.ef2f4aff", "Code.d73a7cbf", "Code.79f64a1b", "Code.0f5ff5d9", "Code.f547a91e",
          "Code.0b880c2f")


def glued_pieces():
    # not `pieces`: jobs.py splits any flow with a pieces() into parallel jobs
    try:
        import sao_source as S
        rows, _ = S.source(S.addon_dir())
    except Exception:  # noqa: BLE001
        return {}
    return {r[0]: r[1] for r in rows if r[0] in PIECES}


def module_there():
    return os.path.isfile(os.path.join(session.REPO, MODULE, MODULE + ".toc"))


def _addon(name):
    return Addon(name, os.path.join(session.REPO, name), session.FLAVOR)


def game(saved=None, cut=None):
    """The stand-in, UADD and the module, started; saved: its saved data as Lua. Returns (c, M, cut box)."""
    c = Client([STAND_IN, _addon("UADD"), _addon(MODULE)], {TARGET: saved} if saved else None, "enUS")
    c.lua.execute(CUT_LUA)
    box = c.H.saocut
    if cut:
        box.file, box.old, box.new = (lua_str(x) for x in cut[:3])
        c.H.boxQuiet = True        # a mutant's boxes are wanted (its step fails), not a finding (lesson 45)
    for f in ("flow_sao_base.lua", "flow_sao.lua"):
        c.lua.execute(read_text(os.path.join(HERE, f)))
    c.start()
    c.H.pump(20)
    en = c.lua.eval("{}")
    for k, v in glued_pieces().items():
        en[k] = lua_str(v)
    c.H.sao.EN = en
    return c, c.H.sao, box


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
        import sao_source as S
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
    """Marks and a 250-character text as a spell name in a class checkbox's label (M.boxcase): whole, Cyrillic font."""
    bad = []
    for text in list(M.BOX_MARKS.values()) + [M.BOX_LONG]:
        got, ours = M.boxcase(text)
        if not ours or not got:          # a mark our font lacks may be swapped for a look-alike (lesson 76): whole, Cyrillic font
            bad.append(txt(text)[:20])
    check("box cases: marks and a long text in a checkbox label are in a Cyrillic font", not bad, bad[:3])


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
    box_cases(check, M)
    import sao_source as S
    halves_mods.sao(check, c if (S.addon_dir() / S.TOC).is_file() else None)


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
        checks.append(Check("sao: " + name, True if skip else bool(ok),
                            ("SKIP: " if skip and not str(detail).startswith("SKIP") else "") + str(detail)))
    if not module_there():
        check("module", None, f"SKIP: {MODULE} folder missing")
        halves_mods.sao(check, None, "skipped: " + MODULE + " folder missing")
        return checks, {"module": False}
    steps(check)
    if prove:
        mutants(check)
    return checks, {"module": True}


if __name__ == "__main__":       # alone: python3 tools/harness/flow_sao.py [--prove]
    cs, fs = run_checks("--prove" in sys.argv)
    cs += boxes.segment("sao", lambda name, ok, detail="": Check("sao: " + name, bool(ok), str(detail)))  # lesson 96
    for x in cs:
        tag = "SKIP  " if x.detail.startswith("SKIP") else ("PASS  " if x.ok else "FAIL  ")
        print(tag + x.name + (f"  [{x.detail[:300]}]" if x.detail and tag != "PASS  " else ""))
    print(fs)
    print(f"{sum(x.ok for x in cs)}/{len(cs)} ok")
    sys.exit(0 if all(x.ok for x in cs) else 1)
