"""Questie's tracked recipes in its tracker: the recipe's name and each reagent's name in Ukrainian, counts kept.

Questie 12.20 draws the recipes the player tracks under the quests (RecipeSection.lua): a title, the recipe's name,
and a line per reagent, "<item>: <have>/<need>". UALL Forever translates the block's header only.
UADD_Questie/Recipes.lua asks the names through the core routes (Spell, then Item; Item for a reagent).

  * qrecipes: 1 title: the real recipe's title reads UALL Forever's name for it, its colour kept, a Cyrillic font.
  * qrecipes: 2 reagents: each reagent line reads its item's name, the counts and colour exactly Questie's.
  * qrecipes: 3 unknown: a made-up recipe and a made-up reagent stay exactly as Questie wrote them; so do odd lines
    (made-up English next to a known name, odd counts, a long text) given to Recipes.Line.
  * qrecipes: 4 cheap: 10 more redraws ask the routes no more (each label keeps its last answer, lesson 12).
  * qrecipes: 5 held: the key shows Questie's exact English; let go: ours again.
  * qrecipes: 6 UALL first: a line UALL Forever's hook already made Ukrainian is left as it made it.
  * qrecipes: 7 off: /uadd questie off draws the exact English; the next draw stays English.
  * qrecipes: 8 font: with no UALL Forever (routes stubbed), ours is on in a Cyrillic font; off: Questie's own font.
  * qrecipes: 9 not now: a name whose route says "not now" is English, then ours a few seconds later.
  * qrecipes: 10 no font: when no Cyrillic font takes (UADD.CyrFix says no), each line keeps Questie's exact English,
    never Cyrillic in a Latin font; once one takes again, ours.
  Plus no Lua errors in either game.

Each mutant (flow_questie_recipes.lua CUTS) takes one fix out and wants its step to fail; all run with every plain
run.
"""
import os
import sys

import flow
import flow_questie_coords as qc
import session
from loader import lua_str, read_text

HERE = os.path.dirname(os.path.abspath(__file__))
LUA = os.path.join(HERE, "flow_questie_recipes.lua")
NO_UALLF = [n for n in qc.ORDER if n != "UALLF"]
UA = {
    "Brightcloth Robe": "Роба зі Світлотканини",
    "Bolt of Runecloth": "Сувій Рунічної Тканини",
    "Gold Bar": "Золотий Злиток",
    "Rune Thread": "Рунна Нитка",
}
# The English lines' names, in drawing order (the title of each recipe, then its reagents).
NAMES = ["Brightcloth Robe", "Bolt of Runecloth", "Gold Bar", "Rune Thread",
         "Zzyzx Harness Gizmo", "Zzyzx Harness Cog", "Rune Thread"]
MUTANTS = [("hook", "qrecipes: 1"), ("reagent", "qrecipes: 2"), ("count", "qrecipes: 3"), ("memo", "qrecipes: 4"), ("hold", "qrecipes: 5"),
           ("arg", "qrecipes: 6"), ("off", "qrecipes: 7"), ("fix", "qrecipes: 10"), ("later", "qrecipes: 9")]
STUB_GAME = {"fix", "later"}                     # cuts only the game without UALL Forever shows

_cut = [None]


class _Client(qc._Client):
    def start(self):
        self.lua.execute(read_text(LUA))
        if _cut[0]:
            self.H.qrecipes["cut"] = _cut[0]
            self.H.boxQuiet = True
        return super().start()


def _game(order):
    was_addons, was_client = session._ADDONS, session.Client
    session._ADDONS = [qc.Addon(n, qc._folder(n), session.FLAVOR) for n in order]
    session.Client = _Client
    try:
        return flow.Flow().start()
    finally:
        session._ADDONS, session.Client = was_addons, was_client


def _list(t):
    return [t[i] for i in range(1, len(t) + 1)] if t is not None else []


def _lines(r):
    texts, cyr = r
    return _list(texts), _list(cyr)


def _cyr(s):
    return any(ord(ch) in (0xD0, 0xD1) for ch in s)


def _errors(check, c, game):
    errs = c.errors()
    check(f"qrecipes: {game}: no Lua errors", not errs, "; ".join(f"{w}: {m}" for w, m, _ in errs[:3]))


def _ours(english, names=UA):
    """Questie's English lines with each known name swapped for its Ukrainian."""
    out = []
    for line, name in zip(english, NAMES):
        out.append(line.replace(name, lua_str(names[name]), 1) if name in names else line)
    return out


