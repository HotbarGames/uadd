"""H2: the module checks of flow_rts.py, on the real UADD_RoadToSixty (steps in flow_rts_mod.lua), and its mutants.

module_check(n, check, c, M) runs step n in the module's game. Step 1 also puts up to 5 real texts of the
installed addon (read at run time, never written down) on the title and wants the module's own Ukrainian.
mutants(check) cuts one guard out of the module in memory (as flow_dci_mut.py) and wants a step to fail.
"""
import gc
import os

from flow_rts_pieces import pieces_real, put_pieces    # steps 14 and 15: the pin's pieces by role
from flow_rts_mod8 import MUTANTS as MUTANTS8
from flow_rts_mod9 import MUTANTS as MUTANTS9, put_popup     # step 21: the map markers' popups
from flow_rts_mod10 import MUTANTS as MUTANTS10, put_names   # step 22: tooltip game names (the names core)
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
    "glue": ("Words.lua", "(c == 39 and FreeName(before, true))", "nil", 7),
    # 2026-12-02: a two-word full name before "'s" (the window title, the owner's shot)
    "possessive2": ("Words.lua", "(c == 39 and FreeName(before, true))", "(c == 39 and FreeName(before))", 7),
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
    # Journal.lua and JournalParts.lua (2026-12-01): one per reader; each takes a part of its form out and wants
    # step 14 to fail
    "jtitle": ("Journal.lua", "if Is(head, GROUPED) then", "if false then", 14),
    "jdetail": ("Journal.lua", "local l = Group(left) or Taken(left)", "local l = Taken(left)", 14),
    "jchar": ("Journal.lua", "uk = Played(one) or ns.Words.Translate(one) or Where(one)",
              "uk = ns.Words.Translate(one) or Where(one)", 14),
    "jmap": ("JournalParts.lua", "U.DateUk(sub(x, d2 + 3))", "sub(x, d2 + 3)", 14),
    "jplayed": ("JournalParts.lua", "local dur, tail = Dur(sub(x, 1, sp - 1)), Our(PLAYED)",
                "local dur, tail = sub(x, 1, sp - 1), Our(PLAYED)", 14),
    "jdur": ("JournalParts.lua", 'm = match(x, "^(%d+)m$")', "m = nil", 14),
    "jparts": ("Journal.lua", "for _ = 1, 8 do", "for _ = 1, 2 do", 14),         # a killer note's third part
    "jwait": ("Screen.lua", "if waited then return nil, false end", "", 14),     # a wait kept: English for good
    # Tips.lua (2026-12-02, /uadd missed): tooltip lines built from parts; each wants step 15 to fail
    "tipsgate": ("Gate.lua", "return T ~= nil and T.Maybe(s) == true", "return false", 15),
    "tipslook": ("Words.lua", "    return ns.Tips and ns.Tips.Read(s)", "    return nil", 15),
    "tipswait": ("Words.lua", "(not JP or JP.Waits() == waits)", "true", 15),
    "tipsdate": ("Tips.lua", "local d = U.DateUk(s)", "local d = s", 15),
    "tipsweek": ("Tips.lua", "(k == WEEKAT and n == 2)", "false", 15),
    "tipszone": ("Tips.lua", "return P.Zone(x)", "return nil", 15),
    "tipsplayed": ("Tips.lua", "if Is(sub(rest, c, e), THISLEVEL) then", "if false then", 15),
    "tipsquest": ("JournalParts.lua", 'local function Quest(x) return Route("quest", x) end',
                  'local function Quest(x) return Route("npc", x) end', 15),
    # 2026-12-02 review: the gate let in any line ending in a when (or a when before ", "); a quest's title with
    # Latin letters left made a half line
    "tipswhen": ("Tips.lua", "    return WornMaybe(s)\nend",
                 "    if WhenAt(s, #s) then return true end\n    local c = find(s, \", \", 1, true)\n"
                 "    return c ~= nil and WhenAt(s, c - 1) ~= nil\nend", 15),
    # since 2026-12-03 the names core keeps that guard (UADD/Names.lua Good: Latin left is no answer, lesson 68)
    "questlatin": ("UADD:Names.lua", 'if find(uk, "%a") and find((gsub(uk, "[IVXL]+", "")), "%a") then return nil end',
                   "", 15),
    # 2026-12-02, 1.21.0: the /rts help lines (command kept, what it does ours); the replay menu's rows (the game's
    # menu: the post-hook, and our font read back before our word: without it, our word in the row's own font)
    "help": ("Chat.lua", " or Help(rest) or W.Translate(rest)", " or W.Translate(rest)", 16),
    "menuhook": ("Menu.lua", 'hooksecurefunc(Menu, "PopulateDescription", ns.Guard(OnMenu))', "", 17),
    "menufont": ("Menu.lua", "    local ok, took = pcall(U.CyrOnLocked, fs)\n"
                 "    if not (ok and took and CyrFont(fs)) then return end", "", 17),
    "menuhold": ("Module.lua", "        U.SafeCall(Chat.Sync)\n        U.SafeCall(Mn.Sync)\n",
                 "        U.SafeCall(Chat.Sync)\n", 17),
    # 2026-12-02: the Friends box's hint stayed English (the walker skipped the text box: no hints)
    "hint": ("Screen.lua", "    hints = true,", "", 18),
    # 2026-12-03: "/uadd missed on" noted none of its windows' English (the walker's Lookup never noted a miss);
    # its capital headers were kept out
    "missed": ("Screen.lua", '            U.Missed("rts", en, fs)', "", 19),
    "misskeep": ("Module.lua", ' or plain:find("%u%u%u%u")', "", 19),
}
MUTANTS.update(MUTANTS8, **MUTANTS9)    # steps 20 and 21 (flow_rts_mod8.py, flow_rts_mod9.py)
MUTANTS.update(MUTANTS10)               # step 22 (flow_rts_mod10.py)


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


