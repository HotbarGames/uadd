"""The Dungeon Journal's PvP pages and the PvP icon's menu (docs/LESSONS2.md lessons 15 and 27), in one game.

The journal's PvPRewards.lua glues our words to text we have no Ukrainian for: "Rank N" to a cost in Honor (the
owner has not picked the words for Honor and Marks yet), a hall to the city from the map API, the quartermaster
to an NPC and zone. Whole.lua keeps each line whole English then. The icon's right-click menu is on UIParent and
sets its label when it shows: it is one of Screen.lua's ROOTS, and Redraw.lua's L.PvPMenu sets it again.
Read by flow_dj_pvp.lua:
  1 Honor & Ranks, detailed and Compact: no half line; the rank and cost lines are whole English
  2 a battleground's page: no half line; the quartermaster line with a known name is whole Ukrainian, with an
    unknown one whole English
  3 the menu shown: Ukrainian in a Cyrillic font
  4 held: English in our font
  5 released: Ukrainian again
  6 off: English in the journal's own font, no unfair record left (flow_dj_off.left_ok)
  7 on: Ukrainian again
  8 no Lua errors
  9 FDJ's own English call fails: the quartermaster, rank and card swap lines whole English (its enUS text)
mutants(check) cuts each fix out of UADD_DungeonJournal in memory and wants its step to fail.
Alone: python3 tools/harness/flow_dj_pvp.py [--prove]. flow_dj_module.py runs it without --prove.
"""
import collections
import gc
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)

import flow_dj  # noqa: E402
import flow_dj_off  # noqa: E402
import flow_dj_readback  # noqa: E402
import session  # noqa: E402
from loader import lua_str, read_text, txt  # noqa: E402

Check = collections.namedtuple("Check", "name ok detail")
MODULE = "UADD_DungeonJournal"
HELD = flow_dj_readback.HELD

# name: (file, old text, new text, the step that must fail)
MUTANTS = {
    # "Ранг N" glued to the English cost
    "rank": ("Whole.lua", "{ PVP_RANK = Pvp, ", "{ ", 1),
    # "Інтендант: <English NPC>"
    "quarter": ("Whole.lua", ", PVP_QUARTERMASTER = Pvp,", ",", 2),
    # the menu not looked over: our word in the journal's font
    "roots": ("Screen.lua", '    "ForeverDungeonJournalPvPMenu",', "", 3),
    # the hold key leaves the label as it was shown
    "menulight": ("Redraw.lua", "    UADD.SafeCall(L.PvPMenu)\n    UADD.SafeCall(ns.Head.Texts)",
                  "    UADD.SafeCall(ns.Head.Texts)", 4),
    # off leaves it
    "menuoff": ("Language.lua", "    UADD.SafeCall(L.PvPMenu)           -- the PvP icon's menu", "    --", 6),
    # FDJ's own English call fails: the half line it had (our word, English glued on) goes through
    "english": ("Whole.lua", "    if en then return en end\n", "    if true then return en end\n", 9),
}


def page(s, key, side, compact):
    shown = s.H.djpvp.open(key, side, compact)
    s.pump(10)
    n, halves, uk, sample, where, dots, dots_uk = (list(s.H.djpvp.page()) + [None] * 7)[:7]
    return {"key": key, "compact": compact, "shown": bool(shown), "n": int(n or 0), "halves": int(halves or 0),
            "uk": int(uk or 0), "sample": txt(sample), "where": txt(where), "dots": int(dots or 0),
            "dots_uk": int(dots_uk or 0)}


def menu(s):
    shown, cyr, ours, boxes = (list(s.H.djpvp.menuState()) + [None] * 4)[:4]
    return {"shown": bool(shown), "cyr": bool(cyr), "ours": bool(ours), "boxes": bool(boxes)}


def uk(m):
    return m["shown"] and m["cyr"] and m["ours"] and not m["boxes"]


def english(m, our_font):
    return m["shown"] and not m["cyr"] and m["ours"] == our_font


