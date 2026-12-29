"""The Dungeon Journal's route (journal 4.0.3): its box, its note, its questions, the arrow's skip button and the list
in its quest tracker. Each is opened by the journal's own functions and read on, held, released, off and on again:
whole Ukrainian or whole English, our font while our words (or the held English) show, the addon's own font when off.

Usage: python3 tools/harness/flow_dj_route.py [--prove]   (needs lupa and the Forever AddOns folder)
--prove: each cut of MUTANTS in the module's Lua must make its step fail. Part of flow_dj_module.py without it.
"""
import collections
import gc
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.path.insert(0, os.path.dirname(HERE))
import flow_dj  # noqa: E402
import flow_dj_readback  # noqa: E402
from loader import lua_str, read_text, txt  # noqa: E402

Check = collections.namedtuple("Check", "name ok detail")
HELD = 0.3
QUESTIONS = ("FDJ_ROUTE_WINGS", "FDJ_ROUTE_LOW", "FDJ_ROUTE_LOW many", "FDJ_ROUTE_ASK", "FDJ_ROUTE_CHOICE")
ROUTES = (("Zul'Farrak", 48), ("Wailing Caverns", 20), ("Blackrock Depths", 58))

# name: (file, old text, new text, the step that must fail)
MUTANTS = {
    "names": ("Popup.lua", "FDJ_ROUTE_CHOICE = true, FDJ_ROUTE_ASK = true,", "", 1),
    "english": ("Popup.lua", "return ToEnglish(uk) or ns.Slots.English(uk, ToEnglish)", "return ToEnglish(uk)", 1),
    "quest": ("Whole.lua", "return questEn[questID] or InEnglish(", "return InEnglish(", 1),
    "again": ("Slots.lua", "if en ~= text then Put(asked, en, m) end", "", 1),
    "half": ("Popup.lua", "if en then fs:SetText(en) end", "", 2),
    "redraw": ("Redraw.lua", "UADD.SafeCall(ns.Route.Redraw)", "", 3),
    "first": ("Whole.lua", "or ns.Route.KEYS[key] and Window", "", 4),
    "width": ("Route.lua", "note:SetWidth(math.max(NOTE_MIN, w + NOTE_ICON))", "", 5),
    "skip": ("Arrow.lua", "b:SetWidth(math.max(o[3], w))", "", 6),
    "skipnow": ("Arrow.lua", ', { "skipNow", "ARROW_SKIP_NOW", 130 } }', " }", 6),
}


class _Client(flow_dj_readback._CutClient):
    """The harness client with popups that fill (flow_dj_route.lua), before the core hooks StaticPopup_Show."""

    def start(self):
        self.lua.execute(read_text(os.path.join(HERE, "flow_dj_route.lua")))
        return super().start()


def game(cut=None):
    old = flow_dj_readback._CutClient
    flow_dj_readback._CutClient = _Client
    try:
        return flow_dj_readback.game(cut)
    finally:
        flow_dj_readback._CutClient = old


def val(x):
    if isinstance(x, tuple):
        return tuple(val(i) for i in x)
    return txt(x) if isinstance(x, (str, bytes)) else x


def cyr(t):
    return any("Ѐ" <= c <= "ӿ" for c in t or "")


def bare(t):
    return re.sub(r"\|c[0-9a-fA-F]{8}|\|r", "", t or "")


def half(t):
    return cyr(t) and any(c.isascii() and c.isalpha() for c in bare(t))


def hold(s, down):
    s.M.key(down)
    s.M.wait(HELD if down else 0.1)
    s.pump(5)


def states(s, read):
    """What read() gives on, held, released, off and on again."""
    out = [val(read())]
    for down in (True, False):
        hold(s, down)
        s.M.wait(0.1)
        out.append(val(read()))
    for word in ("dj off", "dj on"):
        s.uadd(word)
        s.pump(20)
        s.M.wait(0.2)
        out.append(val(read()))
    return out


def ask(s, D, name):
    which, _, many = name.partition(" ")
    where = val(D.ask(lua_str(which), bool(many)))
    return lua_str(which), where


def flips(r):
    """Every part ours on, whole English held and off; the font ours but when off (r: states of (text, ours))."""
    if any(x is None or x[0] is None for x in r):
        return False
    on, held, rel, off, back = r
    parts = on[0].split("\1")
    return (all(cyr(p) and not half(p) for p in parts) and rel == on and back == on
            and not cyr(held[0]) and held[0] == off[0]
            and all(len(bare(p).strip()) > 1 for p in held[0].split("\1")))


