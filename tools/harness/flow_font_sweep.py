"""Flow: another addon puts a Latin font on every font object, ours too (docs/LESSONS18.md lesson 114). The core alone.

An addon's font setting loops over GetFonts() and calls SetFont on each object. A text follows its object live
(wow_fontlive.lua), so all our Ukrainian turned into boxes, in every module. The sweep here is our own small code
(flow_font_sweep.lua), with a stand-in module: labels on a game's, an addon's Latin and an addon's Cyrillic object, a
short and a long text, a tooltip line, a file set by hand, CharFix's object, a button in each state.

  1. The font changed with our texts on screen: no box at once, before one frame passed; a text on the addon's own
     Cyrillic object within a frame. Our size and flags stay.
  2. Off after it: each text and button its own object, with the file that object has now.
  3. The setting on at login: the sweep before our first text, and again over it.
  4. A change no hook sees: read back when a kept copy is used again, and by the look once a second.
  5. The addon sets it again and again: one put-back per call, no nesting, few redraws, and an end.
  6. The addon guards its font the same way and wins: our texts go English, never boxes; an end too.
  7. A module's own named object. 8. In a fight.
  9. hooksecurefunc does nothing on a font object: labels, long texts, tooltip lines, a game menu's row and each state
     of a button are ours again within about a second, in a fight too.
 10. The redraw's gap is short again after a calm minute. 11. An object lost to the addon's guard: tried again later.
 12. Nobody sets a font: one read an object a second, no sets. 13. The sweep over a real module's windows (GTFO's).
  * Mutants (--prove): each step fails with its part of the fix cut out of the core.

Run alone: python3 tools/harness/flow_font_sweep.py [--prove]
"""
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)

import boxes  # noqa: E402
import flow_gtfo  # noqa: E402
import session  # noqa: E402
from flow import Check  # noqa: E402
from flow_button import _step  # noqa: E402
from flow_pawn_game import errors  # noqa: E402
from loader import Addon, Client, lua_str, read_text, txt  # noqa: E402


LUA = ("flow_button.lua", "menu_compositor.lua", "flow_font_sweep.lua", "flow_font_sweep_more.lua")


def game(step, cut=None, cuts=None):
    c = Client([Addon("UADD", os.path.join(session.REPO, "UADD"), session.FLAVOR)], None, "enUS")
    c.H.glyphWidths = True              # before the start: the box guard measures each file once
    if cut:
        c.H.boxQuiet = True             # a mutant's boxes are its point, not a finding
    for f in LUA:
        c.lua.execute(read_text(os.path.join(HERE, f)))
    M = c.H.btn
    M.hookDead = step is dead
    for name, (file, old, new) in (cuts or {}).items():
        M.addCut(lua_str(name), lua_str(file), lua_str(old), lua_str(new))
    M.cut = lua_str(cut) if cut else None
    c.start()
    c.H.pump(20)
    return c, M


shown = _step("1 the font changed with our texts on screen: no box, at once", "sweepShown")
off = _step("2 off after it: the addon's own fonts as they are now", "sweepOff")
login = _step("3 the setting on at login: before our first text and after it", "sweepLogin")
read_back = _step("4 a kept copy is read back before it is used again", "sweepReadBack")
tick = _step("4 a change no hook sees: ours back within a second", "sweepTick")
fight = _step("5 set again and again: one put-back each, no nesting, few redraws", "sweepFight")
lost = _step("6 the addon's own guard wins: English, never boxes, and an end", "sweepLost")
adopt = _step("7 a module's own named object", "sweepAdopt")
combat = _step("8 in a fight: at once; the redraw after it", "sweepCombat")
dead = _step("9 the hook dead: every kind of text on screen ours again in a second, in a fight too", "sweepDead")
gap = _step("10 the redraw's gap is short again after a calm minute", "sweepGap")
retry = _step("11 one object lost: few tries, then ours again", "sweepRetry")
cost = _step("12 nobody sets a font: a read an object a second, no sets", "sweepCost")
landed = _step("13 a real module (GTFO's), its windows shown: no box, at once", "sweepLanded")
STEPS = (shown, off, login, read_back, tick, fight, lost, adopt, combat, dead, gap, retry, cost)


