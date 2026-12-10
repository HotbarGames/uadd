"""Another addon's wrap over our menu generators (docs/LESSONS11.md, lesson 85): the Mounts filter menu (Copies.lua)
and the Falling dropdown (Falling.lua). A wrap over ours, then off and on x3, the menu built each time: no stack
overflow, English off, ours on through its wrap, its wrap still the field; a stale wrap of ours put under ours: it
runs at most twice per pass, no error. Called from flow_litemount.py (game A and its mutants); Lua helpers:
flow_litemount_chain.lua. Mutants: "chain" takes the "ours is in its chain" test out, "loop" the re-entry guard.
"""
import os

import flow_litemount_steps as S
from loader import lua_str, read_text

HERE = os.path.dirname(os.path.abspath(__file__))
LUA = os.path.join(HERE, "flow_litemount_chain.lua")

STEPS = {
    "chain-filter": "3 Mounts filter menu under another addon's wrap of ours, off and on x3: no loop, English off, ours "
                    "on, its wrap stays; a stale wrap of ours under ours: no stack overflow (lesson 85)",
    "chain-falling": "3 Falling dropdown under another addon's wrap of ours, off and on x3: no loop, English off, ours "
                     "on, its wrap stays; a stale wrap of ours under ours: no stack overflow (lesson 85)",
}
S.STEPS.update(STEPS)


def load(c):
    c.lua.execute(read_text(LUA))


def chain(check, M, which):
    rows = [(S.tx(r[1]), bool(r[2]), S.tx(r[3])) for r in M.chain(lua_str(which)).values()]
    ok = len(rows) == 6 and all(r[1] for r in rows)
    check(STEPS["chain-" + which], ok, "; ".join(f"{n}: {d}" for n, k, d in rows if not k)[:500] or len(rows))
    return ok


def steps(check, M):
    chain(check, M, "filter")
    chain(check, M, "falling")


MUTANTS = {
    "filter-chain": ("chain-filter", {}, lambda q, c, M: chain(q, M, "filter")),
    "filter-loop": ("chain-filter", {}, lambda q, c, M: chain(q, M, "filter")),
    "falling-chain": ("chain-falling", {}, lambda q, c, M: chain(q, M, "falling")),
    "falling-loop": ("chain-falling", {}, lambda q, c, M: chain(q, M, "falling")),
}