def steps(s, D):
    """Yields (step, name, ok, detail) in order."""
    s.M.wait(4)
    s.pump(30)
    s.M.collect(200000)
    bad = []
    for name in QUESTIONS:
        which, where = ask(s, D, name)
        r = states(s, lambda: D.question(which))
        n = len((r[0] or ("",))[0].split("\1"))
        if not flips(r) or r[0][1] != n or r[1][1] != n or r[3][1] != 0:
            bad.append((name, where, r))
        D.closeAll()
    yield 1, "the questions: ours, held and off whole English, on again ours", not bad, bad[:1]

    which, where = ask(s, D, "FDJ_ROUTE_LOW many")
    en = val(D.oneEnglish(which))
    r = val(D.question(which))
    body = (r or ("",))[0].split("\1")[0]
    yield 2, "a list with one quest no source names: whole English", (
        bool(en) and en in body and not cyr(body)), (where, en, r)
    D.closeAll()

    box = D.box(D.twoLines() or lua_str("Zul'Farrak"))
    first = val(D.boxNow())
    r = states(s, D.boxNow)
    yield 3, "the box: ours, held and off English, on again ours, its own font off", (
        box and flips(r) and r[1][1] and not r[3][1]), r
    yield 4, "the box: our font in its first frame", bool(first) and first[1] is True, first

    D.note(lua_str("ROUTE_KILL_QIAGA"))
    s.M.wait(1.1)
    r = states(s, D.noteNow)
    room = [round(x[2] - x[3]) for x in r if x]        # the icon's place; the frame follows each language's line
    yield 5, "the note: ours, English, ours; the frame follows its line each time", (
        flips([x and x[:2] for x in r]) and r[1][1] and not r[3][1] and min(room[:3]) > 0
        and len(set(room[:3])) == 1), r

    arrow = D.arrow()
    s.pump(5)
    s.M.wait(0.1)
    both = [states(s, lambda f=f: D.skip(f)) for f in ("shareSkip", "skipNow")]
    yield 6, "the arrow's two skip buttons: ours, English, ours, and the word fits", (
        arrow and all(flips([x[:2] for x in r]) and r[1][1] and not r[3][1] and all(x[2] >= x[3] for x in r)
                      for r in both)), both

    bad = []
    for name, level in ROUTES:
        D.start(lua_str(name), level)
        s.pump(20)
        s.M.wait(0.5)
        shown, ours, halves = val(D.route())
        n, boxes = val(D.boxes())
        if not ours or halves or n:
            bad.append((name, shown, ours, halves[:300], n, boxes[:300]))
    yield 7, "a route's list in the tracker: ours, no half line, no boxes", not bad, bad[:2]

    for _ in range(20):
        s.uadd("dj off")
        s.uadd("dj on")
    s.pump(20)
    s.M.wait(0.2)
    r = val(D.skip())
    kept = [int(x) for x in s.lua.eval("function() return HARNESS.ns.UADD_DungeonJournal.Slots.Count() end")()]
    errs, eaten = s.new_errors(), s.swallowed()
    yield 8, "off and on 20 times: still ours, the memo bounded, no Lua errors", (
        cyr(r[0]) and max(kept[:2]) <= kept[2] and not errs and not eaten), (r, kept, errs[:2], eaten[:2])


def reach(step, cut=None):
    """(the step passed, the cut was made, the failing steps up to it)."""
    s, _, box = game(cut)
    bad, ok_step = [], False
    for n, name, ok, detail in steps(s, s.H.djroute):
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
    broke = 0
    for name, (f, old, new, step) in MUTANTS.items():
        ok, was, bad = reach(step, (f, old, new))
        broke += was and not ok
        check(f"mutant {name}: {f} cut, step {step} fails", was and not ok, f"cut={was}; failing: {bad[:3]}")
    return broke


def run(check, facts=None):
    """The steps in one game, as checks named "route <step> ..."."""
    s, _, _ = game()
    for n, name, ok, detail in steps(s, s.H.djroute):
        check(f"route {n} {name}", ok, "" if ok else detail)
    del s
    gc.collect()


def run_checks(prove=False):
    checks = []

    def check(name, ok, detail=""):
        checks.append(Check("dj route: " + name, bool(ok), str(detail)))

    if flow_dj.missing_addons():
        check("addons", True, "SKIP: missing " + ", ".join(flow_dj.missing_addons()))
        return checks, None
    run(check)
    broke = mutants(check) if prove else None
    return checks, broke


if __name__ == "__main__":
    cs, broke = run_checks("--prove" in sys.argv)
    for x in cs:
        tag = "SKIP  " if x.detail.startswith("SKIP") else ("PASS  " if x.ok else "FAIL  ")
        print(tag + x.name + (f"  [{x.detail[:900]}]" if x.detail and tag != "PASS  " else ""))
    print(f"{sum(x.ok for x in cs)}/{len(cs)} ok")
    if broke is not None:
        print(f"{broke}/{len(MUTANTS)} cuts break their step")
    sys.exit(0 if all(x.ok for x in cs) else 1)
