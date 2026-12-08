"""Steps 23 and 24 (flow_rts_mod11.lua): their mutants, merged into flow_rts_mod.MUTANTS, and their input from the pin.

put_ding(c): R.DING, the addon's English pieces of its level-up summary (LevelChat.lua) and its range bar's four mode
labels (Range.lua), by the hash of each, read at run time, never written down. Unreadable: R.DINGwhy, the steps are
a SKIP.
"""
import os

from flow_rts_mod12 import MUTANTS as MUTANTS12, put_people     # step 25: another player's tooltip
from loader import lua_str

DING = {"level": "c08d2fdd", "reached": "3ddb0d11", "in": "7c70689c", "link": "86ebf99e", "took": "f0142f83",
        "same": "4ca3a3e5", "comma": "00597011", "faster": "fce9884a", "slower": "1c018141", "than": "47b48811",
        "kill": "7c998911", "kills": "0fcaaba4", "quest": "103db657", "quests": "17f481aa", "death": "0f49a0cb",
        "deaths": "f87dba9e", "walked": "069aed5a", "dot": "7c71ec9e"}
RANGE = ("f06d95ad", "886303fc", "c08d3030", "0d04ae16")

# name: (file, old text, new text, step)
MUTANTS = {
    # 2026-12-05, Road to Sixty 1.23.1: its Social screen's bare durations and days, its range bar's mode menu
    "barehook": ("Screen.lua", "        if not uk and ns.Bare then uk = ns.Bare.Read(en) end\n", "", 23),
    "rangeall": ("Menu.lua", "set == RANGE and n == RANGEROWS", "set == RANGE", 23),
    # its level-up summary: the indented lines never read; 12-14 take the few form; any link text taken; any time
    "dingnext": ("Chat.lua", '    if sub(s, 1, 4) == "    " then return D and D.Next(s) or nil end', "", 24),
    "dingfew": ("Ding.lua", "(m100 < 12 or m100 > 14)", "true", 24),
    "dinglink": ("Ding.lua", 'if not n or Key(LINKAT .. "%d" .. sub(link, after)) ~= LINK then', "if not n then", 24),
    "dingwindow": ("Ding.lua", "Now() - st[2] > WINDOW or ", "", 24),
}
MUTANTS.update(MUTANTS12)


def put_ding(c):
    put_people(c)                           # step 25's input
    R = c.H.rtsmod
    try:
        import hashtext as HT
        import lua_literals as LL
        import rts_source as RS
        d = RS.addon_dir()
        chat = {HT.djb2(en): en for en, *_ in LL.literals(os.path.join(d, "LevelChat.lua"))}
        rng = {HT.djb2(en): en for en, *_ in LL.literals(os.path.join(d, "Range.lua"))}
    except Exception as e:  # noqa: BLE001
        R.DINGwhy = f"addon not readable ({type(e).__name__})"
        return
    got = {role: chat[h] for role, h in DING.items() if h in chat}
    modes = [rng[h] for h in RANGE if h in rng]
    if len(got) != len(DING) or len(modes) != len(RANGE):
        R.DINGwhy = f"pieces gone or changed: {sorted(set(DING) - set(got))}, {len(modes)} range modes"
        return
    R.DING = c.lua.table_from({k: lua_str(v) for k, v in got.items()})
    R.RANGES = c.lua.table_from([lua_str(m) for m in modes])
