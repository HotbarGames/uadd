"""UADD_GlowingBars on a stand-in for Glowing Bars (tools/harness/gb: made-up English), steps in flow_gb.lua.
new_module: UADD_GlowingBars short=gb licence=mit key=gb target=GlowingBars

Steps: 1 the walk is ours, in a Cyrillic font, What's New stays English  2 the hold key gives the English, ours on
release  3 off: English, font and print too; on: ours  4 windows made later (table, tabs, headers, view button), the
player's own texts stay  5 a print with its prefix  6 tooltip lines (AddLine and a row's SetText), other code's stay
English  7 tab buttons and checkbox rows as wide as our words (they are measured once)  8 the Settings canvas
9 the shared notice (WowkitNotices.text): "Running low: <item> (<n>)", "<type>: <spell>", type-only, player text, one
line per type, another addon's line; a name with no Ukrainian keeps the whole line English; the party lines (the real
templates when the addon is there: a spell and players' names, or their count)  10 notice: hold, off, on,
200 SetText calls  11 combat: nothing new is walked in a fight  12 the audit recipe  13 5 errors turn the module off,
the English back. On a fresh game (after step 1): 14 the player's profile names ("Tank", one of our words) stay as typed
on the Profiles rows' buttons and in their lists, on, held and off; a profile named like the own line stays as typed
15 notices and a walked label: a name that says "not now" inside a template line is ours on the retry / next walk;
the shared text made later by another addon of the author is still read  16 lines glued from two of its texts (the add
row's hint, Help bullets, notes, flow_gb_glued.lua): every part ours or the exact English; every real one of the pinned
addon too (flow_gb_real.py).
Then up to 5 real texts of the installed addon (read at run time, never written down) and its half-translation check
(halves_gb.py). Boxes: boxes.py watches every step. The audit recipe (UADD_GlowingBars/SelfTest.lua): flow_selftest_gb.py
mutants(check) cuts one fix out of the module in memory and wants its step to fail; they run with --prove.
"""
import gc
import os
import sys

import flow_gb_real
import halves_mods
import session
from loader import Addon, Client, lua_str, read_text, txt

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from flow import Check  # noqa: E402

HERE = os.path.dirname(os.path.abspath(__file__))
MODULE, TARGET = "UADD_GlowingBars", "GlowingBars"
STAND_IN = Addon(TARGET, os.path.join(HERE, "gb", TARGET), session.FLAVOR)
LAST = 13
FRESH = (14, 15, 16)      # run on a fresh game after step 1 (step 13 leaves the module off)

