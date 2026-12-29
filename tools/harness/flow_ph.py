"""UADD_PriceHead on the real pinned PriceHead (MIT), with a made-up game around it (tools/harness/ph/game.lua
and ph/window.lua); steps in flow_ph.lua, flow_ph_windows.lua, _chat.lua, _page.lua and _set.lua. SKIP when the addon is not there.
new_module: UADD_PriceHead short=ph licence=mit key=ph target=PriceHead

Steps: 1 lines of others that begin "PH " stay; /ph why with no item  2 the load-prices button and its tip
3 item tooltip, every line kind  4 Shift: stack totals, disenchant parts  5 suffix variants  6 last price
7 recipe tooltips  8 the profession window's line, two updates, hold, off, on  9 /ph help, /ph debug, switch replies
10 /ph why  11 save button  12 /ph status  13 scan and autosync lines  14 a shown tooltip: hold, off, on
15 /uadd audit ph shots  The window: 16 gold page  17 trades  18 inventory, bank  19 settings, a fight, idle
20 the price after a loot line. Boxes: boxes.py watches every step; box_cases puts marks in a game name.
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
import addons_path  # noqa: E402
from flow import Check  # noqa: E402

HERE = os.path.dirname(os.path.abspath(__file__))
MODULE, TARGET = "UADD_PriceHead", "PriceHead"
LAST = 20
ALONE = 16                       # from this step on each needs none of the steps before it

CUT_LUA = r"""
local H, cut = HARNESS, { wasCut = false }
H.phcut = cut
local runFile = H.runFile
function H.runFile(addon, path, code)
    if addon == "UADD_PriceHead" and cut.file and path:sub(-#cut.file) == cut.file then
        local a, b = code:find(cut.old, 1, true)
        if a then code, cut.wasCut = code:sub(1, a - 1) .. cut.new .. code:sub(b + 1), true end
    end
    return runFile(addon, path, code)
end
"""

# name: (file, old text, new text, the step that must fail)
MUTANTS = {
    "from": ("Tooltip.lua", "if not s.CalledFrom(FROM) then return end", "", 1),
    "roots": ("Screen.lua", '"PriceHeadSaveButton" }', '"NoSuchButton" }', 2),
    "rate": ("Words.lua", "value = Bare(value) and value or Rate(value)", "value = Bare(value) and value", 3),
    "times": ("Words.lua", 'match(label, "^(.*) " .. TIMES .. "$")', "nil", 4),
    "noprice": ("Words.lua", "P.Exact(label) or NoPrice(label)", "P.Exact(label)", 7),
    "line": ("Screen.lua", "            W.Hook(fs)\n", "", 8),
    "init": ("Screen.lua", '    hooksecurefunc(form, "Init", ns.Guard(Soon))\n', "", 8),
    "retry": ("Screen.lua", "C_Timer.After(RETRY, ns.Guard(Again))", "", 8),
    "others print": ("Chat.lua", "if not uk or not (Words.Branded(s) or U.CalledFrom(PRINTER)) then", "if not uk then", 1),
    "colour name": ("Words.lua", 'if not c then _, c = find(a, "^|cn[^:|]+:", i) end', "", 4),
    "fight end": ("Module.lua", "        if not waited then return end\n", "        if waited then return end\n", 11),
    "window": ("Screen.lua", '"PriceHeadWindow", "PriceHeadSaveButton"', '"PriceHeadSaveButton"', 16),
    "new text": ("Screen.lua", "    U.OnNewFontString(NewText)\n", "", 16),
    "place": ("Screen.lua", 'return cells[1] == fs and "cell" or nil', "return nil", 17),
    "fit hint": ("Fit.lua", "f:SetWidth(Wide(f.label) + 24)", "", 16),
    "fit choice": ("Fit.lua", "b:SetWidth(b.wide)", "", 16),
    "fit all": ("Fit.lua", "    all, redraw = true, true\n", "", 16),
    "loot": ("Module.lua", "    U.SafeCall(Loot.Install)\n", "", 20),
    "loot off": ("Loot.lua", 'if type(remove) == "function" then remove(EVENT, Filter) end', "", 20),
    "loot sample": ("Words.lua", "return ns.WindowWords and ns.WindowWords.Tail(s) or nil end", "return nil end", 19),
    "loot half": ("WindowWords.lua", "if not word or not GameOurs(sub(s, 1, a - 1)) then", "if not word then", 20),
    "loot held": ("Loot.lua", "if not s or not ns.WordsWanted() then", "if not s then", 20),
    "switch": ("ChatWords.lua", "Whole(x) or Values(x) or Switch(x)", "Whole(x) or Values(x)", 9),
    "prints": ("Module.lua", "    U.SafeCall(Chat.Install)\n", "", 9),
    "prompt off": ("Module.lua", "    U.SafeCall(Screen.Remove)\n", "", 11),
    "held": ("Tooltip.lua", "Each(ns.WordsWanted() and Show or Hold)", "Each(Show)", 14),
    "tips off": ("Module.lua", "    U.SafeCall(Tooltip.Remove)\n", "", 14),
}


def target_dir():
    return os.path.join(str(addons_path.addons_dir()), TARGET)


def module_there():
    return os.path.isfile(os.path.join(session.REPO, MODULE, MODULE + ".toc"))


def _addon(name):
    return Addon(name, os.path.join(session.REPO, name), session.FLAVOR)


def game(saved=None, cut=None):
    """PriceHead, UADD and the module, started; saved: PriceHead's saved data as Lua. Returns (c, M, cut box)."""
    real = Addon(TARGET, target_dir(), session.FLAVOR)
    c = Client([real, _addon("UADD"), _addon(MODULE)], {TARGET: saved} if saved else None, "enUS")
    c.lua.execute(CUT_LUA)
    box = c.H.phcut
    if cut:
        box.file, box.old, box.new = (lua_str(x) for x in cut[:3])
    for f in ("game.lua", "window.lua"):
        c.lua.execute(read_text(os.path.join(HERE, "ph", f)))
    for f in ("flow_ph.lua", "flow_ph_windows.lua", "flow_ph_chat.lua", "flow_ph_page.lua", "flow_ph_set.lua"):
        c.lua.execute(read_text(os.path.join(HERE, f)))
    c.start()
    c.H.pump(20)
    return c, c.H.ph, box


def shown():
    """For the chaos recipe: the game with a tooltip, the profession window's line and PriceHead's window shown, each
    of its pages opened once (the inventory last)."""
    c, M, _ = game()
    c.lua.execute("local G, w = HARNESS.phg, HARNESS.ph.win w.Start() for _, p in ipairs({ 'gold', 'settings', 'trades', "
                  "'inventory' }) do w.Go(p) end G.form(8003) G.item(1001)")
    M.wait(0.5)
    return c


def results(M, n):
    return [(txt(r[1]), r[2], txt(r[3]) if r[3] is not None else "") for r in M.R[n]().values()]


AUDIT_LUA = r"""
local H = HARNESS
local out = {}
local function Res(name, ok, d) out[#out + 1] = { name, ok and true or false, d ~= nil and tostring(d) or "" } end
HARNESS.ph.inject()
local opt = {}
for k, v in pairs(PriceHeadDB.opt) do opt[k] = tostring(v) end
H.reloadRequested = nil
SlashCmdList.UADD("audit ph shots")
H.pump(6000, function() return not UADD.SelfTestBusy() end, 0.05)
local rec = UADD.SelfTestLast()
local m = rec and rec.modules and rec.modules.ph
Res("audit ran to the end", rec and rec.done and not rec.err, rec and rec.err)
Res("audit of ph", m and not m.err and not m.skip, m and (tostring(m.err) .. " " .. tostring(m.skip)))
Res("audit opened its pages", m and (m.pages or 0) >= 3, m and m.pages)
Res("audit pressed no reload", not H.reloadRequested, "")
local same = true
for k, v in pairs(PriceHeadDB.opt) do if opt[k] ~= tostring(v) then same = false end end
for k in pairs(opt) do if PriceHeadDB.opt[k] == nil then same = false end end
Res("audit left the settings", same, "")
return out
"""


def audit(c):
    return [(txt(r[1]), r[2], txt(r[3])) for r in c.lua.execute(AUDIT_LUA).values()]


def step_results(c, M, n):
    return audit(c) if n == 15 else results(M, n)


def box_cases(check, M):
    """A game name with marks the fonts may lack, and a long one, through the profession window and a recipe tooltip."""
    bad = []
    for case in M.BOX_CASES.values():
        for text in list(M.BOX_MARKS.values()) + [case.text]:
            got, ours = M.boxcase(text)
            if not got or not ours:
                bad.append(f"{txt(case.at)}:{txt(text)[:12]}")
    check("box cases: a game name with marks in the window and a tooltip is in a Cyrillic font", not bad, bad[:3])


def real_keys(check):
    name = "every source row of the addon has our data"
    try:
        import ph_source as S
        rows, why = S.source(S.addon_dir())
    except Exception as e:  # noqa: BLE001
        return check(name, None, f"SKIP: addon not readable ({type(e).__name__}: {e})")
    if not rows:
        return check(name, None, f"SKIP: no rows ({why})")
    c, M, _ = game()
    M.inject()
    missing = c.lua.eval("function(en) return HARNESS.ns.UADD_PriceHead.PH['Code.' .. UADD.Hash(en)] == nil end")
    bad = [row[0] for row in rows if missing(lua_str(row[1]))]
    check(name, not bad, f"{len(rows)} rows; without ours: {bad[:5]}")


def steps(check):
    c, M, _ = game()
    for n in range(1, LAST + 1):
        try:
            res = step_results(c, M, n)
        except Exception as e:  # noqa: BLE001
            check(f"{n} the step ran", False, str(e)[:300])
            continue
        for name, ok, detail in res:
            check(f"{n} {name}", ok, detail)
    errors = c.errors()
    check("no errors in the game", not errors, list(errors)[:3])
    del c
    c, M, _ = game()
    box_cases(check, M)
    del c
    real_keys(check)
    import ph_source as S
    c, _, _ = game()
    halves_mods.ph(check, c if (S.addon_dir() / S.TOC).is_file() else None)


def reach(step, cut=None):
    """Steps 1..step (from ALONE on: that step only) on a fresh game; returns (all passed, cut applied, failing names)."""
    c, M, box = game(None, cut)
    bad = []
    try:
        for n in range(step if step >= ALONE else 1, step + 1):
            bad += [f"{n} {name}" for name, ok, _ in step_results(c, M, n) if ok is False]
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
        base_bad = set(base[step][2])
        ok, was, bad = reach(step, (f, old, new))
        new_bad = [b for b in bad if b not in base_bad]
        check(f"mutant {name}: {f} fix cut, step {step} fails", was and new_bad, f"cut={was}; new failures: {new_bad[:3]}")


def run_checks(prove=False):
    """Every check of this file. Returns (checks, facts)."""
    checks = []

    def check(name, ok, detail=""):
        skip = ok is None
        checks.append(Check("ph: " + name, True if skip else bool(ok),
                            ("SKIP: " if skip and not str(detail).startswith("SKIP") else "") + str(detail)))
    missing = f"{MODULE} folder" if not module_there() else (None if os.path.isdir(target_dir()) else TARGET)
    if missing:
        check("module", None, f"SKIP: {missing} missing")
        halves_mods.ph(check, None, "skipped: " + missing + " missing")
        return checks, {"module": False}
    steps(check)
    if prove:
        mutants(check)
    return checks, {"module": True}


if __name__ == "__main__":       # alone: python3 tools/harness/flow_ph.py [--prove]
    cs, fs = run_checks("--prove" in sys.argv)
    cs += boxes.segment("ph", lambda name, ok, detail="": Check("ph: " + name, bool(ok), str(detail)))  # lesson 96
    for x in cs:
        tag = "SKIP  " if x.detail.startswith("SKIP") else ("PASS  " if x.ok else "FAIL  ")
        print(tag + x.name + (f"  [{x.detail[:600]}]" if x.detail and tag != "PASS  " else ""))
    print(fs)
    print(f"{sum(x.ok for x in cs)}/{len(cs)} ok")
    sys.exit(0 if all(x.ok for x in cs) else 1)
