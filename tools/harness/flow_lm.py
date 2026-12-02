"""UADD_LeatrixMaps on a stand-in for Leatrix Maps (tools/harness/lm: made-up English), steps in flow_lm.lua and flow_lm2.lua.
new_module: UADD_LeatrixMaps short=lm licence=none key=lm target=Leatrix_Maps

Steps: 1 the walk is ours, in a Cyrillic font  2 the hold key gives the English, ours on release  3 off: English, font
and print too; on: ours  4 a window made later  5 its prints (no prefix), the first-run glued line  6 a tooltip line from
its files (glued "*" note), the same line from other code stays English  7 the pin tooltip: glued names, one unknown =
whole English, "wait" never kept  8 the dungeon tooltip  9 the discovery tooltip and the hover label  10 pin tooltips
held and off (also off while held over ours)  11 the zone menu rows (English in v1) and the zone label: left alone, whole
English  12 combat  13 5 errors turn the module off, a pin line of ours English; on again, the pin tooltip and hover
label ours; then its real texts (read at run time from the pin, never written down) and, each in a game of its own: 14 a
hidden page, 15 its language another one (module off, says so), 16 its language automatic, 17 a copy of our Ukrainian
(boxes), 18 off at login, on later, 19 the two menu buttons on the map's title bar (flow_lm3.lua: its words ours in a
Cyrillic font, sized by its fit; held, off, on; game names and a look-alike of other code left); and its half-translation check (halves_lm.py). Boxes: boxes.py watches every step.
The pins' short real labels (a few words) are read from the pin into LeaMapsFeed before the game starts; the stand-in
and the flow use them by role, so the module's real rows are tried. mutants(check) cuts one fix out of the module in
memory and wants its step to fail; they run with --prove.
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
MODULE, TARGET = "UADD_LeatrixMaps", "Leatrix_Maps"
STAND_IN = Addon(TARGET, os.path.join(HERE, "lm", TARGET), session.FLAVOR)
LAST = 13
OTHER = "LeaMapsDB = { AddonLanguage = 8 }"      # its language another one (3 and up)
AUTO = "LeaMapsDB = { AddonLanguage = 1 }"
OFF = "UADD_DB = { modules = { lm = { enabled = false } } }"   # UADD's saved data: "/uadd lm off" before the reload

# role: a short label of the addon the pins use (checked present in the pin; never more than a few words)
FEED = {
    "reloadNote": "Requires UI reload.", "enter": "Enter", "orClick": "or click the minimap button to open Leatrix Maps.",
    "boat": "Boat to", "dungeon": "Dungeon", "raid": "Raid", "view": "Click to view this map.",
    "level": "Click to show this level.", "rare": "Rare", "boss": "Boss", "spirit": "Spirit Healer",
    "disc1": "Click to show discovery areas.", "disc2": "Enter each area to fully explore a zone.",
    "explored": "explored", "discTitle": "Discovery areas", "zones": "Zones", "dungeons": "Dungeons",
}

CUT_LUA = r"""
local H, cut = HARNESS, { wasCut = false }
H.lmcut = cut
local runFile = H.runFile
function H.runFile(addon, path, code)
    if addon == "UADD_LeatrixMaps" and cut.file and path:sub(-#cut.file) == cut.file then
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
    "late": ("Screen.lua", 'local FROM = "AddOns[/\\\\]Leatrix_Maps[/\\\\]"', 'local FROM = "AddOns[/\\\\]NoSuchAddon[/\\\\]"', 4),
    "prints": ("Chat.lua", "    U.SafeCall(chat.Install)\n", "", 5),
    "from": ("Chat.lua", 'tips = { "GameTooltip" }, from = FROM,', 'tips = { "GameTooltip" },', 6),
    "made": ("Screen.lua", "    if made[name] then return true end\n", "", 4),
    "pins-hook": ("Pins.lua", 'hooksecurefunc(tip, "Show", Guard(Swap))', "local _ = 0", 7),
    "pins-back": ("Pins.lua", "    Guard(Back)(U.originalShown ~= true)\n", "", 10),
    "give": ("Pins.lua", "if not (ok and on) then st[fs] = nil end", "st[fs] = nil", 10),
    "safe-tip": ("Pins.lua", 'hooksecurefunc(tip, "Show", Guard(Swap))', 'hooksecurefunc(tip, "Show", U.Safe(KEY, Swap))', 13),
    "safe-label": ("Pins.lua", 'hooksecurefunc(fs, "SetText", Guard(OnLabelSet))',
                   'hooksecurefunc(fs, "SetText", U.Safe(KEY, OnLabelSet))', 13),
    "menu-born": ("Menu.lua", "U.OnNewFontString(OnNewText)\n", "", 19),
    "menu-font": ("Menu.lua", "    if not U.CyrFix(fs, kept) then return false end\n", "", 19),
    "menu-from": ("Menu.lua", "return U.CalledFrom(FROM) == true", "return true", 19),
    "menu-fit": ("Menu.lua", "    if fit ~= \"fit\" then return end\n", "    do return end\n", 19),
    "menu-name": ("Menu.lua", "        st[fs] = nil\n        pcall(U.FontsForced, U.CyrUnfix, fs, kept)\n", "", 19),
    "menu-off": ("Module.lua", "{ ns.Pins, ns.Menu }", "{ ns.Pins }", 19),
}
OWN = {14: "pages", 15: "lang", 16: "auto", 17: "copy", 18: "later", 19: "menu"}   # steps with a game of their own


