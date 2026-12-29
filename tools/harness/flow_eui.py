"""UADD_EllesmereUI on a stand-in for EllesmereUI (tools/harness/eui: made-up English), steps in flow_eui.lua.
new_module: UADD_EllesmereUI short=eui licence=arr key=eui target=EllesmereUI

The stand-in (tools/harness/eui): EllesmereUI's engine look-alike (L, Lf, EnKey, the font fallback fields), a window
drawn through L at draw time, a file-scope `local L` taken before UADD (stays English), and EllesmereUIOptions, loaded
after UADD (its capture is ours). Each step draws again, then reads what shows.
Steps: 1 on: ours through L and Lf, a game-name slot and the early capture stay English, a Cyrillic font, late window
2 EnKey: the round trip finds a row by its Ukrainian label  3 held: English in UADD's font, ours on release
4 off: English, the font fields and the addon's own font back, a print; on again, x3  5 odd values pass through as the
addon's own L, Lf and EnKey do; no half line  6 an error inside our wrapper: the addon's English; 5 turn the module off
7 prints, a fight  8 a window drawn once (an "EUI" name) while off: ours after on, English when held and off
9 the same drawn before our font is in: ours once it is (8, 9: flow_eui2.lua; both keep the Latin face they were
drawn in, as the real refresh re-fonts nothing, so ours must bring UADD's font on the line). 10 its quest tracker
(flow_eui3.lua)  11 a tracker made while off: the header and lines whole English held and off, measured again
12 waits per episode, a reused line, another addon's Ukrainian, a fight (11, 12: flow_eui4.lua).
13 a half line (its own English template around our word) in a slot of ours: the whole line English (flow_eui5.lua).
14 game names (lesson 56 again): an `n` slot and a whole-name row (data/names.lua) ask U.NameText; a source's name is
ours; none, a wait or Latin left: the whole line English; a wait asked again (flow_eui6.lua).
15 its pinned EllesmereUI_Communities.lua (10.0.8) loaded after the stand-in: the Shown Communities picker's empty
row ours in a Cyrillic font, English held and off; the player's community names as typed, never missed (lesson 13
again, Typed.lua); off gives its C.List back (flow_eui7.lua). 16 the review of Typed.lua (flow_eui8.lua): another
addon's wrapper left over ours across off and on (no loop); communities named like our word and like its English
(the label outside the picker English held and off, the rows as typed); a community left is forgotten. 17 its enemy nameplates (flow_eui9.lua, stand-in eui/EllesmereUINameplates): a
mob's name from a source ours in a Cyrillic font; a player's and a pet's name as is; no source, a wait, a cut name, a
Latin face: English; held and off English, off gives its function back; one ask for 50 writes; a "no" asked again
later. 18 (lesson 85) another addon's wrap over ours, off and on x3: no loop; a stale wrap calling ours under ours: no
stack overflow; "on" writes each plate once.
Then up to 5 real texts of the installed addon (read at run time, never written down) and its
half-translation check (halves_eui.py). Boxes: boxes.py watches every step, and each step asks H.cyrBoxes.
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
from flow_eui_plates import PLATE_MUTANTS  # noqa: E402

HERE = os.path.dirname(os.path.abspath(__file__))
MODULE, TARGET = "UADD_EllesmereUI", "EllesmereUI"
STAND_IN = Addon(TARGET, os.path.join(HERE, "eui", TARGET), session.FLAVOR)
OPTIONS = Addon(TARGET + "Options", os.path.join(HERE, "eui", TARGET + "Options"), session.FLAVOR)
PLATES = Addon(TARGET + "Nameplates", os.path.join(HERE, "eui", TARGET + "Nameplates"), session.FLAVOR)
LAST = 18

CUT_LUA = r"""
local H, cut = HARNESS, { wasCut = false }
H.euicut = cut
local runFile = H.runFile
function H.runFile(addon, path, code)
    if addon == "UADD_EllesmereUI" and cut.file and path:sub(-#cut.file) == cut.file then
        local a, b = code:find(cut.old, 1, true)
        if a then code, cut.wasCut = code:sub(1, a - 1) .. cut.new .. code:sub(b + 1), true end
    end
    return runFile(addon, path, code)
end
"""

# name: (file, old text, new text, the step that must fail)
# The real module's code (UADD_EllesmereUI). EUI_REF=1 runs them on eui/ref, where they are not there (a FAIL).
MUTANTS = {
    "held": ("Wrappers.lua", "if not ns.WordsWanted() then return false end", "if not ns.On() then return false end", 3),
    "walk": ("Screen.lua", "        swapped[fs] = { en, t }\n        pcall(fs.SetText, fs, en)\n",
             "        swapped[fs] = { en, t }\n", 3),
    "font": ("Module.lua", "    Tracker.Back()\n    Fonts.Remove()\n", "    Tracker.Back()\n", 4),
    "slot": ("Engine.lua", 'if c == "f" then return x end', 'if c == "f" or c == "n" then return x end', 1),
    "enkey": ("Wrappers.lua", "local en = E.Back(s)", "local en = nil", 2),
    "error": ("Wrappers.lua", "local ok, uk = pcall(Ours, name, s, ...)", "local ok, uk = true, Ours(name, s, ...)", 6),
    "eui-root": ("Screen.lua", ', "^EUI" }', " }", 8),
    "once": ("Screen.lua", "if not uk and E.Slots(t) == 0 then uk = E.Tr(t) end", "", 8),
    "font-in": ("Fonts.lua", "if not was and live and ns.Screen", "if false and ns.Screen", 9),
    # ours on a line still in its Latin face (drawn before our font was in): boxes (lesson 45 again)
    "cyr-on": ("Screen.lua", "if uk and CyrOn(fs) then", "if uk then", 8),
    # its quest tracker (Tracker.lua, flow_eui3.lua): ours on a Latin face; a half line; ours while held; a wait kept
    "trk-cyr": ("Tracker.lua", "if uk and #uk <= MAXLEN * 2 and CyrOn(fs) then", "if uk and #uk <= MAXLEN * 2 then", 10),
    "trk-whole": ("TrackerRead.lua", "if not tag then return nil end", "if not tag then tag = rest end", 10),
    "trk-kill": ("TrackerRead.lua", "U.UALL.Objective(body, id)", "nil", 10),
    "trk-kill-id": ("TrackerRead.lua", "U.UALL.Objective(body, id)", "U.UALL.Objective(body)", 10),
    "trk-held": ("Tracker.lua", '    if mode == "ours" then\n        local uk, wait', '    if mode ~= "off" then\n        local uk, wait', 10),
    "trk-wait": ("Tracker.lua", "if wait then sawWait = true Wait() end", "if wait then sawWait = true end", 10),
    # the review fix: the walker leaves the tracker to Tracker.lua; its draw again; waits per episode; a reused line;
    # another addon's Ukrainian; nothing in a fight
    "trk-screen": ("Screen.lua", "(ns.Tracker.Owns(fs) or ns.Tracker.Is(fs))", "ns.Tracker.Owns(fs)", 11),
    "trk-redraw": ("Tracker.lua", 'for line in pairs(lines) do pcall(rawset, line, "lastText", nil) end', "", 11),
    "trk-cap": ("Tracker.lua", "if waitOn or waits >= WAITS or not", "if waitOn or not", 12),
    "trk-episode": ("Tracker.lua", "function T.Sync() waits = 0 Sync() end", "function T.Sync() Sync() end", 12),
    "trk-kind": ("Tracker.lua", "r.en ~= en or r.kind ~= kind or r.id ~= id then", "r.en ~= en then", 12),
    "trk-cyr-set": ("Tracker.lua", "#en > MAXLEN or en:find(CYR) then", "#en > MAXLEN then", 12),
    "trk-cyr-all": ("Tracker.lua", "if en:find(CYR) then return end", "", 12),
    "trk-fight-back": ("Tracker.lua", "function T.Back()\n    if Fighting() then return false end\n",
                       "function T.Back()\n", 12),
    "trk-fight-sync": ("Tracker.lua", "local function Sync()\n    if Fighting() then", "local function Sync()\n    if false then",
                       12),
    # a half line (its own template around our word) let into a slot of ours (lesson 78)
    "half-slot": ("Engine.lua", "if find(x, \"%a\") and Letters(x) and back[x] == nil and drawn[x] == nil then return nil end",
                  "", 13),
    # game names (lesson 56 again): an n slot that never asks the names core; a whole-name row that never asks it
    "name-slot": ("Engine.lua", "local uk = U.NameText(x, KINDS)", "local uk = nil", 14),
    "name-row": ("Engine.lua", "if uk == nil and ns.EUI_NAMES and ns.EUI_NAMES[k] then return Name(k, s) end", "", 14),
    # the player's community names through its own L (lesson 13 again, Typed.lua): ours on a name, noted as missed
    "typed": ("Wrappers.lua", 'if name == "L" and ns.Typed and ns.Typed.Is(s) then return nil end', "", 15),
    # the review of Typed.lua (flow_eui8.lua): no re-entry guard (a wrapper pair loops); the player's names known by
    # words, not by the picker (a label named like a community keeps ours held and off); a left community kept
    "typed-loop": ("Typed.lua", 'if depth[name] > 1 or type(fn) ~= "function" or isMine[fn] then fn = orig[name] end',
                   'if type(fn) ~= "function" or isMine[fn] then fn = orig[name] end', 16),
    "typed-source": ("Screen.lua", "local typed = ns.Typed and ns.Typed.Row(fs, t)",
                     "local typed = ns.Typed and ns.Typed.Is(t)", 16),
    "typed-forget": ("Typed.lua", "    old, cur = cur, fresh\n", "    for k in pairs(fresh) do cur[k] = true end\n", 16),
    **PLATE_MUTANTS,                              # its enemy nameplates: flow_eui_plates.py
}


def module_there():
    return os.path.isfile(os.path.join(session.REPO, MODULE, MODULE + ".toc"))


def _addon(name):
    return Addon(name, os.path.join(session.REPO, name), session.FLAVOR)


def module_addon():
    """The module under test. EUI_REF=1: the harness reference (eui/ref) instead, to prove the steps and their mutants."""
    if os.environ.get("EUI_REF") == "1":
        return Addon(MODULE, os.path.join(HERE, "eui", "ref"), session.FLAVOR)
    return _addon(MODULE)


PINNED = ("EllesmereUI_MailContacts.lua", "EllesmereUI_Communities.lua")     # its TOC order; step 15 (flow_eui7.lua)


class EuiClient(Client):
    """After the stand-in's files: its pinned parent files of 10.0.8 (read only, as the client loads them before UADD)."""

    def run_addon_files(self, a):
        super().run_addon_files(a)
        if a.name != TARGET:
            return
        import eui_source as S
        base = S.addon_dir()
        if not all((base / f).is_file() for f in PINNED):
            return                                   # step 15 names the skip
        self.lua.execute("HARNESS.eui.commPrep()")
        for f in PINNED:
            self.H.runFile(TARGET, f, read_text(str(base / f)))
        self.lua.execute("HARNESS.eui.commLoaded()")


def game(saved=None, cut=None):
    """The stand-in, UADD and the module, started; saved: its saved data as Lua. Returns (c, M, cut box)."""
    c = EuiClient([STAND_IN, _addon("UADD"), module_addon(), OPTIONS, PLATES], {TARGET: saved} if saved else None, "enUS")
    c.lua.execute(CUT_LUA)
    box = c.H.euicut
    if cut:
        box.file, box.old, box.new = (lua_str(x) for x in cut[:3])
    c.lua.execute(read_text(os.path.join(HERE, "flow_eui.lua")))
    c.lua.execute(read_text(os.path.join(HERE, "flow_eui2.lua")))
    c.lua.execute(read_text(os.path.join(HERE, "flow_eui3.lua")))
    c.lua.execute(read_text(os.path.join(HERE, "flow_eui4.lua")))
    c.lua.execute(read_text(os.path.join(HERE, "flow_eui5.lua")))
    c.lua.execute(read_text(os.path.join(HERE, "flow_eui6.lua")))
    c.lua.execute(read_text(os.path.join(HERE, "flow_eui7.lua")))
    c.lua.execute(read_text(os.path.join(HERE, "flow_eui8.lua")))
    c.lua.execute(read_text(os.path.join(HERE, "flow_eui9.lua")))
    c.start()
    c.H.pump(20)
    return c, c.H.eui, box


def shown():
    """For the chaos recipe: the game with the made-up Ukrainian shown in its windows."""
    c, M, _ = game()
    M.inject()
    M.wait(0.5)
    c.lua.execute("EllesmereUIStandIn.Late() EllesmereUI.RefreshLocaleFontFallback()")
    M.tracker()                                   # its quest tracker with ours on its lines (Tracker.lua)
    M.plates()                                    # its enemy nameplates, a mob's name ours (Plates.lua)
    M.wait(0.5)
    return c


def results(M, n):
    return [(txt(r[1]), r[2], txt(r[3]) if r[3] is not None else "") for r in M.R[n]().values()]


def real_keys(check, M):
    name = "real texts of the addon show our data"
    try:
        import eui_source as S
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
    import eui_source as S
    halves_mods.eui(check, c if (S.addon_dir() / S.TOC).is_file() else None)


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
        src = os.path.join(HERE, "eui", "ref") if os.environ.get("EUI_REF") == "1" else os.path.join(session.REPO, MODULE)
        n = read_text(os.path.join(src, f)).count(old) if os.path.isfile(os.path.join(src, f)) else 0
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
        checks.append(Check("eui: " + name, True if skip else bool(ok),
                            ("SKIP: " if skip and not str(detail).startswith("SKIP") else "") + str(detail)))
    if not module_there():
        check("module", None, f"SKIP: {MODULE} folder missing")
        halves_mods.eui(check, None, "skipped: " + MODULE + " folder missing")
        return checks, {"module": False}
    steps(check)
    if prove:
        mutants(check)
    return checks, {"module": True}


if __name__ == "__main__":       # alone: python3 tools/harness/flow_eui.py [--prove]
    cs, fs = run_checks("--prove" in sys.argv)
    for x in cs:
        tag = "SKIP  " if x.detail.startswith("SKIP") else ("PASS  " if x.ok else "FAIL  ")
        print(tag + x.name + (f"  [{x.detail[:300]}]" if x.detail and tag != "PASS  " else ""))
    print(fs)
    print(f"{sum(x.ok for x in cs)}/{len(cs)} ok")
    sys.exit(0 if all(x.ok for x in cs) else 1)
