"""The "English back" steps of flow_whatstraining.py (game A): no Cyrillic font, the hold key, "/uadd whatstraining
off" and "on", off while held. F is the flow_whatstraining module."""
from loader import lua_str, txt


def back(F, check, M, p, english, on, good):
    _diff, _snap = F._diff, F._snap
    M.nofont(True)
    n, names = _diff(_snap(M), english)
    left, _, _ = M.ownTip(lua_str(p["own"]))
    check("no Cyrillic font: no Ukrainian anywhere, What's Training?'s English",
          n == 0 and M.anyCyr() == 0 and M.fontCount() == 0 and txt(left or "") == p["own"],
          (n, names, M.anyCyr(), txt(left or "")))
    M.nofont(False)
    n, names = _diff(_snap(M), on)
    check("Cyrillic font again: our words again", n == 0 and M.fontCount() == good, (n, names))
    M.key(True)
    n, names = _diff(_snap(M), english)
    left, _, _ = M.ownTip(lua_str(p["own"]))
    fonts = tuple(M.fonts())            # held: no Cyrillic, no boxes, the `good` English texts in our font
    check("hold key down: What's Training?'s English in our font (records kept, no boxes), tooltip lines English",
          n == 0 and M.fontCount() == 0 and fonts == (0, 0, good) and M.kept() == good
          and txt(left or "") == p["own"], (n, names, fonts, M.kept()))
    M.key(False)
    n, names = _diff(_snap(M), on)
    check("hold key up: our words and font again", n == 0 and M.fontCount() == good, (n, names))
    M.uadd("whatstraining off")
    n, names = _diff(_snap(M), english)
    got = txt(M.print(lua_str(p["chat"])))
    check("/uadd whatstraining off: What's Training?'s English and fonts, no record left, chat English",
          n == 0 and M.fontCount() == 0 and M.fonts()[2] == 0 and M.kept() == 0 and got == p["chat"],
          (n, names, got, M.kept()))
    M.uadd("whatstraining on")
    n, names = _diff(_snap(M), on)
    check("/uadd whatstraining on: our words and fonts again", n == 0 and M.fontCount() == good,
          (n, names, M.fontCount()))
    off_held(F, check, M, english, on, good)


def off_held(F, check, M, english, on, good):
    """Off while the key is held (the owner, 2026-11-27): its own fonts back, no record left; key up: still
    English in its own fonts; on: ours again."""
    _diff, _snap = F._diff, F._snap
    M.key(True)
    M.uadd("whatstraining off")
    n, names = _diff(_snap(M), english)
    check("/uadd whatstraining off while held: What's Training?'s English in its own fonts, no record left",
          n == 0 and tuple(M.fonts()) == (0, 0, 0) and M.kept() == 0, (n, names, tuple(M.fonts()), M.kept()))
    M.key(False)
    n, names = _diff(_snap(M), english)
    check("off while held, key up: still its English in its own fonts",
          n == 0 and tuple(M.fonts()) == (0, 0, 0) and M.kept() == 0, (n, names, tuple(M.fonts())))
    M.uadd("whatstraining on")
    n, names = _diff(_snap(M), on)
    check("off while held, then on: our words and fonts again", n == 0 and M.fontCount() == good, (n, names))
