"""UADD core: a tooltip line whose game name must wait (UADD/Lines.lua U.TipLines, UADD/TipWait.lua, W.Waited).

UADD/uall.lua answers "not now" in combat, while UALL Forever's original key is held and before login. TipLines
took that for a miss: it logged the line in /uadd missed and left it English while the tooltip stayed shown. Now a
wait logs nothing and the line is asked again once the wait is over, while the tooltip still shows that English.
Also U.CalledFrom (now in TipWait.lua) looked only 14 frames up the stack: each tooltip hook added after ours pushed
the addon's call out of sight. Now the first addon file up the stack that is not UADD's decides.

One English game with the real UADD core (its real uall.lua), a UALL Forever stand-in that answers a few made-up
zone names through ZoneTextString's SetText (as UALLF does), a made-up module (UADD_Probe) with one template that
holds a zone name, and a made-up addon (Wobbleaddon) that adds that line to GameTooltip. The harness tooltip keeps
no text of its own; here AddLine writes its line, as the client does. All of them: flow_core_tipwait_parts.py.
Steps:
  * tipwait 1  in combat the first fill logs no miss and stays English;
  * tipwait 2  after combat the shown line is ours;
  * tipwait 3  a refill is ours at once;
  * tipwait 4  the original key held: no miss, English; let go: ours;
  * tipwait 5  8 tooltip hooks added after ours: the addon's line is still found (debugstack as the client's);
  * tipwait 7  the addon adds its line through a "!" folder and a library in a folder of its own: still found;
  * tipwait 8  in combat the addon's line (the stack's "yes" now kept) then another addon's line with the same
               English: after combat that line stays English, no miss; the addon's refill is ours;
  * tipwait 9  /uadd missed: a line the game's own code adds (Interface/, called by the addon) is no miss, while
               the addon's own line is one (U.CalledFrom's direct mode, its own memo);
  * tipwait 10 list slots (Words.lua sorts l and o: What's Training?'s "Sold in", "Trained in" zone lists): 1, 2,
               3 and 5 zones joined with ", " are ours part by part, " or " becomes «або»; one unknown zone, an
               empty part or the other joiner keeps the whole line English; on the tooltip too;
  * tipwait 11 /uadd missed (Lesson 13 again): the game's own fill of a spell (SetSpellByID from a Blizzard_ file,
               as the client's TooltipDataHandler) and another addon's line added in that fill are no miss; the
               addon's own lines in and after the fill are, at once (U.MadeBy); a line it adds through a library
               is one at the end of the frame (held, and no fill dropped it);
  * tipwait 6  no boxes, no Lua errors.

python3 tools/harness/flow_core_tipwait.py           the checks
python3 tools/harness/flow_core_tipwait.py --prove   each step again with its fix cut in memory: each must FAIL
All names here are made up (no addon's English).
"""
import collections
import os
import sys

import flow_safe
import loader
import session
from flow_core_tipwait_parts import (AFTER_FILL, FILES, FILL_EN, GAME, GIZMO_IN_FILL, HOOKS, IN_FILL, LINE2_EN,
                                     LINE2_UK, LINE3_EN, LINE3_UK, LINE_EN, LINE_UK, MISS_ADDON, MISS_GAME, MISS_LIB,
                                     PRE, UNKNOWN, ZONES_EN, ZONES_UK)
from loader import Addon, Client, txt

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))
import hashtext  # noqa: E402

Check = collections.namedtuple("Check", "name ok detail")


def run(check, cuts=None):
    plain = None
    if cuts:
        plain, loader.read_text = flow_safe._cut(cuts)
    try:
        _run(check)
    finally:
        if plain:
            loader.read_text = plain


