"""Part of flow_fxpb.py (game A): a settled text (Texts.lua: the tick walk skips it, lesson 84) is looked at
again when ForeverXP Bar sets a Latin font on it with no new text, and when the hold key's Sync left it hidden.

Mutants in flow_fxpb_glue.py (`--prove`): `fonthook` (the SetFont hook only after our own SetFont, so a label that
starts in a Cyrillic font has none) and `stalesettled` (Sync marks a hidden text stale but leaves it settled).
"""
from loader import txt

HELD = 0.4          # the hold key counts after 0.25 s
FRIZ = "Fonts\\FRIZQT__.TTF"
ARIALN = "Fonts\\ARIALN.TTF"
FONT_STEP = "settled: a Latin font set with no new text -> our font after a tick"
HELD_STEP = "settled: held, a hidden text its child frame shows -> English after a tick"


def checks(check, _eq, M, Cyr, S):
    """The options window and its tab are open (flow_fxpb.py). S: the seed."""
    # "lock" starts in ARIALN (Cyrillic): Fonts.Fix leaves it, so no record of its font is made.
    M.wait(3.2)   # the bar's roots are walked every 3 ticks
    check("settled: the ARIALN label is settled", M.settled("lock") and txt(M.font("lock")[0]) == ARIALN,
          f"{M.settled('lock')} {M.font('lock')}")
    M.setFont("lock", FRIZ, 12, "")
    M.wait(3.2)
    p, own = M.font("lock")[0], M.kept("lock")[0]   # its own record: the core's net alone (U.OwnFonts) is not enough
    check(FONT_STEP, Cyr(p) and own is True and txt(M.text("lock")) == S["Lock Bar"], f"{p} {own} {M.text('lock')!r}")
    M.setFont("lock", ARIALN, 12, "")   # its own Cyrillic font again: ours steps back, no record kept
    M.wait(3.2)
    check("settled: its own ARIALN again", txt(M.font("lock")[0]) == ARIALN and M.kept("lock")[0] is False,
          f"{M.font('lock')} {M.kept('lock')}")
    # The hold key while the tab is hidden: Sync marks its text stale; the tab (a child, not a root: no Flush)
    # shows while held, and the next tick's walk must put the English in.
    M.wait(1.2)
    check("settled: the tab's text is settled", M.settled("leveling"), M.settled("leveling"))
    M.tab(False)
    M.key(True)
    M.wait(HELD)
    M.tab(True)
    M.wait(1.2)
    _eq(check, HELD_STEP, M.text("leveling"), "Leveling info")
    M.key(False)
    M.wait(0.1)
    _eq(check, "settled: released, the tab's text Ukrainian again", M.text("leveling"), S["Leveling info"])
