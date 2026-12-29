"""UADD_TellMeWhen on a stand-in for TellMeWhen (tools/harness/tmw: its real locale keys, made-up English), steps in
flow_tmw.lua. The stand-in acts like the addon for our hooks: an AceLocale table "TellMeWhen" (TMW.L), conditions with
a glued "GLOBAL - word" line, a category, icon types, an event handler, StaticFormats lines (the player's name, two
spell names), TMW:Print, the Options load (TMW_OPTIONS_LOADED; labels in GameFont*, a button, a TMWUIDropDownMenu-like
list whose rows set their font at each open).

Steps: 1 ours in the table and in the copied fields, a glued line all or nothing, STAY keys English, StaticFormats
lines (the player's name ours, spell names unknown: whole English)  2 Options built after us read ours, in a Cyrillic
font  3 list rows (font set at each open)  4 the hold key: whole English, ours on release  5 off and on x3, English in
its own font  6 Options built while off, and after on  7 TMW:Print (no hook: held and off give English by themselves)
8 on in a fight (no build or walk until it ends)  9 ns.Apply  10 an open Options page redrawn (on, hold, release, off,
on; pages shown late, lesson 71)  11 a copy the Options made from L after our swap, keyed by its word (held and off:
English)  12 its restart question in the game's StaticPopup (U.Popups)  13 game globals on its frames (Game.lua: a header,
a pick set again at each reload, a direction header, Okay, a condition tab with its count)  14 the same words as names
the player typed (a group "Combat", rows "None"): as typed, on, held, off (lesson 13)  15 lines glued in code (a part a
STAY key shares, a number template, a weapon slot global); an open list held (two English with one word of ours: each
row back by its arg1/arg2) and a shown tip filled again (TMW:TT, a row's own)  16 5 errors turn it off (after the
box cases). Step 1 also has the game globals in copied lines (a resource glued in its own sense, a stat), a type name
glued from two keys, a condition set's tab word (its defaults never walked).
Then the real thing (game R: the installed addon's enUS file and StaticFormats, the module's real data): every key with a
row of ours is ours, or is a STAY / game-name / StaticFormats key; then its half-translation check (halves_tmw.py).
Boxes: boxes.py watches every step. mutants(check) cuts one fix out of the module in memory and wants its step to fail;
they run with --prove.
"""
import gc
import os
import re
import sys
from types import SimpleNamespace

import boxes
import halves_mods
import session
from loader import Addon, Client, lua_str, read_text, txt

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from flow import Check  # noqa: E402

HERE = os.path.dirname(os.path.abspath(__file__))
MODULE, TARGET = "UADD_TellMeWhen", "TellMeWhen"
STAND_IN = Addon(TARGET, os.path.join(HERE, "tmw", TARGET), session.FLAVOR)
LAST = 16                       # step 16 (errors turn the module off) runs last, after the box cases
REAL_FILES = ("Localization/TellMeWhen-enUS.lua",)
AFTER_STAND = ("Localization/StaticFormats.lua",)

CUT_LUA = r"""
local H, cut = HARNESS, { wasCut = false }
H.tmwcut = cut
local runFile = H.runFile
function H.runFile(addon, path, code)
    if addon == "UADD_TellMeWhen" and cut.file and path:sub(-#cut.file) == cut.file then
        local a, b = code:find(cut.old, 1, true)
        if a then code, cut.wasCut = code:sub(1, a - 1) .. cut.new .. code:sub(b + 1), true end
    end
    return runFile(addon, path, code)
end
"""