def _run(check):
    c = Client([Addon("UADD", os.path.join(session.REPO, "UADD"), session.FLAVOR)], None, "enUS")
    L = c.lua
    L.execute(PRE)
    c.start()

    def pump(seconds, dt=0.05):
        L.execute(f"HARNESS.pump({int(seconds / dt + 0.5)}, function() return false end, {dt})")
    pump(5)                                                    # the game has settled after login
    L.execute('HARNESS.addons.UALLF = HARNESS.addons.UALLF or '
              '{ meta = { Title = "UALLF" }, metaLower = { title = "UALLF" }, loaded = true }')
    for addon, path, code in FILES:
        c.H.runFile(addon, path, code.encode("utf-8"))           # bytes: the harness Lua strings are bytes
    G = L.globals()
    H = c.H
    show = L.eval(f"function() WobbleShow({hashtext.lua_str(LINE_EN)}) end")
    show2 = L.eval(f"function() WobbleShow({hashtext.lua_str(LINE2_EN)}) end")

    def line():
        return txt(L.eval("GameTooltipTextLeft1:GetText() or ''"))

    def missed():
        return [txt(t) for t in G.PROBE.missed.values()]

    H.combat = True
    show()
    first = line()
    pump(2)
    check("tipwait 1: in combat the first fill logs no miss and stays English",
          not missed() and first == LINE_EN and line() == LINE_EN, f"missed={missed()} line={line()!r}")
    H.combat = False                                           # U.AfterCombat looks again each second
    pump(2)
    check("tipwait 2: after combat the shown line is ours", line() == LINE_UK and not missed(),
          f"line={line()!r} missed={missed()}")
    show()
    check("tipwait 3: a refill is ours at once", line() == LINE_UK, line())
    H["keys"]["SHIFT"] = True
    show2()
    pump(1)
    held, miss = line(), missed()
    H["keys"]["SHIFT"] = False
    pump(1.5)
    check("tipwait 4: the original key held: no miss, English; let go: ours",
          held == LINE2_EN and not miss and line() == LINE2_UK, f"held={held!r} missed={miss} after={line()!r}")
    L.execute(HOOKS)
    show()
    check("tipwait 5: 8 tooltip hooks added after ours: the addon's line is still found", line() == LINE_UK, line())
    via_lib = L.eval(f"function() WobbleShowLib({hashtext.lua_str(LINE_EN)}) end")
    via_lib()
    check("tipwait 7: a call through a '!' folder and a library folder of its own is still the addon's",
          line() == LINE_UK, line())
    show3 = L.eval(f"function() WobbleShow({hashtext.lua_str(LINE3_EN)}) end")
    other3 = L.eval(f"function() GizmoShow({hashtext.lua_str(LINE3_EN)}) end")
    H.combat = True
    show3()                                                    # the stack says Wobbleaddon's: kept in the memo
    other3()                                                   # the same English from another addon, still waiting
    pump(2)
    H.combat = False
    pump(2)
    other_after, miss = line(), missed()
    show3()
    check("tipwait 8: another addon's line with the same English, while the name waits: never ours, no miss",
          other_after == LINE3_EN and not miss and line() == LINE3_UK,
          f"other after combat={other_after!r} missed={miss} addon's refill={line()!r}")
    L.execute(GAME)
    before = len(missed())
    L.eval(f"function() WobbleShowGame({hashtext.lua_str(MISS_GAME)}) "
           f"WobbleShow({hashtext.lua_str(MISS_ADDON)}) end")()
    pump(0.1)                                                  # a held miss is noted at the end of the frame
    new = missed()[before:]
    check("tipwait 9: missed: a line the game's own code adds (the addon called it) is no miss; the addon's own is",
          MISS_GAME not in new and MISS_ADDON in new, f"new misses={new}")

    def tr(text):
        got = G.PROBE.W.Translate(text)
        return txt(got) if got else None
    bad = []
    for n in (1, 2, 3, 5):
        en, uk = "Found in " + ", ".join(ZONES_EN[:n]), "Знайдено: " + ", ".join(ZONES_UK[:n])
        if tr(en) != uk:
            bad.append((en, tr(en)))
    for en, uk in (("Hidden in " + " or ".join(ZONES_EN[:2]), "Сховано: " + " або ".join(ZONES_UK[:2])),
                   ("Hidden in " + ZONES_EN[2], "Сховано: " + ZONES_UK[2])):
        if tr(en) != uk:
            bad.append((en, tr(en)))
    for en in ("Found in " + ", ".join(ZONES_EN[:2] + (UNKNOWN,) + ZONES_EN[2:]), "Found in " + UNKNOWN,
               "Found in " + ZONES_EN[0] + ", " + UNKNOWN, "Found in " + UNKNOWN + ", " + ZONES_EN[0],
               "Hidden in " + ZONES_EN[0] + " or " + UNKNOWN,
               "Found in " + ZONES_EN[0] + ", ", "Found in " + ", ".join(ZONES_EN[:2]) + " or " + ZONES_EN[2]):
        if tr(en) is not None:
            bad.append((en, tr(en)))
    tip_en = "Found in " + ", ".join(ZONES_EN[:3])
    L.eval(f"function() WobbleShow({hashtext.lua_str(tip_en)}) end")()
    on_tip = line()
    check("tipwait 10: a list of 1, 2, 3, 5 zones (', ', ' or ') is ours part by part; one unknown part: all English",
          not bad and on_tip == "Знайдено: " + ", ".join(ZONES_UK[:3]), f"wrong={bad[:3]} tooltip={on_tip!r}")

    before = len(missed())
    L.eval(f"function() WobbleShowSpell(7, {hashtext.lua_str(AFTER_FILL)}) end")()
    at_once = missed()[before:]
    pump(0.1)
    new = missed()[before:]
    L.eval(f"function() WobbleShowLib({hashtext.lua_str(MISS_LIB)}) end")()
    lib_now = MISS_LIB in missed()[before:]
    pump(0.1)
    lib_later = MISS_LIB in missed()[before:]
    check("tipwait 11: missed: the game's fill of a spell and another addon's fill line are no miss; the addon's own "
          "lines in and after the fill are, at once; a line through a library is one at the frame's end",
          not any(t in new for t in FILL_EN + (GIZMO_IN_FILL,)) and IN_FILL in at_once and AFTER_FILL in at_once
          and not lib_now and lib_later, f"at once={at_once} after the frame={new} library={lib_now}/{lib_later}")
    boxes = session.cyr_boxes(c)
    check("tipwait 6: no boxes", not boxes, boxes[:3])
    errs = c.errors()
    check("tipwait 6: no Lua errors", not errs, "; ".join(f"{w}: {m[:160]}" for w, m, _ in errs[:3]))


