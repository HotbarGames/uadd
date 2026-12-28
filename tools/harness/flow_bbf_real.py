"""UADD_BetterBlizzFrames on the real BetterBlizzFrames: the pinned addon (addons_path) is loaded with its Camelot TOC, all its
settings pages and windows are built by its own code, and the module's real Ukrainian is walked over them. The addon's
texts are read at run time, never written down (all rights reserved). No addon folder: one named skip; anything else
that goes wrong is a FAIL (lesson 63). flow_bbf.py runs this file's run(check, prove).

Steps: STEPS below, in the flow_bbf_*.lua files; "letters" (each letter drawn is in the file it is drawn in), "globals"
and the cost are here. MUTANTS (flow_bbf_cuts.py): one fix of the module cut in memory, its step must fail (--prove).
The game's parts the harness lacks: tools/harness/bbf/real_menu.lua and real_game.lua."""
import gc
import os
import sys

import loader
import session
from flow_bbf_cuts import COST, FIRST, MUTANTS, NOVARS
from loader import Addon, Client, lua_str, read_text, txt

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))
MODULE, TARGET = "UADD_BetterBlizzFrames", "BetterBlizzFrames"
BEFORE = ["menu_compositor.lua", "bbf/real_menu.lua", "bbf/real_game.lua"]
LUA = ["flow_bbf_real.lua", "flow_bbf_pages.lua", "flow_bbf_glue.lua", "flow_bbf_state.lua", "flow_bbf_place.lua",
       "flow_bbf_width.lua", "flow_bbf_search.lua", "flow_bbf_tree.lua"]
STEPS = ["build", "windows", "whole", "tips", "outside", "menus", "glue", "imports", "lists", "queue", "kick", "boxes", "popups",
         "layout", "measured", "fit", "search", "sliders", "stray", "hold", "off", "english", "combat", "guifont", "audit", "tree",
         "treefight", "odd", "letters", "globals", "errors"]
NEEDS = {"hold", "off", "english", "combat", "guifont", "errors", "globals"}        # these compare with the module off
OFF ={"UADD": "UADD_DB = { modules = { bbf = { enabled = false } } }"}
_FONTS, _BASE = {}, {}


def folder():
    import bbf_source as S
    d = S.addon_dir()
    return str(d) if d and (d / S.TOC).is_file() else None


def _file(path):
    """A font file the game would open, as a file here; None: one of the game's own."""
    p = path.replace("\\", "/")
    if p.lower().startswith("interface/addons/"):
        rel = p.split("/", 2)[2].split("/", 1)
        for base_dir in (os.path.dirname(folder()), session.REPO):
            f = os.path.join(base_dir, *rel)
            if os.path.isfile(f):
                return f
    return None


def cmap(path):
    """The code points a font file draws; None when it is the game's own file (boxes.py knows its Cyrillic)."""
    if path not in _FONTS:
        f = _file(path)
        _FONTS[path] = None
        if f:
            from fontTools.ttLib import TTFont
            _FONTS[path] = set(TTFont(f, lazy=True).getBestCmap())
    return _FONTS[path]


def fonts(c):
    """The letter widths of the addon's own files, for the harness (real_game.lua H.bbfFont)."""
    from fontTools.ttLib import TTFont
    d = os.path.join(folder(), "media", "fonts")
    for f in sorted(os.listdir(d)):
        if f.lower().endswith(".ttf"):
            t = TTFont(os.path.join(d, f), lazy=True)
            adv, em = t["hmtx"], t["head"].unitsPerEm
            ws = " ".join(f"{cp}:{adv[g][0] * 20 / em:.2f}" for cp, g in t.getBestCmap().items() if cp < 0x2200)
            c.H.bbfFont(lua_str(f"interface\\addons\\betterblizzframes\\media\\fonts\\{f}".lower()), 20, ws)


# The client tells the saved variables are in after the last addon has loaded and before the login; the addon writes no
# slider label until then (its gui.lua, SetSliderValue).
VARS = """local H = HARNESS
local fire = H.fire
H.fire = function(event, ...)
    if event == "PLAYER_LOGIN" then H.fire = fire fire("VARIABLES_LOADED") end
    return fire(event, ...)
end"""


