"""The Dungeon Journal's PvP level lines as the client draws them (docs/LESSONS6.md lesson 51, again), in one game.

flow_dj_pvp_dots.py passed and the owner still saw «Рівень 28▯38▯48▯58» on Arathi Basin's standing sections (the
shot of 2026-11-29). There the harness's font family always named its Latin file, so Fonts.Fix put our font on each
level line and watched its glue. In the client the journal's family draws a Cyrillic text in its Cyrillic member,
the same file as ours, and names it: Fonts.Fix saw "the journal's own Cyrillic font", put nothing on and watched
nothing, and that file has no middle dot. flow_dj_pvp_member.lua models that member in this game only, then
(flow_dj_pvp_dots.lua reads the pages, Detailed view):
  1 on: the model is live; each level line Ukrainian, in the Cyrillic file, its levels joined by ", "; no glyph hit
  2 held: no Ukrainian, no glyph; a line in the Cyrillic file swapped, any other the journal's exact text
  3 released: Ukrainian again, swapped
  4 off: as held (no flow_dj_off.left_ok here: it knows ours by the file named, and this family names the same
    file; flow_dj_pvp_dots.py step 4 checks the records)
  5 on again: Ukrainian, swapped
  6 no Lua errors
Then a row's first draw while our timed look waits (docs/LESSONS8.md lesson 54 again: in about 1 game of 12 the box
check saw «Рівень 20 ▯ 40» on rows the journal had just made, for the up to MIN_GAP until Screen.lua's next look),
each in its own fresh game, so every row is new (flow_dj_pvp_member.lua M.first), one frame after the draw:
  7 opened by FDJ.OpenPvPRewards: new level lines drawn, the look still waits, no glyph hit
  8 the page's own redraw (Compact to Detailed): the same
--prove cuts the fix (MUTANTS) and wants its step to fail, in its own process under CAP seconds.
Alone: python3 tools/harness/flow_dj_pvp_member.py [--prove]; flow_dj_module.py runs it.
"""
import collections
import gc
import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)

import flow_dj  # noqa: E402
import flow_dj_pvp_dots as dots  # noqa: E402
import flow_dj_pvp_review  # noqa: E402
import flow_dj_readback  # noqa: E402
import session  # noqa: E402
from loader import read_text  # noqa: E402

Check = collections.namedtuple("Check", "name ok detail")
MODULE = "UADD_DungeonJournal"
CAP = flow_dj_pvp_review.CAP

# name: (file, old text, new text, the step that must fail)
MUTANTS = {
    # no glue watch on a text the journal's family draws in its Cyrillic member: the owner's boxes
    "member": ("Fonts.lua", "        if ns.Glue then ns.Glue.Watch(fs) end     -- that file lacks the dot too", "--", 1),
    # no look in the frame FDJ.OpenPvPRewards drew the page: new rows wait for the timed look (lesson 54 again)
    "opened": ("PvP.lua", '        hooksecurefunc(fdj, "OpenPvPRewards", GuardDrawn)', "--", 7),
    # none after the page's own redraw either
    "sized": ("PvP.lua", '        hooksecurefunc(content, "SetHeight", GuardDrawn)', "--", 8),
}
FIRST = {7: ("open", "opened by FDJ.OpenPvPRewards"), 8: ("detail", "the page's own redraw (Compact to Detailed)")}


def first(step, cut=None):
    """(step, name, ok, detail) of a first-draw step (FIRST), in its own fresh game; and the cut was made."""
    how, what = FIRST[step]
    s, box = game(cut)
    s.M.wait(4)
    s.pump(10)
    new, waits, drawn, hits, sample = s.lua.eval(f'HARNESS.djmember.first("{how}", "AB", "Horde")')
    errs = s.new_errors()
    got = {"new": new, "waits": waits, "drawn": drawn, "hits": hits, "sample": sample, "errors": errs}
    ok = new > 0 and waits and drawn > 0 and hits == 0 and not errs
    was = bool(box.wasCut)
    del s, box
    gc.collect()
    return (step, f"first draw, {what}: new level lines, the look still waits, no glyph hit", ok, got), was


def mixed(pages, tot):
    """No Ukrainian, no glyph hit; each level line in the Cyrillic file swapped, any other the journal's exact text."""
    return dots.ab_has_levels(pages) and tot["uk"] == 0 and tot["hits"] == 0 \
        and tot["ours"] == tot["swapped"] and tot["ours"] + tot["own"] == tot["n"]


