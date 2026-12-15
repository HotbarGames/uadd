"""The chaos test's WoW Fitness module builder (chaos_mods.py imports it for its RECIPES). Its own file for the size
budget.
"""


def _wfit():
    """WoW Fitness: the stand-in with the made-up Ukrainian shown on every kind of surface (main window made on first
    open, a page built later, the quick panel, the alert's glued line), its popup, a menu and a print asked, so the
    module has changed texts. No tooltip left shown: the core keeps a shown tip's line ours at off until the tip is
    filled again (UADD/Lines.lua Settle), which the exact-English check here would count; flow_wfit.py step 6 has it."""
    import flow_wfit as F
    if not F.module_there():
        return None
    c = F.shown()
    c.lua.execute("local S = WoWFitnessStandIn S.Alert() S.Popup() S.Menu() S.Say(S.T.say) S.Help()")
    c.H.wfit.wait(0.3)
    return c
