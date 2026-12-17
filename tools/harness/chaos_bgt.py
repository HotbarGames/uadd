"""The chaos test's Baganator module builder (chaos_mods.py imports it for its RECIPES), as chaos_fcr.py does."""


def _bgt():
    """Baganator: the stand-in with the made-up Ukrainian shown on every kind of surface (the bag window with its glued
    headers, the bank made late, the options window with its lock compare and its lazily built Layout tab, a toolbar tooltip
    from an XML-fed global, a print), so the module has changed texts for the chaos cases to break."""
    import flow_bgt as F
    if not F.module_there():
        return None
    c = F.shown()
    c.lua.execute("local S = BaganatorStandIn S.Options() S.OptionsTab(2) S.Toolbar() S.Hover() "
                  "GameTooltip:ClearLines() GameTooltip:Hide() S.Say(S.T.say)")
    c.H.bgt.wait(0.3)
    return c
