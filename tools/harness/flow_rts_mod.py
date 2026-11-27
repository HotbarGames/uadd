"""H2: the module checks of flow_rts.py, on the real UADD_RoadToSixty (steps in flow_rts_mod.lua), and its mutants.

module_check(n, check, c, M) runs step n in the module's game. Step 1 also puts up to 5 real texts of the
installed addon (read at run time, never written down) on the title and wants the module's own Ukrainian.
mutants(check) cuts one guard out of the module in memory (as flow_dci_mut.py) and wants a step to fail.
"""
import gc
import os

from loader import lua_str, read_text, txt

HERE = os.path.dirname(os.path.abspath(__file__))
MODULE = "UADD_RoadToSixty"

CUT_LUA = r"""
local H, cut = HARNESS, { wasCut = false }
H.rtscut = cut
local runFile = H.runFile
function H.runFile(addon, path, code)
    local core = cut.file and cut.file:match("^UADD:(.+)$")          -- "UADD:<file>": a file of the core
    if cut.file and (core and addon == "UADD" and path == core
        or not core and addon == "UADD_RoadToSixty" and path:sub(-#cut.file) == cut.file) then
        local a, b = code:find(cut.old, 1, true)
        if a then code, cut.wasCut = code:sub(1, a - 1) .. cut.new .. code:sub(b + 1), true end
    end
    return runFile(addon, path, code)
end
"""

# name: (file, old text, new text, the step that must fail)
MUTANTS = {
    "prefix": ("Chat.lua", "if #s > #p and sub(s, 1, #p) == p then", "if true then", 10),
    "from": ("Chat.lua", "from = FROM,", "", 10),
    "nameslot": ("Words.lua", 'ns.SORT[k] == "f"', "true", 6),
    "font": ("Screen.lua", "font = true,", "font = false,", 5),
    "remove": ("Module.lua", "    U.SafeCall(Screen.Remove)\n", "", 4),
    "fault": ("Words.lua", "local ok, uk = pcall(Look, s)", "local ok, uk = true, Look(s)", 13),
    "glue": ("Words.lua", "(c == 39 and FreeName(before))", "nil", 7),
    # 2026-11-27: a character's name of two words inside a text (a joined row)
    "twoname": ("Words.lua", "out = Named(s, a, e2, true)", "out = nil", 7),
    # fixes of 2026-11-22 (A-F)
    "popup": ("Words.lua", "return Whole(s) or NameSlot(s) or Lines(s)", "return Whole(s) or Lines(s)", 10),
    "mark": ("Words.lua", 'while e >= a and find(s, "^[%?!%.,]", e) do e = e - 1 end', "", 10),
    "spaced": ("Chat.lua", "local PREFIXES = { PREFIX, SPACED }", "local PREFIXES = { PREFIX }", 10),
    "canvas": ("Screen.lua", "if not f then f = Container(cat) end", "", 1),
    "names": ("Screen.lua", "if type(fs) == \"table\" and NameLabel(fs) then return nil, false end", "", 7),
    # the hold key (2026-11-27, lesson 32): a popup's font given back while held; its record dropped while ours is on
    "holdback": ("Chat.lua", "    if type(fs) == \"table\" then U.CyrUnfix(fs, saved) end",
                 "    if type(fs) == \"table\" then U.FontsForced(U.CyrUnfix, fs, saved) end", 10),
    "holdrecord": ("Chat.lua", "    if type(fs) == \"table\" then U.CyrUnfix(fs, saved) end",
                   "    local was = type(fs) == \"table\" and saved[fs] saved[fs] = nil if was then U.FontBack(fs, was) end", 10),
    # lesson 46 again (2026-11-27): the old Fix (our object only, its result ignored); U.Popups trusting a fix
    "popfix": ("Chat.lua", "    if type(fs) == \"table\" then return U.CyrFix(fs, saved) end",
               "    if type(fs) == \"table\" then saved[fs] = saved[fs] or U.SaveFont(fs) pcall(U.CyrOnLocked, fs) end", 10),
    "popguard": ("UADD:Popups.lua", "not (font and U.IsCyrFont((p.fs:GetFont())) or not font and", "not (font or not font and", 10),
    # lesson 43: its What's New window stays English (the old code: a root, no skip)
    "news": ("Screen.lua", "local SKIP = { RoadToSixtyWhatsNew = true }",
             'local SKIP = {} ROOTS[#ROOTS + 1] = "RoadToSixtyWhatsNew"', 1),
}


def results(c, n):
    R = c.H.rtsmod
    return [(txt(r[1]), r[2], txt(r[3]) if r[3] is not None else "") for r in R[n]().values()]


