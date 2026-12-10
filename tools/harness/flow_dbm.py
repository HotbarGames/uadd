"""UADD_DBM on a stand-in for Deadly Boss Mods (tools/harness/dbm: made-up English), steps in flow_dbm.lua.
new_module: UADD_DBM short=dbm licence=arr key=dbm target=DBM-Core

The stand-in: a warning and a special warning frame (font strings rotated by reading the one before, font set again by
UpdateWarningOptions), DBT-like bars (the id is the English text, frames reused, Shift+click reads the bar's text back
and sends it, a second announce hook reads it back too), local chat by DEFAULT_CHAT_FRAME:AddMessage with DBM's prefix,
an options window built at its first open (a tab, a tree row with its font object reset at each redraw, a SimpleHTML
check box label set twice, an auto option line with a spell link and a boss name glued after a line break, a menu row).
Steps: 1 the walk is ours, in a Cyrillic font  2 the hold key gives the English, ours on release  3 off: English, every
font, a new warning and bar and a print; on: ours  4 a window made later; its own font set again after our text (now and
a second later), off  5 chat with its prefix, a tooltip line from its files  6 Shift+click on a bar: the bar shows ours,
the line SENT is English (also the announce hook, a reused frame, held, off)  7 auto option lines: spell link, boss glued
after a line break, an unknown spell or boss keeps the whole line English  8 combat, on in a fight  9 no data and a spell
no source has: whole English, a player's note  10 warnings as DBM draws them, the spell first and a recoloured player
or a count after it: ours, sent English; a spell no source has or English in the player's slot: whole English  11 5
errors turn the module off, the English back. Then up to 5 real texts
of the installed addon (read at run time, never written down) and its half-translation check (halves_dbm.py). Boxes:
boxes.py watches every step.
mutants(check) cuts one fix out of the module in memory and wants its step to fail; they run with --prove.
"""
import gc
import os
import sys

import halves_mods
import session
from loader import Addon, Client, lua_str, read_text, txt

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from flow import Check  # noqa: E402

HERE = os.path.dirname(os.path.abspath(__file__))
MODULE, TARGET = "UADD_DBM", "DBM-Core"
STAND_IN = Addon(TARGET, os.path.join(HERE, "dbm", TARGET), session.FLAVOR)
LAST = 11

