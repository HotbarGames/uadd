"""UADD_WoWForeverFitness on a stand-in for WoW Forever Fitness (tools/harness/wff: made-up English), steps in flow_wff.lua
(1-7, 13) and flow_wff2.lua (8-12).
new_module: UADD_WoWForeverFitness short=wff licence=none key=wff target=WoWForeverFitness

Steps: 1 the walk is ours, in a Cyrillic font  2 the hold key gives the English, ours on release  3 off: English,
font and print too; on: ours  4 a window made later; the heat map readout (its hint ours, mouse moves ask no words)
5 a print with its prefix  6 a tooltip line from its files (left shown: the hold key and off give its English, release
ours; one Ukrainian of two Englishes: each line its own), the same line from other code stays English  7 combat: nothing
new is walked in a fight  8 mark and long texts (boxes)
9 the History row title in the latin-only FRIZQT font from the saved English debt Type (hold, off, redraw)
10 a string.upper header, a value slot, a free name, a bullet line, other English in a slot, an orange text keyed with
its colour, a body the F.A.Q. search marked  11 a popup with a slot,
bullets and line breaks  12 the player's edit box text  13 5 errors turn the module off, the English back.
Then up to 5 real texts of the installed addon (read at run time, never written down), its head rows glued to a time
in English units (unit_tails), and its half-translation check (halves_wff.py). Then, on a fresh game, "cells"
(flow_wff_cells.lua, Cells.lua): label cells, grouped numbers, money, professions, the roster card; then "feed"
(flow_wff_feed.lua, Feed.lua): the Live Feed's achievement and rank lines, its rows' English read at run time; then "names"
(flow_wff_names.lua, Names.lua): a player named like a row of ours keeps the name in each name position (lesson 13).
Boxes: boxes.py watches every step.
mutants(check) cuts one fix out of the module in memory and wants its step to fail; they run with --prove.
"""
import gc
import os
import sys

import halves_mods
import session
from flow_wff_feed import feed, names
from loader import Addon, Client, lua_str, read_text, txt

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from flow import Check  # noqa: E402

HERE = os.path.dirname(os.path.abspath(__file__))
MODULE, TARGET = "UADD_WoWForeverFitness", "WoWForeverFitness"
STAND_IN = Addon(TARGET, os.path.join(HERE, "wff", TARGET), session.FLAVOR)
LAST = 13
LUA = ("flow_wff.lua", "flow_wff2.lua", "flow_wff_cells.lua", "flow_wff_feed.lua", "flow_wff_names.lua")   # helpers, 1-7, 13; 8-12; cells; feed; names

CUT_LUA = r"""
local H, cut = HARNESS, { wasCut = false, list = {} }
H.wffcut = cut
function cut.add(file, old, new) cut.list[#cut.list + 1] = { file, old, new } end
local runFile = H.runFile
function H.runFile(addon, path, code)
    local mine = addon == "UADD_WoWForeverFitness"
    if mine or addon == "UADD" then                     -- a core file: its key is "../UADD/<file>"
        local p = mine and path or "../UADD/" .. path
        for _, e in ipairs(cut.list) do
            if (mine or e[1]:sub(1, 3) == "../") and p:sub(-#e[1]) == e[1] then
                local a, b = code:find(e[2], 1, true)
                if a then code, cut.wasCut = code:sub(1, a - 1) .. e[3] .. code:sub(b + 1), true end
            end
        end
    end
    return runFile(addon, path, code)
end
"""
EDITS = []       # (file, old, new) applied to every game: for a try-out with a scratch change only (empty when landed)