def real_keys(check, c):
    try:
        import rts_source
        rows, why = rts_source.source(rts_source.addon_dir())
    except Exception as e:  # noqa: BLE001
        return check("1 module: real texts of the addon show our data", None, f"SKIP: addon not readable ({type(e).__name__})")
    R, n, bad = c.H.rtsmod, 0, []
    for row in rows or []:
        en = row[1]
        if any(ch in en for ch in "%|\n") or not en.strip():
            continue
        shown, want = R.real(lua_str(en))
        if not want:
            continue
        n += 1
        if txt(shown) != txt(want):
            bad.append(row[0])
        if n >= 5:
            break
    R.real(None)
    if not n:
        return check("1 module: real texts of the addon show our data", None, f"SKIP: no plain real text ({why})")
    check("1 module: real texts of the addon show our data", not bad, f"{n} real texts; wrong: {bad}")


def joined_real(check, c):
    """Step 7 on the real data: each joined line (rts_source.JOINED) built from the installed addon's pieces with a
    made-up name of one and of two words is whole Ukrainian, the name kept; small letters there stay English. And
    every History filter label (Panel.lua's HISTORY_FILTERS) is ours."""
    name = "7 module: real joined lines (head, a name, tail) whole Ukrainian, the name kept"
    try:
        import rts_source as RS
        rows, _ = RS.source(RS.addon_dir())
    except Exception as e:  # noqa: BLE001
        return check(name, None, f"SKIP: addon not readable ({type(e).__name__})")
    tr = c.H.rtsmod.tr
    by = {r[0]: r for r in rows or []}
    bad, n = [], 0
    for key in RS.JOINED.values():
        if key not in by:
            bad.append(f"{key}: no row")
            continue
        en, uk = by[key][1], txt(tr(lua_str(by[key][1]))[1] or "")
        for who in ("Quix", "Quix Zorpson"):
            n += 1
            got = tr(lua_str(en.replace("%s", who)))[0]
            if not uk or txt(got or "") != uk.replace("%s", who):
                bad.append(f"{key} {who}: {txt(got) if got else None}")
        if tr(lua_str(en.replace("%s", "quix zorp")))[0] is not None:
            bad.append(f"{key}: small letters taken as a name")
    check(name, n and not bad, f"{n} lines; wrong: {bad}")
    labels = [r for r in rows or [] if any(f == "Panel.lua" and 362 <= ln <= 385 for f, ln in r[3])]
    miss = [r[0] for r in labels if not tr(lua_str(r[1]))[0]]
    check("7 module: every History filter label is ours", len(labels) >= 20 and not miss,
          f"{len(labels)} labels; English: {miss}")


def load(c):
    for f in ("flow_rts_mod.lua", "flow_rts_mod2.lua"):
        c.lua.execute(read_text(os.path.join(HERE, f)))


def module_check(n, check, c, M):
    if n == 1:
        load(c)
    try:
        res = results(c, n)
    except Exception as e:  # noqa: BLE001
        return check(f"{n} module: the step ran", False, str(e)[:300])
    for name, ok, detail in res:
        check(f"{n} module: {name}", None if ok is None else bool(ok), detail)
    if n == 1:
        real_keys(check, c)
    if n == 7:
        joined_real(check, c)


def game(cut=None):
    import flow_rts as F
    real, box = F.Client, {}

    def client(*a, **k):
        cl = real(*a, **k)
        cl.lua.execute(CUT_LUA)
        t = box["t"] = cl.H.rtscut
        if cut:
            t.file, t.old, t.new = (lua_str(x) for x in cut[:3])
            cl.H.boxQuiet = True         # a mutant's boxes are wanted (step 5's "font"), not in the segment's check
        return cl
    F.Client = client
    try:
        c, M = F.game(True)
    finally:
        F.Client = real
    load(c)
    return c, box["t"]


def reach(step, cut=None):
    """Steps 1..step on a fresh game; returns (all passed, cut applied, failing names)."""
    c, t = game(cut)
    bad = []
    try:
        for n in range(1, step + 1):
            bad += [f"{n} {name}" for name, ok, _ in results(c, n) if ok is False]
    except Exception as e:  # noqa: BLE001
        bad.append(str(e)[:120])
    was = bool(t.wasCut)
    del c
    gc.collect()
    return not bad, was, bad


def mutants(check):
    src = {}
    for name, (f, old, new, step) in MUTANTS.items():
        if f not in src:
            folder, name = ("UADD", f[5:]) if f.startswith("UADD:") else (MODULE, f)
            src[f] = read_text(os.path.join(os.path.dirname(HERE), "..", folder, name))
        if src[f].count(old) != 1:
            check(f"mutant {name}: its guard is in {f} once", False, f"found {src[f].count(old)} times")
            continue
    base = {}
    for name, (f, old, new, step) in MUTANTS.items():
        if src[f].count(old) != 1:
            continue
        if step not in base:
            base[step] = reach(step)
        if not base[step][0]:
            check(f"mutant {name}: the base passes to step {step}", False, base[step][2][:3])
            continue
        ok, was, bad = reach(step, (f, old, new))
        check(f"mutant {name}: {f} guard cut, step {step} fails", was and not ok, f"cut={was}; failing: {bad[:3]}")