# name: (file, old text, new text, the step that must fail): one cut per fix of the module
MUTANTS = {
    "fontsync": ("Fonts.lua", "        if ns.On() then pcall(U.CyrFix, fs, kept) end", "        if false then pcall(U.CyrFix, fs, kept) end", 2),
    "offfight": ("Fonts.lua", "            if not Shows(fs) then pcall(U.ButtonBack, b) end", "            pcall(U.ButtonBack, b)", 8),
    "static": ("Module.lua", "    local ok, waits = pcall(Static.Build)\n    if ok and type(waits) == \"number\" and waits > 0 then Retry() end\n    U.SafeCall(Copies.Fix)", "    U.SafeCall(Copies.Fix)", 1),
    "combat": ("Module.lua", "    if Fight() then buildWaiting = true return end\n    local ok, waits", "    local ok, waits", 8),
    "adopt": ("Copies.lua", "        en = English(val)\n", "        en = nil\n", 11),
    "optkeys": ("Copies.lua", "    for t, keys in pairs(keyrec) do for ua, en in pairs(keys) do Move(t, ua, en) end end", "", 11),
    "optroot": ("Copies.lua", "if type(ty) == \"table\" then Add(rawget(ty, \"Config\")) end", "if false then end", 11),
    "glued": ("Copies.lua", "        if not one then return nil end", "        if not one then one = parts[i] end", 1),
    "copies": ("Copies.lua", "    Walk(Fix, Key)", "    Walk(function() end, Key)", 1),
    "stay": ("Swap.lua", "    if type(k) ~= \"string\" or STAY[k] then return true end\n    for i = 1, #STAY_PREFIX do", "    if type(k) ~= \"string\" then return true end\n    for i = 1, 0 do", 1),
    "hold": ("Swap.lua", "        if rawget(L, k) == W.Ours(k) then rawset(L, k, orig[k]) end", "        if false then rawset(L, k, orig[k]) end", 4),
    "redraw": ("Module.lua", "    U.SafeCall(Redraw.Run)\n", "", 10),
    "spellroute": ("Static.lua", "local route = UADD.UALL and UADD.UALL.Spell", "local route = UADD.Spell", 1),
    "crlf": ("Copies.lua", "local OUT = { [\"\\13\\10\\13\\10\"] = \"\\n\\n\" }", "local OUT = {}", 1),
    "popup": ("Popup.lua", "names = { [NAME] = true }", "names = {}", 12),
    "onnew": ("Fonts.lua", "local OnNew = ns.Guard(function(_, name, parent)", "local OnNew = ns.Guard(function(parent, name)", 3),
    # 2026-12-09 in-game check: game globals in copied lines and on its frames, the glued type name, the tab word
    "gameword": ("Copies.lua", "local function Global(part) return ns.Game.Word(part) end", "local function Global(part) return nil end", 1),
    "partsense": ("Copies.lua", "if part then ua = Global(s) or ns.Swap.Part(s) else", "if false then else", 1),
    "condsets": ("Copies.lua", "        Add(rawget(CNDT, \"ConditionSets\"), DEPTH - 1)\n", "", 1),
    "typeglue": ("Swap.lua", "if a and b and ua and ub then Pair(a .. \" \" .. b, ua .. \" \" .. ub) end", "", 1),
    "labelback": ("Redraw.lua", " or (fs and ns.Game.BackAt(fs, head))", "", 13),
    # (Redraw.lua's LabelAt has no mutant: Fonts.Sync's Live gives every hooked label ours after it, so a cut passes.)
    # review 2026-12-09 (lesson 13): a game word only at its global's own spot, never on a name the player typed
    "spot": ("Game.lua", "    if not ua or not spots[en] or Gm.At(fs) ~= spots[en] then return nil end",
             "    if not ua then return nil end", 14),
    "spotback": ("Game.lua", "    if not en or not spots[en] or Gm.At(fs) ~= spots[en] then return nil end",
                 "    if not en then return nil end", 14),
    "live": ("Fonts.lua", "    local ok, err = pcall(Live, fs)", "    local ok, err = true, nil", 13),
    "tabcount": ("Redraw.lua", "        local h, t = Count(s)\n        if h then head, tail = h, t end\n", "", 13),
    # 2026-12-10 in-game check: glued parts (a STAY twin, a number template, weapon slots), rows held by their data, tips
    "partstay": ("Swap.lua", "    return rev[en] or part[en] or W.Number(en) or nil", "    return rev[en] or W.Number(en) or nil", 15),
    "number": ("Swap.lua", "    return rev[en] or part[en] or W.Number(en) or nil", "    return rev[en] or part[en] or nil", 15),
    "invtype": ("Game.lua", "INVTYPE_WEAPONMAINHAND = \"gear.main_hand\", ", "", 15),
    "rowdata": ("Redraw.lua", "to = DataBack(data, head) or ", "to = ", 15),
    "kept": ("Copies.lua", "    if k[ua] == nil then k[ua] = en elseif k[ua] ~= en then k[ua] = false end\n", "", 15),
    "tiprerun": ("Redraw.lua", "    Tip()\nend", "end", 15),
    "rowtip": ("Redraw.lua", "then pcall(run, owner, \"OnEnter\") end", "then end", 15),
    "tipfields": ("Redraw.lua", "local TIPS = { \"__title\", \"__text\", \"tooltipTitle\", \"tooltipText\" }",
                  "local TIPS = { \"__title\", \"__text\" }", 15),
}


