"""The Dungeon Journal's Tier sets page: its class names (journal 3.0.0), in its own game.

The journal writes each class as the client's own name (English on Forever) in its class colour, on each row's
label and on the class menu's options, past FDJ.L. UADD_DungeonJournal/Tier.lua hooks those labels (Screen.lua's
look finds them) and asks the journal to draw the page again on hold, off and on (Redraw.lua, Language.lua).
Read by flow_dj_tier.lua, the class menu open:
  1 shown: every class label is the glossary's word in its colour; no boxes
  2 held: every class label English
  3 released: Ukrainian again
  4 off: English; no boxes
  5 on: Ukrainian
  6 a second class picked (the journal makes a new row): Ukrainian, no boxes
  7 no Lua errors
mutants(check) cuts each part out of UADD_DungeonJournal in memory and wants its step to fail;
flow_dj_words.prove_toy cuts the raid loot's toy type word and wants the loot type word check to fail.
Alone: python3 tools/harness/flow_dj_tier.py [--prove]. flow_dj_module.py runs it without --prove.
"""
import collections
import gc
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)

import flow_dj  # noqa: E402
import flow_dj_readback  # noqa: E402
import flow_dj_words  # noqa: E402
import session  # noqa: E402
from loader import read_text, txt  # noqa: E402

Check = collections.namedtuple("Check", "name ok detail")
MODULE = "UADD_DungeonJournal"
HELD = flow_dj_readback.HELD

# name: (file, old text, new text, the step that must fail)
MUTANTS = {
    # the look never hooks the page's class labels
    "look": ("Screen.lua", "    Try(ns.Tier.Look, f)", "", 1),
    # the hold key's light redraw leaves the page as it was drawn
    "light": ("Redraw.lua", "    UADD.SafeCall(ns.Tier.Redraw)           -- the Tier sets page", "    --", 2),
    # the full redraw (off, on) leaves it
    "redraw": ("Language.lua", "    UADD.SafeCall(ns.Tier.Redraw)      -- the Tier sets page", "    --", 4),
}


def state(s):
    shown, n, uk, en, su, se = (list(s.H.djtier.state()) + [None] * 6)[:6]
    return {"shown": bool(shown), "n": int(n or 0), "uk": int(uk or 0), "en": int(en or 0),
            "boxes": session.cyr_boxes(s.client)[:3], "sample": txt(su) + " / " + txt(se)}


def uk(c):
    return c["shown"] and c["n"] >= 10 and c["uk"] == c["n"] and not c["boxes"]


def english(c):
    return c["shown"] and c["n"] >= 10 and c["en"] == c["n"] and not c["boxes"]


def steps(s):
    """Yields (step, name, ok, detail) in order."""
    s.M.wait(4)
    s.pump(10)
    s.H.djtier.open()
    s.M.wait(0.3)
    s.pump(10)
    c = state(s)
    yield 1, "shown: class names Ukrainian", uk(c), c
    s.M.key(True)
    s.M.wait(HELD)
    s.pump(5)
    c = state(s)
    yield 2, "held: English", english(c), c
    s.M.key(False)
    s.M.wait(0.3)
    s.pump(5)
    c = state(s)
    yield 3, "released: Ukrainian", uk(c), c
    s.uadd("dj off")
    s.pump(20)
    c = state(s)
    yield 4, "off: English", english(c), c
    s.uadd("dj on")
    s.pump(20)
    s.M.wait(0.3)
    c = state(s)
    yield 5, "on: Ukrainian", uk(c), c
    s.H.djtier.more()
    s.M.wait(0.3)
    s.pump(10)
    c = state(s)
    yield 6, "a new row: Ukrainian", uk(c) and c["n"] >= 11, c
    errs = s.new_errors()
    yield 7, "no Lua errors", not errs, errs


def game(cut=None):
    s, _, box = flow_dj_readback.game(cut)
    s.lua.execute(read_text(os.path.join(HERE, "flow_dj_tier.lua")))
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
    """The steps in one game, as checks named "tier <step> ..."."""
    s, _ = game()
    for n, name, ok, detail in steps(s):
        check(f"tier {n} {name}", ok, "" if ok else detail)
    del s
    gc.collect()


def run_checks(prove=False):
    checks = []

    def check(name, ok, detail=""):
        checks.append(Check("dj tier: " + name, bool(ok), str(detail)))

    if flow_dj.missing_addons():
        check("addons", True, "SKIP: missing " + ", ".join(flow_dj.missing_addons()))
        return checks
    run(check)
    if prove:
        mutants(check)
        flow_dj_words.prove_toy(check)     # the raid loot's toy type word (Content.lua SLOT_IDS)
    return checks


if __name__ == "__main__":
    cs = run_checks("--prove" in sys.argv)
    for x in cs:
        tag = "SKIP  " if x.detail.startswith("SKIP") else ("PASS  " if x.ok else "FAIL  ")
        print(tag + x.name + (f"  [{x.detail[:600]}]" if x.detail and tag != "PASS  " else ""))
    print(f"{sum(x.ok for x in cs)}/{len(cs)} ok")
    sys.exit(0 if all(x.ok for x in cs) else 1)
