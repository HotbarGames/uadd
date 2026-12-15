"""The chaos test's WoW Forever Fitness module builder (chaos_mods.py imports it for its RECIPES). Split out of
chaos_mods.py for the size budget.
"""


def _wff():
    """WoW Forever Fitness: the stand-in with the made-up Ukrainian shown (title, header, History row in its latin-only
    font), a late window, a StaticPopup and tooltips asked, so the module has changed texts."""
    import flow_wff as F
    if not F.module_there():
        return None
    c = F.shown()
    c.lua.execute("local S = WoWForeverFitnessStandIn S.Rows() S.Pop('3') S.Tip() "
                  "GameTooltip:ClearLines() GameTooltip:Hide() S.Say('Gizmo plonked')")
    c.H.wff.wait(0.3)
    return c
