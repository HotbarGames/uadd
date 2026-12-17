"""What a second of game-name lookups costs by ClassicUA's API and by the probe (docs/LESSONS11.md lesson 84,
lesson 103). Two light games (the pinned ClassicUA, its Camelot TOC; UALL Forever; UADD), the same names in each:

  api    ClassicUA_API on (as ClassicUA 7.2 sets it at PLAYER_LOGIN): zones by English, NPCs, items, spells and
         quests by id; nothing is kept, each call asks the API
  probe  an old ClassicUA with no API (flow_classicua.NO_API): the same calls, answered by the probe through
         flow_classicua.py's stand-in zone hook (ClassicUA's real glossary); its cache filled first (once a name
         is known, as in play)

A second: ROUNDS rounds of the NAMES' calls through UADD.UALL's routes, counted by load_bench.lua's sampler (UADD's
VM steps, the same on any PC). tools/test_load_bench_cua.py holds the budgets and the mutants.

  python3 tools/harness/load_bench_cua.py
"""
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)

import flow_classicua as F  # noqa: E402
import load_bench  # noqa: E402
import session  # noqa: E402
from loader import Addon, Client, lua_str, read_text, txt  # noqa: E402

ROUNDS = 40
# (route, English, id): the names of flow_cua_api_steps (every one answered by both ways)
NAMES = (("Zone", "Durotar", None), ("Zone", "Elwynn Forest", None), ("Zone", "Westfall", None),
         ("Npc", "Thrall", 4949), ("Item", "Linen Cloth", 2589), ("Spell", "Fireball", 133),
         ("Quest", "Kobold Camp Cleanup", 7))

SECOND = r'''
local names, rounds = ...
local U = UADD.UALL
local function Ask(r, en, id)
    if r == "Quest" then return U.Quest(id, en) end
    return U[r](en, id)
end
HARNESS.loadbench.cuaAsk = Ask
return function()
    for _ = 1, rounds do
        for i = 1, #names do local n = names[i] Ask(n[1], n[2], n[3]) end
    end
end
'''


def _cut(c, cuts):
    """UADD files served with `cuts` [(file, old, new)] made as they load; returns how many were made."""
    return load_bench._cut(c, [("UADD", f, old, new) for f, old, new in cuts])


class CuaBench:
    def __init__(self, cuts=()):
        self.results, self.answers, self.made = {}, {}, {}
        for way in ("api", "probe"):
            self._one(way, cuts)

    def _game(self, way, cuts):
        d = session.addons_dir()
        c = Client([Addon("ClassicUA", os.path.join(d, "ClassicUA"), "Camelot"),
                    Addon("UALLF", os.path.join(d, "UALLF"), session.FLAVOR),
                    Addon("UADD", os.path.join(session.REPO, "UADD"), session.FLAVOR)], None, "enUS")
        made = _cut(c, cuts)
        if way == "probe":
            c.lua.execute(F.NO_API)
        c.lua.execute(read_text(os.path.join(HERE, "load_bench.lua")))
        c.start()
        F.run_as(c, "ClassicUA", F.HOOK, False)
        F.wait(c, 2)
        self.made[way] = made()
        return c

    def _one(self, way, cuts):
        c = self._game(way, cuts)
        LB = c.H.loadbench
        LB.P = load_bench.P
        t = c.lua.table_from([c.lua.table_from([lua_str(r), lua_str(en), i]) for r, en, i in NAMES])
        second = c.lua.execute(SECOND, t, ROUNDS)
        got = {}
        for r, en, i in NAMES:                     # the answers (and the probe's cache filled, as in play)
            ua = LB.cuaAsk(lua_str(r), lua_str(en), i)
            ua = ua[0] if isinstance(ua, tuple) else ua
            got[f"{r} {en}"] = txt(ua) if ua is not None else None
        self.answers[way] = got
        api = c.lua.globals().UADD.UALL.cua.api
        samples, ours = LB.count(second)[:2]
        k = load_bench.P - 1
        self.results[way] = {"uadd": int(ours) * k, "all": int(samples) * k,
                             "api_on": bool(api.On()), "errors": len(F.uadd_errors(c))}   # ClassicUA's own: not ours
        return self.results[way]

    def table(self):
        out = [f"{'way':6} {'UADD steps':>11} {'all steps':>10}  calls {ROUNDS * len(NAMES)}"]
        for way, r in self.results.items():
            out.append(f"{way:6} {r['uadd']:>11} {r['all']:>10}  api on: {r['api_on']}")
        return "\n".join(out)


def main(argv):
    if F.missing():
        print("skipped: not installed: " + ", ".join(F.missing()))
        return 0
    b = CuaBench()
    print(b.table())
    for way, got in b.answers.items():
        print(f"{way}: {got}")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
