"""UADD_Details on a stand-in for Details! Damage Meter (tools/harness/dt: made-up English), steps in flow_dt.lua.
new_module: UADD_Details short=dt licence=arr key=dt target=Details

The stand-in: a main window (title bar text and bars in fonts without Cyrillic), a Cooltip (AddLine, refilled at each
hover, its font set after a language probe), an options window built at its first open with hidden pages and DF-like
label, dropdown, slider and tip, a report window and builder that sends lines by the global SendChatMessage, and a print
with extra empty values (as Details:Msg). Each drawn text must be whole Ukrainian or whole English, in a font that has
its letters; the addon's own font is back on off (lessons 18, 32, 45).
Steps: 1 the walk is ours, in a Cyrillic font  2 the hold key gives the English, ours on release  3 off: English, every
font and a print; on: ours  4 a window made later; its own font file (no Cyrillic) set by hand after our text,
now and a second later, on the title and a detached window (box case of 2026-12-09)  5 a print with its prefix  6 a tooltip line from its files, Cooltip
lines refilled at hover, held and off  7 options built at the first open, hidden pages shown later, dropdown rows,
slider, tip  8 options: held, released, off, on  9 report: a sent line stays English (on, held, off)  10 combat: secret
values, on in a fight  11 box cases  12 5 errors turn the module off, the English back.  13 (a fresh game) options and
report built while the key is held (lesson 71)  15 (a fresh game) the tools window: its Spell List (a list page made at a
click, its text boxes left alone) and its status bar (an author line glued around a name, a label)  16 (a fresh game)
game names in its rows (flow_dt_names.lua): the bar tooltip's spell and target rows, the breakdown's sections, the
segments menu, by each row's source; a pet's and a player's name as typed; held, off, a "not now". Then up to 5 real texts of the installed addon (read at run time, never
written down) and its half-translation check (halves_dt.py). Boxes: boxes.py watches every step.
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
MODULE, TARGET = "UADD_Details", "Details"
STAND_IN = Addon(TARGET, os.path.join(HERE, "dt", TARGET), session.FLAVOR)
LAST = 12
FRESH = (13, 14, 15, 16)        # each runs first on a game of its own

CUT_LUA = r"""
local H, cut = HARNESS, { wasCut = false }
H.dtcut = cut
local runFile = H.runFile
function H.runFile(addon, path, code)
    if addon == "UADD_Details" and cut.file and path:sub(-#cut.file) == cut.file then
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
    "window2": ("Screen.lua", 'local INDEXED = { "DetailsBaseFrame", ', "local INDEXED = { ", 4),
    "prints": ("Chat.lua", "    U.SafeCall(WrapMsg)\n", "", 5),
    "from": ("Chat.lua", "from = FROM,", "", 6),
    "cool_host": ("Cooltip.lua", "        if not Ours() then return nil, false end\n", "", 6),
    "cool_font": ("Cooltip.lua", "        if uk then pcall(HookFont, fs) end\n", "", 10),
    "page": ("Screen.lua", 'U.HookScript(f, "OnShow", ns.Guard(function(page) PageShown(page) end))', "", 7),
    "setfont": ("Screen.lua", "        if uk then pcall(HookFont, fs) end\n", "", 4),
    "glue": ("Words.lua", "return Part(s) or Glued(s, 1)", "return Part(s)", 11),
    "bars": ("Screen.lua", '"DetailsOptionsWindow", "DetailsReportWindow",', '"DetailsOptionsWindow", "DetailsRowFrame1", "DetailsReportWindow",', 1),
    "forge": ("Screen.lua", 'find(name, "^DetailsRaidHistoryWindow") or find(name, "^DetailsAPI2Frame")',
              'find(name, "^DetailsRaidHistoryWindow") or find(name, "^DetailsForgePanel") or find(name, "^DetailsAPI2Frame")', 15),
    "forge_page": ("Screen.lua", '"DetailsAttributeStringInstance", "DetailsForge" }', '"DetailsAttributeStringInstance" }', 15),
    "names_row": ("Screen.lua", "if not uk then uk, wait = ns.Names.Row(en, fs) end", "", 16),
    "names_session": ("Cooltip.lua", "if not uk then uk = ns.Names.Session(en) end", "", 16),
    "names_kind": ("Names.lua", 'return row.data ~= nil and "npc" or "spell"', 'return { "spell", "npc" }', 16),
    "names_mob": ("Names.lua", "return d.isMob == true end", "return true end", 16),
    "names_tail": ("Names.lua", "if find(tail, p) then return pre, name, tail end", "if find(tail, p) then return pre, en, \"\" end", 16),
    "names_wait": ("Screen.lua", "return uk, not wait ", "return uk ", 16),
}