def addon_dir():
    import tmw_source as S
    return str(S.addon_dir())


def installed():
    d = addon_dir()
    return all(os.path.isfile(os.path.join(d, *r.split("/"))) for r in REAL_FILES + AFTER_STAND)


def module_there():
    return os.path.isfile(os.path.join(session.REPO, MODULE, MODULE + ".toc"))


def _addon(name):
    return Addon(name, os.path.join(session.REPO, name), session.FLAVOR)


class TmwClient(Client):
    """Real mode: before the stand-in's own file, the installed addon's enUS file runs (read only); after it, its StaticFormats."""

    real = False

    def run_addon_files(self, a):
        if self.real and a.name == TARGET:
            self.H.addons[a.name].loading = True
            real = SimpleNamespace(name=a.name, folder=addon_dir())
            self.run_lua(a, "Libs.lua")
            for rel in REAL_FILES:
                self.run_lua(real, rel)
            self.run_lua(a, "Stand.lua")
            self.run_lua(a, "Lists.lua")
            for rel in AFTER_STAND:
                self.run_lua(real, rel)
            self.H.addons[a.name].loading = False
            self.H.addons[a.name].loaded = True
            return
        super().run_addon_files(a)


def game(saved=None, cut=None, real=False, module=True):
    """The stand-in, UADD and the module, started; real: the installed addon's locale (game R). Returns (c, M, cut box)."""
    addons = [STAND_IN, _addon("UADD")] + ([_addon(MODULE)] if module else [])
    c = TmwClient(addons, {TARGET: saved} if saved else None, "enUS")
    c.real = real
    c.lua.execute(CUT_LUA)
    box = c.H.tmwcut
    if cut:
        box.file, box.old, box.new = (lua_str(x) for x in cut[:3])
        c.H.boxQuiet = True        # a mutant's boxes are wanted (its step fails), not a finding (lesson 45)
    if real:
        c.lua.execute("TellMeWhenStandInReal = true")
    c.lua.execute(read_text(os.path.join(HERE, "flow_tmw.lua")))
    c.lua.execute(read_text(os.path.join(HERE, "flow_tmw_steps.lua")))
    c.lua.execute(read_text(os.path.join(HERE, "flow_tmw_game.lua")))
    c.lua.execute(read_text(os.path.join(HERE, "flow_tmw_held.lua")))
    if real:
        c.H.tmw.real = True
    c.start()
    c.H.pump(20)
    return c, c.H.tmw, box


def shown():
    """For the chaos recipe: the game with the made-up Ukrainian on, its Options built and a list open."""
    c, M, _ = game()
    M.R[2]()
    M.wait(0.5)
    return c


def results(M, n):
    return [(txt(r[1]), r[2], txt(r[3]) if r[3] is not None else "") for r in M.R[n]().values()]


def stay_names():
    """Keys that may stay English with a row of ours: STAY, game-name slots (n), StaticFormats' own lines."""
    import tmw_rules as R
    names = set(getattr(R, "STAY", {}))
    names |= {k for k, v in getattr(R, "SORTS", {}).items() if "n" in v or "u" in v}
    names |= set(R.STAY) | set(R.STATIC) | set(R.STATIC_CONCAT) | set(R.STATIC_OTHER)
    static = os.path.join(addon_dir(), "Localization", "StaticFormats.lua")
    if os.path.isfile(static):
        names |= set(re.findall(r'^L\["([^"]+)"\]\s*=', read_text(static), re.M))
    return names


