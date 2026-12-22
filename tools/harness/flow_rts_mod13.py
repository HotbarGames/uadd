"""Step 26 (flow_rts_mod13.lua): its mutants, merged into flow_rts_mod.MUTANTS (through flow_rts_mod12.py), and its
input from the pin.

put_stats(c): R.STATS, the addon's English pieces of its Stats and Social screens' glued lines (StatsScreen.lua,
SocialScreen.lua) by the hash of each, read at run time, never written down. Unreadable: R.STATSwhy, the step is a
SKIP.
"""
import os

from flow_rts_mod14 import MUTANTS as MUTANTS14, put_died     # step 27: the owner's check of 2026-12-10
from loader import lua_str

STATS = {"xpKills": "b27280e0", "xpQuests": "a46858be", "walked": "d9e829dd", "flown": "0f71e46b", "yd": "0b874b02",
         "onePer": "c7e4ece5", "levelZone": "f8f4014a", "killedYou": "b9a6fb2f", "worn": "d702e5a7",
         "wrist": "0e65a51e", "gathered": "d1220869", "deaths": "f87dba9e", "runs": "7c9d930d", "times": "106d8b87",
         "levelLow": "a0d33c66", "soFar": "1c0c3000"}
SOCIAL = {"twoDays": "88b5f338", "lately": "49f2a9cf", "dot": "5534993e", "kill": "7c998911", "xp": "0b874aed",
          "reached": "3b25ccc9", "youReached": "bbb458d2", "seenAgain": "2527104a", "killedBy": "43e60455",
          "grouped": "881f8114", "firstMet": "26a4c2a6", "moment": "0e3772d5", "quest": "103db657",
          "death": "0f49a0cb", "cellPlayers": "fcee81f7", "cellRuns": "82d45a90"}

# name: (file, old text, new text, step)
MUTANTS = {
    # 2026-12-09, Road to Sixty 1.24.0 (the owner's check): the Stats and Social screens' glued lines not read, a count
    # taking one plural form, a zone line kept with no route, a summary cell's plural not by its number, a bare zone
    "statsread": ("Screen.lua", "            uk, waited = ns.Stats.Read(en)\n", "", 26),
    "statsplural": ("Stats.lua", 'return U.Plural(n .. " " .. forms, true)', 'return n .. " " .. forms:match("{[^|]*|[^|]*|([^}]*)}")', 26),
    # (guards in ASCII: the harness reads Lua files as latin-1 bytes)
    "statszone": ("Stats.lua", "== LEVEL_ZONE then\n        local z = Zone(right)\n",
                  "== LEVEL_ZONE then\n        local z = Zone(right) or right\n", 26),
    "statscell": ("Screen.lua", "        if cell then return cell, false end\n", "", 26),
    "statsname": ("Screen.lua", "            if not uk and not waited then uk, waited = ns.Stats.Name(en, fs) end\n", "", 26),
    # 2026-12-21, the owner's /uadd audit: a gear bar's item name kept English; a kept screen's late texts never walked
    "gearbar": ("StatsCells.lua", 'rawget(g, "text") == fs then kinds = BAR end', 'rawget(g, "text") == fs then end', 26),
    "viewshow": ("Views.lua", 'if type(c) == "table" and not viewHooked[c]', 'if false and type(c) == "table" and not viewHooked[c]', 26),
    # review of 4518795: a shown screen's redraw makes more lines on its known body; no walk saw them
    "viewlines": ("Views.lua", "    textLater[view] = true\n    ViewShown(view)\n", "    textLater[view] = true\n", 26),
}
MUTANTS.update(MUTANTS14)


def put_stats(c):
    put_died(c)                             # step 27's input
    R = c.H.rtsmod
    try:
        import hashtext as HT
        import lua_literals as LL
        import rts_source as RS
        d = RS.addon_dir()
        stats = {HT.djb2(en): en for en, *_ in LL.literals(os.path.join(d, "StatsScreen.lua"))}
        social = {HT.djb2(en): en for en, *_ in LL.literals(os.path.join(d, "SocialScreen.lua"))}
    except Exception as e:  # noqa: BLE001
        R.STATSwhy = f"addon not readable ({type(e).__name__})"
        return
    got = {role: stats[h] for role, h in STATS.items() if h in stats}
    got.update({role: social[h] for role, h in SOCIAL.items() if h in social})
    if len(got) != len(STATS) + len(SOCIAL):
        R.STATSwhy = f"pieces gone or changed: {sorted((set(STATS) | set(SOCIAL)) - set(got))}"
        return
    R.STATS = c.lua.table_from({k: lua_str(v) for k, v in got.items()})
