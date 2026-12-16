"""«Українська» in the Language drop-down of Leatrix Plus, Maps and Sounds (Lang.lua in each module, lesson 101), on the
drop-down stand-in (tools/harness/lea/LeaLang.lua, built by each addon's own stand-in when LEA_LANG is set).
Steps in flow_lea_lang_steps.py, helpers in flow_lea_lang.lua. Also: the three Lang.lua files are the same file.
mutants(check) cuts one fix out of Lang.lua in memory and wants its step to fail; they run with --prove.

python3 tools/harness/flow_lea_lang.py            the checks
python3 tools/harness/flow_lea_lang.py --prove    and each fix cut out: its step must FAIL (Leatrix Plus)
"""
import gc
import os
import sys

import session
from flow_lea_lang_steps import STEPS
from loader import Addon, Client, lua_str, read_text

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from flow import Check  # noqa: E402

HERE = os.path.dirname(os.path.abspath(__file__))
# kind: (module, its stand-in folder, target, stand-in global, data table, slash word, saved table)
KINDS = {
    "plus": ("UADD_LeatrixPlus", "lp", "Leatrix_Plus", "Leatrix_PlusStandIn", "LP", "lp", "LeaPlusDB"),
    "maps": ("UADD_LeatrixMaps", "lm", "Leatrix_Maps", "Leatrix_MapsStandIn", "LM", "lm", "LeaMapsDB"),
    "sounds": ("UADD_LeatrixSounds", "ls", "Leatrix_Sounds", "Leatrix_SoundsStandIn", "LS", "ls", "LeaSoundsDB"),
}

CUT_LUA = r"""
local H, cut = HARNESS, { wasCut = false }
H.leacut = cut
local runFile = H.runFile
function H.runFile(addon, path, code)
    if addon == cut.module and cut.file and path:sub(-#cut.file) == cut.file then
        local a, b = code:find(cut.old, 1, true)
        if a then code, cut.wasCut = code:sub(1, a - 1) .. cut.new .. code:sub(b + 1), true end
    end
    return runFile(addon, path, code)
end
"""

# name: (file, old text, new text, the step that must fail). Lang.lua is the same file in all three modules: Plus only.
MUTANTS = {
    "height": ("LangRow.lua","        list:SetHeight(lh + h)\n", "", 1),
    "once": ("Lang.lua", "    if not lists[list] then\n        lists[list] = P.Row", "    if true then\n        lists[list] = P.Row", 1),
    "flag": ("LangRow.lua","P.FLAG_TOP = { 0, 0x57 / 255, 0xB7 / 255 }", "P.FLAG_TOP = { 0, 0x57 / 255, 0 }", 1),
    "offface": ("Lang.lua", "    elseif kept[fs] then", "    elseif false then", 1),
    "tick": ("LangRow.lua","e.check:SetShown(picked)", "e.check:SetShown(false)", 1),
    "english": ("Lang.lua", "if v ~= 1 and v ~= ENGLISH and rows then", "if false then", 2),
    "choice": ("Lang.lua", '    db.choice = "uk"\n    local v = P.Value()', "    local v = P.Value()", 2),
    "preclick": ("Lang.lua", 'r:HookScript("PreClick", Guarded(Other))', "", 3),
    "wheel": ("Lang.lua", "if v and v ~= cur and not pressing then", "if false then", 4),
    "startall": ("Lang.lua", 'if db and cur ~= 1 and cur ~= ENGLISH then db.choice = "other" end',
                 'if db then db.choice = "other" end', 5),
    "start": ("Lang.lua", 'if db and cur ~= 1 and cur ~= ENGLISH then db.choice = "other" end', "", 6),
    "fight": ("Lang.lua", "    if U.AfterCombat(function() U.SafeCall(P.Install) end) then return end\n", "", 7),
    "cyrname": ("LangRow.lua","if ok and took and U.IsCyrFont((fs:GetFont())) then", "if true then", 8),
    "faceen": ("Lang.lua", "local s = took and P.NAME or P.EN_NAME", "local s = P.NAME", 8),
    "rows": ("LangRow.lua","    if n ~= N then return nil end\n    for v = 1, N do if not byValue[v] then return nil end end\n",
             "", 9),
}


def _addon(name):
    return Addon(name, os.path.join(session.REPO, name), session.FLAVOR)


def ready(kind):
    """Is the module's part there (Lang.lua in its TOC, Pick.Setup in its Module.lua)?"""
    mod = KINDS[kind][0]
    d = os.path.join(session.REPO, mod)
    try:
        return "LangRow.lua" in read_text(os.path.join(d, mod + ".toc")) and "Pick.Setup" in read_text(os.path.join(d, "Module.lua"))
    except OSError:
        return False