def game(cut=None, off=False):
    """The real addon, UADD and the module, started. cut: (file, old, new) of the module, or NOVARS: the game never says
    VARIABLES_LOADED. off: the module starts off."""
    from flow_bbf import CUT_LUA
    mods = [Addon(TARGET, folder(), "Camelot")]
    mods += [Addon(n, os.path.join(session.REPO, n), session.FLAVOR) for n in ("UADD", MODULE)]
    c = Client(mods, OFF if off else None, "enUS")
    c.lua.execute(CUT_LUA)
    c.lua.execute('FACTION_ALLIANCE, FACTION_HORDE = "Alliance", "Horde"')      # the game's own (GlobalStrings)
    box = c.H.bbfcut
    if cut == NOVARS:
        box.wasCut = True
    else:
        c.lua.execute(VARS)
    if cut and cut != NOVARS:
        c.H.boxQuiet = True
        box.file, box.old, box.new = (lua_str(x) for x in cut[:3])
    for f in BEFORE + LUA:
        c.lua.execute(read_text(os.path.join(HERE, f)))
    fonts(c)
    c.start()
    c.H.pump(40)
    return c, c.H.bbfr, box


GLOBALS = """local t = {}
for k, v in pairs(_G) do
    local s = type(v) == "string" or type(v) == "number" or type(v) == "boolean"
    if type(k) == "string" then t[#t + 1] = "_G." .. k .. "\\1" .. (s and tostring(v) or type(v)) end
end
local function Go(p, x, d)
    for k, v in pairs(x) do
        local n = p .. "." .. tostring(k)
        if type(v) == "table" then if d < 6 then Go(n, v, d + 1) end
        elseif type(v) ~= "function" and type(v) ~= "userdata" then t[#t + 1] = n .. "\\1" .. tostring(v) end
    end
end
Go("BBF.L", BBF.L, 0)
Go("BetterBlizzFramesDB", BetterBlizzFramesDB, 0)
return t"""


def base():
    """What the same steps give with the module off from the start: its snapshot and its globals."""
    if not _BASE:
        c, M, _ = game(off=True)
        results(M, "build")
        results(M, "windows")
        _BASE["globals"] = {txt(x) for x in c.lua.execute(GLOBALS).values()}
        _BASE["snap"] = list(M.snap().values())
        del c, M
        gc.collect()
    return _BASE


def letters(M):
    """Every letter drawn so far is in the file it was drawn in (a box is the worst bug)."""
    import boxes
    ours = set()
    for r in boxes.drawable().split():
        a, _, b = r.partition("-")
        ours.update(range(int(a), int(b or a) + 1))
    bad, n = {}, 0
    for item in M.data().values():
        path, text, at = txt(item).split("\1")
        have = cmap(path)
        if have is None:                 # the game's own: UADD's list for its Cyrillic files, Latin only for the rest
            low = path.lower()
            have = ours if "cyr" in low or "arialn" in low else set(range(0x20, 0x250))
        n += 1
        lost = {ch for ch in text if ord(ch) > 0x20 and ord(ch) not in have}
        if lost:
            bad.setdefault((path, "".join(sorted(lost))), text[:40] + " <" + at)
    return [("each letter is in the font file it is drawn in", n > 900 and not bad, f"{n} texts; {list(bad.items())[:8]}")]


def globals_(c):
    now, was = {txt(x) for x in c.lua.execute(GLOBALS).values()}, base()["globals"]
    names = {x.split("\1")[0] for x in was}
    ours = sorted(x for x in now if x not in was and any(0x400 <= ord(ch) < 0x530 for ch in x))
    new = sorted(x.split("\1")[0] for x in now if x.startswith("_G.") and x.split("\1")[0] not in names)
    table = sorted(x for x in now ^ was if x.startswith("BBF.L"))
    return [("no text of ours in a global or in its saved data", not ours, ours[:6]),
            ("its text table is as it was", not table, table[:6]),
            ("no global of ours is new (the core's own font copies aside)",
             not [x for x in new if "uadd" in x.lower() and "UADD_CyrFont" not in x],
             f"ours: {[x for x in new if 'uadd' in x.lower()][:12]}")]


