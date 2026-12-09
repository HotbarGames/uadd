"""Step 25 (flow_rts_mod12.lua): its mutants, merged into flow_rts_mod.MUTANTS (through flow_rts_mod11.py), and its
input from the pin.

put_people(c): R.PEOPLE, the addon's English pieces of another player's tooltip (PeopleTip.lua: two heads, the colour's
end, the single time, the times word, a space, the run words, the list's comma), by the hash of each, read at run
time, never written down. Unreadable: R.PEOPLEwhy, the step is a SKIP.
"""
import os

from flow_rts_mod13 import MUTANTS as MUTANTS13, put_stats     # step 26: the Stats and Social screens' lines
from loader import lua_str

PEOPLE = {"grouped": "debda8e4", "raided": "f8bb3877", "close": "00597ab3", "once": "7c9bceaa", "times": "5af2a447",
          "sp": "0002b5c5", "dungeon": "2e6ba935", "raidrun": "d7e7d85a", "comma": "00597011"}

# name: (file, old text, new text, step)
MUTANTS = {
    # 2026-12-08, Road to Sixty 1.24.0: another player's tooltip (People.lua): its lines not read, the gate lets
    # none through, or a run word with the code's English plural letter not known
    "peopleread": ("People.lua", "        local uk = Read(s)\n        if uk ~= nil then return uk end\n", "", 25),
    "peoplegate": ("People.lua", "    if k and ns.RTS[k] ~= nil then return true end\n", "", 25),
    "peopleplural": ("People.lua", 'and sub(tail, -1) == "s" then', "and false then", 25),
}
MUTANTS.update(MUTANTS13)


def put_people(c):
    put_stats(c)                            # step 26's input
    R = c.H.rtsmod
    try:
        import hashtext as HT
        import lua_literals as LL
        import rts_source as RS
        lits = {HT.djb2(en): en for en, *_ in LL.literals(os.path.join(RS.addon_dir(), "PeopleTip.lua"))}
    except Exception as e:  # noqa: BLE001
        R.PEOPLEwhy = f"addon not readable ({type(e).__name__})"
        return
    got = {role: lits[h] for role, h in PEOPLE.items() if h in lits}
    if len(got) != len(PEOPLE):
        R.PEOPLEwhy = f"pieces gone or changed: {sorted(set(PEOPLE) - set(got))}"
        return
    R.PEOPLE = c.lua.table_from({k: lua_str(v) for k, v in got.items()})
