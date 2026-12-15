"""The chaos test's FitCraft module builder (chaos_mods.py imports it for its RECIPES). Split out of chaos_mods.py for the
size budget.
"""


def _fcr():
    """FitCraft: the stand-in with the made-up Ukrainian shown on every kind of surface (prompt, options on first open,
    a panel built on its tab, goal bar, tutorial after 4 s), a StaticPopup and tooltips asked, so the module has changed texts."""
    import flow_fcr as F
    if not F.module_there():
        return None
    c = F.shown()
    # GameTooltip cleared after its tip: the cases below fill it with other code's lines (as chaos_mods3's recipes do)
    c.lua.execute("local S = FitCraftStandIn StaticPopup_Show('FITCRAFT_DELETE_WORKOUT', 'Zumbo') S.Tip() "
                  "GameTooltip:ClearLines() GameTooltip:Hide() S.Row(3, 'plonks')")
    c.H.fcr.wait(0.3)
    return c
