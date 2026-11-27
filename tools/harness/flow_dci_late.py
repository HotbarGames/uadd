"""Part of flow_dci.py (game A): the hold key keeps our font (2b), and steps 9 to 12 (fonts' size, five errors, status,
another addon's Ukrainian). Helpers are small copies so this file does not import flow_dci (no cycle)."""
from flow_pawn_game import diff as _diff, errors
from loader import txt


def diff(a, b):
    return str(_diff(a, b))


def snap(M):
    return {txt(k): txt(v) for k, v in M.snap().items()}


def held_fonts(check, M):
    """The hold key keeps our font (docs/LESSONS5.md, "Lesson 32 again, the hold key"): held, the English in our
    font and its record kept; released, ours; off, and off while held, its own font and no record."""
    snap(M)
    n = M.grab()
    M.key(True)
    h = M.look("held")
    M.key(False)
    r = M.look("ours")
    check("2b held: the English in our font, its record kept; released: ours", n > 5 and h[0] and r[0],
          (n, txt(h[1])[:300], txt(r[1])[:300]))
    M.uadd("dci off")
    o = M.look("own")
    M.uadd("dci on")
    snap(M)
    M.grab()
    M.key(True)
    M.uadd("dci off")
    oh = M.look("own")
    M.key(False)
    oh2 = M.look("own")
    M.uadd("dci on")
    snap(M)
    check("2b off, and off while held (then released): its own font, no record", o[0] and oh[0] and oh2[0],
          (txt(o[1])[:200], txt(oh[1])[:200], txt(oh2[1])[:200]))


def late_steps(check, c, M, E, A, SE):
    SA = {txt(k): v for k, v in M.sizes().items()}
    check("9 fixed-width buttons keep the addon's font size (lesson 5)", SA == SE and len(SA) >= 4, (SE, SA))
    errors(c, check, "game A before the errors")
    M.wait(4)                    # past the settle time after login: an error now counts
    M.fault(5)
    M.reopen()                   # the walk hooks the new text
    for _ in range(8):
        if M.boom <= 0:
            break
        M.poke()
    left = M.boom
    M.wait(0.3)                  # U.TurnOff runs the module's off one frame later
    said = "\n".join(c.chat()[-12:])
    F = snap(M)
    check("10 five errors: off, English back (lesson 19)", left == 0 and not M.on() and "вимкнено до кінця сесії" in said
          and F == E, (left, M.on(), said[-200:], diff(E, F)[:300]))
    M.uadd("dci on")
    N = {k: v for k, v in snap(M).items() if k[:2] != "Q:"}   # the popup's: core U.Popups runs under U.Safe (a gap)
    check("10 then on: ours (its windows)", M.on() and N == {k: v for k, v in A.items() if k[:2] != "Q:"},
          diff(A, N)[:300])
    st = txt(M.said("dci"))
    check("11 status", "увімкнено" in st, st[:300])
    snap(M)
    M.grab()
    ok, detail = M.foreign()
    check("12 another addon's Ukrainian over ours, off, then its English: its own font, no record (lesson 45)", ok,
          txt(detail))