CUT_LUA = r"""
local H, cut = HARNESS, { wasCut = false }
H.dbmcut = cut
local runFile = H.runFile
function H.runFile(addon, path, code)
    if addon == (cut.addon or "UADD_DBM") and cut.file and path:sub(-#cut.file) == cut.file then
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
    "late": ("Screen.lua", '"DBMInfoFrame", "DBMRangeCheck", "DBMArrow", "DBMNotesEditor",\n    "DBMHyperLinks", "DBMRaidChecksFrame", "DBMBattleRezTimerFrame" }',
             '"DBMInfoFrame", "DBMArrow", "DBMNotesEditor",\n    "DBMHyperLinks", "DBMRaidChecksFrame", "DBMBattleRezTimerFrame" }', 4),
    "send": ("Swap.lua", 'if rawget(fs, "GetText") == nil then rawset(fs, "GetText", EnGet) end', "", 6),
    # the addon's read of a bar: other Cyrillic drawn over ours gives the English; a secret value is left as it is
    "sendcyr": ("Swap.lua", "if s == r.uk or find(s, CYR) then return r.en end", "if s == r.uk then return r.en end", 6),
    "plain": ("Swap.lua", "local r, s = rec[fs], U.Plain(t)", "local r, s = rec[fs], t", 6),
    "html": ("Gui.lua", 'if not pcall(hooksecurefunc, h, "SetText", OnSet) then return false end', "if true then return false end", 1),
    # core U.HtmlCyrOn / U.HtmlFontBack (UADD/HtmlFont.lua): the SimpleHTML label's paragraph font on, its own back off
    "htmlon": ("UADD/HtmlFont.lua", "local okS = pcall(h.SetFont, h, kind, path, tonumber(size) or 12, flags or \"\")",
               "local okS = false", 1),
    "htmlback": ("UADD/HtmlFont.lua", "function U.HtmlFontBack(h, was)\n", "function U.HtmlFontBack(h, was) do return end\n", 3),
    "fontpost": ("Swap.lua", 'pcall(hooksecurefunc, fs, "SetFont", OnFont)', "", 4),
    "held": ("Swap.lua", "if installed and ns.WordsWanted() and Covered(fs) then", "if installed and Covered(fs) then", 2),
    "link": ("Words.lua", 'if linked then read = gsub(s,', 'if false then read = gsub(s,', 1),
    "names": ("Words.lua", ', names = { "spell", "npc", "item", "zone" } }', " }", 1),
    "chat": ("Chat.lua", "local uk = W.Text(rest)", "local uk = nil", 5),
    "swapoff": ("Module.lua", "    U.SafeCall(Swap.Remove)\n", "", 3),
    "guioff": ("Module.lua", "    U.SafeCall(Gui.Remove)\n", "", 3),
    # a game name first, in the middle, with recoloured or plain players (Lead.lua)
    "lead": ("Words.lua", "uk = P.Shapes(read) or (ns.Lead and ns.Lead(s))", "uk = P.Shapes(read)", 10),
    "middle": ("Lead.lua", 'and find(s, "^%u", p + 1) then out[#out + 1] = p + 1 end', "and false then end", 10),
    "runs": ("Lead.lua", "local runs, codes = Runs(s), P.Codes(s)", "local runs, codes = {}, P.Codes(s)", 10),
    "pair": ("Lead.lua", "if w.a > x.b then", "if false then", 10),
}


def module_there():
    return os.path.isfile(os.path.join(session.REPO, MODULE, MODULE + ".toc"))


def _addon(name):
    return Addon(name, os.path.join(session.REPO, name), session.FLAVOR)


def game(saved=None, cut=None):
    """The stand-in, UADD and the module, started; saved: its saved data as Lua. Returns (c, M, cut box)."""
    c = Client([STAND_IN, _addon("UADD"), _addon(MODULE)], {TARGET: saved} if saved else None, "enUS")
    c.lua.execute(CUT_LUA)
    box = c.H.dbmcut
    if cut:
        f = cut[0]
        if "/" in f:                                     # a core file (UADD/Font.lua): the core addon's
            box.addon, f = lua_str(f.split("/")[0]), f.split("/")[1]
        box.file, box.old, box.new = (lua_str(x) for x in (f, *cut[1:3]))
    for name in ("menu_compositor.lua", "flow_rts_menu.lua", "flow_dbm.lua", "flow_dbm2.lua"):   # the game's menu (rows lent out, lesson 38)
        c.lua.execute(read_text(os.path.join(HERE, name)))
    c.start()
    c.H.pump(20)
    return c, c.H.dbm, box


def shown():
    """For the chaos recipe: the game with the made-up Ukrainian shown in its windows."""
    c, M, _ = game()
    M.inject()
    M.late()
    M.wait(0.5)
    return c


def halves(check, c, note=""):
    """The half-translation check; halves_mods.dbm when the lead has added it, else the same call here."""
    import halves_dbm
    if hasattr(halves_mods, "dbm"):
        return halves_mods.dbm(check, c, note)
    import halves_cover
    if MODULE not in halves_cover.COVERED:
        return check("half translations", None, "SKIP: UADD_DBM is not in halves_cover.COVERED yet (the lead adds it)")
    halves_mods.run(check, MODULE, *halves_dbm.parts(c, note), glue=True)


def results(M, n):
    return [(txt(r[1]), r[2], txt(r[3]) if r[3] is not None else "") for r in M.R[n]().values()]


def real_keys(check, M):
    name = "real texts of the addon show our data"
    try:
        import dbm_source as S
        rows, why = S.source(S.addon_dir())
    except Exception as e:  # noqa: BLE001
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
    import dbm_source as S
    halves(check, c if (S.addon_dir() / S.TOC).is_file() else None)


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
        n = read_text(os.path.join(session.REPO, *(f.split("/") if "/" in f else (MODULE, f)))).count(old)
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
        checks.append(Check("dbm: " + name, True if skip else bool(ok),
                            ("SKIP: " if skip and not str(detail).startswith("SKIP") else "") + str(detail)))
    if not module_there():
        check("module", None, f"SKIP: {MODULE} folder missing")
        halves(check, None, "skipped: " + MODULE + " folder missing")
        return checks, {"module": False}
    steps(check)
    if prove:
        mutants(check)
    return checks, {"module": True}


if __name__ == "__main__":       # alone: python3 tools/harness/flow_dbm.py [--prove]
    cs, fs = run_checks("--prove" in sys.argv)
    for x in cs:
        tag = "SKIP  " if x.detail.startswith("SKIP") else ("PASS  " if x.ok else "FAIL  ")
        print(tag + x.name + (f"  [{x.detail[:300]}]" if x.detail and tag != "PASS  " else ""))
    print(fs)
    print(f"{sum(x.ok for x in cs)}/{len(cs)} ok")
    sys.exit(0 if all(x.ok for x in cs) else 1)
