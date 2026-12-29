"""UADD_LeatrixPlus on a stand-in for Leatrix Plus (tools/harness/lp: made-up English), steps in flow_lp.lua.
new_module: UADD_LeatrixPlus short=lp licence=none key=lp target=Leatrix_Plus

Steps: 1 the walk is ours, in a Cyrillic font (title, tab, button, a checkbox with its glued "*", a fixed-name frame);
another addon's window in UISpecialFrames with the same English stays English  2 the hold key gives the English, ours
on release  3 off: English, font and print too; on: ours  4 a panel made after login (random name)  5 a print with
no prefix: ours; the same text from another addon left alone; a line with a game name stays whole English  6 tooltips:
a glued tip (text, "|n|n* ", reload note) whole ours, whole English when a piece has no Ukrainian, from other code,
held, off  7 combat: nothing is walked in a fight, a panel made in one and "on" in one are ours when it ends  8 5
errors turn the module off, the English back  9 up to 5 real texts of the installed addon (read at run time, never
written down)  10 its own language is another one (saved data): the module is off, says so  11 a hidden page walked
when shown, the settings canvas  12 its language Automatic (1): on  13 its durability line (two real words
read from the addon at run time): ours for 1-3 digits, a broken shape whole English  14 a panel made later copies
our Ukrainian reload note into a new label: shown in a Cyrillic font, no boxes; held and off English  15 a typed
minimap list name equal to a text of ours stays as typed  16 a sibling addon's window in its name shape (made by that
addon's file, in UISpecialFrames) stays English  17 its search box: the hint ours, the typed text as typed (13-17 each
in a game of its own). No half-translation run: its
templates hold only free names and numbers (NO_SLOTS in halves_cover.py).
Boxes: boxes.py watches every step.
mutants(check) cuts one fix out of the module in memory and wants its step to fail; they run with --prove.
"""
import gc
import os
import sys

import session
from loader import Addon, Client, lua_str, read_text, txt

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from flow import Check  # noqa: E402

HERE = os.path.dirname(os.path.abspath(__file__))
MODULE, TARGET = "UADD_LeatrixPlus", "Leatrix_Plus"
STAND_IN = Addon(TARGET, os.path.join(HERE, "lp", TARGET), session.FLAVOR)
LAST = 8                                     # the steps in the main game; 9 real texts; 10, 11, 12 each in a game of its own
OTHER = "LeaPlusDB = { AddonLanguage = 8 }"  # Leatrix Plus set to another language (8: the 7th in its list)
AUTO = "LeaPlusDB = { AddonLanguage = 1 }"

CUT_LUA = r"""
local H, cut = HARNESS, { wasCut = false }
H.lpcut = cut
local runFile = H.runFile
function H.runFile(addon, path, code)
    if addon == "UADD_LeatrixPlus" and cut.file and path:sub(-#cut.file) == cut.file then
        local a, b = code:find(cut.old, 1, true)
        if a then code, cut.wasCut = code:sub(1, a - 1) .. cut.new .. code:sub(b + 1), true end
    end
    return runFile(addon, path, code)
end
"""

# name: (file, old text, new text, the step that must fail)
MUTANTS = {
    "font": ("Screen.lua", "    font = true,", "    font = false,", 1),
    "owner": ("Screen.lua", 'if type(f) == "table" and Its(f, name) then Take(list, f, name) end',
              "Take(list, f, name)", 16),
    "title": ("Screen.lua", "local ok, yes = pcall(Main, f)", "local ok, yes = true, false", 1),
    "stack": ("Screen.lua", "if not made[name] and U.CalledFrom(FROM) then made[name] = true end", "", 4),
    "skipcard": ("Screen.lua", 'local SKIP_PREFIX = { "LeaPlusGlobalInfoCard", "LeaPlusGlobalFlare", "LeaPlusGlobalKey" }',
                 "local SKIP_PREFIX = {}", 1),
    "star": ("Words.lua", "if byte(s, -1) == 42 then", "if false then", 1),
    "remove": ("Module.lua", "    U.SafeCall(Screen.Remove)\n", "", 3),
    "late": ("Screen.lua", "if made[name] and ns.On and ns.On() then W.Later() end", "", 4),
    "chat": ("Chat.lua", "    U.SafeCall(chat.Install)\n", "", 5),
    "chatfrom": ("Chat.lua", "U.ChatLines({ from = FROM,", "U.ChatLines({", 5),
    "white": ("Words.lua", 'if not find(value, "%a") or (', "if true or (", 5),
    "tipfrom": ("Chat.lua", 'tips = { "GameTooltip" }, from = FROM,', 'tips = { "GameTooltip" },', 6),
    "note": ("Words.lua", 'if sub(s, 1, 2) == "* " then\n        local inner', 'if false then\n        local inner', 6),
    "pipen": ("Words.lua", 'if uk == nil and find(s, "|n", 1, true) then uk = Lines(s, "|n") end', "", 6),
    "fight": ("Module.lua", 'and InCombatLockdown() then waited = true end', 'and InCombatLockdown() then waited = false end', 7),
    "fault": ("Words.lua", 'if U.Fault then pcall(U.Fault, "lp", tostring(uk)) end', "", 8),
    "shown": ("Screen.lua", "if ok and open then pcall(S.W.Walk, f) end", "if false then pcall(S.W.Walk, f) end", 11),
    "durend": ("Words.lua", "or Key(tail) ~= DUR_B then return nil end", "then return nil end", 13),
    "durslots": ("Words.lua", 'slots = at and ns.Slots.Tail(sub(s, at + 2), Whole)', "slots = nil", 13),
    "durhalf": ("Slots.lua", "if not slot or not value then return nil end",
                "slot, value = slot or sub(list, pos, at - 1), value or sub(list, at + 2, e - 1)", 13),
    "durtip": ("Words.lua", "if ns.Slots.One(s) or ns.LP[Key(s)] ~= nil then return true end",
               "if ns.LP[Key(s)] ~= nil then return true end", 13),
    "durnum": ("Words.lua", "if d == e or d < 3 or e - d > 3 or", "if d == e or d < 3 or", 13),
    "lang": ("Module.lua", "return choice == nil or choice == 1 or choice == 2", "return true", 10),
    "copy": ("Screen.lua", "local ok, err = pcall(Copies, f)", "local ok, err = true, nil", 14),
    "token": ("Screen.lua", 'or (rawget(row, "entryName") == nil and rawget(row, "entryToken") == nil) then',
              'or rawget(row, "entryName") == nil then', 15),
    "hints": ("Screen.lua", "    hints = true,", "    hints = false,", 17),
}


