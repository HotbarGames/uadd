"""Step 27 (flow_rts_mod14.lua): its mutants, merged into flow_rts_mod.MUTANTS (through flow_rts_mod13.py), and its
input from the pin.

put_died(c): R.DIED, the head of the addon's death title (Deaths.lua, "<head><cause>") by its hash, read at run time,
never written down. Unreadable: R.DIEDwhy, the step is a SKIP.
"""
import os

from loader import lua_str

DIED = "ae22efb5"

# name: (file, old text, new text, step)
MUTANTS = {
    # 2026-12-10, the owner's check: a death by the world ("<head>Lava") kept English, an item in its brackets (a
    # loot row's link) kept English, a game name alone in its map window's tooltip kept English
    "died": ("Journal.lua", "if cuts == 1 and Is(head, DIED) then", "if false then", 27),
    "bracket": ("Journal.lua", '    if find(x, "[", 1, true) then return P.Bracket(x) end\n', "", 27),
    "bracketlink": ("JournalParts.lua", '(post == "|h|r" and find(pre, "^|c%x%x%x%x%x%x%x%x|Hitem:[^|]*|h$"))',
                    '(post == "|h|r")', 27),
    "mapname": ("Chat.lua", "Maybe = function(s) return Kept(s) or MapName(U.Plain(s)) end",
                "Maybe = function(s) return Kept(s) end", 27),
    "mapfirst": ("Chat.lua", '(n < 2 and rawget(owner, "title") ~= s)', "false", 27),
    "mapowner": ("Chat.lua", "    return InMap(owner)\n", "    return true\n", 27),
}


def put_died(c):
    R = c.H.rtsmod
    try:
        import hashtext as HT
        import lua_literals as LL
        import rts_source as RS
        lits = {HT.djb2(en): en for en, *_ in LL.literals(os.path.join(RS.addon_dir(), "Deaths.lua"))}
    except Exception as e:  # noqa: BLE001
        R.DIEDwhy = f"addon not readable ({type(e).__name__})"
        return
    if DIED not in lits:
        R.DIEDwhy = "the death title's head is gone or changed"
        return
    R.DIED = lua_str(lits[DIED])
