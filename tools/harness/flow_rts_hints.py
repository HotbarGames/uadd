"""Step 18's input (flow_rts_mod6.lua): the Friends panel's name box hints, read from the pin at run time by their
keys, never kept (Road to Sixty: no licence file)."""
import os

from loader import lua_str

HINTS = ("Code.7c248b4b", "Code.32046825")     # the Friends panel's name box: its two hints (full name, character)


def put_hints(c):
    """R.HINTS, the Friends box's two hints (FriendsPanel.lua literals, by key). Unreadable: R.HINTwhy."""
    R = c.H.rtsmod
    try:
        import hashtext as HT
        import lua_literals as LL
        import rts_source as RS
        by = {"Code." + HT.djb2(en): en for en, *_ in LL.literals(os.path.join(RS.addon_dir(), "FriendsPanel.lua"))}
        hints = [by.get(k) for k in HINTS]
    except Exception as e:  # noqa: BLE001
        R.HINTwhy = f"addon not readable ({type(e).__name__})"
        return
    if None in hints:
        R.HINTwhy = f"hints found: {[h is not None for h in hints]}"
        return
    R.HINTS = c.lua.table_from([lua_str(h) for h in hints])
