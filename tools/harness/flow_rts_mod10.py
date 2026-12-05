"""Step 22 (flow_rts_mod10.lua): its mutants, merged into flow_rts_mod.MUTANTS, and its input from the pin.

put_names(c): R.NAMES, the addon's English templates the step fills (by the hash of each, read at run time, never
written down): a path's first and last trip and a scrub point (a level and the map's date, Map.lua), a path's
"<zone> to <zone>" line (Map.lua), a gear bar's worn line and its "when" (GearScreen.lua). Unreadable: R.NAMESwhy,
the step is a SKIP.
"""
import os

from flow_rts_mod11 import MUTANTS as MUTANTS11, put_ding
from loader import lua_str

NAMES = {"first": ("Map.lua", "83a6ef2d"), "last": ("Map.lua", "667eca79"), "leveldate": ("Map.lua", "16a2068b"),
         "route": ("Map.lua", "88b5f338"), "worn": ("GearScreen.lua", "e2fa1c2e"),
         "when": ("GearScreen.lua", "a0d33c66")}

# name: (file, old text, new text, step)
MUTANTS = {
    # 2026-12-03, /uadd missed: game names still English in its tooltips. A level and the map's date, a path's
    # "<zone> to <zone>": not read, or the gate lets them by; a route's wait not marked (a miss kept for good); an
    # item's answer with Latin left taken (the core's guard, lesson 68)
    "tipsleveldate": ("Tips.lua", "    uk = LevelDate(s)\n", "    uk = nil\n", 22),
    "tipsroute": ("Tips.lua", "    uk = Route(s)\n", "    uk = nil\n", 22),
    "gateleveldate": ("Tips.lua", "    if d and d <= MAXWHEN and find(s, DATE, d + 3) then return true end\n", "", 22),
    "gateroute": ("Tips.lua",
                  '    if #s <= MAXROUTE and find(s, " to ", 1, true) and find(s, PLACE) then return true end\n', "", 22),
    "routewait": ("JournalParts.lua", "    if wait then waited, waits = true, waits + 1 end\n", "", 22),
    "itemlatin": ("UADD:Names.lua",
                  'if find(uk, "%a") and find((gsub(uk, "[IVXL]+", "")), "%a") then return nil end', "", 22),
}
MUTANTS.update(MUTANTS11)                   # steps 23 and 24 (flow_rts_mod11.py)


def put_names(c):
    put_ding(c)                             # steps 23 and 24's input
    R = c.H.rtsmod
    try:
        import hashtext as HT
        import lua_literals as LL
        import rts_source as RS
        d = RS.addon_dir()
        got, by = {}, {}
        for role, (f, h) in NAMES.items():
            if f not in by:
                by[f] = {HT.djb2(en): en for en, *_ in LL.literals(os.path.join(d, f))}
            if h in by[f]:
                got[role] = by[f][h]
    except Exception as e:  # noqa: BLE001
        R.NAMESwhy = f"addon not readable ({type(e).__name__})"
        return
    if len(got) != len(NAMES):
        R.NAMESwhy = f"pieces gone or changed: {sorted(set(NAMES) - set(got))}"
        return
    R.NAMES = c.lua.table_from({k: lua_str(v) for k, v in got.items()})