def run_checks(cuts=None):
    """Every check of this file. Returns (checks, facts)."""
    checks = []

    def check(name, ok, detail=""):
        checks.append(Check(name, bool(ok), str(detail)))
    run(check, cuts)
    return checks, {}


def proofs():
    """(step, cuts): each step with its fix taken out (UADD/Lines.lua in memory)."""
    R = flow_safe._replace
    return [("tipwait 1", {"Lines.lua": R("Lines.lua", "local Waited = W.Waited or function() return false end",
                                          "local Waited = function() return false end")}),   # the old Redo
            ("tipwait 2", {"Lines.lua": R("Lines.lua", "local Waited = W.Waited or function() return false end",
                                          "local Waited = function() return false end")}),
            ("tipwait 4", {"Lines.lua": R("Lines.lua", "local Waited = W.Waited or function() return false end",
                                          "local Waited = function() return false end")}),
            ("tipwait 5", {"TipWait.lua": R("TipWait.lua", "return false end\n    local ok, st = pcall(debugstack, 3, 80, 0)",
                                          "return false end\n    local ok, st = pcall(debugstack, 3, 14, 0)",
                                          "ReadChain()\n    local ok, st = pcall(debugstack, 3, 80, 0)",
                                          "ReadChain()\n    local ok, st = pcall(debugstack, 3, 14, 0)")}),  # old window
            ("tipwait 7", {"TipWait.lua": R("TipWait.lua", "if not Passed(name) then",       # no library skip
                                          'if name:sub(1, 4) ~= "UADD" and name:sub(1, 9) ~= "Blizzard_" then')}),
            ("tipwait 8", {"Lines.lua": R("Lines.lua", "if from == nil or (sure and from and not mine) then",
                                          "if from == nil then")}),          # the memo's "yes" trusted on a wait
            ("tipwait 9", {"TipWait.lua": R("TipWait.lua", "U.CalledFrom(pattern, true)",
                                          "U.CalledFrom(pattern)")}),        # no direct mode: the game's line noted
            ("tipwait 10", {"Words.lua": R("Words.lua", "if list then return List(v, list[1], list[2]) end",
                                           "if list then return (Name(v)) end")}),   # a list read as one name
            ("tipwait 11", {"TipMissed.lua": R("TipMissed.lua", "if list then held[tip], heldN = nil, heldN - #list / 2 end",
                                               "if list and false then end")}),      # a fill drops nothing
            ("tipwait 11", {"TipMissed.lua": R("TipMissed.lua", "if sure or not (C_Timer and C_Timer.After) then",
                                           "if not (C_Timer and C_Timer.After) then")}),   # the addon's own held too
            ("tipwait 11", {"TipWait.lua": R("TipWait.lua", 'if name:sub(1, 4) ~= "UADD" then return false end',
                                             "if not Passed(name) then return false end")})]   # MadeBy passes the game


if __name__ == "__main__":
    if "--prove" in sys.argv:
        bad = 0
        for step, cuts in proofs():
            try:
                cs, _ = run_checks(cuts)
                failed = [x.name for x in cs if x.name.startswith(step + ":") and not x.ok]
            except Exception as e:                      # the cut itself broke the flow: no proof
                failed = []
                print(f"  flow stopped: {e!r}"[:300])
            print(("proof ok  " if failed else "PROOF BAD ") + step + ": " + "; ".join(failed)[:300])
            bad += not failed
        sys.exit(1 if bad else 0)
    cs, _ = run_checks()
    for x in cs:
        print(("ok    " if x.ok else "FAIL  ") + x.name + (f"  [{x.detail}]" if x.detail else ""))
    print(f"{sum(x.ok for x in cs)}/{len(cs)} passed")
    sys.exit(0 if all(x.ok for x in cs) else 1)
