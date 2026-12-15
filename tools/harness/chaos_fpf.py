"""The chaos test's Flight Path Fitness module builder (chaos_mods.py imports it for its RECIPES). Kept out of
chaos_mods.py for the size budget.
"""


def _fpf():
    """Flight Path Fitness: the installed addon with every page open, the workout popup shown (a flight start), a
    dropdown list open and a few chat lines, so the module has changed texts."""
    import flow_fpf as F
    if not F.module_there() or not F.installed():
        return None
    c = F.shown()
    c.lua.execute("local S = FPFSupport S.open(FPFEquipmentDropdown) SlashCmdList.FLIGHTPATHFITNESS('workouts')")
    c.H.fpf.wait(0.3)
    return c
