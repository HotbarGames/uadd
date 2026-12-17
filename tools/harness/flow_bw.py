"""UADD_BigWigs on a stand-in for BigWigs (tools/harness/bw: made-up English), steps in flow_bw.lua and flow_bw2.lua.
new_module: UADD_BigWigs short=bw licence=arr key=bw target=BigWigs

The stand-in is four folders as in the game: BigWigs (the Loader: message bus that dispatches by handler NAME, a popup,
the LDB tooltip, a print with a captured `print`), BigWigs_Core (core:Print, the read-only `BigWigs` global, GetPlugin
that gives a COPY), BigWigs_Plugins (Messages, Bars on a LibCandyBar-like shared prototype, Pull, Break, InfoBox, made in
the plugin chunk) and BigWigs_Options (the real AceGUI and AceConfigDialog of the pinned BigWigs_Options, a window with
four tabs, an AceConfigDialog page, a hand-built boss tab, a share window). Core and plugins load on demand after login,
the options on the first window (the libraries of the pin are loaded first; no pin: those steps SKIP).
Steps: 1 on: slots, emphasized text, chat copy, bar, info box, popup, tooltip  2 the hold key  3 off: English and every
old font back, then on  4 the options load late, own font set again after our text, off  5 prints in and out of an
instance, the tooltip  6 bars: found and stopped by the English label while ours is drawn (pull, break, restyle,
custom)  7 messages: other listeners get English, unknown spell or boss: whole English, a player's text  8 sends stay
English  9 popup and info box  10 the options window: a page, the boss tab, a share window, a pooled widget  11 combat
12 the options gates  13 5 errors turn the module off. Then up to 5 real texts of the installed addon (read at run time, never written down)
and its half-translation check (halves_bw.py). Boxes: boxes.py watches every step.
mutants(check) cuts one fix out of the module in memory and wants its step to fail; they run with --prove.
"""
import gc
import os
import re
import sys
import types

import flow_bw_lw
import halves_mods
import session
from flow_bw_cuts import GAPS
from loader import Addon, Client, lua_str, read_text, txt

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from flow import Check  # noqa: E402

HERE = os.path.dirname(os.path.abspath(__file__))
MODULE, TARGET = "UADD_BigWigs", "BigWigs"
STAND_IN = Addon(TARGET, os.path.join(HERE, "bw", TARGET), session.FLAVOR)
LAST = 14                                                # 14: LittleWigs on the same runtime (flow_bw5.lua, flow_bw_lw.py)

CUT_LUA = r"""
local H, cut = HARNESS, { wasCut = false }
H.bwcut = cut
local runFile = H.runFile
function H.runFile(addon, path, code)
    if addon == (cut.addon or "UADD_BigWigs") and cut.file and path:sub(-#cut.file) == cut.file then
        local a, b = code:find(cut.old, 1, true)
        if a then code, cut.wasCut = code:sub(1, a - 1) .. cut.new .. code:sub(b + 1), true end
    end
    return runFile(addon, path, code)
end
"""

