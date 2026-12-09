"""UADD_LiminalPassage on the REAL Liminal Passage (the pinned copy, run as it is on the harness game; tools/harness/lim/
LimApi gives it the game calls the stubs lack), steps in flow_lim.lua. Liminal Passage has no licence: its English is
read from the pinned copy at run time and never written here; the made-up Ukrainian is put into the module's data
by the hash of each English text (test_line: Cyrillic words, slots kept).

Steps: 1 the main window is ours, Cyrillic font, no half line  2 hold key  3 off: English and the addon's fonts
back exactly, on: ours exactly  4 chat lines (prefix + message, whole line)  5 status line in its places (footer
label, footer tooltip, Select)  6 compact mode  7 the per-second redraw: no English frame, cheap  8 the late
template window, edit boxes untouched  9 minimap button, World Map button and pin tooltips  10 glued lines and
game names (unknown name: whole English)  11 nothing sent to other players changed (/who query, whisper)
12 5 errors turn the module off, the English back. Then 5 real texts and its half-translation check.
mutants(check) cuts one fix out of the module in memory and wants its step to fail; they run with --prove.
"""
import gc
import os
import re
import sys

import halves_mods
import session
from loader import Addon, Client, lua_str, read_text, txt

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import lim_source as S  # noqa: E402
import lua_literals as LL  # noqa: E402
from flow import Check  # noqa: E402
from flow_pawn_game import test_line  # noqa: E402

HERE = os.path.dirname(os.path.abspath(__file__))
MODULE, TARGET = "UADD_LiminalPassage", "LiminalPassage"
LAST = 13
# The addon's own source lines the steps drive (file, line); their English is read from the pinned copy at run time.
REFS = {
    "c5": ("Minimap.lua", 73), "c6": ("Minimap.lua", 76), "c7": ("Minimap.lua", 76),
    "s_rest": ("Core.lua", 331), "tip_title": ("UI.lua", 351), "b_zone": ("UI.lua", 333),
    "b_compact": ("UI.lua", 222), "b_full": ("UI.lua", 363), "b_edit": ("UI.lua", 329), "b_search": ("UI.lua", 273),
    "b_template": ("UI.lua", 328), "m3": ("Map.lua", 153), "m6": ("Map.lua", 102),
    "n2": ("Minimap.lua", 40), "n3": ("Minimap.lua", 41), "n4": ("Minimap.lua", 42), "n5": ("Minimap.lua", 43),
}
# Texts that stay English by the hand-off (the addon's name, tokens, commands, template language keys): no data.
STAYS = re.compile(r"\{|Liminal|LIMINAL|^(Custom|English|Portugu.s)$|^\|c[0-9a-f]{8}")

