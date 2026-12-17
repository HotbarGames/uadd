"""The chaos test's Syndicator module builder (chaos_mods.py imports it for its RECIPES), as chaos_bgt.py does."""


def _syn():
    """Syndicator: the stand-in with the made-up Ukrainian shown on every kind of surface (the options page, an item
    tooltip from the post-call, a hover tip, the currency tip, the builder window made late and its menu, /syns and a
    prefixed print), so the module has changed texts for the chaos cases to break (lesson 21)."""
    import flow_syn as F
    if not F.module_there():
        return None
    c = F.shown()
    c.lua.execute("local S = SyndicatorStandIn S.Hover() GameTooltip:ClearLines() S.CurrencyTip() GameTooltip:ClearLines() GameTooltip:Hide() "
                  "S.Search('Wibble') S.NoResults() S.Say(S.T.say)")
    c.H.syn.wait(0.3)
    return c