# name: (file, old text, new text, the step that must fail)
MUTANTS = {
    "font: ours without UADD's Cyrillic font": ("Swap.lua", """    if Put(fs, uk) then
        local ok, took = pcall(U.CyrFix, fs, kept)""", """    if Put(fs, uk) then
        local ok, took = true, true""", 1),
    "off: the English is not put back": ("Swap.lua", """        if r and Drawn(fs) == r.uk then Put(fs, r.en) end
        rec[fs] = nil """, """        rec[fs] = nil """, 3),
    "held: ours drawn while the key is held": ("Swap.lua", "ns.WordsWanted() and Mine(fs)", "ns.On() and Mine(fs)", 2),
    "send/GetLabel: ours served to the addon": ("Swap.lua", "if s == r.uk or find(s, CYR) then return r.en end", "if false then return r.en end", 6),
    "send: other Cyrillic over ours read as it is": ("Swap.lua", "if s == r.uk or find(s, CYR) then return r.en end", "if s == r.uk then return r.en end", 8),
    "late frame: the plugins' frames never hooked": ("Find.lua", """    watching = false
    if Swap.Installed() then F.Install() end""", """    watching = false""", 1),
    "bar lent to another addon stays ours": ("Swap.lua", "return ok and mod ~= nil", "return true", 6),
    "unknown name: the game's names not routed": ("Words.lua", 'names = { "spell", "npc", "item", "zone" }', "names = {}", 1),
    "font set again after ours is not redone": ("Swap.lua", "if busy or fixing or not rec[fs] then return end", "if true then return end", 4),
    "emphasized capitals: no English map": ("Find.lua", "    caps[up] = s\n", "", 1),
    "chat: the print's prefix not read": ("Chat.lua", "if #s > #PREFIX and sub(s, 1, #PREFIX) == PREFIX then", "if false then", 5),
    "5 errors: the fault is not counted": ("Words.lua", 'if U.Fault then pcall(U.Fault, "bw", tostring(uk)) end', "", 13),
    "gui stack gate: any caller counts": ("Gui.lua", "return addon == OPT", "return true", 12),
    "gui hook survives a newer AceGUI": ("Gui.lua", 'or t[key] == hooked[name] then return end', 'or hooked[name] ~= nil then return end', 12),
    "gui: Create not hooked": ("Gui.lua", 'HookOne(gui, "Create", "Create", OnCreate)', "", 10),
    "gui: a boss row asks no NPC route": ("Gui.lua", 'KINDS, WHOLE = { "spell", "npc" }', 'KINDS, WHOLE = { "spell" }', 14),
}
MUTANTS.update(GAPS)                                     # flow_bw_cuts.py: the gap fixes' cuts

STAND_LATE = ("BigWigs_Core", "BigWigs_Plugins", "BigWigs_Options", "LittleWigs_Forever")
LIBS_FIRST = ("BigWigs/Libs/LibStub/LibStub.lua", "BigWigs/Libs/CallbackHandler-1.0/CallbackHandler-1.0.lua")
SKIP_LIBS = ("LibDDI", "SharedDropdown", "AceDBOptions")


def module_there():
    return os.path.isfile(os.path.join(session.REPO, MODULE, MODULE + ".toc"))


def _addon(name):
    return Addon(name, os.path.join(session.REPO, name), session.FLAVOR)


def _stand(name):
    return Addon(name, os.path.join(HERE, "bw", name), session.FLAVOR)


def _pin_libs():
    """The real Ace libraries of the pinned BigWigs_Options, in its TOC order (None: not installed)."""
    base = session.addons_dir()
    toc = os.path.join(base or "", "BigWigs_Options", "BigWigs_Options.toc")
    if not base or not os.path.isfile(toc) or not all(os.path.isfile(os.path.join(base, *f.split("/"))) for f in LIBS_FIRST):
        return None
    libs = [x.strip().replace("\\", "/") for x in read_text(toc).splitlines() if x.strip().lower().startswith("libs\\")]
    return [x for x in libs if x.endswith(".lua") and not any(k in x for k in SKIP_LIBS)]


def load_late(c, name):
    """A load-on-demand addon after login (the game loads BigWigs_Core and _Plugins on entering a zone, _Options on the
    first /bw): the stand-in's files; BigWigs_Options after the real libraries of the pin. False: skipped."""
    if c.H.addons[name].loaded:
        return True
    if name == "BigWigs_Options":
        libs = _pin_libs()
        if libs is None:
            return False
        donor = types.SimpleNamespace(name=name, folder=os.path.join(session.addons_dir(), name))
        for rel in libs:
            c.run_lua(donor, rel)
    c.run_addon_files(next(a for a in c.addons if a.name == name))
    c.H.fire("ADDON_LOADED", name)
    return True


def upgrade(c):
    """A newer AceGUI-3.0 loaded in place (same table, a higher minor), as a newer copy in another addon ("Wibble")
    does: its files only; the step fires that addon's ADDON_LOADED itself."""
    base = session.addons_dir()
    rel = "Libs/AceGUI-3.0/AceGUI-3.0.lua"
    if not base or not os.path.isfile(os.path.join(base, "BigWigs_Options", *rel.split("/"))):
        return False
    text = read_text(os.path.join(base, "BigWigs_Options", *rel.split("/")))
    new = re.sub(r'(local ACEGUI_MAJOR, ACEGUI_MINOR = "AceGUI-3\.0", )(\d+)', lambda m: m.group(1) + str(int(m.group(2)) + 100), text, count=1)
    if new == text:
        return False
    return bool(c.H.runFile("Wibble", rel, new))


