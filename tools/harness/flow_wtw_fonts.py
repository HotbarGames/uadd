"""The font picked in WhatTheWhisper's settings, on the REAL addon (the pinned copy, all its files) with our module.

Friz Quadrata, Morpheus and Skurri have no Ukrainian letters: a click on one turned every Ukrainian text of its windows
into boxes for good (docs/OPEN-BOXES.md, found 2026-12-28). UADD_WhatTheWhisper/Fonts.lua puts our file on its 12 font
objects in the same call. Steps (flow_wtw_fonts.lua), all in one game but `login`:
  pick    a click on each of the three, then its size setting: no box at once, hidden texts too; our file at its size
  own     its own font and Arial Narrow have our letters: left as they are
  login   Friz saved from an earlier session: no box in the first window
  hold    the original-text key keeps our font, also for a font picked while held
  fight   a pick in a fight; off in a fight waits, no box meanwhile; after it its own file
  off     its own file back, a pick while off is its own; on: ours again
  german  German picked in its list: its own file; ours when «Українська» is picked again
  left    off: no shown text is Ukrainian on any settings page or in the list's picking bar
--prove cuts each part (CUTS) and wants its step to fail, a fresh game each.
Alone: python3 tools/harness/flow_wtw_fonts.py [--prove] [step or cut ...]
"""
import collections
import os
import re
import sys
from concurrent.futures import ProcessPoolExecutor

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path[:0] = [HERE, os.path.dirname(HERE)]

import addons_path  # noqa: E402
import boxes  # noqa: E402
import session  # noqa: E402
from loader import Addon, Client, lua_str, read_text, txt  # noqa: E402

Check = collections.namedtuple("Check", "name ok detail")
TARGET, MODULE = "WhatTheWhisper", "UADD_WhatTheWhisper"
STEPS = ("own", "pick", "hold", "fight", "off", "german", "left")       # in one game; `login` has its own
SAVED = r"""WhatTheWhisperDB = { profileKeys = {}, profiles = {} }
setmetatable(WhatTheWhisperDB.profileKeys, { __index = function() return "Default" end })
WhatTheWhisperDB.profiles.Default = { appearance = { font = "Fonts\\FRIZQT__.TTF" } }"""

# cut -> (file, the module's exact code, what it becomes, the step it must break)
CUTS = {
    "hook": ("Fonts.lua", '{ "SetFont", ', "{ ", "pick"),
    "size": ("Fonts.lua", "Put(o, ours, size, flags", "Put(o, ours, 12, flags", "pick"),
    "own": ("Fonts.lua", ":find(OWN, 1, true) ~= nil", ":find(OWN, 1, true) == 0", "own"),
    "sync": ("Module.lua", "    U.SafeCall(ns.Fonts.Sync) ", "", "login"),
    "held": ("Fonts.lua", "    on = ns.On() and ns.Lang.Mine()", "    on = ns.WordsWanted() and ns.Lang.Mine()", "hold"),
    # what is wanted, not what the windows show: an off in a fight leaves our words there till its end
    "fight": ("Fonts.lua", "    if not on then return end\n", "    if not ns.On() then return end\n", "fight"),
    "back": ("Fonts.lua", "                Put(o, was[1], was[2], was[3])\n", "", "off"),
    "again": ("Fonts.lua", "                if not was then After(o) end\n", "", "off"),
    "latest": ("Fonts.lua", "    kept[o] = nil                                   -- it", "    -- it", "off"),
    "language": ("Fonts.lua", "ns.On() and ns.Lang.Mine() and ns.Swap.Active() == \"enUS\"", "ns.On()", "german"),
    "words": ("Module.lua", "    U.SafeCall(on and ns.Swap.SwapIn or ns.Swap.SwapOut)\n", "    U.SafeCall(ns.Swap.SwapIn)\n",
              "left"),
}


def folder():
    return os.path.join(str(addons_path.addons_dir()), TARGET)