def module_there():
    return os.path.isfile(os.path.join(session.REPO, MODULE, MODULE + ".toc"))


def _addon(name):
    return Addon(name, os.path.join(session.REPO, name), session.FLAVOR)


def feed():
    """{role: label} of the FEED labels that are in the pin (all or nothing: a half feed would test nothing)."""
    try:
        import lm_source as S
        d = S.addon_dir()
        text = "".join(read_text(str(d / f)) for f in ("Leatrix_Maps.lua", "Leatrix_Maps_Icons.lua"))
    except Exception:  # noqa: BLE001
        return None
    if not all('L["' + en + '"]' in text for en in FEED.values()):
        return None
    return FEED


def game(saved=None, cut=None):
    """The stand-in, UADD and the module, started; saved: its saved data as Lua (UADD's when it sets UADD_DB). Returns
    (c, M, cut box)."""
    who = "UADD" if saved and saved.startswith("UADD_DB") else TARGET
    c = Client([STAND_IN, _addon("UADD"), _addon(MODULE)], {who: saved} if saved else None, "enUS")
    c.lua.execute(CUT_LUA)
    box = c.H.lmcut
    if cut:
        box.file, box.old, box.new = (lua_str(x) for x in cut[:3])
    f = feed()
    if f:
        c.lua.globals().LeaMapsFeed = c.lua.table_from({k: lua_str(v) for k, v in f.items()})
    c.lua.execute(read_text(os.path.join(HERE, "flow_lm.lua")))
    c.lua.execute(read_text(os.path.join(HERE, "flow_lm2.lua")))
    c.lua.execute(read_text(os.path.join(HERE, "flow_lm3.lua")))
    c.start()
    c.H.pump(20)
    return c, c.H.lm, box


def shown():
    """For the chaos recipe: the game with the made-up Ukrainian shown in its windows."""
    c, M, _ = game()
    M.inject()
    M.late()
    M.wait(0.5)
    return c


def results(M, n):
    f = M.R[OWN[n]] if n in OWN else M.R[n]
    return [(txt(r[1]), r[2], txt(r[3]) if r[3] is not None else "") for r in f().values()]


def real_keys(check, M):
    name = "real texts of the addon show our data"
    try:
        import lm_source as S
        rows, why = S.source(S.addon_dir())
    except Exception as e:  # noqa: BLE001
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
    c, M, _ = game()             # step 13 left the module off: the real texts get a game of their own
    real_keys(check, M)
    del c
    for n, saved in ((14, None), (15, OTHER), (16, AUTO), (17, None), (18, OFF), (19, None)):
        c, M, _ = game(saved)
        try:
            for name, ok, detail in results(M, n):
                check(f"{n} {name}", ok, detail)
        except Exception as e:  # noqa: BLE001
            check(f"{n} the step ran", False, str(e)[:300])
        del c
    c, M, _ = game()
    import lm_source as S
    halves_mods.lm(check, c if (S.addon_dir() / S.TOC).is_file() else None)


def reach(step, cut=None):
    """Steps 1..step on a fresh game (a step with a game of its own: only it); returns (all passed, cut applied,
    failing names)."""
    c, M, box = game(None, cut)
    bad = []
    try:
        for n in ([step] if step in OWN else range(1, step + 1)):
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
        checks.append(Check("lm: " + name, True if skip else bool(ok),
                            ("SKIP: " if skip and not str(detail).startswith("SKIP") else "") + str(detail)))
    if not module_there():
        check("module", None, f"SKIP: {MODULE} folder missing")
        halves_mods.lm(check, None, "skipped: " + MODULE + " folder missing")
        return checks, {"module": False}
    steps(check)
    if prove:
        mutants(check)
    return checks, {"module": True}


if __name__ == "__main__":       # alone: python3 tools/harness/flow_lm.py [--prove]
    cs, fs = run_checks("--prove" in sys.argv)
    for x in cs:
        tag = "SKIP  " if x.detail.startswith("SKIP") else ("PASS  " if x.ok else "FAIL  ")
        print(tag + x.name + (f"  [{x.detail[:300]}]" if x.detail and tag != "PASS  " else ""))
    print(fs)
    if "--prove" in sys.argv:     # the line tools/test_prove.py reads as proof that the cuts ran
        cuts = [x for x in cs if x.name.startswith("lm: mutant ")]
        print(f"{sum(x.ok for x in cuts)}/{len(cuts)} cuts break their step")
    print(f"{sum(x.ok for x in cs)}/{len(cs)} ok")
    sys.exit(0 if all(x.ok for x in cs) else 1)