# name: (file, old text, new text, the step that must fail)
MUTANTS = {
    "font": ("Screen.lua", "font = true,", "font = false,", 1),
    "remove": ("Module.lua", "    U.SafeCall(Screen.Remove)\n", "", 3),
    "late": ("Screen.lua", 'prefix = "WFF",', 'prefix = "NoSuchPrefix",', 4),
    "readout": ("Screen.lua", "if Readout(fs) and ", "if false and ", 4),
    "orange first": ("Words.lua", "pcall(Look, s)", "pcall(Look, Unlight(s))", 10),
    "unlight": ("Words.lua", "return plain ~= s and Look1(plain) or nil", "return nil", 10),
    "tip note": ("Chat.lua", "if en then pcall(Note, en, uk) end", "", 6),
    "unit tail": ("Words.lua", '    if find(x, "%d[dhms]%f[%A]") then return true end\n', "", "units"),
    "prints": ("Chat.lua", "    U.SafeCall(prints.Start)\n", "", 5),
    "prefix whole": ("Chat.lua", "local uk = W.Translate(s) ", "local uk = nil ", 5),
    "empty t": ("Index.lua", 'return letter == "t" and "" or false', "return false", "halves"),
    "plural letter": ("Index.lua", '    if letter == "p" then', '    if false then', "halves"),
    "from": ("Chat.lua", "from = FROM,", "", 6),
    "tip back": ("Chat.lua", "    U.SafeCall(EachLine, TipBack) wipe(backed)", "", 6),
    "tip held": ("Chat.lua", "        U.SafeCall(EachLine, TipBack)\n", "", 6),
    "tip again": ("Chat.lua", "U.SafeCall(EachLine, TipAgain)", "", 6),
    "fight": ("Module.lua", "        if ns.On() then U.SafeCall(Screen.Install) end\n", "", 7),
    "popups": ("Chat.lua", "names = POPUPS,", "names = {},", 11),
    "fault": ("Words.lua", 'if U.Fault then pcall(U.Fault, "wff", tostring(uk)) end', "", 13),
    "picker": ("Screen.lua", 'if type(f) == "table" then W.Walk(f) end', "", 11),
    "cells look":("Words.lua", "if C then return C.Look(s) or Feed(s) end", "", "cells"),
    "feed": ("Words.lua", "local F = ns.Feed return F and F(s) or nil", "return nil", "feed"),
    "feed long": ("Words.lua", "local ok, uk = pcall(Feed, s) return ok and uk or nil", "return nil", "feed"),
    "feed slot": ("Feed.lua", "local xuk = P.Exact(x)", "local xuk = P.Exact(x) or x", "feed"),
    "feed name": ("Feed.lua", 'elseif find(who, "%a") and not P.OneName(who) then', "elseif false then", "feed"),
    "feed day": ("Feed.lua", "tuk = U.DateUk and U.DateUk(t)", "tuk = t", "feed"),
    "feed lines": ("Feed.lua", "out[n] = uk or l", "if not uk then return nil end out[n] = uk", "feed"),
    "label": ("Cells.lua", "local uk = ns.WFF[Key(x .. t)]", "local uk = nil", "cells"),
    "groups": ("Cells.lua", "return digits .. sub(x, #core + 1)", "return nil", "cells"),
    "money": ("Cells.lua", "if not coins or #g > 7", "if true or #g > 7", "cells"),
    "prof": ("Cells.lua", "local uk = ProfName(name or x)", "local uk = nil", "cells"),
    "roster": ("Cells.lua", "if Roster(s) then return Again(s, true) end", "", "cells"),
    "roster names": ("Cells.lua", "if inner and Wd.P.OneName(inner) then", "if false then", "cells"),
    "feed named": ("Words.lua", "if Named(s) then return Feed(s) end", "", "feed"),
    "board": ("Names.lua", "local rank, name, num, tail = Shape(l)", "local rank, name, num, tail = nil", "names"),
    "name label": ("Screen.lua", "if N and N.Label(fs, en) then return nil, false end", "", "names"),
    "place": ("Names.lua", "return not (s and PLACE[Key(s)])", "return true", "names"),
    "free first": ("../UADD/Shapes.lua", "return uk or sl.uk or (sl.get and sl.get(x)) or nil",
                   "return sl.uk or (sl.get and sl.get(x)) or uk or nil", "names"),     # core: the old order back
}


def module_there():
    return os.path.isfile(os.path.join(session.REPO, MODULE, MODULE + ".toc"))


def _addon(name):
    return Addon(name, os.path.join(session.REPO, name), session.FLAVOR)


def game(saved=None, cut=None):
    """The stand-in, UADD and the module, started; saved: its saved data as Lua. Returns (c, M, cut box)."""
    c = Client([STAND_IN, _addon("UADD"), _addon(MODULE)], {TARGET: saved} if saved else None, "enUS")
    c.lua.execute(CUT_LUA)
    box = c.H.wffcut
    for e in EDITS:
        box.add(*(lua_str(x) for x in e[:3]))
    if cut:
        box.add(*(lua_str(x) for x in cut[:3]))
    for f in LUA:
        c.lua.execute(read_text(os.path.join(HERE, f)))
    c.start()
    c.H.pump(20)
    return c, c.H.wff, box