CUT_LUA = r"""
local H, cut = HARNESS, { wasCut = false }
H.limcut = cut
local runFile = H.runFile
function H.runFile(addon, path, code)
    if addon == "UADD_LiminalPassage" and cut.file and path:sub(-#cut.file) == cut.file then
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
    "prints": ("Chat.lua", "    U.SafeCall(chat.Install)\n", "", 4),
    "late": ("Screen.lua", 'prefix = "LiminalPassage",', 'prefix = "NoSuchPrefix",', 8),
    "from": ("Chat.lua", "from = FROM,", "", 5),
    "title": ("Screen.lua", "if type(fs) == \"table\" and NameLabel(fs) then return Named(en) end", "", 12),
    "wait": ("Screen.lua", "    if wait and not uk then return nil, false end\n", "", 12),   # a "not now" kept English
}


def module_there():
    return os.path.isfile(os.path.join(session.REPO, MODULE, MODULE + ".toc"))


def pinned_there():
    return (S.addon_dir() / S.TOC).is_file()


def pinned():
    """(English literals by (file, line), [(English, made-up Ukrainian)]) read from the pinned addon."""
    a = S.addon_dir()
    by, data, i = {}, [], 0
    for f in S.files(a):
        for en, line, left, _ctx in LL.literals(a / f):
            by.setdefault((f, line), []).append(en)
            if f == "Data.lua" or left or STAYS.search(en) or not re.search(r"[A-Za-z]{3}", en):
                continue
            uk = test_line(en, i)
            i += 1
            if uk != en:
                data.append((en, uk))
    return by, data


def _addon(name):
    return Addon(name, os.path.join(session.REPO, name), session.FLAVOR)


def game(cut=None):
    """LimApi, the real Liminal Passage, UADD and the module, started. Returns (c, M, cut box)."""
    by, data = pinned()
    c = Client([Addon("LimApi", os.path.join(HERE, "lim", "LimApi"), session.FLAVOR),
                Addon(TARGET, str(S.addon_dir()), session.FLAVOR), _addon("UADD"), _addon(MODULE)], None, "enUS")
    c.lua.execute(CUT_LUA)
    box = c.H.limcut
    if cut:
        box.file, box.old, box.new = (lua_str(x) for x in cut[:3])
    c.lua.execute(read_text(os.path.join(HERE, "flow_lim.lua")))
    c.lua.execute(read_text(os.path.join(HERE, "flow_lim2.lua")))      # steps 5-12 (the 300-line budget)
    c.lua.execute(read_text(os.path.join(HERE, "flow_lim3.lua")))      # step 13: row titles through U.NameText
    c.start()
    c.H.pump(20)
    M = c.H.lim
    T = c.lua.table_from
    for name, (f, line) in REFS.items():
        M.ref(name, T([lua_str(x) for x in by.get((f, line), [])]))
    M.load(T([T([lua_str(en), lua_str(uk)]) for en, uk in data]))
    return c, M, box


def shown():
    """For the chaos recipe: the game with the made-up Ukrainian shown in the main window."""
    c, M, _ = game()
    M.setup()
    return c


def results(M, n):
    return [(txt(r[1]), r[2], txt(r[3]) if r[3] is not None else "") for r in M.R[n]().values()]


def real_keys(check, M):
    name = "real texts of the addon show our data"
    try:
        rows, why = S.source(S.addon_dir())
    except BaseException as e:  # noqa: BLE001
        return check(name, None, f"SKIP: module data not ready ({type(e).__name__})")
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
        return check(name, None, f"SKIP: no real Ukrainian row yet ({why})")
    check(name, not bad, f"{n} real texts; wrong: {bad}")


def refs_check(check):
    by, _ = pinned()
    for name, (f, line) in REFS.items():
        check(f"ref {name}: {f}:{line} still has a text (pin drift)", bool(by.get((f, line))), "")


def steps(check):
    if not pinned_there():
        return check("pinned Liminal Passage", None, "SKIP: local/addons-pinned/LiminalPassage missing (pin_addons.py)")
    refs_check(check)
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
    halves_mods.lim(check, c)


def reach(step, cut=None):
    """Steps 1..step on a fresh game; returns (all passed, cut applied, failing names)."""
    c, M, box = game(cut)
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
        checks.append(Check("lim: " + name, True if skip else bool(ok),
                            ("SKIP: " if skip and not str(detail).startswith("SKIP") else "") + str(detail)))
    if not module_there():
        check("module", None, f"SKIP: {MODULE} folder missing")
        halves_mods.lim(check, None, "skipped: " + MODULE + " folder missing")
        return checks, {"module": False}
    steps(check)
    if prove and pinned_there():
        mutants(check)
    return checks, {"module": True}


if __name__ == "__main__":       # alone: python3 tools/harness/flow_lim.py [--prove]
    cs, fs = run_checks("--prove" in sys.argv)
    for x in cs:
        tag = "SKIP  " if x.detail.startswith("SKIP") else ("PASS  " if x.ok else "FAIL  ")
        print(tag + x.name + (f"  [{x.detail[:300]}]" if x.detail and tag != "PASS  " else ""))
    print(fs)
    print(f"{sum(x.ok for x in cs)}/{len(cs)} ok")
    sys.exit(0 if all(x.ok for x in cs) else 1)
