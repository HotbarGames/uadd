"""Our names of addons' settings pages on the rows of the game's Options list (UADD/TreeRows.lua, docs/LESSONS3.md lesson 30).

The game draws those rows itself, in its own Latin font: our word there is boxes for a player without ClassicUA
(lesson 32). One stand-in of that list (flow_tree_rows.lua) in the game of each module that renames its pages:
  names, drawn, hover (and pick), used again (a row given to another addon's page: the game's own font), held, fight,
  off in a fight, off after the fight (the window still open), on again; no Lua errors.
  core: two made-up modules on one list (one hook per label, one on the list; nothing read while the window is closed).
BetterBlizzFrames has these steps on the real addon: flow_bbf_real.py `tree`, `treefight`.
--prove cuts each module's line and the core's (CUTS) and wants the named step to fail.
Alone: python3 tools/harness/flow_tree_rows.py [--prove] [--only <module>]; run.py runs it (segment "treerows").
"""
import collections
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)

import loader  # noqa: E402
import session  # noqa: E402
from loader import Addon, Client, lua_str, read_text, txt  # noqa: E402

Check = collections.namedtuple("Check", "name ok detail")


def _core():
    c = Client([Addon("UADD", os.path.join(session.REPO, "UADD"), session.FLAVOR)], None, "enUS")
    c.start()
    c.H.pump(20)
    return c, None


def _gtfo():
    import flow_gtfo as F
    c, M, _ = F.game()
    M.inject()
    # its second page, found by the id it keeps (the stand-in has none), named with one of the stand-in's own texts
    c.lua.execute("GTFO = GTFO or {} GTFO.SettingsSpecialAlertsCategoryId = "
                  "Settings.RegisterCanvasLayoutCategory(CreateFrame('Frame'), GTFOStandIn.T.head).ID")
    return c, None


def _gm():
    import flow_gm as F
    return F.game(*F.words()[:2])[0], None


def _litemount():
    import flow_litemount as F
    return F._game()[0], None


def _rs():
    import flow_rarescanner as F
    return F._game([F.TARGET])[0], None


def _scrap():
    import flow_scrap as F
    c = F.game(F.words()[0])[0]
    return c, c.ev("(function() local t = {} for _, id in ipairs({ 'Main', 'Filters', 'Help', 'Credits' }) do "
                   "local g = rawget(Scrap.Options, id) if g then t[#t + 1] = g.category end end return t end)()")


def _fqp():
    import flow_fqp as F
    return F._game()[0], None


def _spf():
    import flow_spf as F
    c, M, _ = F.game()
    M.inject()
    M.R[14]()                                     # builds its pages, linked as the game links them
    return c, c.ev("HARNESS.spf.h.S.category.subcategories")


# module key: (how to start its game, the addon it needs)
GAMES = {
    "core": (_core, None), "gtfo": (_gtfo, None), "gathermate2": (_gm, "GatherMate2"), "litemount": (_litemount, "LiteMount"),
    "rarescanner": (_rs, "RareScanner"), "scrap": (_scrap, "Scrap"), "foreverquestpins": (_fqp, "ForeverQuestPins"),
    "spf": (_spf, "ShortestPathForever"),
}
ROWS = "UADD/TreeRows.lua"
# name: (file, old text, new text, module key, the step that must fail)
CUTS = {
    "gtfo": ("UADD_GTFO/Screen.lua", 'U.TreeRows.Name("gtfo", cat, en, uk)', "", "gtfo", "drawn"),
    "gtfo off": ("UADD_GTFO/Screen.lua", 'U.TreeRows.Show("gtfo", want)', 'U.TreeRows.Show("gtfo", true)', "gtfo", "off in a fight"),
    "gathermate2": ("UADD_GatherMate2/Options.lua", 'U.TreeRows.Name("gathermate2", cat, en, ua)', "", "gathermate2", "drawn"),
    "gathermate2 off": ("UADD_GatherMate2/Options.lua", 'U.TreeRows.Show("gathermate2", false)', "", "gathermate2", "off in a fight"),
    "litemount": ("UADD_LiteMount/Screen.lua", 'U.TreeRows.Name("litemount", cat, want and name or new, want and new or name)',
                  "", "litemount", "drawn"),
    "litemount off": ("UADD_LiteMount/Screen.lua", 'U.TreeRows.Show("litemount", want)', 'U.TreeRows.Show("litemount", true)',
                      "litemount", "off in a fight"),
    "rarescanner": ("UADD_RareScanner/Options.lua", 'U.TreeRows.Name("rarescanner", cat, en, uk)', "", "rarescanner", "drawn"),
    "rarescanner off": ("UADD_RareScanner/Options.lua", 'U.TreeRows.Show("rarescanner", false)', "", "rarescanner", "off in a fight"),
    "scrap": ("UADD_Scrap/Screen.lua", 'U.TreeRows.Name("scrap", cat, orig[g].title, Ukrainian(orig[g].title))', "", "scrap", "drawn"),
    "scrap off": ("UADD_Scrap/Screen.lua", 'U.TreeRows.Show("scrap", on)', 'U.TreeRows.Show("scrap", true)', "scrap", "off in a fight"),
    "foreverquestpins": ("UADD_ForeverQuestPins/Pages.lua",
                         'U.TreeRows.Name("foreverquestpins", cat, want and name or new, want and new or name)', "",
                         "foreverquestpins", "drawn"),
    "foreverquestpins off": ("UADD_ForeverQuestPins/Screen.lua", 'U.TreeRows.Show("foreverquestpins", want)',
                             'U.TreeRows.Show("foreverquestpins", true)', "foreverquestpins", "off in a fight"),
    "spf": ("UADD_ShortestPathForever/Pages.lua", 'U.TreeRows.Name("spf", cat, en, uk)', "", "spf", "drawn"),
    "spf after a fight": ("UADD_ShortestPathForever/Pages.lua", "if not waiting then waiting = U.AfterCombat(Later) end", "",
                          "spf", "off after the fight"),
    "core closed": (ROWS, " or not P:IsShown() then", " then", "core", "closed: no row is read"),
    "core opened": (ROWS, 'shown = U.HookScript(P, "OnShow", Drawn)', "shown = true", "core", "opened: rows drawn another way"),
    "core drawn": (ROWS, 'hooksecurefunc(box, "Update", Drawn)', "", "gtfo", "drawn"),
    "core one hook": (ROWS, "        heard[fs] = true\n", "", "core", "one hook per label and one on the list"),
    "core text": (ROWS, 'hooksecurefunc(fs, "SetText", Heard)', "", "core", "a row written by itself"),
    "core font": (ROWS, 'hooksecurefunc(fs, "SetFontObject", Heard)', "", "gtfo", "hover"),
    "core font back": (ROWS, "        U.CyrUnfix(fs, rows)\n", "        local _ = fs\n", "gtfo", "fight"),
    "core no font": (ROWS, "if not (ok and took) then fs:SetText(n.en) end", "", "core", "no font of ours: each row's own English"),
    "core held": (ROWS, "for _, fs in ipairs(list) do Heard(fs) end", "", "core", "a row used again while held"),
}


