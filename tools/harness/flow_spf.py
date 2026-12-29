"""UADD_ShortestPathForever on a stand-in for Shortest Path Forever (tools/harness/spf: made-up English), steps in flow_spf.lua.
new_module: UADD_ShortestPathForever short=spf licence=gpl key=spf target=ShortestPathForever

The stand-in draws SPF's surfaces the way SPF does (frame names, game font templates, setter calls, see spf/.../Stand.lua):
the Nearby services panel (header, group headers, rows with a "name . title" line), the services tab and the map
button tooltips, the Map Filter menu rows (Menu.ModifyMenu, on the lent rows of menu_compositor.lua), a settings
page, a print with its prefix, and an arrow whose text is set again every frame.
Steps: 1 panel is ours, Cyrillic font, no box  2 hold key  3 off: English, font and print too; on: ours  4 rows made
later  5 print with its prefix  6 tooltips  7 Map Filter menu rows  8 settings page  9 arrow set every frame (cheap)
10 glued lines: whole Ukrainian or whole English  11 off and on x100  12 combat  13 game names (UADD.UALL routes)  14 settings sub-pages' names (flow_spf3.lua)  16 a row whose NPC name is Cyrillic already (flow_spf3.lua)
20 its launcher's tooltip (its own UI/Broker.lua, flow_spf5)  21 its section of the shared Forever tracker: header,
block title, step rows, pooled blocks (spf/.../Tracker.lua, flow_spf6.lua)  22 its right-click menu (flow_spf7.lua)  23-26 SPF 1.62 (flow_spf8.lua)  15 5 errors turn the module off (run last: ORDER).
Then up to 5 real texts of the installed addon (read at run time, never written down) and its half-translation check
(halves_spf.py; it runs once halves_mods.spf and COVERED know the module, else it is a SKIP).
mutants(check) cuts one fix out of the module in memory and wants its step to fail; they run with --prove.
Checks that wait on the module (the stand-in's frames it does not walk yet, its glued-line rule) simply fail until it has them.
"""
import gc
import os
import sys

import flow_spf5
import halves_mods
import session
from loader import Addon, Client, lua_str, read_text, txt

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from flow import Check  # noqa: E402

HERE = os.path.dirname(os.path.abspath(__file__))
MODULE, TARGET = "UADD_ShortestPathForever", "ShortestPathForever"
STAND_IN = Addon(TARGET, os.path.join(HERE, "spf", TARGET), session.FLAVOR)
ORDER = list(range(1, 15)) + [*range(16, 26), 15]    # 15 turns the module off for good: it runs last (26: flow_spf5.late)


def upto(step):
    """The steps run, in order, to reach `step`."""
    return ORDER[:ORDER.index(step) + 1]

CUT_LUA = r"""
local H, cut = HARNESS, { wasCut = false, list = {} }
H.spfcut = cut
function cut.add(file, old, new, mut) table.insert(cut.list, { file = file, old = old, new = new, mut = mut }) end
local runFile = H.runFile
function H.runFile(addon, path, code)
    if addon == "UADD_ShortestPathForever" then
        for _, c in ipairs(cut.list) do
            if path:sub(-#c.file) == c.file then
                local a, b = code:find(c.old, 1, true)
                if a then
                    code = code:sub(1, a - 1) .. c.new .. code:sub(b + 1)
                    if c.mut then cut.wasCut = true end
                end
            end
        end
    end
    return runFile(addon, path, code)
end
"""
BRIDGE = []     # (file, old, new): cuts always applied; empty (a scratch check may fill it to try the flow on a patched module)

