"""The "tipclear" scenario of tools/harness/load_bench.py (docs/LESSONS11.md lesson 84): the same bag tooltip filled
5 times, one frame pumped after each. The guard (UADD/Guard.lua) looks at the lines of 4 tooltips one frame after a
clear; "guard" counts the steps of the hooks that start in Guard.lua. Budgets: tools/test_load_bench.py."""

TIPCLEAR = """local LB, H = ...
return function(n)
    for _ = 1, n do
        LB.tooltip(1)
        H.pump(1, function() return false end, 1 / 60)
    end
end"""


def tipclear(bench):
    c, LB = bench.c, bench.LB
    r = bench.count("tipclear", c.lua.execute(TIPCLEAR, LB, c.H), 5)
    r["guard"] = sum(n for k, n in r["hooks"] if k.startswith("UADD/Guard.lua:"))
    bench.notes.append(f"tipclear: the guard's passes over the tooltips' lines {r['guard']} steps for 5 clears")
    LB.tooltip(0)
    g = c.lua.globals()
    g.GameTooltip.Hide(g.GameTooltip)
    return r
