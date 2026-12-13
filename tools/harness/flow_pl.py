"""UADD_Plater on a stand-in for Plater (tools/harness/pl: made-up English), steps in flow_pl.lua.
new_module: UADD_Plater short=pl licence=none key=pl target=Plater

The stand-in: PlaterOptionsPanelFrame built at the first open (4 tabs; pages filled at once, by a timer while hidden,
and at the first OnShow; the Search page reads the tab buttons with GetText), a DF template that forces Friz after our
text, the shared GameCooltip2 (a Plater host and a Details-like host), the shared DF prompt panel (shown by Plater and
by another addon), Plater:Msg, and a nameplate whose texts and font must never be touched.
Steps: 1 the walk is ours, in a Cyrillic font; the plate untouched  2 the hold key gives the English, ours on release
3 off: English, every font, Msg; on  4 a late window, a timer page, an on-demand page, a tab click, dropdown rows
5 Plater:Msg  6 a tooltip line from its files  7 Search headers (whole UA in a Cyrillic font or whole EN)  8 Cooltip:
ours only on Plater hosts, held, off  9 the prompt panel: ours only for Plater's message, buttons follow  10 the plate
(set again, in a fight, off/on)  11 box cases  12 turned on in a fight  13 5 errors turn the module off  14 (a fresh
game) built while held  15 (a fresh game) built while off, then on  16 the scripting list (lesson 13)  17 switch "ON" and
the prompt's "No"  18-21 (pl/flow_pl_fix.lua) the Search results built again on Enter, a prompt whose message cannot be
ours, the player's desc/options/renamed script in its pages and cooltip, no walker on others' new frames before Plater's
windows exist (Wake.lua, lesson 84). Then up to 5 real texts of the installed addon
(read at run time, never written down) and its half-translation check (halves_pl.py). Boxes: boxes.py watches every step.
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
MODULE, TARGET = "UADD_Plater", "Plater"
STAND_IN = Addon(TARGET, os.path.join(HERE, "pl", TARGET), session.FLAVOR)
LAST = 13
FRESH = (14, 15, 16, 17, 18, 19, 20, 21)       # each runs first on a game of its own

CUT_LUA = r"""
local H, cut = HARNESS, { wasCut = false }
H.plcut = cut
local runFile = H.runFile
function H.runFile(addon, path, code)
    if addon == "UADD_Plater" and cut.file and path:sub(-#cut.file) == cut.file then
        -- several edits in one file: old and new are lists joined by \1; the cut counts only when all are found
        local olds, news, all = {}, {}, true
        for s in (cut.old .. "\1"):gmatch("(.-)\1") do olds[#olds + 1] = s end
        for s in (cut.new .. "\1"):gmatch("(.-)\1") do news[#news + 1] = s end
        for i, old in ipairs(olds) do
            local a, b = code:find(old, 1, true)
            if a then code = code:sub(1, a - 1) .. news[i] .. code:sub(b + 1) else all = false end
        end
        if all then cut.wasCut = true end
    end
    return runFile(addon, path, code)
end
"""

# name: (file, old text, new text, the step that must fail)
MUTANTS = {
    "font": ("Screen.lua", "    font = true,\n", "    font = false,\n", 1),
    "remove": ("Module.lua", "    U.SafeCall(Screen.Remove)\n", "", 3),
    "late": ("Screen.lua", '"PlaterNameplatesOverTheTopFrame", "PlaterExportingProfileAlert",',
             '"PlaterNameplatesOverTheTopFrame",', 4),
    "page": ("Screen.lua", 'U.HookScript(f, "OnShow", ns.Guard(function(page) PageShown(page) end))', "", 4),
    "setfont": ("Screen.lua", "            pcall(HookFont, fs)\n", "", 4),
    "msg": ("Chat.lua", "    P.Msg = ours ", "    ", 5),
    "from": ("Chat.lua", "from = FROM,", "", 6),
    "search": ("Screen.lua", 'if type(page) ~= "table" or next(tabEn) == nil then return end', "if true then return end", 7),
    "cool_host": ("Cooltip.lua", "        if not Ours() then return nil, false end\n\x01if not ns.On() or Fighting() or not Ours() then return end",
                  "\x01if not ns.On() or Fighting() then return end", 8),
    "cool_font": ("Cooltip.lua", "        pcall(HookFont, fs)\n", "", 8),
    "prompt": ("Prompt.lua", "        if not msg or not Mine(frame) then return nil, false end\n\x01"
               "        if not MsgOurs(msg) then return nil, false end\n", "\x01", 9),
    # review fixes (steps 18-20)
    "search_build": ("Screen.lua", "    U.SafeCall(HookBuild)\n", "", 18),
    "prompt_drawn": ("Prompt.lua", "        if not MsgOurs(msg) then return nil, false end\n\x01            mine = MsgOurs(msg)\n",
                     "\x01            mine = true\n", 19),
    "cool_player": ("Cooltip.lua", "        if ns.Player.Label(lastHost, en) then return nil, false end\n", "", 20),
    "player_desc": ("Player.lua", 'Put(names, rawget(item, "Name")) Put(names, rawget(item, "Desc"))',
                    'Put(names, rawget(item, "Name"))', 20),
    "player_opts": ("Player.lua", 'Put(names, rawget(o, "Name")) Put(names, rawget(o, "Desc"))', "", 20),
    "player_fresh": ("Player.lua", "    if not profiles[en] and not names[en] then Read(true) end", "", 20),
    # chaos idle fix: a walk with no change asked Translate again for each of the player's names (never kept)
    "player_kept": ("Screen.lua", " elseif typed[fs] == en and PlayerLabel(fs, en) then return nil, false end", " end", 20),
    # data holding the hash of "No" (also the switch's "ON") and the module's ON/OFF guard cut: the walk turns ON into Ні
    "no_hash": ("Words.lua", '    if SWITCH[s] then return nil end\x01ns.SORT = ns.SORT or {}\n',
                '    if false then return nil end\x01ns.SORT = ns.SORT or {}\nns.PL["Code.005974c2"] = "Ні"\n', 17),
    # the plate: made reachable (a root, no skip by name): a walk would swap its cast text, a key of ours
    "plate": ("Screen.lua", '"PlaterNameplatesOverTheTopFrame", \x01"^NamePlate", ', '"NamePlate1", \x01', 1),
    # fan cost (lesson 84): each walker installed at login, not at its first window / first Plater cooltip
    "wake_screen": ("Screen.lua", ' or not ns.Wake.Ready("screen") then return end', " then return end", 21),
    "wake_prompt": ("Prompt.lua", ' or not ns.Wake.Ready("prompt") then return end', " then return end", 21),
    "wake_cool": ("Cooltip.lua", "    if awake then W.Install() end\n", "    W.Install()\n", 21),
    # the gate wakes the screen walker but never installs it: its first window stays English
    "wake_gate": ("Wake.lua", "    part.Install()\n", "", 21),
}


def module_there():
    return os.path.isfile(os.path.join(session.REPO, MODULE, MODULE + ".toc"))


def _addon(name):
    return Addon(name, os.path.join(session.REPO, name), session.FLAVOR)


def game(saved=None, cut=None):
    """The stand-in, UADD and the module, started; saved: its saved data as Lua. Returns (c, M, cut box)."""
    c = Client([STAND_IN, _addon("UADD"), _addon(MODULE)], {TARGET: saved} if saved else None, "enUS")
    c.lua.execute(CUT_LUA)
    box = c.H.plcut
    if cut:
        box.file, box.old, box.new = (lua_str(x) for x in cut[:3])
    c.lua.execute(read_text(os.path.join(HERE, "flow_pl.lua")))
    c.lua.execute(read_text(os.path.join(HERE, "flow_pl_ui.lua")))
    c.lua.execute(read_text(os.path.join(HERE, "pl", "flow_pl_fix.lua")))
    c.start()
    c.H.pump(20)
    return c, c.H.pl, box


def shown():
    """For the chaos recipe: the game with the made-up Ukrainian shown in its windows."""
    c, M, _ = game()
    M.inject()
    M.late()
    c.lua.execute("local S = PlaterStandIn S.OpenOptions() S.Select(2) S.Select(3) S.Select(4) S.Select(1) "
                  "S.OpenScripts() S.OpenMenu() S.PromptPlater() S.opt.hit:GetScript('OnEnter')(S.opt.hit) S.PlateRefresh() "
                  "S.Cool:Hide() S.PromptClose()")
    M.wait(0.5)
    return c


def results(M, n):
    return [(txt(r[1]), r[2], txt(r[3]) if r[3] is not None else "") for r in M.R[n]().values()]


def real_keys(check, M):
    name = "real texts of the addon show our data"
    try:
        import pl_source as S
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
            bad.append((row[0], txt(shown_) if shown_ and not shown_.isascii() else "English", txt(want)))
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
    for n in FRESH:
        c, M, _ = game()
        for name, ok, detail in results(M, n):
            check(f"{n} {name}", ok, detail)
        del c
    c, M, _ = game()
    real_keys(check, M)
    import pl_source as S
    halves_mods.pl(check, c if (S.addon_dir() / S.TOC).is_file() else None)


def reach(step, cut=None):
    """Steps 1..step on a fresh game; returns (all passed, cut applied, failing names)."""
    c, M, box = game(None, cut)
    bad = []
    try:
        for n in ([step] if step in FRESH else range(1, step + 1)):
            got = [f"{n} {name}" for name, ok, _ in results(M, n) if ok is False]
            bad = got if n == step else bad
    except Exception as e:  # noqa: BLE001
        bad.append(str(e)[:120])
    was = bool(box.wasCut)
    del c
    gc.collect()
    return not bad, was, bad


def mutants(check):
    base = {}
    for name, (f, old, new, step) in MUTANTS.items():
        src = read_text(os.path.join(session.REPO, MODULE, f))
        counts = [src.count(part) for part in old.split("\x01")]
        if counts != [1] * len(counts):
            check(f"mutant {name}: its fix is in {f} once", False, f"found {counts} times")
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
        checks.append(Check("pl: " + name, True if skip else bool(ok),
                            ("SKIP: " if skip and not str(detail).startswith("SKIP") else "") + str(detail)))
    if not module_there():
        check("module", None, f"SKIP: {MODULE} folder missing")
        halves_mods.pl(check, None, "skipped: " + MODULE + " folder missing")
        return checks, {"module": False}
    steps(check)
    if prove:
        mutants(check)
    return checks, {"module": True}


if __name__ == "__main__":       # alone: python3 tools/harness/flow_pl.py [--prove]
    cs, fs = run_checks("--prove" in sys.argv)
    for x in cs:
        tag = "SKIP  " if x.detail.startswith("SKIP") else ("PASS  " if x.ok else "FAIL  ")
        print(tag + x.name + (f"  [{x.detail[:300]}]" if x.detail and tag != "PASS  " else ""))
    print(fs)
    print(f"{sum(x.ok for x in cs)}/{len(cs)} ok")
    sys.exit(0 if all(x.ok for x in cs) else 1)