def boot(c):
    """Client.start() for the first three addons (BigWigs, UADD, the module), the login, then core and plugins."""
    if _pin_libs() is not None:                                  # the Loader's libraries, first
        donor = types.SimpleNamespace(name="BigWigs", folder=os.path.join(session.addons_dir(), "BigWigs"))
        for rel in LIBS_FIRST:
            c.run_lua(donor, rel.split("/", 1)[1])
    for a in c.addons[:3]:
        c.run_addon_files(a)
        c.H.loadSaved(c.saved_text.get(a.name, ""), a.name)
        c.H.fire("ADDON_LOADED", a.name)
    c.H.loggedIn = True
    c.H.fire("PLAYER_LOGIN")
    c.H.fire("PLAYER_ENTERING_WORLD", True, False)
    c.H.fire("ZONE_CHANGED_NEW_AREA")
    c.H.bwLoad = lambda name: load_late(c, txt(name))
    c.H.bwUpgrade = lambda: upgrade(c)
    c.lua.execute("HARNESS.bw.data()")                           # our data is there at login, before the plugins draw
    for name in STAND_LATE[:2]:
        load_late(c, name)
    c.lua.execute("HARNESS.bw.early()")


def game(saved=None, cut=None):
    """The stand-in, UADD and the module, started; saved: its saved data as Lua. Returns (c, M, cut box)."""
    c = Client([STAND_IN, _addon("UADD"), _addon(MODULE)] + [_stand(n) for n in STAND_LATE],
               {TARGET: saved} if saved else None, "enUS")
    c.lua.execute(CUT_LUA)
    box = c.H.bwcut
    if cut:
        f = cut[0]
        if "/" in f:                                     # a core file (UADD/Font.lua): the core addon's
            box.addon, f = lua_str(f.split("/")[0]), f.split("/")[1]
        box.file, box.old, box.new = (lua_str(x) for x in (f, *cut[1:3]))
    for name in ("menu_compositor.lua", "flow_bw.lua", "flow_bw2.lua", "flow_bw3.lua", "flow_bw4.lua", "flow_bw5.lua"):
        c.lua.execute(read_text(os.path.join(HERE, name)))
    boot(c)
    flow_bw_lw.give(c, lua_str)                          # LittleWigs' real texts, read now, for step 14
    c.H.pump(20)
    return c, c.H.bw, box


def shown():
    """For the chaos recipe: the game with the made-up Ukrainian shown in its windows."""
    c, M, _ = game()
    M.inject()
    M.late()
    M.wait(0.5)
    return c


def halves(check, c, note=""):
    """The half-translation check; halves_mods.bw when the lead has added it, else the same call here."""
    import halves_bw
    if hasattr(halves_mods, "bw"):
        return halves_mods.bw(check, c, note)
    import halves_cover
    if MODULE not in halves_cover.COVERED:
        return check("half translations", None, "SKIP: UADD_BigWigs is not in halves_cover.COVERED yet (the lead adds it)")
    halves_mods.run(check, MODULE, *halves_bw.parts(c, note), glue=True)


def results(M, n):
    return [(txt(r[1]), r[2], txt(r[3]) if r[3] is not None else "") for r in M.R[n]().values()]


def real_keys(check, M):
    name = "real texts of the addon show our data"
    try:
        import bw_source as S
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
    import bw_source as S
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
        checks.append(Check("bw: " + name, True if skip else bool(ok),
                            ("SKIP: " if skip and not str(detail).startswith("SKIP") else "") + str(detail)))
    if not module_there():
        check("module", None, f"SKIP: {MODULE} folder missing")
        halves(check, None, "skipped: " + MODULE + " folder missing")
        return checks, {"module": False}
    steps(check)
    if prove:
        mutants(check)
    return checks, {"module": True}


if __name__ == "__main__":       # alone: python3 tools/harness/flow_bw.py [--prove]
    cs, fs = run_checks("--prove" in sys.argv)
    for x in cs:
        tag = "SKIP  " if x.detail.startswith("SKIP") else ("PASS  " if x.ok else "FAIL  ")
        print(tag + x.name + (f"  [{x.detail[:300]}]" if x.detail and tag != "PASS  " else ""))
    print(fs)
    print(f"{sum(x.ok for x in cs)}/{len(cs)} ok")
    sys.exit(0 if all(x.ok for x in cs) else 1)