ANCHOR = '    if type(uk) ~= "string" or uk == "" or uk == s then uk = nil end\n'
# name: (file, old text, new text, the step that must fail)
MUTANTS = {
    "noswap": ("Screen.lua", "return ns.Words.Translate(en)", "return nil, false", 1),
    "font": ("Screen.lua", "font = true,", "font = false,", 1),
    "box": ("Words.lua", ANCHOR, ANCHOR + '    if uk then uk = uk .. "\\226\\152\\186" end\n', 1),
    "half": ("Words.lua", ANCHOR, '    if uk == nil and not find(s, "\\n", 1, true) then local w, r = s:match("^(%S+) (.+)$")'
             ' local x = w and P.Exact(w) if x then uk = x .. " " .. r end end\n' + ANCHOR, 10),
    "remove": ("Module.lua", "    U.SafeCall(Screen.Remove)\n", "", 3),
    "prints": ("Chat.lua", "    U.SafeCall(prints.Start)\n", "", 5),
    # Words.lua Maybe: the gate no longer lets a filled key-name line ("Shift-click ...") through to the translate
    "keyslot": ("Words.lua", "    return Keyed(s) ~= nil ", "    return false ", 17),
    # Words.lua Maybe: the gate asks the cached Run again for any "Word-..." line: other code's lines fill the cache
    "maybecache": ("Words.lua", "    return Keyed(s) ~= nil ",
                   '    if find(s, "^%a+%-") then Run(s, Look) end return Keyed(s) ~= nil ', 17),
    # Screen.lua: the walker no longer reads a text box's hint (the Nearby services search box)
    "hints": ("Screen.lua", "    hints = true,", "    hints = false,", 18),
    "from": ("Chat.lua", "from = FROM,", "", 6),
    # Pages.lua: a page is kept only when its parent is the main category (a stray link in the list would be renamed)
    "parent": ("Pages.lua", "and Parent(cat) == main", "", 14),
    # Pages.lua: ours over a name that is no longer its English (another addon's word) would be taken
    "enname": ("Pages.lua", "if want and name == en then", "if want then", 14),
    # the module no longer asks the UADD.UALL routes for a whole-text game name (Words.lua NAMES): step 13 fails
    "names": ("Words.lua", "local kind = NAMES[Key(s)]", "local kind = nil", 13),
    # the arrow's text is no longer kept as its own: the addon's redraw each frame then shows English (step 9)
    "arrow": ("Screen.lua", "arrows[f] = true", "", 9),
    # a row whose NPC name is Cyrillic already keeps its English title (a half line): step 16 fails
    "mixed": ("Screen.lua", "local uk = want and t and ns.Words.Mixed(t)", "local uk = false", 16),
    # step 19 (flow_spf4.lua), the names core: U.Shapes no longer reads an n slot through U.NameText (item route only)
    "shapesnames": ("Words.lua", "Line = Ours, names = NK }", "Line = Ours }", 19),
    # the tooltip gate no longer lets a template with its slot at the end through ("Click to show <zone>")
    "tipslot": ("Words.lua", 'if ns.SPF[Key(sub(s, 1, a) .. "%s")] ~= nil then return true end', "", 19),
    # a lone "<town>, <zone>" list is no longer read
    "places": ("Words.lua", "uk = Places(s) or W.Docked(s) end", "uk = W.Docked(s) end", 19),
    # a slot in the middle of a template is no longer filled / a duration with |4 is no longer read
    "middle": ("Words.lua", "    if uk == nil then uk = W.Mid(s) end\n", "", 19),
    "age": ("Words.lua", '    if uk == nil and find(s, "|4", 1, true) then uk = W.Age(s) end\n', "", 19),
    # the dock's capitalised timetable part is no longer read
    "capital": ("Words.lua", "Whole(one) or Capital(one)", "Whole(one)", 19),
    # the tooltip gate no longer lets a middle-dot line through
    "dotgate": ("Words.lua", "    if find(s, DOT, 1, true) then return true end\n", "", 19),
} | flow_spf5.MUTANTS     # steps 20, 21


NAME_KEYS = {"zone": "Code.ec30decc", "item": "Code.3a7e2f4a"}     # Words.lua NAMES: a zone's text, an item's text
PAGE_KEYS = ["Code.2c8966e5", "Code.f9701034", "Code.a75a02b0", "Code.83274d76"]     # its 4 settings sub-pages' names
_NAMES = []


def names_en():
    """{'zone': English, 'item': English} read from the installed addon (never kept in the repo), or None."""
    if not _NAMES:
        got = None
        try:
            import spf_source as S
            rows, _ = S.source(S.addon_dir())
            d = {r[0]: r[1] for r in rows}
            if all(k in d for k in list(NAME_KEYS.values()) + PAGE_KEYS):
                got = {n: d[k] for n, k in NAME_KEYS.items()}
                got["pages"] = [d[k] for k in PAGE_KEYS]
        except BaseException:  # noqa: BLE001
            got = None
        _NAMES.append(got)
    return _NAMES[0]


def module_there():
    return os.path.isfile(os.path.join(session.REPO, MODULE, MODULE + ".toc"))


def _addon(name):
    return Addon(name, os.path.join(session.REPO, name), session.FLAVOR)


