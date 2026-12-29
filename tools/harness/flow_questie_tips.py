"""The objective lines Questie adds to tooltips ("3/4 <item>") in Ukrainian (run from flow_questie_recipes.py).

Questie draws them from the game's own English text (QuestLogCache), so UADD's names in QuestieDB no longer reach
them (the owner's shot, 2026-12-29). UADD_Questie/TooltipLines.lua changes the lines QuestieTooltips.GetTooltip
returns and the rows TooltipLayout.Render draws. The real Questie builds both here; the routes are stubs.

  * qtips: 1 unit: an item line, a kill line and a "<item>: N/M" line are ours, colour, count and drop rate exact.
  * qtips: 2 unknown: no answer, an answer with English left in it, a text with a colour code in it: exact English.
  * qtips: 3 pin: a map pin's row is ours too, its indent and colours exact.
  * qtips: 4 cached: Questie's own quest text is not changed.
  * qtips: 5 cheap: the same tooltip again asks the routes no more.
  * qtips: 6 held: a shown tooltip and a new one are Questie's exact English; let go: ours.
  * qtips: 7 combat: a grown count keeps its Ukrainian; an unknown answer is English, ours after combat; an item
    whose name is known by its id is ours at once.
  * qtips: 8 drop: Questie's built lines for hidden units are dropped at the key and at off.
  * qtips: 9 error: our part throws: the English lines, no error reaches Questie.
  * qtips: 10 off: a shown tooltip and a new one are the exact English ("on" waits for /reload).
  * qtips: 11 secret: a hidden line is never read.
  * qtips: 12 quest: the objective route gets the quest's id with each line (ClassicUA answers by it, lesson 116).
Each mutant (flow_questie_tips.lua CUTS) wants its step to fail; all run with every plain run.
"""
import os
import sys

import flow
import flow_questie_recipes as qr
import session
from loader import lua_str, read_text

HERE = os.path.dirname(os.path.abspath(__file__))
LUA = os.path.join(HERE, "flow_questie_tips.lua")
MEAT, MEAT2 = "Жорстке М'ясо Вовка", "Вовче М'ясо"
ANSWERS = {
    "3/4 Tough Wolf Meat": "3/4 " + MEAT,
    "2/8 Zzyzx Vermin slain": "Шкідника вбито: 2/8",
    "Zzyzx Gizmo: 1/5": "Штуковина: 1/5",
    "1/3 Zzyzx Half": "1/3 Половина Half",
    "0/2 Zzyzx": "0/2 Зизикс",                      # asked only if the coded text behind it were cut off
}
MUTANTS = [("unit", "1"), ("pin", "3"), ("id", "7"), ("memo", "5"), ("count", "7"), ("whole", "2"), ("wait", "7"),
           ("hold", "6"), ("held", "set"), ("off", "10"), ("guard", "9"), ("drop", "8"), ("tail", "2"),
           ("secret", "11"), ("quest", "12")]
_cut = [None]


class _Client(qr.qc._Client):
    def start(self):
        self.lua.execute(read_text(LUA))
        if _cut[0]:
            self.H.qtips["cut"] = _cut[0]
            self.H.boxQuiet = True
        return super().start()


def _game():
    was = qr._Client
    qr._Client = _Client
    try:
        return qr._game(qr.NO_UALLF)
    finally:
        qr._Client = was


def _l(t):
    return [t[i] for i in range(1, len(t) + 1)] if t is not None else []


def _has(lines, *parts):
    """One line with each part (Python text)."""
    return any(all(lua_str(p) in s for p in parts) for s in lines)


def _all(lines, texts):
    return all(_has(lines, t) for t in texts)