def run_checks():
    """Every check of this file, each step in its own game. Returns (checks, facts)."""
    checks, facts = [], {}

    def check(name, ok, detail=""):
        checks.append(Check("fontsweep: " + name, bool(ok), str(detail)))
    for step in STEPS:
        c, M = game(step)
        step(check, c, M)
        errors(c, check, "step " + step.__name__)
        if step is fight:
            facts["minute of sweeps"] = {k: int(M.fight[k]) for k in ("sets", "draws", "deep")}
        if step is dead:
            facts["the hook dead, boxes at most"] = [txt(x) for x in c.lines(M.dead)]
        if step is cost:
            facts["reads a second"] = f"{M.cost:.1f} for {int(M.objects)} objects"
    c = flow_gtfo.shown()
    for f in LUA:
        c.lua.execute(read_text(os.path.join(HERE, f)))
    landed(check, c, c.H.btn)
    errors(c, check, "step " + landed.__name__)
    facts["texts of a real module"] = int(c.H.btn.landed)
    return checks, facts


# ── Mutants: each cuts one part of the fix out of the core; its step must fail ───────────────────────────────────

CUTS = {
    "hook": ("UADD:FontObject.lua", "pcall(hooksecurefunc, o, m, OnSet)", "do end", shown),
    "loginhook": ("UADD:FontObject.lua", "pcall(hooksecurefunc, o, m, OnSet)", "do end", login),
    "button": ("UADD:ButtonFont.lua", "U.KeepFont(mine, path, size, flags)",
               "(mine:SetFont(path, size, flags) or U.IsCyrFont((mine:GetFont())))", shown),
    "alt": ("UADD:CharFix.lua", "U.KeepFont(o, path, size, flags)", "o:SetFont(path, size, flags)", shown),
    "redraw": ("UADD:FontObject.lua", "    U.TellAgain()  ", "    do end  ", shown),
    "readback": ("UADD:Font.lua", "U.KeptFont(o)", "true", read_back),
    "tick": ("UADD:Guard.lua", "pcall(U.FontTick)", "do end", tick),
    "gap": ("UADD:FontObject.lua", "math.min(gap * 2, GAP_MAX)", "0", fight),
    "busy": ("UADD:FontObject.lua", "    p.busy = true\n", "", lost),
    "lost": ("UADD:FontObject.lua", "elseif p.lost then return else p.lost = true end", "else return end", lost),
    "adopt": ("UADD:FontObject.lua", "        U.SafeCall(Adopt)\n", "", adopt),
    "combat": ("UADD:FontObject.lua", "    if U.AfterCombat(Redraw) then return end\n", "", combat),
    "deadtick": ("UADD:Guard.lua", "pcall(U.FontTick)", "do end", dead),
    "deadfirst": ("UADD:FontObject.lua", "for o, p in pairs(pins) do", "for o, p in next, { [next(pins)] = pins[next(pins)] } do",
                  dead),                                                                # the look at one object only
    "calm": ("UADD:FontObject.lua", "        if wait < -CALM then gap = GAP end\n", "", gap),
    "retry": ("UADD:FontObject.lua", " or ticks % RETRY == 0", "", retry),
    "tries": ("UADD:FontObject.lua", "if not p.lost or ticks % RETRY == 0 then", "if true then", retry),
    "hair": ("UADD:FontObject.lua", "< 0.05", "== 0", cost),
}


def prove():
    """Each cut: a fresh game without that part; the step must fail. Returns the exit code."""
    cuts = {k: v[:3] for k, v in CUTS.items()}
    bad = []
    for name, (_, _, _, step) in CUTS.items():
        c, M = game(step, cut=name, cuts=cuts)
        said = []
        ok = step(lambda n, good, detail="": said.append(detail), c, M)
        was = bool(M.wasCut)
        good = was and ok is False
        print(("ok    " if good else "FAIL  ") + f"cut {name}: cut={was}, step {step.__name__} ok={ok}  "
              + " ".join(said)[:160])
        if not good:
            bad.append(name)
    print(f"{len(CUTS) - len(bad)}/{len(CUTS)} cuts break their step")
    return 1 if bad else 0


if __name__ == "__main__":       # alone: python3 tools/harness/flow_font_sweep.py [--prove]
    if "--prove" in sys.argv:
        sys.exit(prove())
    cs, fs = run_checks()
    cs += boxes.segment("fontsweep", lambda n, ok, detail="": Check("fontsweep: " + n, bool(ok), str(detail)))  # lesson 96
    for x in cs:
        print(("ok    " if x.ok else "FAIL  ") + x.name + (f"  [{x.detail[:600]}]" if x.detail else ""))
    print(fs)
    print(f"{sum(x.ok for x in cs)}/{len(cs)} passed")
    sys.exit(0 if all(x.ok for x in cs) else 1)