def real_check(check):
    name = "R real locale: every key with a row of ours is ours (or a STAY, game-name or StaticFormats key)"
    if not installed():
        return check(name, None, "SKIP: TellMeWhen not in the pin")
    c, M, _ = game(real=True)
    n, ours, odd = M.realcheck()
    odd = [txt(x) for x in odd.values()] if odd else []
    allowed = stay_names()
    wrong = [k for k in odd if k.lstrip("!") not in allowed]
    check(name + f" ({int(n)} rows, {int(ours)} ours)", n and int(n) > 0 and not wrong,
          f"{len(wrong)} wrong, first: {wrong[:5]}" if wrong else (f"no rows of ours: the module has no data yet" if not n else ""))
    n, bad = M.realglued()
    bad = [txt(x) for x in bad.values()] if bad else []
    check(f"R real locale: the lines it glues in code (buff/debuff duration, stacks, tooltip number, weapon slot) are ours"
          f" ({int(n)} lines)", n and int(n) > 0 and not bad, f"{len(bad)} English, first: {bad[:3]}" if bad else "")
    halves_mods.tmw(check, c)


def steps(check):
    c, M, _ = game()
    for n in range(1, LAST + 1):
        if n == LAST:
            box_cases(check, M)
        try:
            res = results(M, n)
        except Exception as e:  # noqa: BLE001
            check(f"{n} the step ran", False, str(e)[:300])
            continue
        for name, ok, detail in res:
            check(f"{n} {name}", ok, detail)
    del c
    gc.collect()
    real_check(check)


def box_cases(check, M):
    """Texts with marks the fonts may lack and one 250-character text, on a label of the Options (M.boxcase)."""
    bad = []
    for text in list(M.BOX_MARKS.values()) + [M.BOX_LONG]:
        got, ours = M.boxcase(text)
        if not ours or not got:
            bad.append(txt(text)[:20])
    check("box cases: marks and a long text on an Options label are in a Cyrillic font", not bad, bad[:3])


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
        # a step the base already fails (a fault of the module found by this flow) must not hide the cut: the cut wants
        # one more failing check than the base has.
        ok, was, bad = reach(step, (f, old, new))
        more = [b for b in bad if b not in base[step][2]]
        check(f"mutant {name}: {f} fix cut, a check up to step {step} fails that the base passes", was and bool(more),
              f"cut={was}; new failing: {more[:3]}")


def run_checks(prove=False):
    """Every check of this file. Returns (checks, facts)."""
    checks = []

    def check(name, ok, detail=""):
        skip = ok is None
        checks.append(Check("tmw: " + name, True if skip else bool(ok),
                            ("SKIP: " if skip and not str(detail).startswith("SKIP") else "") + str(detail)))
    if not module_there():
        check("module", None, f"SKIP: {MODULE} folder missing")
        halves_mods.tmw(check, None, "skipped: " + MODULE + " folder missing")
        return checks, {"module": False}
    steps(check)
    if prove:
        mutants(check)
    return checks, {"module": True}


if __name__ == "__main__":       # alone: python3 tools/harness/flow_tmw.py [--prove]
    cs, fs = run_checks("--prove" in sys.argv)
    cs += boxes.segment("tmw", lambda name, ok, detail="": Check("tmw: " + name, bool(ok), str(detail)))  # lesson 96
    for x in cs:
        tag = "SKIP  " if x.detail.startswith("SKIP") else ("PASS  " if x.ok else "FAIL  ")
        print(tag + x.name + (f"  [{x.detail[:300]}]" if x.detail and tag != "PASS  " else ""))
    print(fs)
    print(f"{sum(x.ok for x in cs)}/{len(cs)} ok")
    sys.exit(0 if all(x.ok for x in cs) else 1)
