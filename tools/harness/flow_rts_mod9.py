"""Step 21 (flow_rts_mod9.lua): its mutants, merged into flow_rts_mod.MUTANTS, and its input from the pin.

put_popup(c): R.POP, the addon's English pieces the step glues (by the hash of each, read at run time, never written
down): the level head of a marker's title (Map.lua), the screenshot line (LevelShot.lua), "inside" (Map.lua) and one
word of its (GearCard.lua) for the portrait's name. Unreadable: R.POPwhy, the step is a SKIP.
"""
import os

from loader import lua_str

POP = {"reached": ("Map.lua", "fc3d3329"), "shot": ("LevelShot.lua", "f0e37e96"),
       "inside": ("Map.lua", "000eb1e1"), "gear": ("GearCard.lua", "7c85b904")}

# name: (file, old text, new text, step)
MUTANTS = {
    # 2026-12-03: the map markers' popups all English. The hover card is found but never walked: its title and note
    # stay English; the gate lets no text of several lines in: the tooltip's detail stays English
    "popupwalk": ("Screen.lua", "    W.Walk(card)\n", "", 21),
    "tipnl": ("Gate.lua", '    return find(s, "\\n", 1, true) ~= nil and MaybeLines(s)', "    return false", 21),
    # 2026-12-03 review: the first frame of the card's shape taken (another addon's, made before it); one without
    # the portrait's name taken; a throw in the search shuts the watch for good; a wait noted as a miss and kept
    "cardfirst": ("Screen.lua", "    for i = #list, 1, -1 do", "    for i = 1, #list do", 21),
    "cardname": ("Screen.lua", "    return model and named\n", "    return model\n", 21),
    "cardlook": ("Screen.lua", "    looking = false                              -- first:", "    -- first:", 21),
    "missedwait": ("Screen.lua", "if not uk and ns.Words.Waited() then return nil, false end", "", 21),
}


def put_popup(c):
    R = c.H.rtsmod
    try:
        import hashtext as HT
        import lua_literals as LL
        import rts_source as RS
        d = RS.addon_dir()
        got = {}
        for role, (f, h) in POP.items():
            for en, *_ in LL.literals(os.path.join(d, f)):
                if HT.djb2(en) == h:
                    got[role] = en
                    break
    except Exception as e:  # noqa: BLE001
        R.POPwhy = f"addon not readable ({type(e).__name__})"
        return
    if len(got) != len(POP):
        R.POPwhy = f"pieces gone or changed: {sorted(set(POP) - set(got))}"
        return
    R.POP = c.lua.table_from({k: lua_str(v) for k, v in got.items()})