MODES = ("Code.7c8c7982", "Code.a122cfd8", "Code.4c49d02a")     # the map's replay menu: alone, real, played time


def put_extra(c):
    """Steps 16 and 17, from the pin at run time: R.HELPS, every /rts command's name and help ({name, help}, the
    addon's ns.Command literals); R.MODES, the replay menu's three labels in its order. Unreadable: R.EXwhy."""
    import re
    R = c.H.rtsmod
    try:
        import hashtext as HT
        import lua_literals as LL
        import rts_source as RS
        d = RS.addon_dir()
        helps = []
        for f in sorted(os.listdir(d)):
            if f.endswith(".lua"):
                for m in re.finditer(r'ns\.Command\("(\w+)",\s*"((?:[^"\\\n]|\\.)*)"', read_text(os.path.join(d, f))):
                    helps.append([lua_str(m.group(1)), lua_str(m.group(2))])
        by = {"Code." + HT.djb2(en): en for en, *_ in LL.literals(os.path.join(d, "Map.lua"))}
        modes = [by.get(k) for k in MODES]
    except Exception as e:  # noqa: BLE001
        R.EXwhy = f"addon not readable ({type(e).__name__})"
        return
    if len(helps) < 5 or None in modes:
        R.EXwhy = f"{len(helps)} help lines, replay labels found: {[m is not None for m in modes]}"
        return
    R.HELPS = c.lua.table_from([c.lua.table_from(h) for h in helps])
    R.MODES = c.lua.table_from([lua_str(m) for m in modes])


def load(c):
    from flow_rts_hints import put_hints   # step 18's input
    for f in ("flow_rts_mod.lua", "flow_rts_mod2.lua", "flow_rts_mod3.lua", "flow_rts_mod4.lua", "flow_rts_mod5.lua",
              "flow_rts_mod6.lua", "flow_rts_mod7.lua", "flow_rts_mod8.lua", "flow_rts_mod9.lua",
              "flow_rts_mod10.lua", "flow_rts_mod11.lua", "flow_rts_mod12.lua", "flow_rts_mod13.lua",
              "flow_rts_mod14.lua"):
        c.lua.execute(read_text(os.path.join(HERE, f)))
    put_pieces(c)
    put_extra(c)
    put_hints(c)
    put_popup(c)
    put_names(c)


# Steps 14 to 19 run before step 13: step 13 ends with the module off for errors.
ORDER = list(range(1, 13)) + list(range(14, 28)) + [13]


def module_check(n, check, c, M):
    if n == 1:
        load(c)
    if n == 13:
        for k in range(14, 28):
            module_check(k, check, c, M)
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
    if n == 14:
        pieces_real(check)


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
        for n in ORDER[:ORDER.index(step) + 1]:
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