def results(M, name):
    return [(txt(r[1]), r[2], txt(r[3]) if r[3] is not None else "") for r in M.R[name]().values()]


def step(c, M, name):
    if name in NEEDS and not M.base:
        M.setBase(c.lua.table_from(base()["snap"]))
    if name == "letters":
        return letters(M)
    return globals_(c) if name == "globals" else results(M, name)


def errors(c):
    """Lua errors of the run: (ours or on its settings pages, the rest: its code on parts this game lacks)."""
    errs, ours, rest = c.H.errors, [], []
    for i in range(1, (len(errs) if errs else 0) + 1):
        e = errs[i]
        s = txt(str(e if isinstance(e, (str, bytes)) else (e.msg or e[1])))[:230]
        if "planted error" not in s:
            (ours if "UADD" in s or "forever/gui.lua" in s.replace("\\", "/") else rest).append(s)
    return ours, rest


def cost(check):
    """The first full walk with the core's time limit, on a clock of counted Lua steps: sliced over frames, none long."""
    was, loader.WALK_MS = loader.WALK_MS, None
    try:
        c, _, _ = game()
        got = c.lua.execute(COST)
        n, top, total, count, first = (got[i] for i in range(1, 6))
        check("real cost: the full walk is cut over frames, none long",
              n > 10 and top < 60 and count > 700 and first < 10,
              f"{count} texts in {n} frames, {total:.0f} ms (counted) in all, the longest frame {top:.1f} ms; {first} before them")
    finally:
        loader.WALK_MS = was


def run(check, prove=False):
    if not folder():
        return check("real addon", None, "SKIP: BetterBlizzFrames not found (addons_path)")
    c, M, _ = game()
    for name in STEPS:
        try:
            res = step(c, M, name)
        except Exception as e:  # noqa: BLE001
            check(f"real {name}: the step ran", False, str(e)[:400])
            continue
        for what, ok, detail in res:
            check(f"real {name}: {what}", None if ok == "skip" else ok, detail)
    ours, rest = errors(c)
    check("real: no Lua error of ours or on its settings pages", not ours,
          f"{len(ours)}: {ours[:6]}; its own, on parts this game lacks: {len(rest)}")
    del c, M
    gc.collect()
    cost(check)
    if prove:
        mutants(check)


def mutants(check):
    good = {}
    for name, (f, old, new, last) in MUTANTS.items():
        n = read_text(os.path.join(session.REPO, MODULE, f)).count(lua_str(old))
        if n != 1:
            check(f"mutant {name}: its fix is in {f} once", False, f"found {n} times")
            continue
        if last not in good:
            good[last] = reach(last)[0]
        bad, was = reach(last, (f, old, new))
        fresh = [b for b in bad if b not in good[last]]
        check(f"mutant {name}: {f} cut, step {last} fails", was and bool(fresh), f"cut={was}; failing: {fresh[:2]}")
    bad, was = reach("windows", NOVARS)
    fresh = [b for b in bad if "slider" in b]
    check(f"mutant sliders: {NOVARS}, step windows fails", was and bool(fresh), f"cut={was}; failing: {fresh[:2]}")


def reach(last, cut=None):
    """(failing names of the step, was it cut) on a fresh game: build, windows, then that step."""
    c, M, box = game(cut)
    bad = []
    try:
        for n in dict.fromkeys(["build", "windows", *FIRST.get(last, ()), last]):
            got = step(c, M, n)
            if n == last:
                bad = [what for what, ok, _ in got if ok is False]
    except Exception as e:  # noqa: BLE001
        bad = ["the step threw: " + str(e)[:120]]
    was = bool(box.wasCut)
    del c, M
    gc.collect()
    return bad, was


if __name__ == "__main__":       # alone: python3 tools/harness/flow_bbf_real.py [step ...] [--prove]
    only = [a for a in sys.argv[1:] if not a.startswith("-")]
    if only:
        STEPS[:] = ["build", "windows"] + [s for s in only if s not in ("build", "windows")]
    run(lambda n, ok, d="": print("SKIP " if ok is None else "PASS " if ok else "FAIL ", n,
                                  " [" + str(d)[:260 if ok else 1800] + "]"), "--prove" in sys.argv)
