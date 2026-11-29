"""OpenMap's middle dot (" · ") in UADD's Cyrillic file, which has no such glyph (docs/LESSONS6.md lesson 51), in one game.

OpenMap joins a title's parts with " · " ("New note · Razorfen Kraul", openmap/Built.lua). Fonts.lua puts UADD's
Cyrillic file on its texts, and the hold key keeps it (the owner, 2026-11-27), so the dot drew a box. Our Ukrainian
joins with " — " (Parts.lua); OpenMap's English in our file has the dot swapped to ", " (U.Glue, UADD/Glue.lua); with
its own font back the exact English comes back. On the note and pin editors' titles and a pin list row:
  1 on: whole Ukrainian with " — ", in our file, no glyph our file lacks (H.boxGlyph, boxes.lua)
  2 held: OpenMap's English in our file, the dot swapped to ", " (U.Glue.Swapped: the exact English); a look of ours
    while held keeps it; no glyph
  3 released: Ukrainian again, the same as 1
  4 off: OpenMap's exact English, dot and all, each in its own font; nothing swapped left
  5 on again: as 1
  6 a row with a player's Cyrillic note keeps our file when off (the font follows the text): swapped, the note as
    written, no glyph; a zone nobody saved, on: English, swapped in our file, never half; no glyph
  7 no Lua errors
mutants(check) cuts each fix in memory and wants its step to fail, each game in its own process under CAP seconds.
Alone: python3 tools/harness/flow_openmap_dots.py [--prove]; flow_dj_module.py runs it.
"""
import collections
import gc
import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)

import flow_dj  # noqa: E402
import flow_dj_pvp_review  # noqa: E402
import flow_dj_readback  # noqa: E402
import flow_openmap_built as built  # noqa: E402
import session  # noqa: E402
from loader import lua_str, read_text, txt  # noqa: E402

Check = collections.namedtuple("Check", "name ok detail")
MODULE = "UADD_OpenMap"
ZONE, NOWHERE, NOTE = built.ZONE, built.NOWHERE, "Скриня біля Orgrimmar"
HELD = built.HELD
CAP = flow_dj_pvp_review.CAP
KEYS = ("new", "old", "pin", "row")

# name: (file, old text, new text, the step that must fail)
MUTANTS = {
    # our Ukrainian keeps OpenMap's dot (U.Glue then swaps it to a comma: not our dash)
    "dash": ("UADD_OpenMap:Parts.lua", "dot and seg == Seg and DASH or ", "", 1),
    # no glue watch on OpenMap's texts: its English, dot and all, in our file while held
    "watch": ("UADD_OpenMap:Fonts.lua", '    UADD.Glue.Watch(fs, "openmap")', "", 2),
    # a look of ours reads our swap as OpenMap's English: released, it stays English
    "real": ("UADD_OpenMap:Words.lua", "U.Glue.Real(fs, UADD.Plain(fs:GetText()))", "UADD.Plain(fs:GetText())", 3),
}
# Not cut: Words.lua's U.Glue.Busy() test. Without it our swap's SetText runs OpenMap's hook once more, and the
# English it keeps is the swap; the next look reads it again through U.Glue.Real, so nothing shown changes.

PROBE = r"""
local H = HARNESS
local D = {}
H.omdots = D
local function Get(key)
    local S = OpenMapStandIn
    local fs = ({ new = _G.OpenMapNoteEditor.title, old = _G.OpenMapNoteEditor.old,
        pin = _G.OpenMapPinEditor.title, row = S.pins.row })[key]
    return fs
end
-- text, in our file, the glyph rule's hit (or false), the English U.Glue swapped (or nil)
function D.get(key)
    local fs = Get(key)
    return fs:GetText(), UADD.IsCyrFont((fs:GetFont())) and true or false, H.boxGlyph(fs), UADD.Glue.Swapped(fs)
end
function D.look() H.ns.UADD_OpenMap.Screen.Schedule() end
"""


def shown(s):
    """{key: (text, ours, glyph, swapped)} of the built lines now."""
    out = {}
    for k in KEYS:
        t, ours, glyph, sw = (list(s.H.omdots.get(lua_str(k))) + [None] * 4)[:4]
        out[k] = (txt(t), bool(ours), txt(glyph) if glyph else False, txt(sw) if sw is not None else None)
    return out


def texts(got): return {k: v[0] for k, v in got.items()}


def clean(got): return all(v[1] and not v[2] for v in got.values())   # each in our file, no glyph hit


