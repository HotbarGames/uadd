"""Questie's map coordinates on the World Map title: «Курсор: 58.9 X, 34.7 Y  |  Гравець: 32.2 X , 27.9 Y».

Questie writes "Cursor: .. X, .. Y  |  Player: .. X , .. Y" on the map's title every 0.5 s while its option "map
coordinates" is on (QuestieCoordinates.lua WriteCoords). UADD_Questie/Coords.lua post-hooks it.

  * qcoords: 1 on: the title and the mini title read our line, numbers exact, in a Cyrillic font.
  * qcoords: 2 precision: 0 and 2 decimals, the numbers exactly as Questie made them.
  * qcoords: 3 cheap: 50 writes of the same line read it anew at most once (lesson 12).
  * qcoords: 4 held: Questie's exact English, our font kept; let go: ours again.
  * qcoords: 5 odd: a filler in a slot, a long text, nan: the line stays exactly as written, its own font.
  * qcoords: 6 reset: the zone name (mini) and the map's title (WORLD_MAP) left alone, the title's own font back.
  * qcoords: 7 off: /uadd questie off gives the exact English and each title's own font; Questie's next write stays
    English.
  * qcoords: 8 SetTitle: a newer border (SetTitle, GetTitleText) reads our line too.
  * qcoords: 9 errors: the title's setter draws, then throws: after the limit the module is off, the exact English
    and the title's own font back, no error reaches Questie.
  * qcoords: 10 off at login: the English, its own font.
  Plus the half-translation check (halves_mods.questie), no Lua errors in any game, and the tracker's recipes
  (flow_questie_recipes.py, "qrecipes: N").

The mutant (flow_questie_coords.lua CUTS) takes the WriteCoords hook out and wants step 1 to fail; it runs with
every plain run.
"""
import os
import sys

import flow
import halves_mods
import loader
import session
from loader import Addon, lua_str, read_text

HERE = os.path.dirname(os.path.abspath(__file__))
LUA = os.path.join(HERE, "flow_questie_coords.lua")
ORDER = ["QuestieDB", "Questie", "UADD", "UALLF", "UADD_Questie"]
OFF = {"UADD": "UADD_DB = { modules = { questie = { enabled = false } } }"}
MUTANTS = [("hook", "qcoords: 1")]


def en(a, b, c, d):
    return f"Cursor: {a} X, {b} Y  |  Player: {c} X , {d} Y"


def uk(a, b, c, d):
    return lua_str(f"Курсор: {a} X, {b} Y  |  Гравець: {c} X , {d} Y")


ONE = ("58.9", "34.7", "32.2", "27.9")
ZERO = ("59", "35", "32", "28")
TWO = ("58.90", "34.70", "32.20", "27.90")

_cut = [None]


class _Client(loader.Client):
    def start(self):
        self.lua.execute(read_text(LUA))
        if _cut[0]:
            self.H.qcoords["cut"] = _cut[0]
            self.H.boxQuiet = True          # a mutant's English is its point, not a finding
        return super().start()


def _folder(n):
    return os.path.join(session.REPO, n) if n.startswith("UADD") else os.path.join(session.addons_dir(), n)


def _game(saved=None):
    was_addons, was_client = session._ADDONS, session.Client
    session._ADDONS = [Addon(n, _folder(n), session.FLAVOR) for n in ORDER]
    session.Client = _Client
    try:
        return flow.Flow().start(saved)
    finally:
        session._ADDONS, session.Client = was_addons, was_client


def _cyr(s):
    return any(ord(ch) in (0xD0, 0xD1) for ch in s)


def _errors(check, c, step, skip=""):
    errs = [e for e in c.errors() if not (skip and skip in e[1])]
    check(f"qcoords: {step}: no Lua errors", not errs, "; ".join(f"{w}: {m}" for w, m, _ in errs[:3]))