def module_there():
    return os.path.isfile(os.path.join(session.REPO, MODULE, MODULE + ".toc"))


def _addon(name):
    return Addon(name, os.path.join(session.REPO, name), session.FLAVOR)


def game(saved=None, cut=None):
    """The stand-in, UADD and the module, started; saved: its saved data as Lua. Returns (c, M, cut box)."""
    c = Client([STAND_IN, _addon("UADD"), _addon(MODULE)], {TARGET: saved} if saved else None, "enUS")
    c.lua.execute(CUT_LUA)
    box = c.H.dtcut
    if cut:
        box.file, box.old, box.new = (lua_str(x) for x in cut[:3])
    c.lua.execute(read_text(os.path.join(HERE, "flow_dt.lua")))
    c.lua.execute(read_text(os.path.join(HERE, "flow_dt_ui.lua")))
    c.lua.execute(read_text(os.path.join(HERE, "flow_dt_names.lua")))
    c.start()
    c.H.pump(20)
    return c, c.H.dt, box


def shown():
    """For the chaos recipe: the game with the made-up Ukrainian shown in its windows."""
    c, M, _ = game()
    M.inject()
    M.late()
    c.lua.execute("local S = DetailsStandIn S.OpenOptions() S.OpenReport() S.Select(2) S.opt.drop:Open() S.Hover(1) S.Unhover(1)")
    M.wait(0.5)
    return c


def results(M, n):
    return [(txt(r[1]), r[2], txt(r[3]) if r[3] is not None else "") for r in M.R[n]().values()]


def real_keys(check, M):
    name = "real texts of the addon show our data"
    try:
        import dt_source as S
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
    for n in FRESH:
        c, M, _ = game()
        for name, ok, detail in results(M, n):
            check(f"{n} {name}", ok, detail)
        del c
    c, M, _ = game()
    real_keys(check, M)
    import dt_source as S
    halves_mods.dt(check, c if (S.addon_dir() / S.TOC).is_file() else None)


def reach(step, cut=None):
    """Steps 1..step on a fresh game (the earlier ones only set the state); returns (step passed, cut applied, its failing names)."""
    c, M, box = game(None, cut)
    bad = []
    try:
        for n in ([step] if step in FRESH else range(1, step + 1)):
            got = [f"{n} {name}" for name, ok, _ in results(M, n) if ok is False]
            bad = got if n == step else bad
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
        checks.append(Check("dt: " + name, True if skip else bool(ok),
                            ("SKIP: " if skip and not str(detail).startswith("SKIP") else "") + str(detail)))
    if not module_there():
        check("module", None, f"SKIP: {MODULE} folder missing")
        halves_mods.dt(check, None, "skipped: " + MODULE + " folder missing")
        return checks, {"module": False}
    steps(check)
    if prove:
        mutants(check)
    return checks, {"module": True}


if __name__ == "__main__":       # alone: python3 tools/harness/flow_dt.py [--prove]
    cs, fs = run_checks("--prove" in sys.argv)
    for x in cs:
        tag = "SKIP  " if x.detail.startswith("SKIP") else ("PASS  " if x.ok else "FAIL  ")
        print(tag + x.name + (f"  [{x.detail[:300]}]" if x.detail and tag != "PASS  " else ""))
    print(fs)
    print(f"{sum(x.ok for x in cs)}/{len(cs)} ok")
    sys.exit(0 if all(x.ok for x in cs) else 1)