def _uallf(check):
    c = _game(qc.ORDER)
    R = c.H.qrecipes
    n = R.setup()
    on, cyr = _lines(R.draw(True))
    check("qrecipes: set up", n > 0 and len(on) == len(NAMES), f"{n} labels; {len(on)} recipe lines: {on!r}")
    check("qrecipes: 1 title: UALL Forever's name, colour kept, a Cyrillic font",
          on[:1] == [lua_str("|cFFFFFF00" + UA["Brightcloth Robe"] + "|r")] and cyr[:1] == [True], f"{on[:1]!r} {cyr[:1]}")
    if _cut[0] == "hook":
        return bool(R.wasCut)
    held = _lines(R.hold(True))[0]
    _lines(R.hold(False))
    want = _ours(held)
    check("qrecipes: 2 reagents: item names, counts and colour exact, a Cyrillic font",
          on[1:4] == want[1:4] and on[6:] == want[6:] and all(cyr[1:4]) and len(held) == len(NAMES),
          f"{on[1:4] + on[6:]!r} want {want[1:4] + want[6:]!r}; fonts {cyr}")
    bad, first = R.odd()
    check("qrecipes: 3 unknown: the made-up names and odd lines stay exactly Questie's",
          on[4:6] == held[4:6] and "Zzyzx Harness Gizmo" in held[4] and held[5].endswith("Zzyzx Harness Cog: 2/3")
          and bad == 0, f"{on[4:6]!r}; odd changed {bad}: {first}")
    asked = R.asked()
    again = _lines(R.redraw(10))[0]
    check("qrecipes: 4 cheap: 10 redraws ask the routes no more", R.asked() == asked and again == on,
          f"asked {asked} -> {R.asked()}; {again == on}")
    if _cut[0] in (None, "hold"):
        back = _lines(R.hold(True))[0]
        let = _lines(R.hold(False))[0]
        check("qrecipes: 5 held: Questie's exact English, let go: ours again",
              back == held and len(back) == len(NAMES) and back[0] == "|cFFFFFF00Brightcloth Robe|r"
              and back[1].endswith("Bolt of Runecloth: 0/5") and let == on, f"{back[:2]!r} / {let[:2]!r}")
    if _cut[0] in (None, "arg"):
        R.uall = True
        u = _lines(R.redraw(1))[0]
        R.uall = False
        check("qrecipes: 6 UALL first: its Ukrainian on a line is left as it made it",
              u[:1] == ["|cFFFFFF00" + R.uallWord + "|r"] and u[1:4] == on[1:4], repr(u[:2]))
        _lines(R.redraw(1))
    c.slash("questie off")
    R.wait(0.5)
    off = _lines(R.lines())[0]
    nxt = _lines(R.redraw(1))[0]
    check("qrecipes: 7 off: the exact English, the next draw too",
          off == held and nxt == held, f"{off[:2]!r} / {nxt[:2]!r}")
    _errors(check, c, "UALL Forever")
    return bool(R.wasCut)


def _stub(check):
    c = _game(NO_UALLF)
    R = c.H.qrecipes
    stub = c.lua.table_from({lua_str(k): lua_str(v) for k, v in UA.items()})
    R.setup(stub, c.lua.table_from({"Gold Bar": 1000}))
    on, cyr = _lines(R.draw(True))
    check("qrecipes: 8 font: ours in a Cyrillic font (no UALL Forever)",
          len(on) == len(NAMES) and on[0].endswith(lua_str(UA["Brightcloth Robe"]) + "|r") and cyr[0] and cyr[1]
          and not cyr[4], f"{on[:2]!r}; fonts {cyr}")
    gold = on[2] if len(on) > 2 else ""
    R.waits["Gold Bar"] = 0                         # the route has the name now
    later = _lines(R.wait(3.5))[0]
    check("qrecipes: 9 not now: English first, ours a few seconds later",
          gold.endswith("Gold Bar: 0/2") and len(later) > 2 and later[2].endswith(lua_str(UA["Gold Bar"]) + ": 0/2"),
          f"{gold!r} -> {later[2] if len(later) > 2 else None!r}")
    R.hold(True)                # the labels in English when no font takes: one shown in Ukrainian is given up (Hooks.lua)
    R.noFont(True)
    R.hold(False)
    nf, nfc = _lines(R.redraw(1))
    R.noFont(False)
    back = _lines(R.redraw(1))[0]
    boxes = [t for t, cf in zip(nf, nfc) if _cyr(t) and not cf]
    check("qrecipes: 10 no font: no Cyrillic font takes, the exact English stays; one takes again: ours",
          len(nf) == len(NAMES) and nf[0] == "|cFFFFFF00Brightcloth Robe|r" and nf[1].endswith("Bolt of Runecloth: 0/5")
          and not boxes and back[:1] == on[:1], f"{nf[:2]!r}; Cyrillic in a Latin font {boxes[:2]!r}; then {back[:1]!r}")
    c.slash("questie off")
    R.wait(0.5)
    off, cyr2 = _lines(R.lines())
    check("qrecipes: 8 font: off gives the English, no Cyrillic font of ours left",
          off and off[0] == "|cFFFFFF00Brightcloth Robe|r" and not any(cyr2), f"{off[:2]!r}; cyr {cyr2}")
    _errors(check, c, "no UALL Forever")
    return bool(R.wasCut)


def run_checks(cut=None):
    checks = []

    def check(name, ok, detail=""):
        checks.append(flow.Check(name, bool(ok), str(detail)))

    if not os.path.isdir(os.path.join(session.addons_dir(), "Questie")):
        return checks
    _cut[0] = cut
    try:
        if cut:
            made = _stub(check) if cut in STUB_GAME else _uallf(check)
            check("qrecipes: cut made", made)
            return checks
        _uallf(check)
        _stub(check)
    finally:
        _cut[0] = None
    for name, step in MUTANTS:
        try:
            sub = run_checks(name)
            cutdone = any(x.name == "qrecipes: cut made" and x.ok for x in sub)
            failed = [x.name for x in sub if x.name.startswith(step) and not x.ok]
        except Exception as e:                      # the cut broke the flow: no proof
            cutdone, failed = False, [f"flow stopped: {e!r}"[:200]]
        check(f"qrecipes: mutant {name}: {step[10:]} fails without the fix", cutdone and failed,
              f"cut {'made' if cutdone else 'NOT made'}; failed: {'; '.join(failed)[:200]}")
    import flow_questie_tips                        # the objective lines in tooltips ("qtips: N"); it imports this file
    return checks + flow_questie_tips.run_checks()


if __name__ == "__main__":
    cs = run_checks()
    for x in cs:
        print(("ok    " if x.ok else "FAIL  ") + x.name + (f"  [{x.detail}]" if x.detail else ""))
    print(f"{sum(x.ok for x in cs)}/{len(cs)} passed")
    sys.exit(0 if all(x.ok for x in cs) else 1)
