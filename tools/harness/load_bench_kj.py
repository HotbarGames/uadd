"""The "keyjudge" scenario of tools/harness/load_bench.py (docs/LESSONS11.md lesson 84): the same key held 1.5 s and
let go with /uadd missed on (UADD/KeyJudge.lua looks before, held, after). "judge" counts the steps of the hooks that
start in KeyJudge.lua or KeyJudgePress.lua, "own" the lines of the three KeyJudge*.lua, "n" the modules loaded (the
judge budget grows per module). Budgets: tools/test_load_bench.py."""

JUDGE = ("UADD/KeyJudge.lua:", "UADD/KeyJudgePress.lua:")
OWN = ("UADD/KeyJudge.lua", "UADD/KeyJudgeLook.lua", "UADD/KeyJudgePress.lua")


def keyjudge(bench):
    r = bench.count("keyjudge", bench.LB.keyjudge)
    r["n"] = len(bench.mods)     # its judge budget grows per module (test_load_bench.PER_MODULE)
    r["judge"] = sum(n for k, n in r["hooks"] if k.startswith(JUDGE))
    r["own"] = sum(dict(r["files"]).get(f, 0) for f in OWN)
    kj = bench.c.lua.globals().UADD_DB.health
    kj = kj and kj.keyjudge
    bench.notes.append(f"keyjudge: hooks that start in KeyJudge.lua {r['judge']} steps, its own lines {r['own']}; "
                       "record: " + (f"presses {kj.presses}, texts looked at {kj.looked}, held {kj.held}, "
                                     f"back {kj.back}" if kj else "none"))
    return r
