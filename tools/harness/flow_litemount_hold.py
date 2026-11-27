"""The hold key on LiteMount (owner, 2026-11-27; docs/LESSONS5.md "the hold key keeps our font" and "our object
under its own file"): every text English while held, ours on release; held, the English stays in our font with
its record; off, also while held, gives each label its own font and leaves no record; a font LiteMount sets while
held stays its own; the two give-backs forced while held (no font took; the module off); the SetFont hook's own
error kept from the game (lesson 19). Called from
flow_litemount.py (game A and its mutants); Lua helpers: flow_litemount_hold.lua.
"""
import os

import flow_litemount_steps as S
from loader import read_text

HERE = os.path.dirname(os.path.abspath(__file__))
LUA = os.path.join(HERE, "flow_litemount_hold.lua")

STEPS = {
    "hold": "4 hold key: every text English while held, ours again on release",
    "hfonts": "4 hold key keeps our font (owner, 2026-11-27): held the English in ours, no boxes, records kept; "
              "released ours; off while held and off: its own font, no record left; a font LiteMount sets while held "
              "stays its own",
    "forced": "4 held, a give-back is forced: no font took (its English, then its own font) and one with the module "
              "off, each with no record left",
    "onfont": "4 the hook on LiteMount's SetFont throws inside: not into the game's error handler, reported and "
              "counted (lesson 19); the next SetFont gets ours again",
}
S.STEPS.update(STEPS)


def load(c):
    c.lua.execute(read_text(LUA))


def hold(check, M):
    before = S.cmp(M, "uk")
    S.press(M, True)
    held, left, shown = S.cmp(M, "en"), M.left(), M.shown()
    S.press(M, False)
    after = S.cmp(M, "uk")
    ok = shown is True and before[0] and held[0] and left == 0 and after[0]
    check(STEPS["hold"], ok, f"before {before[1]} {before[2][:120]}; held {held[1]} {held[2][:200]} (L left {left}); "
                             f"after {after[1]} {after[2][:120]}")
    return ok


def hold_fonts(check, M):
    """The labels in our font now (M.fontSnap), as "labels records ours cyr own live" (M.fontsNow) at each turn."""
    n = int(M.fontSnap())

    def now(): return [int(x) for x in S.tx(M.fontsNow()).split()]  # noqa: E704
    got = {"on": now()}
    rec, live = got["on"][1], got["on"][5]
    S.press(M, True)
    got["held"], boxes = now(), S.tx(M.shotBoxes())
    S.press(M, False)
    got["released"] = now()
    S.press(M, True)
    moved = bool(M.fontMove())                     # LiteMount sets its font on one label while held
    S.uadd(M, "litemount off")
    got["off held"], kept = now(), bool(M.fontMoved())
    S.press(M, False)
    got["off released"] = now()
    S.uadd(M, "litemount on")
    got["on again"] = now()
    S.uadd(M, "litemount off")
    got["off"] = now()
    S.uadd(M, "litemount on")
    # off: no record left at all (a line whose own file is back is not ours: core U.FontOursOn; docs/LESSONS5.md)
    ours, own = [n, rec, n, n, 0, live], [n, 0, 0, 0, n, 0]
    ok = n > 0 and live >= n and got["on"] == ours and got["held"] == [n, rec, n, 0, 0, live] and not boxes
    ok = ok and got["released"] == ours and moved and kept
    ok = ok and all(got[k] == own for k in ("off held", "off released", "off"))
    ok = ok and got["on again"][2:4] == [n, n]
    check(STEPS["hfonts"], ok, {**got, "boxes held": boxes[:200], "moved": moved, "kept": kept})
    return ok


def forced(check, M):
    none, off = S.tx(M.forcedNone()) or "", S.tx(M.forcedOff()) or ""
    ok = not none and not off
    check(STEPS["forced"], ok, f"no font took: {none or 'ok'}; module off: {off or 'ok'}")
    return ok


def onfont(check, M):
    bad = S.tx(M.onFontThrows()) or ""
    check(STEPS["onfont"], not bad, bad or "ok")
    return not bad


def steps(check, M):
    hold(check, M)
    hold_fonts(check, M)
    forced(check, M)
    onfont(check, M)


def _reach(f): return lambda q, c, M: f(q, M)  # noqa: E704


# cut -> (the step it must break, how to build its game, how to reach it). The hold cut is in flow_litemount.lua.
MUTANTS = {
    "hold": ("hold", {}, _reach(hold)),
    "holdback": ("hfonts", {}, _reach(hold_fonts)),
    "heldfont": ("hfonts", {}, _reach(hold_fonts)),
    "oldcore": ("hfonts", {}, _reach(hold_fonts)),
    "heldnone": ("forced", {}, _reach(forced)),
    "heldoff": ("forced", {}, _reach(forced)),
    "rawfont": ("onfont", {}, _reach(onfont)),
}