def steps(s):
    """Yields (step, name, ok, detail) in order."""
    M = s.H.om
    if not txt(M.cached("zones", ZONE)):
        s.M.collect(200000)
    L = lambda k: txt(M.L(lua_str(k)))  # noqa: E731
    uk = built._want(L, txt(M.cached("zones", ZONE)))
    en = built._want(lambda k: k, ZONE, " · ")
    swapped = built._want(lambda k: k, ZONE, ", ")
    built._texts(M, s, "v0.8.9", ZONE)
    on = shown(s)
    yield 1, "on: whole Ukrainian joined by \" — \", in our file, no glyph", texts(on) == uk and clean(on), (on, uk)
    M.key(True)
    M.wait(HELD)
    held = shown(s)
    s.H.omdots.look()
    s.pump(10)
    looked = shown(s)
    ok = all(texts(g) == swapped and clean(g) and {k: v[3] for k, v in g.items()} == en for g in (held, looked))
    yield 2, "held: OpenMap's English in our file, its dot swapped to \", \" (a look too); no glyph", ok, (held, looked)
    M.key(False)
    M.wait(0.1)
    s.pump(5)
    back = shown(s)
    yield 3, "released: Ukrainian again", texts(back) == uk and clean(back), back
    s.uadd("openmap off")
    s.pump(10)
    off = shown(s)
    ok = texts(off) == en and all(not v[1] and v[3] is None for v in off.values())
    yield 4, "off: OpenMap's exact English, dot and all, in its own font; nothing swapped", ok, off
    s.uadd("openmap on")
    s.pump(10)
    built._texts(M, s, "v0.8.9", ZONE)
    again = shown(s)
    yield 5, "on again: Ukrainian, in our file", texts(again) == uk and clean(again), again
    yield 6, "a Cyrillic note, off: our file kept, swapped, the note as written; a zone nobody saved: whole English" \
        ", swapped, no glyph", *note_and_nowhere(s, M)
    errs = s.new_errors()
    yield 7, "no Lua errors", not errs, errs


def note_and_nowhere(s, M):
    M.built(lua_str("v0.8.9"), lua_str(ZONE), lua_str(NOTE))
    s.pump(5)
    s.uadd("openmap off")
    s.pump(10)
    row = shown(s)["row"]
    want = f"{ZONE}, |cffffffff{NOTE}|r |cffe6c27a(drawing)|r |cff80f070(followed)|r"
    note_ok = row[0] == want and row[1] and not row[2] and row[3] == want.replace(", |c", " · |c", 1)
    s.uadd("openmap on")
    s.pump(10)
    built._texts(M, s, "v0.8.9", NOWHERE)
    odd = shown(s)
    half = [v for v in odd.values() if built.CYR.search(v[0])]
    odd_ok = not half and all(not v[2] and "·" not in v[0] for v in odd.values() if v[1])
    M.closeBuilt()
    return note_ok and odd_ok, (row, want, odd)


def game(cut=None):
    s, _, box = flow_dj_readback.game(cut)
    for code in (read_text(os.path.join(HERE, "flow_openmap.lua")), PROBE):
        s.lua.execute(code)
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


def capped(step, name=None): return flow_dj_pvp_review.capped(os.path.abspath(__file__), step, name)


def mutants(check):
    base = {}
    for name, (f, old, new, step) in MUTANTS.items():
        src = read_text(os.path.join(session.REPO, *f.split(":", 1)))
        if src.count(old) != 1:
            check(f"mutant {name}: its fix is in {f} once", False, f"found {src.count(old)} times")
            continue
        if step not in base:
            base[step] = capped(step) or (False, False, [f"timed out after {CAP}s"])
        if not base[step][0]:
            check(f"mutant {name}: the base passes step {step}", False, base[step][2][:3])
            continue
        got = capped(step, name)
        if got is None:
            check(f"mutant {name}: {f} fix cut, step {step} loops (over {CAP}s): caught", True)
            continue
        ok, was, bad = got
        check(f"mutant {name}: {f} fix cut, step {step} fails", was and not ok, f"cut={was}; failing: {bad[:3]}")


def run(check, facts=None):
    """The steps in one game, as checks named "openmap dots <step> ..."."""
    s, _ = game()
    for n, name, ok, detail in steps(s):
        check(f"openmap dots {n} {name}", ok, "" if ok else detail)
    del s
    gc.collect()


def run_checks(prove=False):
    checks = []

    def check(name, ok, detail=""):
        checks.append(Check("openmap: " + name, bool(ok), str(detail)))
    if flow_dj.missing_addons():
        check("addons", True, "SKIP: missing " + ", ".join(flow_dj.missing_addons()))
        return checks
    run(check)
    if prove:
        mutants(check)
    return checks


if __name__ == "__main__":
    if sys.argv[1:2] == ["--reach"]:      # one game for capped(): the base, or with one mutant's cut
        m = MUTANTS[sys.argv[3]] if len(sys.argv) > 3 else None
        print("REACH " + json.dumps(reach(int(sys.argv[2]), m and m[:3]), default=str))
        sys.exit(0)
    cs = run_checks("--prove" in sys.argv)
    for x in cs:
        tag = "SKIP  " if x.detail.startswith("SKIP") else ("PASS  " if x.ok else "FAIL  ")
        print(tag + x.name + (f"  [{x.detail[:900]}]" if x.detail and tag != "PASS  " else ""))
    print(f"{sum(x.ok for x in cs)}/{len(cs)} ok")
    sys.exit(0 if all(x.ok for x in cs) else 1)
