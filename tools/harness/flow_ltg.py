"""UADD_LastTarget on the real pinned Last Target (ours, MIT), with a made-up game around it (tools/harness/ltg/game.lua);
steps in flow_ltg.lua, flow_ltg2.lua and flow_ltg3.lua. SKIP when the addon is not there.
new_module: UADD_LastTarget short=ltg licence=mit key=ltg target=LastTarget

Steps: 1 every text ours, in our font  2 an NPC, an accented player in the same row, and back  3 the options page
and its language list  4 a fight, the name source "not now", after it  5 the hold key with a
tooltip open  6 off and on x100  7 another language, back, one that is gone  8 a button's states  9 the fonts of the
game's own lines: its own, ClassicUA's, one with no Cyrillic  10 odd labels  11 saved data, macros, the name field
12 /uadd audit ltg shots  13 a throwing name source, 5 errors. ODD: games where the module stays out, and one with names
that hold letters our file lacks. sources(): the real ClassicUA and UALL Forever, each, both, none. Boxes: boxes.py watches every step. mutants(check) cuts one rule out of the module in memory and
wants its step to fail; they run with --prove.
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
MODULE, TARGET = "UADD_LastTarget", "LastTarget"
LAST = 13
HOGGER = 448                    # an NPC that both name sources know

CUT_LUA = r"""
local H, cut = HARNESS, { wasCut = false }
H.ltgcut = cut
local runFile = H.runFile
function H.runFile(addon, path, code)
    if addon == "UADD_LastTarget" and cut.file and path:sub(-#cut.file) == cut.file then
        local a, b = code:find(cut.old, 1, true)
        if a then code, cut.wasCut = code:sub(1, a - 1) .. cut.new .. code:sub(b + 1), true end
    end
    if addon == "UADD_LastTarget" and path:sub(-10) == "Module.lua" and H.ltgbefore then H.ltgbefore() H.ltgbefore = nil end
    return runFile(addon, path, code)
end
"""

M_LUA = "Module.lua"
# name: (file, old text, new text, the step that must fail; a word: that game of ODD)
MUTANTS = {
    "our font on its labels": (M_LUA, "    if not U.CyrFix(fs, kept) then return false end\n", "", 1),
    "names": (M_LUA, "        return ua\n", "        return nil\n", 2),
    "a label is watched": (M_LUA, "if not known then U.Hooks.Watch(fs, KEY) end", "", "letters"),
    "a letter our file lacks in a tooltip": (M_LUA, "            if not DrawsAll(fs) then return false end\n", "", "letters"),
    "an apostrophe in a tooltip": (M_LUA, "            U.Glue.Once(fs) ", "", "letters"),
    "a menu row": (M_LUA, "    if U.Locked(fs) then return U.CyrOnLocked(fs) and U.IsCyrFont((fs:GetFont())) end\n", "", 3),
    "the hold key": (M_LUA, "        if ready then U.SafeCall(Sync) end\n", "", 5),
    "held: words": (M_LUA, "return ns.On() and not U.originalShown", "return ns.On()", 5),
    "a tooltip line is the game's": (M_LUA, 'if kind == "tooltip" then', "if false then", 5),
    "off": (M_LUA, "        db.enabled = false\n        U.SafeCall(Sync)\n", "        db.enabled = false\n", 6),
    "fonts back": (M_LUA, "        drawn = false\n        FontsBack()\n", "        drawn = false\n", 7),
    "fonts back after the key": (M_LUA, "if not want or not drawn then FontsBack() end", "if not want then FontsBack() end", 7),
    "a language that is gone": (M_LUA, "if OtherPicked() and not drawn then", "if OtherPicked() then", 7),
    "a button's states": (M_LUA, "if not U.CyrFix(fs, kept) then", 'if not fs:SetFont(U.CyrFont or "Fonts\\\\FRIZQT___CYR.TTF", 12, "") and false then', 8),
    "ClassicUA's font": (M_LUA, "        or U.GlyphHas(path, 0x456) == true and U.GlyphHas(path, 0x491) == true\n", "", 9),
    "a font with no Cyrillic": (M_LUA, "        if not DrawsCyrillic(fs) then return false end\n", "", 9),
    "the chat's font": (M_LUA, 'U.ChatDraws(rawget(_G, "DEFAULT_CHAT_FRAME"), SAMPLE)', "true", 9),
    "a button with no label": (M_LUA, 'type(fs.GetFont) ~= "function" or ', "", 10),
    "5 errors": (M_LUA, "    name = U.Safe(KEY, function(name, id)", "    name = (function(f) return f end)(function(name, id)", 13),
    "the audit puts back": ("SelfTest.lua", "    Saved().tab = was.tab\n", "", 12),
    "the audit's first-open mark": ("SelfTest.lua", "    Saved().opened = was.opened ", "    local _ = was.opened ", 12),
    "an older Last Target": (M_LUA, "    if not add or not set then return end", "", "older"),
    "a client in another language": (M_LUA, "db.enabled == true and english end", "db.enabled == true end", "client"),
    "off stays off": (M_LUA, "if db.enabled == nil then db.enabled = true end", "db.enabled = true", "saved off"),
}
# Games where the module must stay out: (client language, Lua run before the module's code, UADD's saved data); "letters":
# names with letters our file lacks (M.letters).
ODD = {
    "letters": ("enUS", None, None),
    "older": ("enUS", "LastTarget_AddLanguage, LastTarget_SetLanguageOn = nil, nil", None),
    "client": ("deDE", None, None),
    "saved off": ("enUS", None, "UADD_DB = { modules = { ltg = { enabled = false } } }"),
}


def target_dir():
    return os.path.join(str(addons_path.addons_dir()), TARGET)


def module_there():
    return os.path.isfile(os.path.join(session.REPO, MODULE, MODULE + ".toc"))


def addon_there():
    return os.path.isfile(os.path.join(target_dir(), TARGET + ".toc"))


def _addon(name):
    return Addon(name, os.path.join(session.REPO, name), session.FLAVOR)


def game(saved=None, cut=None, locale="enUS", before=None, uadd=None, extra=None):
    """Last Target, UADD and the module, started; saved, uadd: saved data as Lua; before: Lua run before the module's
    code; extra: real name sources loaded first (None: the made-up one). Returns (c, M, cut box)."""
    real = [Addon(n, os.path.join(str(addons_path.addons_dir()), n), "Camelot" if n == "ClassicUA" else session.FLAVOR)
            for n in (*(extra or ()), TARGET)]
    data = {k: v for k, v in ((TARGET, saved), ("UADD", uadd)) if v}
    c = Client(real + [_addon("UADD"), _addon(MODULE)], data or None, locale)
    c.lua.execute(CUT_LUA)
    box = c.H.ltgcut
    if cut:
        box.file, box.old, box.new = (lua_str(x) for x in cut[:3])
        c.H.boxQuiet = True
    if before:
        c.H.ltgbefore = c.lua.eval(f"function() {before} end")
    for f in ("ltg/game.lua", "menu_compositor.lua", "flow_ltg.lua", "flow_ltg2.lua", "flow_ltg3.lua"):
        c.lua.execute(read_text(os.path.join(HERE, *f.split("/"))))
    M = c.H.ltg
    seen = [0]
    M.errorCount = lambda *_: len(ours(c)) - seen[0]

    def clear(*_):
        seen[0] = len(ours(c))
    M.clearErrors = clear
    c.start()
    c.H.pump(20)
    if extra is None:
        M.init()
    return c, M, box


def shown():
    """For the chaos recipe: the game with the window, its guide and the options page shown; None: not there."""
    if not (module_there() and addon_there()):
        return None
    c, M, _ = game()
    c.lua.execute("local M, G = HARNESS.ltg, HARNESS.ltw M.save('npc', 'Zorpnak', 448) M.save('player', M.PLAYER) "
                  "M.open(true) M.guide(true) G.page.open() GameTooltip:ClearLines() GameTooltip:Hide()")
    M.wait(0.5)
    return c


def results(M, n):
    return [(txt(r[1]), r[2], txt(r[3]) if r[3] is not None else "") for r in M.R[n]().values()]


def ours(c):
    """The Lua errors of the game, those UADD caught and told in the chat too; not the made-up ones."""
    got = [f"{e[0]}: {str(e[1])[:200]}" for e in c.errors()] + [x[:300] for x in c.chat() if "помилка:" in x]
    return [x for x in got if "made-up source error" not in x]


def odd(name, cut=None):
    """[(check, ok, detail)] of one game of ODD, and whether the cut was applied."""
    locale, before, uadd = ODD[name]
    c, M, box = game(cut=cut, locale=locale, before=before, uadd=uadd)
    c.H.boxQuiet = cut is not None or name == "letters"
    run = M.letters if name == "letters" else M.english
    out = [(txt(r[1]), r[2], txt(r[3])) for r in run(name).values()]
    errors = ours(c)
    out.append((f"{name}: no Lua error", not errors, str(errors[:1])))
    was = bool(box.wasCut)
    c = M = box = None
    gc.collect()
    return out, was


SOURCE_LUA = r"""
local H, G, M, id = HARNESS, HARNESS.ltw, HARNESS.ltg, ...
M.init(true)
G.target("npc", "Hogger", id)
M.LT.Report(M.LT.SaveTarget())
M.open(true)
M.wait(0.5)
M.LT.RefreshWindow()
local fs = M.Row(1)
H.hover(select(2, M.Row(1)))
M.wait(0.1)
local bad = M.tipWrong("uk", { Hogger = true })
return { fs:GetText(), UADD.IsCyrFont(M.path(fs)) and true or false, bad or "", M.wrong("uk", { Hogger = true }) or "" }
"""


def sources(check):
    """An NPC both real sources know, with each of them, both and none."""
    root = str(addons_path.addons_dir())
    for name, extra in (("ClassicUA only", ("ClassicUA",)), ("UALL Forever only", ("UALLF",)),
                        ("both", ("ClassicUA", "UALLF")), ("neither", ())):
        gone = [n for n in extra if not os.path.isdir(os.path.join(root, n))]
        if gone:
            check(f"names from {name}", None, f"SKIP: {gone} not there")
            continue
        c, M, _ = game(extra=extra)
        got, font, tip, window = (txt(v) for v in c.lua.execute(SOURCE_LUA, HOGGER).values())
        cyr = any("Ѐ" <= ch <= "ӿ" for ch in got)
        check(f"names from {name}: {'its Ukrainian' if extra else 'the English'}", cyr == bool(extra) and (font or not cyr), got)
        check(f"names from {name}: the window and a tooltip are ours", not tip and not window, f"{tip}; {window}")
        c = M = None
        gc.collect()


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
    errors = ours(c)
    check("no errors in the game", not errors, errors[:3])
    c = M = None
    gc.collect()
    for name in ODD:
        for what, ok, detail in odd(name)[0]:
            check(what, ok, detail)
    sources(check)
    c, _, _ = game()
    halves_mods.ltg(check, c)


def reach(step, cut=None):
    """Step (after the first, which fills the window) on a fresh game: (all passed, cut applied, failing names)."""
    if isinstance(step, str):
        res, was = odd(step, cut)
        bad = [name for name, ok, _ in res if not ok]
        return not bad, was, bad
    c, M, box = game(cut=cut)
    if not cut:
        c.H.boxQuiet = True
    bad = []
    try:
        for n in sorted({1, 2, step}) if step > 1 else (1,):
            got = [f"{n} {name}" for name, ok, _ in results(M, n) if ok is False]
            bad += got if n == step or not cut else []
    except Exception as e:  # noqa: BLE001
        bad.append(str(e)[:120])
    bad += [f"box: {txt(str(h))[:80]}" for h in list(c.H.boxHits.values())[:2]]
    bad += [f"error: {e[:80]}" for e in ours(c)[:2]]
    was = bool(box.wasCut)
    c = M = box = None
    gc.collect()
    return not bad, was, bad


def mutants(check):
    base = {}
    for name, (f, old, new, step) in MUTANTS.items():
        n = read_text(os.path.join(session.REPO, MODULE, f)).count(old)
        if n != 1:
            check(f"mutant {name}: its rule is in {f} once", False, f"found {n} times")
            continue
        if step not in base:
            base[step] = reach(step)
        if not base[step][0]:
            check(f"mutant {name}: the base passes step {step}", False, base[step][2][:3])
            continue
        ok, was, bad = reach(step, (f, old, new))
        check(f"mutant {name}: cut from {f}, step {step} fails", was and not ok, f"cut={was}; failing: {bad[:3]}")


def run_checks(prove=False):
    """Every check of this file. Returns (checks, facts)."""
    checks = []

    def check(name, ok, detail=""):
        skip = ok is None
        checks.append(Check("ltg: " + name, True if skip else bool(ok),
                            ("SKIP: " if skip and not str(detail).startswith("SKIP") else "") + str(detail)))
    missing = f"{MODULE} folder" if not module_there() else "" if addon_there() else f"Last Target at {target_dir()}"
    if missing:
        check("the flow", None, f"skipped: {missing} missing; nothing of Last Target was checked")
        halves_mods.ltg(check, None, f"skipped: {missing} missing")
        return checks, {"module": False}
    steps(check)
    if __name__ == "__main__":         # under run.py, jobs.py adds the box check itself
        checks.extend(boxes.segment("ltg", Check))
    if prove:
        mutants(check)
    return checks, {"module": True}


if __name__ == "__main__":       # alone: python3 tools/harness/flow_ltg.py [--prove]
    cs, fs = run_checks("--prove" in sys.argv)
    for x in cs:
        tag = "SKIP  " if x.detail.startswith("SKIP") else ("PASS  " if x.ok else "FAIL  ")
        print(tag + x.name + (f"  [{x.detail[:300]}]" if x.detail and tag != "PASS  " else ""))
    print(fs)
    print(f"{sum(x.ok for x in cs)}/{len(cs)} ok")
    sys.exit(0 if all(x.ok for x in cs) else 1)
