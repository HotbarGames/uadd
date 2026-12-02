"""Shortest Path Forever's middle dot on a game font family (docs/LESSONS8.md lesson 70), core only.

The owner's shot of 2026-12-02: the World Map's Nearby services rows showed «Асоран▯ Зазубрена Стріла». The addon
joins a name from the Questie database (Ukrainian once UADD_Questie wrote it there) and a title with " · " on game
font families; the client draws a Cyrillic line in the family's Cyrillic member, FRIZQT___CYR.TTF, which has no
dot. UADD/SpfDots.lua puts U.Glue.Watch on the addon's texts, and U.Glue knows that member by its family rule
(UADD/Glue.lua FamilyCyr). A stand-in of the addon's panel (spfdots/, loaded before UADD as in the client) and the
family model (flow_spfdots.lua), in two games: GetFont naming the Latin file ("latin") or the member ("member"):
  1 the row drawn before UADD loaded: swapped to ", ", no glyph hit
  2 rows made later: Cyrillic ones swapped, a Latin one exact (its member has the dot), no hit
  3 refilled: a swapped row given a Latin line: exact; a row by SetFormattedText: swapped; no hit
  4 another addon's line of the same kind: untouched
  5 odd values on a row: whole, as set or only its glue swapped; nothing thrown
  6 its map pin tooltip (UI/TownServices.lua EntryLine, a line of the game's tooltip filled inside the client):
    Cyrillic swapped, Latin exact, no hit; odd lines whole, nothing thrown
  7 no Lua errors, no boxes.lua hit
--prove cuts each fix (MUTANTS) and wants its step to fail in a game of each mode, in its own process.
Alone: python3 tools/harness/flow_spfdots.py [--prove]; run.py runs it (segment "spfdots").
"""
import collections
import json
import os
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)

import session  # noqa: E402
from loader import Addon, Client, lua_str, read_text, txt  # noqa: E402

Check = collections.namedtuple("Check", "name ok detail")
STAND_IN = Addon("ShortestPathForever", os.path.join(HERE, "spfdots"), session.FLAVOR)
MODES = ("latin", "member")
CAP = 120

# name: (core file, old text, new text, the step that must fail)
MUTANTS = {
    # Glue without its family rule: a Cyrillic line on a family that names its Latin file is not ours
    "family": ("Glue.lua", "U.IsCyrFont((fs:GetFont())) and true or FamilyCyr(fs, t) and true or false",
               "U.IsCyrFont((fs:GetFont())) and true or false", 2),
    # no watch of texts the addon makes after UADD loaded
    "watch": ("SpfDots.lua", "    U.OnNewFontString(OnNewText)\n", "", 2),
    # no walk of texts made before UADD loaded
    "walk": ("SpfDots.lua", "    U.SafeCall(WalkRoots)\n", "", 1),
    # no post-hook on the game tooltip's AddLine (its map pin tooltip line)
    "tip": ("SpfDots.lua", "    U.SafeCall(HookTip)\n", "", 6),
}


def game(mode, cut=None):
    c = Client([STAND_IN, Addon("UADD", os.path.join(session.REPO, "UADD"), session.FLAVOR)], None, "enUS")
    c.lua.execute(read_text(os.path.join(HERE, "flow_spfdots.lua")))
    c.H.spfdots.mode = mode
    if cut:
        box = c.H.spfcut
        box.file, box.old, box.new = (lua_str(x) for x in cut[:3])
    c.start()
    c.lua.execute("HARNESS.pump(20, function() return false end, 0.05)")
    return c


def steps(c):
    """Yields (step, name, ok, detail) in order."""
    M = c.H.spfdots
    names = {1: "the row drawn before UADD loaded: swapped, no glyph hit",
             2: "rows made later: Cyrillic swapped, Latin exact, no hit",
             3: "refilled: Latin exact, SetFormattedText swapped, no hit",
             4: "another addon's line of the same kind: untouched",
             5: "odd values: whole, as set or glue swapped; nothing thrown",
             6: "its map pin tooltip line: Cyrillic swapped, Latin exact, no hit; odd lines whole"}
    for n in sorted(names):
        ok, detail = getattr(M, f"step{n}")()
        yield n, names[n], bool(ok), txt(detail)
    c.lua.execute("HARNESS.pump(5, function() return false end, 0.05)")   # boxes.lua looks too (run.py's box check)
    errs = [(txt(w), txt(m)) for w, m, _ in c.errors()]
    errs += [f"box: {txt(h.name)} {txt(h.path)}: {txt(h.sample)}" for h in c.lines(c.H.boxHits)]
    yield 7, "no Lua errors, no boxes.lua hit", not errs, errs


def reach(step, cut=None):
    """(the step passed in every mode, the cut was made, the failing steps up to it)."""
    ok_all, was, bad = True, False, []
    for mode in MODES:
        c = game(mode, cut)
        for n, name, ok, detail in steps(c):
            if not ok:
                bad.append(f"{mode} {n} {name}: {detail}")
            if n == step:
                ok_all = ok_all and ok
                break
        was = was or bool(c.H.spfcut.wasCut)
        del c
    return ok_all, was, bad


def capped(name, step):
    cmd = [sys.executable, os.path.abspath(__file__), "--reach", str(step), name]
    try:
        out = subprocess.run(cmd, capture_output=True, text=True, timeout=CAP).stdout
    except subprocess.TimeoutExpired:
        return None
    line = [x for x in out.splitlines() if x.startswith("REACH ")]
    return json.loads(line[-1][6:]) if line else (False, False, ["no result: " + out[-300:]])


def mutants(check):
    broke = 0
    for name, (f, old, new, step) in MUTANTS.items():
        src = read_text(os.path.join(session.REPO, "UADD", f))
        if src.count(old) != 1:
            check(f"mutant {name}: its fix is in UADD/{f} once", False, f"found {src.count(old)} times")
            continue
        got = capped(name, step)
        if got is None:
            check(f"mutant {name}: UADD/{f} fix cut, step {step} loops (over {CAP}s): caught", True)
            broke += 1
            continue
        ok, was, bad = got
        good = was and not ok
        broke += good
        check(f"mutant {name}: UADD/{f} fix cut, step {step} fails", good, f"cut={was}; failing: {bad[:3]}")
    return broke


def run_checks(prove=False):
    """Every check of this file. Returns (checks, facts)."""
    checks, facts = [], {}

    def check(name, ok, detail=""):
        checks.append(Check("spfdots: " + name, bool(ok), str(detail)))
    for mode in MODES:
        c = game(mode)
        for n, name, ok, detail in steps(c):
            check(f"{mode} {n} {name}", ok, "" if ok else detail)
        del c
    if prove:
        facts["cuts"] = (mutants(check), len(MUTANTS))
    return checks, facts


if __name__ == "__main__":
    if sys.argv[1:2] == ["--reach"]:      # one mutant's games for capped()
        m = MUTANTS[sys.argv[3]]
        print("REACH " + json.dumps(reach(int(sys.argv[2]), m[:3]), default=str))
        sys.exit(0)
    cs, fs = run_checks("--prove" in sys.argv)
    for x in cs:
        print(("PASS  " if x.ok else "FAIL  ") + x.name + (f"  [{x.detail[:900]}]" if x.detail and not x.ok else ""))
    if "cuts" in fs:
        print(f"{fs['cuts'][0]}/{fs['cuts'][1]} cuts break their step")
    print(f"{sum(x.ok for x in cs)}/{len(cs)} passed")
    sys.exit(0 if all(x.ok for x in cs) else 1)