def maker(kind, cut=None, box=None):
    """G(saved=None (its language number), uadd=None (UADD's saved data), rows=None, combat=False) -> (client, M)."""
    mod, stand, target, sg, data, slash, db = KINDS[kind]

    def G(saved=None, uadd=None, rows=None, combat=False):
        sv = {}
        if saved is not None:
            sv[target] = f"{db} = {{ AddonLanguage = {saved} }}"
        if uadd:
            sv["UADD"] = uadd
        c = Client([Addon(target, os.path.join(HERE, stand, target), session.FLAVOR), _addon("UADD"), _addon(mod)],
                   sv or None, "enUS")
        c.lua.execute(CUT_LUA)
        b = c.H.leacut
        b.module = lua_str(mod)
        if cut:
            b.file, b.old, b.new = (lua_str(x) for x in cut[:3])
        c.lua.execute("LEA_LANG = { rows = %s }" % (rows or "nil"))
        for f in (os.path.join("lea", "LeaLang.lua"), "flow_lea_lang.lua"):
            c.lua.execute(read_text(os.path.join(HERE, f)))
        c.H.lea.setup(mod, sg, data, slash, db)
        if combat:
            c.H.combat = True
        c.start()
        c.H.pump(20)
        if box is not None:
            box.append(b)
        return c, c.H.lea

    def reload(c, M):
        v = str(M.dbValue())
        saved = c.dump_saved()
        return G(saved=None if v == "nil" else int(v), uadd=saved.get("UADD"))
    G.reload = reload
    return G


def same_file(check):
    for f in ("Lang.lua", "LangRow.lua"):
        texts = {k: read_text(os.path.join(session.REPO, KINDS[k][0], f)) for k in KINDS
                 if os.path.isfile(os.path.join(session.REPO, KINDS[k][0], f))}
        odd = [k for k, t in texts.items() if t != texts.get("plus")]
        check(f"{f} is the same file in Leatrix Plus, Maps and Sounds", len(texts) == 3 and not odd,
              f"found {sorted(texts)}; differ from Plus: {odd}")


def steps(check):
    for kind in KINDS:
        if not ready(kind):
            check(f"{kind}: module ready", None, f"SKIP: {KINDS[kind][0]} has no Lang.lua in its TOC / Pick.Setup yet")
            continue
        for n, fn in STEPS.items():
            try:
                fn(maker(kind), lambda name, ok, d="", k=kind: check(f"{k}: {name}", ok, d), kind)
            except Exception as e:  # noqa: BLE001
                check(f"{kind}: {n} the step ran", False, f"{type(e).__name__}: {str(e)[:300]}")
            gc.collect()


def reach(step, cut):
    bad, box = [], []

    def ck(name, ok, d=""):
        if ok is False:
            bad.append(name)
    try:
        STEPS[step](maker("plus", cut, box), ck, "plus")
    except Exception as e:  # noqa: BLE001
        bad.append(f"ran: {type(e).__name__} {str(e)[:100]}")
    was = bool(box) and bool(box[-1].wasCut)
    gc.collect()
    return not bad, was, bad


def mutants(check):
    base = {}
    for name, (f, old, new, step) in MUTANTS.items():
        n = read_text(os.path.join(session.REPO, KINDS["plus"][0], f)).count(old)
        if n != 1:
            check(f"mutant {name}: its fix is in {f} once", False, f"found {n} times")
            continue
        if step not in base:
            base[step] = reach(step, None)
        if not base[step][0]:
            check(f"mutant {name}: the base passes step {step}", False, base[step][2][:3])
            continue
        ok, was, bad = reach(step, (f, old, new))
        check(f"mutant {name}: {f} fix cut, step {step} fails", was and not ok, f"cut={was}; failing: {bad[:3]}")


def run_checks(prove=False):
    checks = []

    def check(name, ok, detail=""):
        skip = ok is None
        checks.append(Check("lea lang: " + name, True if skip else bool(ok),
                            ("SKIP: " if skip and not str(detail).startswith("SKIP") else "") + str(detail)))
    same_file(check)
    steps(check)
    if prove:
        mutants(check)
    return checks, {}


if __name__ == "__main__":
    cs, fs = run_checks("--prove" in sys.argv)
    for x in cs:
        tag = "SKIP  " if x.detail.startswith("SKIP") else ("PASS  " if x.ok else "FAIL  ")
        print(tag + x.name + (f"  [{x.detail[:300]}]" if x.detail and tag != "PASS  " else ""))
    print(f"{sum(x.ok for x in cs)}/{len(cs)} ok")
    sys.exit(0 if all(x.ok for x in cs) else 1)