def game(key, cut=None):
    """(the started game with the list in it, its categories or None); cut: (file, old, new) made in memory."""
    real = loader.read_text
    if cut:
        path = os.path.join(session.REPO, *cut[0].split("/"))

        def read(p):
            t = real(p)
            return t.replace(lua_str(cut[1]), lua_str(cut[2])) if os.path.abspath(p) == path else t
        loader.read_text = read
    try:
        c, cats = GAMES[key][0]()
    finally:
        loader.read_text = real
    c.H.boxQuiet = True                           # one frame counts here: the steps look at once, by the font's file
    c.lua.execute(real(os.path.join(HERE, "flow_tree_rows.lua")))
    return c, cats


def results(key, cut=None):
    """[(step, ok, detail)] of one module."""
    c, cats = game(key, cut)
    before = len(c.errors())
    M = c.H.treeRows
    out = [(txt(r[1]), bool(r[2]), txt(r[3])) for r in (M.core() if key == "core" else M.module(key, cats)).values()]
    errs = c.errors()[before:]
    return out + [("no Lua errors", not errs, str(errs[:2]))]


def missing(key):
    need = GAMES[key][1]
    return need and not os.path.isdir(os.path.join(session.addons_dir() or "", need))


def run_checks(prove=False, only=None):
    checks, facts = [], {}

    def check(name, ok, detail=""):
        checks.append(Check("treerows: " + name, bool(ok), str(detail)))
    for key in GAMES:
        if only and key != only:
            continue
        if missing(key):
            check(f"{key}: rows", True, f"SKIP: {GAMES[key][1]} is not installed")
            continue
        for step, ok, detail in results(key):
            check(f"{key}: {step}", ok, detail)
    if prove:
        broke = 0
        for name, (f, old, new, key, step) in CUTS.items():
            if (only and key != only) or missing(key):
                continue
            n = read_text(os.path.join(session.REPO, *f.split("/"))).count(lua_str(old))
            bad = [s for s, ok, _ in results(key, (f, old, new)) if not ok] if n == 1 else []
            broke += step in bad
            check(f"cut {name}: {f}, step {key} {step} fails", step in bad, f"there {n} times; failing: {bad}")
        facts["cuts"] = (broke, sum(1 for x in CUTS.values() if not (only and x[3] != only) and not missing(x[3])))
    return checks, facts


def main(argv):
    only = argv[argv.index("--only") + 1] if "--only" in argv else None
    checks, facts = run_checks("--prove" in argv, only)
    for c in checks:
        if not c.ok or "-v" in argv:
            print("ok   " if c.ok else "FAIL ", c.name, c.detail)
    print(f"{sum(c.ok for c in checks)}/{len(checks)} passed")
    if "cuts" in facts:
        print("%d/%d cuts break their step" % facts["cuts"])
    return 0 if checks and all(c.ok for c in checks) else 1


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