def _on(check, halves=True):
    c = _game()
    Q = c.H.qcoords
    first, shown = Q.setup("regions")
    check("qcoords: set up (regions)", first and shown and Q.moduleState() == "on",
          f"title first {first}, map shown {shown}, module {Q.moduleState()}")
    t, m, ot, om, _, _ = Q.write(1)
    check("qcoords: 1 on: title and mini read ours, in a Cyrillic font",
          t == uk(*ONE) and m == uk(*ONE) and ot and om, f"{t!r} / {m!r}; ours drawn {ot} {om}")
    if _cut[0]:
        return bool(Q.wasCut)
    t0 = Q.write(0)[0]
    t2 = Q.write(2)[0]
    check("qcoords: 2 precision: 0 and 2 decimals exact", t0 == uk(*ZERO) and t2 == uk(*TWO), f"{t0!r} / {t2!r}")
    looks = Q.ticks(50)
    t = Q.state()[0]
    check("qcoords: 3 cheap: 50 same writes read it anew at most once", looks <= 1 and t == uk(*TWO),
          f"read {looks} times; {t!r}")
    t, m, ot, _, _, _ = Q.hold(True)
    held = Q.write()
    check("qcoords: 4 held: Questie's exact English, our font kept",
          t == en(*TWO) and m == en(*TWO) and ot and held[0] == en(*TWO) and held[2],
          f"{t!r} / {m!r}, ours {ot}; next write {held[0]!r} ours {held[2]}")
    t = Q.hold(False)[0]
    check("qcoords: 4 held: let go, ours again", t == uk(*TWO), repr(t))
    odd = [en("wobbly gizmo", "34.70", "32.20", "27.90"), en("58.90", "34.70", "32.20", "zork42"),
           en(*TWO) + " extra", "Cursor: " + "9" * 10000, en("5.8.9", "1", "2", "3"), en("1e5", "1", "2", "3"),
           en("58.90", "34.70", "32.20", lua_str("27,9 Я"))]
    bad = []
    for s in odd:
        got, ours = Q.odd(s)
        if got != s or ours:
            bad.append(f"{s[:50]!r} -> {got[:50]!r}, ours font {ours}")
    nan = Q.nan()
    if _cyr(nan) or not nan.startswith("Cursor: "):
        bad.append(f"nan: {nan!r}")
    check("qcoords: 5 odd: stays exactly as written, its own font", not bad, "; ".join(bad[:3]))
    Q.write(1)
    zone, t, m, ot, om, bt, bm = Q.reset()
    mark = lua_str("Курсор")                         # the title's own text (UALL Forever may translate it)
    check("qcoords: 6 reset: zone name and WORLD_MAP left alone, the title's own font back",
          "Cursor" not in t and mark not in t and m == zone and (bt or _cyr(t)) and (bm or _cyr(m)),
          f"{t!r} (ours {ot}, own back {bt}); mini {m!r} want {zone!r} (own back {bm})")
    Q.write(1)
    c.slash("questie off")
    t, m, ot, om, bt, bm = Q.state()
    after = Q.write(1)
    check("qcoords: 7 off: exact English and each title's own font, next write English",
          t == en(*ONE) and m == en(*ONE) and bt and bm and not ot and not om and after[0] == en(*ONE) and after[4],
          f"{t!r} / {m!r}; own back {bt} {bm}; next {after[0]!r} own {after[4]}")
    _errors(check, c, "on")
    if halves:
        halves_mods.questie(check, c.H.ns.UADD_Questie.Coords)
    return False


def _title(check):
    c = _game()
    Q = c.H.qcoords
    Q.setup("title")
    t, m, ot, om, _, _ = Q.write(1)
    check("qcoords: 8 SetTitle: title and mini read ours, in a Cyrillic font",
          t == uk(*ONE) and m == uk(*ONE) and ot and om, f"{t!r} / {m!r}; ours drawn {ot} {om}")
    Q.throw = True
    for i in range(8):
        Q.pos = c.lua.table_from({"x": 0.322 + i * 0.001, "y": 0.279})
        Q.write(1)
        Q.wait(0.1)                                 # the core turns a module off on the next frame
    t, m, ot, om, bt, bm = Q.state()
    state = Q.moduleState()
    check("qcoords: 9 errors: the module off, exact English, the title's own font",
          state == "off" and not _cyr(t) and t.startswith("Cursor: ") and bt and not ot,
          f"module {state}; {t!r}, ours {ot}, own back {bt}")
    _errors(check, c, "SetTitle", skip="boom")


def _off(check):
    c = _game(OFF)
    Q = c.H.qcoords
    Q.setup("regions")
    t, m, ot, om, bt, bm = Q.write(1)
    check("qcoords: 10 off at login: English, its own font",
          Q.moduleState() == "off" and t == en(*ONE) and m == en(*ONE) and bt and bm and not ot,
          f"module {Q.moduleState()}; {t!r} / {m!r}; own back {bt} {bm}")
    _errors(check, c, "off at login")


def run_checks(cut=None):
    checks = []

    def check(name, ok, detail=""):
        checks.append(flow.Check(name, bool(ok), str(detail)))

    if not os.path.isdir(os.path.join(session.addons_dir(), "Questie")):
        halves_mods.questie(check, None)
        return checks, {}
    _cut[0] = cut
    try:
        if cut:
            check("qcoords: cut made", _on(check, halves=False))
            return checks, {}
        _on(check)
        _title(check)
        _off(check)
    finally:
        _cut[0] = None
    import flow_questie_recipes                     # the tracker's recipes, its own games and mutants
    checks.extend(flow_questie_recipes.run_checks())
    for name, step in MUTANTS:
        try:
            sub, _ = run_checks(name)
            cutdone = any(x.name == "qcoords: cut made" and x.ok for x in sub)
            failed = [x.name for x in sub if x.name.startswith(step) and not x.ok]
        except Exception as e:                      # the cut broke the flow: no proof
            cutdone, failed = False, [f"flow stopped: {e!r}"[:200]]
        check(f"qcoords: mutant {name}: {step[9:]} fails without the fix", cutdone and failed,
              f"cut {'made' if cutdone else 'NOT made'}; failed: {'; '.join(failed)[:200]}")
    return checks, {}


if __name__ == "__main__":
    cs, _ = run_checks()
    for x in cs:
        print(("ok    " if x.ok else "FAIL  ") + x.name + (f"  [{x.detail}]" if x.detail else ""))
    print(f"{sum(x.ok for x in cs)}/{len(cs)} passed")
    sys.exit(0 if all(x.ok for x in cs) else 1)