def steps(s):
    """Yields (step, name, ok, detail) in order."""
    P = s.H.djpvp
    s.M.wait(4)
    s.pump(10)
    pages = [page(s, "HONOR", side, c) for side in ("Alliance", "Horde") for c in (False, True)]
    ok = all(p["shown"] and p["n"] > 0 and p["halves"] == 0 and p["dots_uk"] == 0 for p in pages) and \
        any(p["dots"] > 0 for p in pages)
    yield 1, "Honor & Ranks: no half line, rank and cost lines whole English", ok, pages
    bgs = [page(s, key, side, False) for key, side in (("WSG", "Alliance"), ("AV", "Horde"))]
    known, unknown = (txt(x) for x in P.quartermaster(lua_str("Тест — Тест"), lua_str("Wobbly Gizmo — Ashenvale")))
    ok = all(p["shown"] and p["halves"] == 0 and p["where"] for p in bgs) and \
        bool(P.cyr(lua_str(known))) and not P.half(lua_str(known)) and not P.cyr(lua_str(unknown))
    yield 2, "a battleground: no half line; the quartermaster line whole", ok, (bgs, known, unknown)
    shown = P.menu()
    s.pump(10)
    m = menu(s)
    yield 3, "the PvP menu shown: Ukrainian in a Cyrillic font", shown and uk(m), m
    s.M.key(True)
    s.M.wait(HELD)
    s.pump(5)
    m = menu(s)
    yield 4, "held: English in our font", english(m, True), m
    s.M.key(False)
    s.M.wait(0.1)
    s.pump(5)
    m = menu(s)
    yield 5, "released: Ukrainian", uk(m), m
    s.uadd("dj off")
    s.pump(10)
    m, (left, why) = menu(s), flow_dj_off.left_ok(s)
    yield 6, "off: English in its own font", english(m, False) and left, (m, why)
    s.uadd("dj on")
    s.pump(20)
    m = menu(s)
    yield 7, "on: Ukrainian", uk(m), m
    errs = s.new_errors()
    yield 8, "no Lua errors", not errs, errs
    ran, q, r, p = (list(P.noEnglish(lua_str("Wobbly Gizmo — Ashenvale"))) + [None] * 4)[:4]
    lines = [txt(x) if x is not None else "" for x in (q, r, p)]
    ok = bool(ran) and all(x and not P.cyr(lua_str(x)) and any(c.isalpha() for c in x) for x in lines)
    yield 9, "FDJ's own English call fails: the PvP and swap lines whole English", ok, lines


def game(cut=None):
    s, _, box = flow_dj_readback.game(cut)
    s.lua.execute(read_text(os.path.join(HERE, "flow_dj_pvp.lua")))
    return s, box


def reach(step, cut=None):
    """(the step passed, the cut was made, the failing steps up to it)."""
    s, box = game(cut)
    bad, ok_step = [], False
    for n, name, ok, detail in steps(s):
        if not ok:
            bad.append(f"{n} {name}: {detail}")
        if n == step:
            ok_step = ok
            break
    was = bool(box.wasCut)
    del s, box
    gc.collect()
    return ok_step, was, bad


def mutants(check):
    base = {}
    for name, (f, old, new, step) in MUTANTS.items():
        src = read_text(os.path.join(session.REPO, MODULE, f))
        if src.count(old) != 1:
            check(f"mutant {name}: its fix is in {f} once", False, f"found {src.count(old)} times")
            continue
        if step not in base:
            base[step] = reach(step)
        if not base[step][0]:
            check(f"mutant {name}: the base passes step {step}", False, base[step][2][:3])
            continue
        ok, was, bad = reach(step, (f, old, new))
        check(f"mutant {name}: {f} fix cut, step {step} fails", was and not ok, f"cut={was}; failing: {bad[:3]}")


def run(check, facts=None):
    """The steps in one game, as checks named "pvp <step> ..."."""
    s, _ = game()
    for n, name, ok, detail in steps(s):
        check(f"pvp {n} {name}", ok, "" if ok else detail)
    del s
    gc.collect()


def run_checks(prove=False):
    checks = []

    def check(name, ok, detail=""):
        checks.append(Check("dj pvp: " + name, bool(ok), str(detail)))

    if flow_dj.missing_addons():
        check("addons", True, "SKIP: missing " + ", ".join(flow_dj.missing_addons()))
        return checks
    run(check)
    if prove:
        mutants(check)
    return checks


if __name__ == "__main__":
    cs = run_checks("--prove" in sys.argv)
    for x in cs:
        tag = "SKIP  " if x.detail.startswith("SKIP") else ("PASS  " if x.ok else "FAIL  ")
        print(tag + x.name + (f"  [{x.detail[:600]}]" if x.detail and tag != "PASS  " else ""))
    print(f"{sum(x.ok for x in cs)}/{len(cs)} ok")
    sys.exit(0 if all(x.ok for x in cs) else 1)
