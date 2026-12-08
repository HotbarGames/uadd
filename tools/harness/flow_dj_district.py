"""The journal's quest arrow names a city district (journal 3.0.3), in its own game.

In a capital the arrow's route line names the district of the NPC it points at: the journal's own code
(Systems/MapMarkers.lua, Way.District) reads CITY_DISTRICT_NAMES[district][GetLanguage()], which has no ukUA.
UADD_DungeonJournal/Districts.lua answers ukUA from the names our sources gave (Names.lua, "zones"). The arrow is
the journal's, drawn by its own OnUpdate (flow_dj_district.lua); the NPC and district come from its data at run time.
  1 every district is asked (Names.lua's sources)
  2 on: the route line is our word, whole Cyrillic
  3 held: English, and the district's table answers no ukUA; released: ours
  4 off: English, none of our metatables left, pairs() never saw a ukUA key; on: ours
  5 an answer with a Latin letter: English
  6 an answer with a mark our file lacks (U+02BC): drawn without it, still Cyrillic
  7 no answer yet: English; the answer comes later: ours at the next redraw (no wait kept)
  8 the names lookup throws: English, the arrow still draws (no arrow error)
  9 no Lua errors
mutants(check) cuts each fix out of UADD_DungeonJournal in memory and wants its step to fail.
Alone: python3 tools/harness/flow_dj_district.py [--prove]. flow_dj_module.py runs it without --prove.
"""
import collections
import gc
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)

import flow_dj  # noqa: E402
import flow_dj_readback  # noqa: E402
import session  # noqa: E402
from loader import lua_str, read_text, txt  # noqa: E402

Check = collections.namedtuple("Check", "name ok detail")
MODULE = "UADD_DungeonJournal"
HELD = flow_dj_readback.HELD
MADE_UP = "Зорпівка"
MARK = "ʼ"

# name: (file, old text, new text, the step that must fail)
MUTANTS = {
    # the districts never asked: no word for them
    "sources": ("Content.lua", "    for _, en in ipairs(ns.Districts and ns.Districts.Names() or {}) do out[#out + 1] = en end",
                "    --", 1),
    # no metatable: the journal finds no ukUA and draws the English
    "install": ("Language.lua", "    ns.Districts.Install(fdj)", "    --", 2),
    # our ukUA answered while held too
    "active": ("Districts.lua", "    if k ~= ns.Lang.LOCALE or not ns.Lang.Active() then return nil end",
               "    if k ~= ns.Lang.LOCALE then return nil end", 3),
    # off: our metatables stay on the journal's tables
    "uninstall": ("Language.lua", "    ns.Districts.Uninstall(fdj)", "    --", 4),
    # a half answer (Latin in it) shown
    "whole": ("Districts.lua", 'if type(uk) ~= "string" or uk:find("%a") or not uk:find("[\\208\\209]") then',
              'if type(uk) ~= "string" then', 5),
    # a mark our file lacks drawn as it came
    "charfix": ("Districts.lua", "            if CF and CF.Need(uk) then", "            if false then", 6),
    # the first answer kept for good: a name that comes later is never used
    "memo": ("Districts.lua", "    if memoAt ~= N.version then", "    if memoAt == nil then", 7),
    # the lookup's error reaches the journal's redraw
    "pcall": ("Districts.lua", "    local ok, res = pcall(Word, english[t])", "    local ok, res = true, Word(english[t])", 8),
}


def route(s):
    return txt(s.H.djdist.route())


def cyrillic(t):
    return bool(t) and any("Ѐ" <= c <= "ӿ" for c in t) and not any("a" <= c.lower() <= "z" for c in t)


def hold(s, down):
    s.M.key(down)
    s.M.wait(HELD if down else 0.1)
    s.pump(5)


def redraw(s):
    s.M.wait(0.1)


def steps(s):
    """Yields (step, name, ok, detail) in order."""
    D = s.H.djdist
    s.M.wait(4)
    s.pump(30)
    started = D.start()
    s.pump(5)
    redraw(s)
    en, uk = txt(D.en), txt(D.uk)
    yield 1, "every district asked", started and D.unasked() == 0, (started, D.unasked())
    r = route(s)
    yield 2, "on: our word, whole Cyrillic", r == uk and cyrillic(r), (r, uk)
    hold(s, True)
    held, direct = route(s), D.tables()[2]
    hold(s, False)
    rel = route(s)
    yield 3, "held: English, no ukUA; released: ours", held == en and direct is None and rel == uk, (held, direct, rel)
    s.uadd("dj off")
    s.pump(10)
    redraw(s)
    off = route(s)
    ours, seen, _ = D.tables()
    s.uadd("dj on")
    s.pump(20)
    redraw(s)
    on = route(s)
    yield 4, "off: English, no metatable of ours; on: ours", (
        off == en and ours == 0 and seen == 0 and on == uk), (off, ours, seen, on)
    D.answer(lua_str("Zorp " + MADE_UP))
    redraw(s)
    mixed = route(s)
    yield 5, "a Latin letter in the answer: English", mixed == en, mixed
    D.answer(lua_str(MADE_UP + MARK + "я"))
    redraw(s)
    mark = route(s) or ""
    yield 6, "a mark our file lacks: drawn without it", MARK not in mark and cyrillic(mark) and mark.startswith(MADE_UP), mark
    D.answer(None)
    redraw(s)
    none = route(s)
    D.answer(lua_str(uk))
    redraw(s)
    late = route(s)
    yield 7, "no answer: English; it comes later: ours", none == en and late == uk, (none, late)
    errs = s.new_errors()
    D.breakNames(True)
    s.M.wait(0.05)
    broken, arrow_err = route(s), D.arrowError()
    D.breakNames(False)
    redraw(s)
    back = route(s)
    yield 8, "the lookup throws: English, the arrow draws", broken == en and arrow_err is None and back == uk, (
        broken, txt(arrow_err), back)
    yield 9, "no Lua errors", not errs, errs


def game(cut=None):
    s, _, box = flow_dj_readback.game(cut)
    s.lua.execute(read_text(os.path.join(HERE, "flow_dj_district.lua")))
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
    base, broke = {}, 0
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
        broke += was and not ok
        check(f"mutant {name}: {f} fix cut, step {step} fails", was and not ok, f"cut={was}; failing: {bad[:3]}")
    return broke


def run(check, facts=None):
    """The steps in one game, as checks named "district <step> ..."."""
    s, _ = game()
    for n, name, ok, detail in steps(s):
        check(f"district {n} {name}", ok, "" if ok else detail)
    del s
    gc.collect()


def run_checks(prove=False):
    checks = []

    def check(name, ok, detail=""):
        checks.append(Check("dj district: " + name, bool(ok), str(detail)))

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
        print(tag + x.name + (f"  [{x.detail[:400]}]" if x.detail and tag != "PASS  " else ""))
    print(f"{sum(x.ok for x in cs)}/{len(cs)} ok")
    if broke is not None:
        print(f"{broke}/{len(MUTANTS)} cuts break their step")
    sys.exit(0 if all(x.ok for x in cs) else 1)