def game(saved=None, cut=None):
    """The stand-in, UADD and the module, started; saved: its saved data as Lua. Returns (c, M, cut box)."""
    c = Client([STAND_IN, _addon("UADD"), _addon(MODULE)], {TARGET: saved} if saved else None, "enUS")
    if cut:
        c.H.boxQuiet = True        # a mutant's boxes are wanted (step 1's "box"), not in the segment's check
    c.lua.execute(CUT_LUA)
    box = c.H.spfcut
    for b in BRIDGE:
        box.add(*(lua_str(x) for x in b[:3]), False)
    if cut:
        box.add(*(lua_str(x) for x in cut[:3]), True)
    c.lua.execute(read_text(os.path.join(HERE, "menu_compositor.lua")))
    c.lua.execute(read_text(os.path.join(HERE, "flow_spf.lua")))
    c.lua.execute(read_text(os.path.join(HERE, "flow_spf2.lua")))
    nm = names_en()
    c.lua.execute(read_text(os.path.join(HERE, "flow_spf3.lua")))
    flow_spf5.load(c)     # steps 17-19 (flow_spf4.lua), 20 (its UI/Broker.lua, flow_spf5.lua), 21 (flow_spf6.lua)
    if nm:
        c.H.spf.names = c.lua.table(zone=lua_str(nm["zone"]), item=lua_str(nm["item"]),
                                    pages=c.lua.table(*[lua_str(x) for x in nm["pages"]]))
    c.start()
    c.H.pump(20)
    return c, c.H.spf, box


def shown():
    """For the chaos recipe: the game with the made-up Ukrainian shown in its windows."""
    c, M, _ = game()
    M.inject()
    M.late()
    c.lua.execute("ShortestPathForeverStandIn.BuildSettings()")
    M.wait(0.5)
    return c


def results(M, n):
    return [(txt(r[1]), r[2], txt(r[3]) if r[3] is not None else "") for r in M.R[n]().values()]


def spf_source():
    """(spf_source module, None) or (None, why): the addon's reader fails with SystemExit while spf_rules is unfinished."""
    try:
        import spf_source as S
        return S, None
    except BaseException as e:  # noqa: BLE001
        return None, f"{type(e).__name__}: {str(e)[:80]}"


def real_keys(check, M):
    name = "real texts of the addon show our data"
    S, why = spf_source()
    if S is None:
        return check(name, None, f"SKIP: spf_source not usable ({why})")
    try:
        rows, why = S.source(S.addon_dir())
    except BaseException as e:  # noqa: BLE001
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


def halves(check, c):
    """The half-translation check: through halves_mods.spf once the lead registered it, else a SKIP."""
    S, why = spf_source()
    c = c if S is not None and (S.addon_dir() / S.TOC).is_file() else None
    try:
        import halves_cover
        registered = MODULE in halves_cover.COVERED and hasattr(halves_mods, "spf")
    except Exception:  # noqa: BLE001
        registered = False
    if not registered:
        return check("half-translation check", None, "SKIP: not registered in halves_cover.COVERED / halves_mods.spf yet")
    halves_mods.spf(check, c)


def steps(check):
    c, M, _ = game()
    for n in ORDER:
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
    halves(check, c)


def reach(step, cut=None):
    """The steps up to `step` (ORDER) on a fresh game; returns (all passed, cut applied, failing names)."""
    c, M, box = game(None, cut)
    bad = []
    try:
        for n in upto(step):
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
        _, _, known = base[step]       # checks failing without the cut (a check that waits on the module): not the cut's
        _, was, bad = reach(step, (f, old, new))
        new_bad = [b for b in bad if b not in known]
        check(f"mutant {name}: {f} fix cut, step {step} fails", was and bool(new_bad),
              f"cut={was}; newly failing: {new_bad[:3]}; failing before the cut: {len(known)}")


def run_checks(prove=False):
    """Every check of this file. Returns (checks, facts)."""
    checks = []

    def check(name, ok, detail=""):
        skip = ok is None
        checks.append(Check("spf: " + name, True if skip else bool(ok),
                            ("SKIP: " if skip and not str(detail).startswith("SKIP") else "") + str(detail)))
    if not module_there():
        check("module", None, f"SKIP: {MODULE} folder missing")
        return checks, {"module": False}
    steps(check)
    flow_spf5.late(check, game, results, prove)
    if prove:
        mutants(check)
    return checks, {"module": True}


if __name__ == "__main__":       # alone: python3 tools/harness/flow_spf.py [--prove]
    cs, fs = run_checks("--prove" in sys.argv)
    for x in cs:
        tag = "SKIP  " if x.detail.startswith("SKIP") else ("PASS  " if x.ok else "FAIL  ")
        print(tag + x.name + (f"  [{x.detail[:300]}]" if x.detail and tag != "PASS  " else ""))
    print(fs)
    print(f"{sum(x.ok for x in cs)}/{len(cs)} ok")
    sys.exit(0 if all(x.ok for x in cs) else 1)