def steps(s):
    """Yields (step, name, ok, detail) in order."""
    s.M.wait(4)
    s.pump(10)
    pages, tot = dots.levels(s)
    drawn = int(s.H.djmember.count() or 0)
    yield 1, "on: the family's Cyrillic member drawn; level lines Ukrainian, swapped; no glyph", \
        drawn > 0 and dots.ours(pages, tot, True), (drawn, pages)
    s.M.key(True)
    s.M.wait(dots.HELD)
    s.pump(10)
    shown, tot1 = dots.levels(s, open_pages=False)
    pages, tot = dots.levels(s)
    yield 2, "held: no Ukrainian, no glyph; swapped in the Cyrillic file, else the journal's exact text", \
        mixed(shown, tot1) and mixed(pages, tot), (shown, pages)
    s.M.key(False)
    s.M.wait(0.1)
    s.pump(10)
    pages, tot = dots.levels(s)
    yield 3, "released: Ukrainian again, swapped", dots.ours(pages, tot, True), pages
    s.uadd("dj off")
    s.pump(10)
    pages, tot = dots.levels(s)
    yield 4, "off: no Ukrainian, no glyph; the journal's exact text or swapped", mixed(pages, tot), pages
    s.uadd("dj on")
    s.pump(20)
    pages, tot = dots.levels(s)
    yield 5, "on again: Ukrainian, swapped", dots.ours(pages, tot, True), pages
    errs = s.new_errors()
    yield 6, "no Lua errors", not errs, errs


def game(cut=None):
    s, _, box = flow_dj_readback.game(cut)
    for f in ("flow_dj_pvp.lua", "flow_dj_pvp_dots.lua", "flow_dj_pvp_member.lua"):
        s.lua.execute(read_text(os.path.join(HERE, f)))
    return s, box


def reach(step, cut=None):
    """(the step passed, the cut was made, the failing steps up to it)."""
    if step in FIRST:
        (n, name, ok, detail), was = first(step, cut)
        return ok, was, [] if ok else [f"{n} {name}: {detail}"]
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
    for name, (f, old, new, step) in MUTANTS.items():
        src = read_text(os.path.join(session.REPO, MODULE, f))
        if src.count(old) != 1:
            check(f"mutant {name}: its fix is in {f} once", False, f"found {src.count(old)} times")
            continue
        got = flow_dj_pvp_review.capped(os.path.abspath(__file__), step, name)
        if got is None:
            check(f"mutant {name}: {f} fix cut, step {step} loops (over {CAP}s): caught", True)
            continue
        ok, was, bad = got
        check(f"mutant {name}: {f} fix cut, step {step} fails", was and not ok, f"cut={was}; failing: {bad[:3]}")


def run(check, facts=None):
    """The steps in one game, as checks named "pvp member <step> ..."."""
    s, _ = game()
    for n, name, ok, detail in steps(s):
        check(f"pvp member {n} {name}", ok, "" if ok else detail)
    del s
    gc.collect()
    for step in FIRST:
        (n, name, ok, detail), _ = first(step)
        check(f"pvp member {n} {name}", ok, "" if ok else detail)


def run_checks(prove=False):
    checks = []

    def check(name, ok, detail=""):
        checks.append(Check("dj: " + name, bool(ok), str(detail)))
    if flow_dj.missing_addons():
        check("addons", True, "SKIP: missing " + ", ".join(flow_dj.missing_addons()))
        return checks
    run(check)
    if prove:
        mutants(check)
    return checks


if __name__ == "__main__":
    if sys.argv[1:2] == ["--reach"]:      # one game for capped(): the base, or with the mutant's cut
        name = sys.argv[3] if len(sys.argv) > 3 else None
        m = MUTANTS[name] if name else None
        print("REACH " + json.dumps(reach(int(sys.argv[2]), m and m[:3]), default=str))
        sys.exit(0)
    cs = run_checks("--prove" in sys.argv)
    for x in cs:
        tag = "SKIP  " if x.detail.startswith("SKIP") else ("PASS  " if x.ok else "FAIL  ")
        print(tag + x.name + (f"  [{x.detail[:900]}]" if x.detail and tag != "PASS  " else ""))
    print(f"{sum(x.ok for x in cs)}/{len(cs)} ok")
    sys.exit(0 if all(x.ok for x in cs) else 1)
