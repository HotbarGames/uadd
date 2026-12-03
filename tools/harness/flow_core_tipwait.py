"""UADD core: a tooltip line whose game name must wait (UADD/Lines.lua U.TipLines, UADD/TipWait.lua, W.Waited).

UADD/uall.lua answers "not now" in combat, while UALL Forever's original key is held and before login. TipLines
took that for a miss: it logged the line in /uadd missed and left it English while the tooltip stayed shown. Now a
wait logs nothing and the line is asked again once the wait is over, while the tooltip still shows that English.
Also U.CalledFrom (now in TipWait.lua) looked only 14 frames up the stack: each tooltip hook added after ours pushed
the addon's call out of sight. Now the first addon file up the stack that is not UADD's decides.

One English game with the real UADD core (its real uall.lua), a UALL Forever stand-in that answers a few made-up
zone names through ZoneTextString's SetText (as UALLF does), a made-up module (UADD_Probe) with one template that
holds a zone name, and a made-up addon (Wobbleaddon) that adds that line to GameTooltip. The harness tooltip keeps
no text of its own; here AddLine writes its line, as the client does. Steps:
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
from loader import Addon, Client, txt

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))
import hashtext  # noqa: E402

Check = collections.namedtuple("Check", "name ok detail")

ZONE_EN, ZONE_UK = "Wobblemoor Vale", "Долина Хитавиці"
LINE_EN, LINE_UK = ZONE_EN + ", wobble 3", ZONE_UK + ", хитавиця 3"
ZONE2_EN, ZONE2_UK = "Gizmo Hollow", "Улоговина Ґізмо"     # never asked before step 4 (uall.lua keeps answers)
LINE2_EN, LINE2_UK = ZONE2_EN + ", wobble 5", ZONE2_UK + ", хитавиця 5"
ZONE3_EN, ZONE3_UK = "Sprocket Fen", "Багно Шестерні"         # never asked before step 7
LINE3_EN, LINE3_UK = ZONE3_EN + ", wobble 7", ZONE3_UK + ", хитавиця 7"
DATA = hashtext.write_lua({}, [hashtext.template("%s, wobble %d", "%s, хитавиця %d", sort=["n", "v"])], "TIPWAIT")
FROM = 'AddOns[/\\\\]Wobbleaddon[/\\\\]'

# Before the game starts: AddLine writes its line, as in the client (the harness's only counts lines).
PRE = r'''
local tip = GameTooltip
local add = tip.AddLine
tip.AddLine = function(self, text, ...)
    add(self, text, ...)
    local fs = _G[self:GetName() .. "TextLeft" .. self:NumLines()]
    if fs and type(text) == "string" then fs:SetText(text) end
end
'''
# UALL Forever stand-in: its zone names through ZoneTextString's SetText (uall.lua asks that hook chain).
UALLF = r'''
UALLFSettingsDB = { enabled = true, ["world.zones"] = true, originalKey = "SHIFT" }
local ZONES = { ["Elwynn Forest"] = "Елвінський ліс", ["Durotar"] = "Дуротар", ["Stormwind City"] = "Штормвінд",
                ["%s"] = "%s", ["%s"] = "%s", ["%s"] = "%s" }
local busy = false
hooksecurefunc(ZoneTextString, "SetText", function(self, t)
    if busy or type(t) ~= "string" or not ZONES[t] then return end
    busy = true self:SetText(ZONES[t]) busy = false
end)
''' % (ZONE_EN, ZONE_UK, ZONE2_EN, ZONE2_UK, ZONE3_EN, ZONE3_UK)
MODULE = r'''
local _, ns = ...
PROBE = { missed = {} }
local real = UADD.Missed
UADD.Missed = function(key, text, ...)
    if key == "tipwait" then PROBE.missed[#PROBE.missed + 1] = text end
    return real(key, text, ...)
end
UADD.MissedOn = function() return true end
PROBE.W = UADD.NewWords(ns.TIPWAIT)
PROBE.T = UADD.TipLines({ tips = { "GameTooltip" }, from = "%s", words = PROBE.W,
    wanted = function() return true end, missed = "tipwait" })
PROBE.T.Install()
''' % FROM
ADDON = r'''
function WobbleShow(text)
    GameTooltip:Hide()
    GameTooltip:SetOwner(UIParent, "ANCHOR_RIGHT")
    GameTooltip:AddLine(text)
    GameTooltip:Show()
end
function WobbleShowGame(text)
    GameTooltip:Hide()
    GameTooltip:SetOwner(UIParent, "ANCHOR_RIGHT")
    GameWobbleAdd(GameTooltip, text)
    GameTooltip:Show()
end
function WobbleShowLib(text)
    GameTooltip:Hide()
    GameTooltip:SetOwner(UIParent, "ANCHOR_RIGHT")
    WobbleFixAdd(GameTooltip, text)
    GameTooltip:Show()
end
'''
# A "!" folder and a library in a folder of its own between the addon's call and the tooltip (as Ace3, LibQTip).
FIX = r'''
function WobbleFixAdd(tip, text)
    LibWobbleAdd(tip, text)
    return true
end
'''
LIB = r'''
function LibWobbleAdd(tip, text)
    tip:AddLine(text)
    return true
end
'''
# Another addon that shows the same English line (the memo knows it as Wobbleaddon's from an earlier fill).
OTHER = r'''
function GizmoShow(text)
    GameTooltip:Hide()
    GameTooltip:SetOwner(UIParent, "ANCHOR_RIGHT")
    GameTooltip:AddLine(text)
    GameTooltip:Show()
end
'''
# The game's own code (a file under Interface/, not AddOns) that adds a line of its own; the addon calls it.
GAME = r'''
assert(loadstring([[
function GameWobbleAdd(tip, text)
    tip:AddLine(text)
    return true
end
]], "@Interface/SharedXML/WobbleTooltip.lua"))()
'''
MISS_ADDON, MISS_GAME = "Wobbly sprocket gizmo", "Sprocket wobble gizmo"     # no Ukrainian for either: a miss
HOOKS = r'''
for _ = 1, 8 do hooksecurefunc(GameTooltip, "AddLine", function() end) end
'''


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
    for addon, path, code in (("UALLF", "Stand.lua", UALLF), ("UADD_Probe", "Data.lua", DATA),
                              ("UADD_Probe", "Module.lua", MODULE), ("Wobbleaddon", "Tip.lua", ADDON),
                              ("!WobbleFix", "Fix.lua", FIX), ("LibWobble-1.0", "LibWobble-1.0.lua", LIB),
                              ("Gizmoaddon", "Tip.lua", OTHER)):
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
    new = missed()[before:]
    check("tipwait 9: missed: a line the game's own code adds (the addon called it) is no miss; the addon's own is",
          MISS_GAME not in new and MISS_ADDON in new, f"new misses={new}")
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
            ("tipwait 5", {"TipWait.lua": R("TipWait.lua", "pcall(debugstack, 3, 80, 0)",
                                          "pcall(debugstack, 3, 14, 0)")}),                  # the old window
            ("tipwait 7", {"TipWait.lua": R("TipWait.lua", "if not Passed(name) then",       # no library skip
                                          'if name:sub(1, 4) ~= "UADD" and name:sub(1, 9) ~= "Blizzard_" then')}),
            ("tipwait 8", {"Lines.lua": R("Lines.lua", "if from == nil or (sure and from and not mine) then",
                                          "if from == nil then")}),          # the memo's "yes" trusted on a wait
            ("tipwait 9", {"TipWait.lua": R("TipWait.lua", "U.CalledFrom(pattern, true)",
                                          "U.CalledFrom(pattern)")})]        # no direct mode: the game's line noted


if __name__ == "__main__":
    if "--prove" in sys.argv:
        bad = 0
        for step, cuts in proofs():
            try:
                cs, _ = run_checks(cuts)
                failed = [x.name for x in cs if x.name.startswith(step) and not x.ok]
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