def module_there():
    return os.path.isfile(os.path.join(session.REPO, MODULE, MODULE + ".toc"))


def _addon(name):
    return Addon(name, os.path.join(session.REPO, name), session.FLAVOR)


def game(saved=None, cut=None):
    """The stand-in, UADD and the module, started; saved: its saved data as Lua. Returns (c, M, cut box)."""
    c = Client([STAND_IN, _addon("UADD"), _addon(MODULE)], {TARGET: saved} if saved else None, "enUS")
    c.lua.execute(CUT_LUA)
    box = c.H.lpcut
    if cut:
        box.file, box.old, box.new = (lua_str(x) for x in cut[:3])
    c.lua.execute(read_text(os.path.join(HERE, "flow_lp.lua")))
    c.lua.execute(read_text(os.path.join(HERE, "flow_lp2.lua")))
    c.start()
    c.H.pump(20)
    return c, c.H.lp, box


def durability_words():
    """The three real words of its durability line (the last: broken), read from the installed addon at run time (None: not readable)."""
    try:
        import lp_source as S
        rows, _ = S.source(S.addon_dir())
    except (Exception, SystemExit):  # noqa: BLE001
        return None
    en = {r[0]: r[1] for r in rows}
    got = [en.get("Code." + h) for h in ("127ff946", "5312a87e", "aa211a66")]
    return got if all(got) else None


def shown():
    """For the chaos recipe: the game with the made-up Ukrainian shown in its windows."""
    c, M, _ = game()
    M.inject()
    M.late()
    M.wait(0.5)
    return c


def results(M, n):
    if n == 13:
        words = durability_words()
        if words:
            M.dur(*[lua_str(w) for w in words])
    f = M.R.lang if n == 10 else M.R.pages if n == 11 else M.R.auto if n == 12 else M.R[n]
    return [(txt(r[1]), r[2], txt(r[3]) if r[3] is not None else "") for r in f().values()]


def real_keys(check, M):
    name = "9 real texts of the addon show our data"
    try:
        import lp_source as S
        rows, why = S.source(S.addon_dir())
    except (Exception, SystemExit) as e:  # noqa: BLE001  (lp_rules ends the run when its batches are not set)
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
    del c
    for n, saved in ((11, None), (10, OTHER), (12, AUTO)):
        c, M, _ = game(saved)
        try:
            for name, ok, detail in results(M, n):
                check(f"{n} {name}", ok, detail)
        except Exception as e:  # noqa: BLE001
            check(f"{n} the step ran", False, str(e)[:300])
        del c
    for n in (13, 14, 15, 16, 17):
        c, M, _ = game()
        try:
            for name, ok, detail in results(M, n):
                check(f"{n} {name}", ok, detail)
        except Exception as e:  # noqa: BLE001
            check(f"{n} the step ran", False, str(e)[:300])
        del c


def reach(step, cut=None):
    """Steps 1..step on a fresh game (10 and up: that step alone); returns (all passed, cut applied, failing names)."""
    c, M, box = game({10: OTHER, 12: AUTO}.get(step), cut)
    bad = []
    try:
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
        checks.append(Check("lp: " + name, True if skip else bool(ok),
                            ("SKIP: " if skip and not str(detail).startswith("SKIP") else "") + str(detail)))
    if not module_there():
        check("module", None, f"SKIP: {MODULE} folder missing")
        return checks, {"module": False}
    steps(check)
    if prove:
        mutants(check)
    return checks, {"module": True}


if __name__ == "__main__":       # alone: python3 tools/harness/flow_lp.py [--prove]
    cs, fs = run_checks("--prove" in sys.argv)
    for x in cs:
        tag = "SKIP  " if x.detail.startswith("SKIP") else ("PASS  " if x.ok else "FAIL  ")
        print(tag + x.name + (f"  [{x.detail[:300]}]" if x.detail and tag != "PASS  " else ""))
    print(fs)
    print(f"{sum(x.ok for x in cs)}/{len(cs)} ok")
    sys.exit(0 if all(x.ok for x in cs) else 1)
