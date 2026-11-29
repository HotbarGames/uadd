"""The Dungeon Journal's first-run mode chooser (docs/LESSONS2.md lesson 15), in its own game.

The journal sets the chooser's texts once, when it shows it; the module redraws it through the journal's own
call while it shows (UADD_DungeonJournal/Redraw.lua, L.Chooser). Read by flow_dj_chooser.lua:
  1 shown (the journal shows it 3 s after the first login): Ukrainian, all in a Cyrillic font
  2 held: English in our font (the owner, 2026-11-27: only the text changes)
  3 released: Ukrainian again
  4 off: English in the journal's own fonts, no unfair record left (flow_dj_off.left_ok)
  5 on: Ukrainian again
  6 off while held: English in its own fonts; released: still; on: Ukrainian
  7 combat: held in combat leaves it as it is (no boxes); when combat ends it is English; off in combat leaves it
    too, and a second after combat it is English in its own fonts; on: Ukrainian
mutants(check) cuts each redraw out of UADD_DungeonJournal in memory and wants its step to fail.
Alone: python3 tools/harness/flow_dj_chooser.py [--prove]. flow_dj_module.py runs it without --prove.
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
from loader import read_text, txt  # noqa: E402

Check = collections.namedtuple("Check", "name ok detail")
MODULE = "UADD_DungeonJournal"
HELD = flow_dj_readback.HELD

# name: (file, old text, new text, the step that must fail)
MUTANTS = {
    # the light redraw (the hold key) leaves the chooser as it was drawn
    "light": ("Redraw.lua", "    UADD.SafeCall(L.Chooser)\n    UADD.SafeCall(ns.PvP.Redraw)",
              "    UADD.SafeCall(ns.PvP.Redraw)", 2),
    # the full redraw (off, on) leaves it
    "redraw": ("Language.lua", "    UADD.SafeCall(L.Chooser)           -- its first-run mode chooser", "    --", 4),
    # the chooser redrawn in combat
    "combat": ("Redraw.lua",
               "    if UADD.AfterCombat(function() waiting = false UADD.SafeCall(L.Chooser) end) then waiting = true return end",
               "", 7),
}


def state(s):
    shown, n, cyr, ours, boxes, sc, sl = (list(s.H.djch.state()) + [None] * 7)[:7]
    return {"shown": bool(shown), "n": int(n or 0), "cyr": int(cyr or 0), "ours": int(ours or 0),
            "boxes": int(boxes or 0), "sample": txt(sc) + " / " + txt(sl)}


def uk(c):
    return c["shown"] and c["n"] > 0 and c["cyr"] == c["n"] and c["ours"] == c["n"] and c["boxes"] == 0


def english(c, our_font):
    return c["shown"] and c["n"] > 0 and c["cyr"] == 0 and c["ours"] == (c["n"] if our_font else 0)


def combat(s, on):
    s.lua.execute(f"HARNESS.combat = {'true' if on else 'false'}")
    if not on:
        s.H.fire("PLAYER_REGEN_ENABLED")
    s.pump(5)


def steps(s):
    """Yields (step, name, ok, detail) in order."""
    s.M.wait(4)
    s.pump(10)
    s.H.djch.show()
    c = state(s)
    yield 1, "shown: Ukrainian in a Cyrillic font", uk(c), c
    s.M.key(True)
    s.M.wait(HELD)
    c = state(s)
    yield 2, "held: English in our font", english(c, True), c
    s.M.key(False)
    s.M.wait(0.1)
    s.pump(5)
    c = state(s)
    yield 3, "released: Ukrainian", uk(c), c
    s.uadd("dj off")
    s.pump(10)
    c, (left, why) = state(s), flow_dj_off.left_ok(s)
    yield 4, "off: English in its own fonts", english(c, False) and left, (c, why)
    s.uadd("dj on")
    s.pump(20)
    c = state(s)
    yield 5, "on: Ukrainian", uk(c), c
    s.M.key(True)
    s.M.wait(HELD)
    s.uadd("dj off")
    s.pump(10)
    off, (left, why) = state(s), flow_dj_off.left_ok(s)
    s.M.key(False)
    s.M.wait(0.1)
    s.pump(5)
    rel = state(s)
    s.uadd("dj on")
    s.pump(20)
    on = state(s)
    yield 6, "off while held, released, on", (english(off, False) and left and english(rel, False)
                                             and uk(on)), (off, why, rel, on)
    combat(s, True)
    s.M.key(True)
    s.M.wait(HELD)
    held = state(s)
    combat(s, False)
    after = state(s)
    s.M.key(False)
    s.M.wait(0.1)
    s.pump(5)
    combat(s, True)
    s.uadd("dj off")
    s.pump(10)
    off = state(s)
    combat(s, False)
    s.M.wait(1.2)
    s.pump(10)
    later, (left, why) = state(s), flow_dj_off.left_ok(s)
    s.uadd("dj on")
    s.pump(20)
    on = state(s)
    yield 7, "combat: untouched, then English; off in combat: after it", (
        uk(held) and english(after, True) and uk(off) and english(later, False) and left and uk(on)), (
        held, after, off, later, why, on)
    errs = s.new_errors()
    yield 8, "no Lua errors", not errs, errs


def game(cut=None):
    s, _, box = flow_dj_readback.game(cut)
    s.lua.execute(read_text(os.path.join(HERE, "flow_dj_chooser.lua")))
    return s, box


def reach(step, cut=None):
    """(the step passed, the cut was made, the failing steps up to it)."""
    s, box = game(cut)
    bad = []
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
    """The steps in one game, as checks named "chooser <step> ..."."""
    s, _ = game()
    for n, name, ok, detail in steps(s):
        check(f"chooser {n} {name}", ok, "" if ok else detail)
    del s
    gc.collect()


def run_checks(prove=False):
    checks = []

    def check(name, ok, detail=""):
        checks.append(Check("dj chooser: " + name, bool(ok), str(detail)))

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
        print(tag + x.name + (f"  [{x.detail[:400]}]" if x.detail and tag != "PASS  " else ""))
    print(f"{sum(x.ok for x in cs)}/{len(cs)} ok")
    sys.exit(0 if all(x.ok for x in cs) else 1)