def _run(check):
    c = _game()
    M = c.H.qtips
    cut = M.setup(c.lua.table_from({lua_str(k): lua_str(v) for k, v in ANSWERS.items()}))
    M.watchDrop()
    english = _l(M.english())
    M.hold(True)
    plain = _l(M.unit())
    M.hold(False)
    check("qtips: set up", len(plain) == len(english) + 1 and _all(plain, english), repr(plain))
    on = _l(M.unit())
    want = list(plain)                              # Questie's lines with only our three texts swapped
    for en in list(ANSWERS)[:3]:
        want = [s.replace(lua_str(en), lua_str(ANSWERS[en])) for s in want]
    known = [i for i, s in enumerate(want) if s != plain[i]]
    check("qtips: 1 unit: item, kill and '<item>: N/M' lines ours, the rest of each line exact",
          len(known) == 3 and len(on) == len(want) and all(on[i] == want[i] for i in known)
          and any(s.startswith("   |cFF") and "  |cFF999999[42" in s and s.endswith("%]|r") for s in on), repr(on))
    check("qtips: 2 unknown: no whole answer, the exact English",
          [s for i, s in enumerate(on) if i not in known] == [s for i, s in enumerate(plain) if i not in known], repr(on))
    pin = _l(M.pin(1))
    check("qtips: 3 pin: a map pin's row is ours, its indent and colours exact",
          any(s.startswith("|T") and s.count("|cFF") == 2 and s.endswith(lua_str("3/4 " + MEAT)) for s in pin), repr(pin))
    check("qtips: 4 cached: Questie's quest text is not changed",
          [M.cachedText(i + 1) for i in range(len(english))] == english)
    asked = M.objAsked
    again = _l(M.unit())
    check("qtips: 5 cheap: the same tooltip asks the routes no more", M.objAsked == asked and again == on,
          f"{asked} -> {M.objAsked}")
    check("qtips: 12 quest: the objective route is asked with the quest's id", asked > 0 and M.noId == 0,
          f"{asked} asks, {M.noId} without it")
    n = M.dropped
    M.hold(True)
    shown, new = _l(M.shown()), _l(M.unit())
    dropped = M.dropped > n
    M.hold(False)
    fresh = _l(M.unit())
    M.hold(True)
    M.hold(False)
    let = _l(M.shown())
    check("qtips: 6 held: a shown tooltip and a new one exact English, let go: ours",
          shown == plain and new == plain and let == on and fresh == on, f"{shown!r} / {new!r} / {let!r}")
    M.combat(True)
    M.setText(2, "3/8 Zzyzx Vermin slain")
    M.setText(5, "0/1 Zzyzx Later")
    M.answers["0/1 Zzyzx Later"] = lua_str("0/1 Пізніше")
    fight = _l(M.unit())
    M.combat(False)
    after = _l(M.unit())
    M.publish(lua_str(MEAT2))
    M.combat(True)
    M.setText(1, "4/4 Tough Wolf Meat")
    byid = _l(M.unit())
    M.combat(False)
    M.publish(None)
    check("qtips: 7 combat: a grown count ours, a new line English then ours, a name known by its id at once",
          _has(fight, "Шкідника вбито: 3/8") and _has(fight, "0/1 Zzyzx Later") and _has(after, "0/1 Пізніше")
          and _has(byid, "4/4 " + MEAT2 + "  |cFF"), f"{fight!r} / {after!r} / {byid!r}")
    M.setText(1, "3/4 Tough Wolf Meat")
    M.setText(2, "2/8 Zzyzx Vermin slain")
    M.setText(5, "0/1 Zzyzx Unknown")
    if _cut[0] in (None, "guard"):
        M.throw = True
        M.setText(3, "Zzyzx Other: 1/5")
        ok = True
        try:
            thrown = _l(M.unit())
        except Exception as e:                      # it reached Questie's caller
            ok, thrown = False, [repr(e)[:200]]
        M.throw = False
        M.setText(3, "Zzyzx Gizmo: 1/5")
        check("qtips: 9 error: our part throws: English there, no error reaches Questie",
              ok and _has(thrown, "Zzyzx Other: 1/5"), repr(thrown))
        c.lua.execute("local E = HARNESS.errors for i = #E, 1, -1 do "
                      "if tostring(E[i]):find('flow: the route throws', 1, true) or (type(E[i]) == 'table' and "
                      "tostring(E[i][2] or E[i].msg):find('flow: the route throws', 1, true)) then table.remove(E, i) end end")
    M.unit()
    n = M.dropped
    c.slash("questie off")
    M.wait(0.5)
    check("qtips: 8 drop: the built lines for hidden units are dropped at the key and at off", dropped and M.dropped > n,
          f"key {dropped}; off {n} -> {M.dropped}")
    shown, new = _l(M.shown()), _l(M.unit())
    check("qtips: 10 off: a shown tooltip and a new one exact English",
          shown == plain and new == plain, f"{shown!r} / {new!r}")
    hidden, why = M.secret()
    check("qtips: 11 secret: a hidden line is never read", hidden, why)
    M.hide()
    errs = c.errors()
    check("qtips: no Lua errors", not errs, "; ".join(f"{w}: {m}" for w, m, _ in errs[:3]))
    return bool(cut)


def run_checks(cut=None):
    checks = []

    def check(name, ok, detail=""):
        checks.append(flow.Check(name, bool(ok), str(detail)))

    if not os.path.isdir(os.path.join(session.addons_dir(), "Questie")):
        return checks
    _cut[0] = cut
    try:
        made = _run(check)
    finally:
        _cut[0] = None
    if cut:
        check("qtips: cut made", made)
        return checks
    for name, step in MUTANTS:
        try:
            sub = run_checks(name)
            cutdone = any(x.name == "qtips: cut made" and x.ok for x in sub)
            failed = [x.name for x in sub if x.name.startswith(f"qtips: {step} ") and not x.ok]
        except Exception as e:                      # the cut broke the flow: no proof
            cutdone, failed = False, [f"flow stopped: {e!r}"[:200]]
        check(f"qtips: mutant {name}: step {step} fails without it", cutdone and failed,
              f"cut {'made' if cutdone else 'NOT made'}; failed: {'; '.join(failed)[:200]}")
    return checks


if __name__ == "__main__":
    if len(sys.argv) > 1:                           # one plain game, no mutants: quick
        MUTANTS = []
    cs = run_checks()
    for x in cs:
        print(("ok    " if x.ok else "FAIL  ") + x.name + (f"  [{x.detail}]" if x.detail and not x.ok else ""))
    print(f"{sum(x.ok for x in cs)}/{len(cs)} passed")
    sys.exit(0 if all(x.ok for x in cs) else 1)