CUT_LUA = r"""
local H, cut = HARNESS, { wasCut = false }
H.gbcut = cut
local runFile = H.runFile
function H.runFile(addon, path, code)
    if addon == "UADD_GlowingBars" and cut.file and path:sub(-#cut.file) == cut.file then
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
    # steps 1 and 4 only (MUTANT_STEPS): no step between them walks the windows by other means
    "late": ("Screen.lua", 'prefix = "GlowingBars",', 'prefix = "NoSuchPrefix",', 4),
    "born": ("Screen.lua", "U.CalledFrom(FROM) == true", "false", 4),
    "prints": ("Chat.lua", "    U.SafeCall(chat.Install)\n", "", 5),
    "from": ("Chat.lua", "from = FROM,", "", 6),
    # Words.lua's own try: a slot at the start or mid-line (party notices, conditions); a player's name with a space
    "span": ("Words.lua", "P.TRIES.span = Span", "", 9),
    "list": ("Words.lua", 'find(one, " ", 1, true) or ', "", 9),
    # the audit recipe (SelfTest.lua, step 12): the settings window left shown; the table's view and tab not put back;
    # the What's New tab visited
    "audit hide": ("SelfTest.lua", "if l and Shown(l) and not state.looks then pcall(l.Hide, l) end", "", 12),
    "audit view": ("SelfTest.lua", "if view and ViewButton() and Click(ViewButton()) then state.back.swapped = false end", "", 12),
    "audit tab": ("SelfTest.lua", "if needTab and tabs[tab] then Click(tabs[tab]) end", "", 12),
    "audit news": ("SelfTest.lua", 'return type(t) == "string" and t:find("^What.s New$") ~= nil', "return false", 12),
    # lesson 13: profile names known by their row (optionVariable), not by the words
    "player": ("Screen.lua", "        if player then return nil, false end\n", "", 14),
    # a profile named like the own line: no kept answer of the own line skips the player test
    "playerkeep": ("Screen.lua", "        if not keep then return uk, false end\n", "", 14),
    # lesson 34: a walked label's "not now" is never kept by the walker
    "walkwait": ("Screen.lua", "            if ns.Words.Waited() then return nil, false end", "", 15),
    # lesson 34: a "not now" of a template's name slot asked again, never kept
    "wait": ("NoticeRead.lua", "    if not uk and W.Waited and W.Waited() then waited = true end\n", "", 15),
    # the shared text made by another addon of the author: hooked when its frame is born
    "soon": ("Screen.lua", "if not mine and ns.Notice then ns.Notice.Soon() end", "", 15),
    # lesson 6: a line glued from its own texts, each shape's reader; one unknown part keeps the whole line English
    "glued": ("Words.lua", "    if uk == nil then uk = ns.Glued.Read(s, P.Exact, Whole, Asked) end\n", "", 16),
    "gluedtimes": ("Glued.lua", " or Times(label))", ")", 16),
    "gluedhint": ("Glued.lua", "return Pair(s) or Parens", "return Parens", 16),
    "gluedbullet": ("Glued.lua", "    if sub(s, 1, #BULLET) == BULLET then return Bullet(s) end\n", "", 16),
    "gluedicon": ("Glued.lua", '    if sub(s, 1, 2) == "|T" then return Icon(s) end\n', "", 16),
    "gluedrow": ("Glued.lua", "Exact(text) or Parens(text, Named)", "Exact(text)", 16),
    "gluednote": ("Glued.lua", '    if sub(s, 1, 7) == "CDM: |c" then return Note(s) end\n', "", 16),
    "gluedchoice": ("Glued.lua", '    if sub(s, 1, 2) == "|c" then return Choice(s) end\n', "", 16),
    "gluedauto": ("Glued.lua", " or Parens(s, Auto)", "", 16),
    "gluedsample": ("Glued.lua", " or Sample(s)\n", "\n", 16),
    "gluedhalf": ("Glued.lua", "local ub = ua and Exact(sub(s, a + 2))", "local ub = ua and (Exact(sub(s, a + 2)) or sub(s, a + 2))", 16),
    "gluedgroup": ("Glued.lua", "    if not Is(AUTO, a) then return nil end\n", "", 16),
    "gluedwait": ("Glued.lua", "    if wait then Wait() end\n", "", 16),
    "gluedcap": ("Glued.lua", "local MAXCUTS = 8", "local MAXCUTS = 10000", 16),
}


ONLY_4 = ("late", "born")      # run step 1 and step 4 alone (steps 2 and 3 walk every window by other means)


def module_there():
    return os.path.isfile(os.path.join(session.REPO, MODULE, MODULE + ".toc"))


def _addon(name):
    return Addon(name, os.path.join(session.REPO, name), session.FLAVOR)


PARTY = {"party": "Code.b2386866", "count": "Code.38113f88"}    # NOTICE_PARTY, NOTICE_PARTY_COUNT
_party = []


def party():
    """{name: English} of the real party notice templates, read from the installed addon at run time (never written
    down); None when it is not there (step 9 then uses made-up ones of the same shape)."""
    if not _party:
        try:
            import gb_source as S
            rows, _ = S.source(S.addon_dir())
            by_key = {r[0]: r[1] for r in rows}
            _party.append({n: by_key[k] for n, k in PARTY.items()} if all(k in by_key for k in PARTY.values()) else None)
        except Exception:  # noqa: BLE001
            _party.append(None)
    return _party[0]


def game(saved=None, cut=None):
    """The stand-in, UADD and the module, started; saved: its saved data as Lua. Returns (c, M, cut box)."""
    c = Client([STAND_IN, _addon("UADD"), _addon(MODULE)], {TARGET: saved} if saved else None, "enUS")
    c.lua.execute(CUT_LUA)
    box = c.H.gbcut
    if cut:
        box.file, box.old, box.new = (lua_str(x) for x in cut[:3])
    for f in ("flow_gb.lua", "flow_gb_notice.lua", "flow_gb_audit.lua", "flow_gb_player.lua", "flow_gb_glued.lua"):
        c.lua.execute(read_text(os.path.join(HERE, f)))
    if party():
        c.H.gb.PARTY = c.lua.table_from({n: lua_str(en) for n, en in party().items()})
    c.start()
    c.H.pump(20)
    return c, c.H.gb, box


def shown():
    """For the chaos recipe: the game with the made-up Ukrainian shown in its windows."""
    c, M, _ = game()
    M.inject()
    M.late()
    c.lua.execute("local S = GlowingBarsStandIn S.OpenLooks() S.OpenProfiles() S.OpenAdded() S.panel:Show() "
                  "S.Notice({ '|cffff8800' .. S.T.low .. ': Quix potion (0)|r', '|cffff8800' .. S.T.buff .. ': Gizmo Zap|r' })")
    M.wait(0.5)
    return c


def results(M, n):
    return [(txt(r[1]), r[2], txt(r[3]) if r[3] is not None else "") for r in M.R[n]().values()]


def real_keys(check, M):
    name = "real texts of the addon show our data"
    try:
        import gb_source as S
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
    results(M, 1)
    for n in FRESH:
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
    import gb_source as S
    flow_gb_real.check(check, M, S.addon_dir(), lua_str)
    halves_mods.gb(check, c if (S.addon_dir() / S.TOC).is_file() else None)


def reach(step, cut=None, only=False):
    """Steps 1..step on a fresh game (only: steps 1 and step alone); returns (all passed, cut applied, failing names)."""
    c, M, box = game(None, cut)
    bad = []
    try:
        for n in ([1, step] if step >= 12 or only else range(1, step + 1)):     # the audit's step needs only the data (step 1)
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
        only = name in ONLY_4
        if (step, only) not in base:
            base[step, only] = reach(step, None, only)
        if not base[step, only][0]:
            check(f"mutant {name}: the base passes to step {step}", False, base[step, only][2][:3])
            continue
        ok, was, bad = reach(step, (f, old, new), only)
        check(f"mutant {name}: {f} fix cut, step {step} fails", was and not ok, f"cut={was}; failing: {bad[:3]}")


def run_checks(prove=False):
    """Every check of this file. Returns (checks, facts)."""
    checks = []

    def check(name, ok, detail=""):
        skip = ok is None
        checks.append(Check("gb: " + name, True if skip else bool(ok),
                            ("SKIP: " if skip and not str(detail).startswith("SKIP") else "") + str(detail)))
    if not module_there():
        check("module", None, f"SKIP: {MODULE} folder missing")
        halves_mods.gb(check, None, "skipped: " + MODULE + " folder missing")
        return checks, {"module": False}
    steps(check)
    if prove:
        mutants(check)
    return checks, {"module": True}


if __name__ == "__main__":       # alone: python3 tools/harness/flow_gb.py [--prove]
    cs, fs = run_checks("--prove" in sys.argv)
    for x in cs:
        tag = "SKIP  " if x.detail.startswith("SKIP") else ("PASS  " if x.ok else "FAIL  ")
        print(tag + x.name + (f"  [{x.detail[:300]}]" if x.detail and tag != "PASS  " else ""))
    print(fs)
    print(f"{sum(x.ok for x in cs)}/{len(cs)} ok")
    sys.exit(0 if all(x.ok for x in cs) else 1)
