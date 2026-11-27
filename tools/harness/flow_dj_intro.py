"""The Dungeon Journal's RPG Mode note (docs/LESSONS2.md lesson 15; LESSONS5.md "the hold key keeps our font").

When RPG Mode comes on, the journal shows a note over its home cards (Systems/RPGMode.lua ShowIntro) and sets
its four texts each time it shows it. Its home redraw (RefreshHomeCards, then UpdateRPGHeader) shows the note
again while it is shown, so the module's light redraw (Redraw.lua L.Light) and full redraw (Language.lua
L.Redraw) set its texts in the language of now. It is no What's New (lesson 43): it explains a mode. Read by
flow_dj_intro.lua:
  1 shown: Ukrainian, all in a Cyrillic font
  2 held: English in our font (the owner, 2026-11-27: only the text changes)
  3 released: Ukrainian again
  4 off: English in the journal's own fonts, no unfair record left (flow_dj_off.left_ok)
  5 on: Ukrainian again
  6 held while the journal is shut, then opened: English in our font; released: Ukrainian
  7 off while held: English in its own fonts; released: still; on: Ukrainian
  8 no Lua errors
mutants(check) cuts each redraw out of UADD_DungeonJournal in memory and wants its step to fail.
Alone: python3 tools/harness/flow_dj_intro.py [--prove]. flow_dj_module.py runs it without --prove.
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
    # the light redraw (the hold key) leaves the home page, so the note as it was shown
    "home": ("Redraw.lua", "            if type(fdj.RefreshHomeCards) == \"function\" then pcall(fdj.RefreshHomeCards) end",
             "", 2),
    # the full redraw (off) leaves the journal in our language
    "redraw": ("Language.lua", "    local ok, err = pcall(click, english, \"LeftButton\", false)",
               "    local ok, err = true", 4),
}
# Step 6 has no mutant of its own: the journal's own open redraws its home page (and so the note) in the
# language of then, so cutting L.OnShown's redraw changes nothing there.


def state(s):
    shown, n, cyr, ours, boxes, sc, sl = (list(s.H.djintro.state()) + [None] * 7)[:7]
    return {"shown": bool(shown), "n": int(n or 0), "cyr": int(cyr or 0), "ours": int(ours or 0),
            "boxes": int(boxes or 0), "sample": txt(sc) + " / " + txt(sl)}


def uk(c):
    return c["shown"] and c["n"] >= 4 and c["cyr"] == c["n"] and c["ours"] == c["n"] and c["boxes"] == 0


def english(c, our_font):
    return c["shown"] and c["n"] >= 4 and c["cyr"] == 0 and c["ours"] == (c["n"] if our_font else 0)


def hold(s, on):
    s.M.key(on)
    s.M.wait(HELD if on else 0.1)
    s.pump(5)


def steps(s):
    """Yields (step, name, ok, detail) in order."""
    s.M.wait(4)
    s.pump(10)
    s.H.djintro.show()
    s.pump(10)
    c = state(s)
    yield 1, "shown: Ukrainian in a Cyrillic font", uk(c), c
    hold(s, True)
    c = state(s)
    yield 2, "held: English in our font", english(c, True), c
    hold(s, False)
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
    s.H.djintro.toggle()
    s.pump(5)
    hold(s, True)
    s.H.djintro.toggle()
    s.pump(10)
    held = state(s)
    hold(s, False)
    rel = state(s)
    yield 6, "held while shut, opened: English in our font; released: Ukrainian", (
        english(held, True) and uk(rel)), (held, rel)
    hold(s, True)
    s.uadd("dj off")
    s.pump(10)
    off, (left, why) = state(s), flow_dj_off.left_ok(s)
    hold(s, False)
    rel = state(s)
    s.uadd("dj on")
    s.pump(20)
    on = state(s)
    yield 7, "off while held, released, on", (english(off, False) and left and english(rel, False)
                                             and uk(on)), (off, why, rel, on)
    errs = s.new_errors()
    yield 8, "no Lua errors", not errs, errs


def game(cut=None):
    s, _, box = flow_dj_readback.game(cut)
    s.lua.execute(read_text(os.path.join(HERE, "flow_dj_intro.lua")))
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
    """The steps in one game, as checks named "intro <step> ..."."""
    s, _ = game()
    for n, name, ok, detail in steps(s):
        check(f"intro {n} {name}", ok, "" if ok and "-v" not in sys.argv else detail)
    del s
    gc.collect()


def run_checks(prove=False):
    checks = []

    def check(name, ok, detail=""):
        checks.append(Check("dj intro: " + name, bool(ok), str(detail)))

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
        print(tag + x.name + (f"  [{x.detail[:500]}]" if x.detail and (tag != "PASS  " or "-v" in sys.argv) else ""))
    print(f"{sum(x.ok for x in cs)}/{len(cs)} ok")
    sys.exit(0 if all(x.ok for x in cs) else 1)