def there():
    return os.path.isfile(os.path.join(folder(), "UI", "Theme.lua")) and \
        os.path.isfile(os.path.join(session.REPO, MODULE, MODULE + ".toc"))


def game(saved=False, cut=None):
    addons = [Addon(TARGET, folder(), "Camelot")]
    addons += [Addon(n, os.path.join(session.REPO, n), session.FLAVOR) for n in ("UADD", MODULE)]
    c = Client(addons, {TARGET: SAVED} if saved else None, "enUS")
    c.lua.execute(read_text(os.path.join(HERE, "flow_wtw_fonts.lua")))
    M = c.H.wtwfonts
    if cut:
        M.setCut(*(lua_str(x) for x in cut[:3]))
    options = read_text(os.path.join(folder(), "Core", "Options.lua"))
    M.pages = lua_str(" ".join(re.findall(r'^\t\t\tid = "(\w+)", label = ', options, re.M)))
    c.start()
    c.H.pump(20)
    M.open()
    c.H.pump(5)
    return c, M


def play(step, cut=None):
    """One step in a fresh game: (what is wrong, was the cut made)."""
    c, M = game(step == "login", cut)
    return txt(M.run(step)), bool(M.wasCut)


def run_checks(only=()):
    checks, facts = [], {}
    if not there():
        return checks, {"note": "WhatTheWhisper or the module not there: skipped"}

    def add(c, name, said):
        errs = [txt(e.msg)[:200] for e in c.H.errors.values()]
        checks.append(Check("wtwfonts: " + name, not said and not errs, "; ".join([said] * bool(said) + errs[:3])))
    if not only or "login" in only:
        c, M = game(saved=True)
        add(c, "login", txt(M.run("login")))
        del c, M
    steps = [s for s in STEPS if not only or s in only]
    if steps:
        c, M = game()
        facts["pages"] = len(txt(M.pages).split())
        for s in steps:
            add(c, s, txt(M.run(s)))
        checks.append(Check("wtwfonts: its settings pages found", facts["pages"] >= 10, str(facts["pages"])))
    return checks, facts


def run(check, facts):
    """For run.py and others: every check of this file."""
    cs, fs = run_checks()
    facts.update(fs)
    for x in cs:
        check(x.name, x.ok, x.detail)


def prove_one(name):
    try:
        said, was = play(CUTS[name][3], CUTS[name])
    except Exception as e:
        return False, f"FAIL  cut {name}: the game stopped: {e!r}"[:300]
    good = was and bool(said)
    return good, ("ok    " if good else "FAIL  ") + f"cut {name} -> {CUTS[name][3]}: cut={was}  {said[:200]}"


def prove(only=()):
    names = [k for k in CUTS if not only or k in only or CUTS[k][3] in only]
    with ProcessPoolExecutor(max_workers=4) as ex:
        res = list(ex.map(prove_one, names))
    for _, line in res:
        print(line)
    good = sum(1 for g, _ in res if g)
    print(f"{good}/{len(names)} cuts break their step")
    return 0 if good == len(names) else 1


if __name__ == "__main__":
    names_ = [a for a in sys.argv[1:] if not a.startswith("--")]
    if not there():
        print("WhatTheWhisper is not there: skipped")
        sys.exit(0)
    if "--prove" in sys.argv:
        sys.exit(prove(names_))
    cs_, fs_ = run_checks(names_)
    cs_ += boxes.segment("wtwfonts", lambda n, ok, detail="": Check("wtwfonts: " + n, bool(ok), str(detail)))   # lesson 96
    for x_ in cs_:
        print(("ok    " if x_.ok else "FAIL  ") + x_.name + (f"  [{x_.detail[:900]}]" if x_.detail else ""))
    print(fs_)
    print(f"{sum(x_.ok for x_ in cs_)}/{len(cs_)} passed")
    sys.exit(0 if all(x_.ok for x_ in cs_) else 1)