def shown():
    """For the chaos recipe: the game with the made-up Ukrainian shown in its windows."""
    c, M, _ = game()
    M.inject()
    M.late()
    M.wait(0.5)
    return c


def results(M, n):
    return [(txt(r[1]), r[2], txt(r[3]) if r[3] is not None else "") for r in M.R[n]().values()]


def real_keys(check, M):
    name = "real texts of the addon show our data"
    try:
        import wff_source as S
        rows, why = S.source(S.addon_dir())
    except (Exception, SystemExit) as e:  # noqa: BLE001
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


TAILS = ("3d 5h", "1h 5m", "45s")      # made-up times in English units


def unit_tails(check, c):
    """Lesson 7: each real row of ours that ends in a space (a head the addon glues a value to), glued to a time in
    English units: Words.lua's pieces (Glued, Parts) must keep the whole line English, never ours plus "3d 5h"."""
    name = "a head glued to a time in English units stays whole English"
    try:
        import hashtext
        import wff_source as S
        rows, _ = S.source(S.addon_dir())
    except (Exception, SystemExit) as e:  # noqa: BLE001
        return check(name, None, f"SKIP: addon not readable ({type(e).__name__})")
    ns = c.H.ns.UADD_WoWForeverFitness
    heads = [(k, en) for k, en, *_ in rows if en.endswith(" ") and not hashtext.is_template(en) and ns.WFF[k] is not None]
    if not heads:
        return check(name, None, "SKIP: no head row with Ukrainian")
    bad = [k for k, en in heads for t in TAILS for x in (en + t, "|cffffd100" + en + "|r" + t)
           if ns.Words.Translate(lua_str(x)) is not None]
    check(name, not bad, f"{len(heads)} heads x {len(TAILS) * 2} lines; ours with English units: {bad[:5]}")


def cells(check, c):
    """Cells.lua (flow_wff_cells.lua): label cells, grouped numbers, money, professions, the roster card."""
    for r in c.H.wff.cells().values():
        check("cells: " + txt(r[1]), r[2], txt(r[3]).replace("\n", "\\n") if r[3] is not None else "")


EXTRA = {"halves": halves_mods.wff, "units": unit_tails, "cells": cells, "feed": feed, "names": names}    # checks a mutant may name instead of a step number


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
    c, M, _ = game()
    real_keys(check, M)
    unit_tails(check, c)
    try:
        import wff_source as S
        have = (S.addon_dir() / S.TOC).is_file()
        halves_mods.wff(check, c if have else None)
    except (SystemExit, TypeError) as e:        # the generator's tables are not finished: a named skip, not a pass
        check("halves", None, f"SKIP: generator tables not ready ({e})")
    del c
    c, M, _ = game()
    cells(check, c)
    del c
    c, M, _ = game()
    feed(check, c)
    del c
    c, M, _ = game()
    names(check, c)


def reach(step, cut=None):
    """Steps 1..step (or a check of EXTRA by its name) on a fresh game; returns (all passed, cut applied, failing
    names)."""
    c, M, box = game(None, cut)
    bad = []
    try:
        if step in EXTRA:
            got = []
            EXTRA[step](lambda name, ok, detail="": got.append((ok, str(detail)[:120])), c)
            bad += [d for ok, d in got if ok is False]
        for n in range(1, step + 1 if isinstance(step, int) else 1):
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
        checks.append(Check("wff: " + name, True if skip else bool(ok),
                            ("SKIP: " if skip and not str(detail).startswith("SKIP") else "") + str(detail)))
    if not module_there():
        check("module", None, f"SKIP: {MODULE} folder missing")
        halves_mods.wff(check, None, "skipped: " + MODULE + " folder missing")
        return checks, {"module": False}
    steps(check)
    if prove:
        mutants(check)
    return checks, {"module": True}


if __name__ == "__main__":       # alone: python3 tools/harness/flow_wff.py [--prove]
    cs, fs = run_checks("--prove" in sys.argv)
    for x in cs:
        tag = "SKIP  " if x.detail.startswith("SKIP") else ("PASS  " if x.ok else "FAIL  ")
        print(tag + x.name + (f"  [{x.detail[:300]}]" if x.detail and tag != "PASS  " else ""))
    print(fs)
    print(f"{sum(x.ok for x in cs)}/{len(cs)} ok")
    sys.exit(0 if all(x.ok for x in cs) else 1)
