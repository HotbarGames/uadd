"""UADD_OpenMap's coordinates bar at the bottom of the World Map (UADD_OpenMap/Pills.lua), on a light game (UADD + the
OpenMap stand-in with its bar, tools/harness/openmap/Coords.lua + the module):

- the player's label: «Гравець» (UALL Forever's word) only while it shows PLAYER's English, in our font;
- the cursor's label: the map's name through U.Place and UADD.UALL.Zone, only for the map shown, the map under the
  cursor or one of the shown map's own maps (the stitched view); an unknown name stays English; a "wait" is never
  kept and asked again after 3 s; an unchanged name costs one look-up over 50 ticks (lesson 12);
- held: English; off: English and the labels' own font; on again with no Cyrillic font taking: the whole English;
  a font again: ours.
Made-up maps and words (no game names of ours).

  python3 tools/harness/flow_openmap_pills.py [--prove]

--prove: each mutant cuts one part of the module's code, in memory only, and names the step that must fail.
"""
import collections
import os
import sys

import session
from flow_openmap import MODULE, STAND_IN, module_addon
from loader import Addon, Client, lua_str, read_text, txt

HERE = os.path.dirname(os.path.abspath(__file__))
Check = collections.namedtuple("Check", "name ok detail")
PREFIX = "openmap pills: "

LUA = r"""
local H, ns, U = HARNESS, HARNESS.ns.UADD_OpenMap, UADD
local M = H.om
local X = { asks = 0, ready = false, shown = 9000 }
H.omq = X
local function Cyr(fs) return U.IsCyrFont((fs:GetFont())) and true or false end
-- Made-up maps: a continent and its zones (9004 is found only through the continent's own maps: the stitched view).
local MAPS = { [9000] = { "Eastern Wobble", 947 }, [9001] = { "Wobble Vale", 9000 }, [9002] = { "Gizmo Hills", 9000 },
               [9003] = { "Slow Marsh", 9000 }, [9004] = { "Hidden Fen", 9000 } }
local WORDS = { ["Eastern Wobble"] = "Східний Хит", ["Wobble Vale"] = "Хиткий Дол", ["Hidden Fen"] = "Схована Твань" }
local info = C_Map.GetMapInfo
C_Map.GetMapInfo = function(id)
    local m = MAPS[id]
    if m then return { mapID = id, name = m[1], parentMapID = m[2] } end
    return info(id)
end
C_Map.GetMapInfoAtPosition = function(id) if id == X.shown and X.at then return { mapID = X.at } end end
C_Map.GetMapChildrenInfo = function(id)
    local r = {}
    if id == 9000 then for k = 9001, 9004 do r[#r + 1] = { mapID = k, name = MAPS[k][1], parentMapID = 9000 } end end
    return r
end
WorldMapFrame.GetMapID = function() return X.shown end
U.UALL.Zone = function(en)
    X.asks = X.asks + 1
    if en == "Slow Marsh" then if X.ready then return "Повільне Болото" end return nil, true end
    return WORDS[en]
end
-- No Cyrillic font takes (a failed fix): ns.Fonts.Fix does nothing while X.nofont.
local fix = ns.Fonts.Fix
ns.Fonts.Fix = function(...) if X.nofont then return end return fix(...) end
local function Bar() return OpenMap:GetModule("worldmap").CoordsBar() end
function X.open() WorldMapFrame:Show() M.wait(0.2) end
function X.point(at, stitched) X.at = at OpenMapStandIn.Pointer(true, stitched) M.wait(0.2) end
function X.look()
    local b = Bar()
    return b.player:GetText(), Cyr(b.player), b.cursor:GetText(), Cyr(b.cursor), table.concat(H.cyrBoxes(3), " | ")
end
function X.fonts()
    local b = Bar()
    local p1, s1 = b.player:GetFont()
    local p2, s2 = b.cursor:GetFont()
    return p1 == STANDARD_TEXT_FONT and s1 == 12 and p2 == STANDARD_TEXT_FONT and s2 == 12, tostring(p1) .. " " .. tostring(p2)
end
function X.playerText(t) Bar().player:SetText(t) return Bar().player:GetText() end
function X.ticks() return OpenMapStandIn.coords.ticks end
function X.count() return ns.Pills.Count() end
function X.key(down) M.key(down) M.wait(0.3) end
function X.sync() ns.Pills.Sync() end
"""


def run_checks():
    checks = []

    def check(name, ok, detail=""):
        checks.append(Check(PREFIX + name, bool(ok), str(detail)))
    c = Client([STAND_IN, Addon("UADD", os.path.join(session.REPO, "UADD"), session.FLAVOR), module_addon()],
               None, "enUS")
    c.lua.execute(read_text(os.path.join(HERE, "flow_openmap.lua")))
    c.start()
    c.H.pump(60)
    c.lua.execute(lua_str(LUA))
    X = c.H.omq

    def look():
        p, pc, cur, cc, boxes = X.look()
        return txt(p), pc, txt(cur), cc, txt(boxes)
    X.open()
    X.point(9001)
    p, pc, cur, cc, boxes = look()
    check("1 player on: «Гравець» in a Cyrillic font, no boxes", p == "Гравець" and pc and not boxes, [p, pc, boxes])
    check("2 cursor on: the zone under the cursor in Ukrainian, a Cyrillic font", cur == "Хиткий Дол" and cc,
          [cur, cc, boxes])
    X.point(None)
    cur = look()[2]
    check("3 cursor over the shown map itself: its name in Ukrainian", cur == "Східний Хит", cur)
    X.point(9002)
    cur = look()[2]
    check("4 cursor, a name the sources lack: whole English", cur == "Gizmo Hills", cur)
    X.point(None, 9004)
    cur = look()[2]
    check("5 stitched view (a map of the shown one's own): Ukrainian", cur == "Схована Твань", cur)
    X.point(9001)
    X.asks = 0
    t0 = X.ticks()
    c.H.om.wait(2.5)
    asks, ticks, cur = X.asks, X.ticks() - t0, look()[2]
    check("6 cache: one name for 50 ticks, at most one look-up", ticks >= 40 and asks <= 1 and cur == "Хиткий Дол",
          [asks, ticks, cur])
    X.asks = 0
    X.point(9003)
    c.H.om.wait(1)
    first, asks = look()[2], X.asks
    X.ready = True
    c.H.om.wait(3.2)
    cur = look()[2]
    check("7 wait: English, asked again after 3 s (not each tick), then Ukrainian",
          first == "Slow Marsh" and asks <= 2 and cur == "Повільне Болото", [first, asks, cur])
    other = txt(X.playerText("Wobbler"))
    back = txt(X.playerText(c.lua.eval("PLAYER")))
    check("8 not PLAYER on the player's label: left as it is; PLAYER again: ours", other == "Wobbler" and back == "Гравець",
          [other, back])
    X.point(9001)
    X.key(True)
    p, _pc, cur, _cc, _b = look()
    held = [p, cur]
    X.key(False)
    p, pc, cur, cc, boxes = look()
    check("9 held: English on both; released: Ukrainian in our font",
          held == ["Player", "Wobble Vale"] and [p, cur] == ["Гравець", "Хиткий Дол"] and pc and cc and not boxes,
          [held, p, cur, boxes])
    c.H.om.uadd(lua_str("openmap off"))
    c.H.om.wait(0.3)
    p, pc, cur, cc, boxes = look()
    own, fonts = X.fonts()
    check("10 off: English on both in their own font, none counted",
          [p, cur] == ["Player", "Wobble Vale"] and own and X.count() == 0 and not boxes, [p, cur, txt(fonts), boxes])
    X.nofont = True
    c.H.om.uadd(lua_str("openmap on"))
    c.H.om.wait(0.3)
    p, pc, cur, cc, boxes = look()
    check("11 on, but no Cyrillic font took: the whole English on both, never boxes",
          [p, cur] == ["Player", "Wobble Vale"] and not boxes, [p, pc, cur, cc, boxes])
    X.nofont = False
    X.point(9002)
    X.point(9001)
    p = txt(X.playerText(c.lua.eval("PLAYER")))
    _p, pc, cur, cc, boxes = look()
    check("12 a font again: Ukrainian in our font", [p, cur] == ["Гравець", "Хиткий Дол"] and pc and cc and not boxes,
          [p, cur, boxes])
    X.sync()                               # a Sync pass while ours shows (on again, another module's hold)
    X.key(True)
    held = look()[0]
    X.key(False)
    p, pc, _cur, _cc, boxes = look()
    check("13 a Sync while ours shows, then held: the player's label English; released: ours",
          held == "Player" and p == "Гравець" and pc and not boxes, [held, p, boxes])
    errs = c.errors()
    check("no Lua errors", not errs, "; ".join(f"{w}: {m[:160]}" for w, m, _ in errs[:3]))
    return checks, {}                      # (checks, facts), as every segment flow (jobs.segment_job)


MUTANTS = {
    # Ours on any text of the player's label, not only PLAYER's English.
    "player": ("Pills.lua", '        uk = en == rawget(_G, "PLAYER") and WORD or nil', "        uk = WORD", "8 "),
    # No last English and answer: a look-up every tick.
    "cache": ("Pills.lua", "    if en == lastEn then return lastUk end\n", "", "6 "),
    # A "wait" kept as "no answer": English for good.
    "wait": ("Pills.lua", "    if wait then ", "    if false then ", "7 "),
    # A "wait" asked again every tick.
    "retry": ("Pills.lua", "    if w and (w.n >= 10 or GetTime() - w.at < 3) then return nil end\n", "", "7 "),
    # Only the map shown and the one under the cursor: the stitched view's names stay English.
    "kids": ("Pills.lua", "    return shownID, at, Kids(shownID)[en]", "    return shownID, at", "5 "),
    # No font of ours: the label's English comes back (no font took).
    "fix": ("Pills.lua", "    U.SafeCall(ns.Fonts.Fix, fs)\n", "", "1 "),
    # No read-back: Ukrainian in a font with no Cyrillic.
    "fontback": ("Pills.lua", "        Put(fs, en)\n        shown[fs] = nil\n", "", "11 "),
    # The record dropped on any SetText, ours too: after a Sync pass the hold finds nothing to give back.
    "keep": ("Pills.lua", "    if rec and U.Plain(fs:GetText()) ~= rec.uk then shown[fs] = nil end\n", "    shown[fs] = nil\n",
             "13 "),
    # Not hooked at login: the bar stays English.
    "install": ("Module.lua", "        U.SafeCall(ns.Pills.Install)   -- at login\n", "", "1 "),
    # No Sync on the hold key: the player's label (set once) keeps ours.
    "sync": ("Module.lua", "    U.SafeCall(ns.Pills.Sync)     -- the coordinates bar's two labels (Pills.lua)\n", "", "9 "),
}


def prove():
    import loader
    good = True
    for name, (f, old, new, step) in MUTANTS.items():
        with open(os.path.join(session.REPO, MODULE, f), encoding="utf-8") as fh:
            text = fh.read()
        assert text.count(old) == 1, (name, text.count(old))
        cut = text.replace(old, new).encode("utf-8").decode("latin-1")   # as read_text: bytes as they are
        plain = loader.read_text
        loader.read_text = lambda p, f=f, cut=cut: cut if p.replace("\\", "/").endswith(f"/{MODULE}/{f}") else plain(p)
        try:
            cs = run_checks()[0]
        finally:
            loader.read_text = plain
        failed = [f"{x.name[len(PREFIX):60]} [{x.detail[:160]}]" for x in cs
                  if x.name.startswith(PREFIX + step) and not x.ok]
        good = good and bool(failed)
        print(("proof ok  " if failed else "PROOF BAD ") + f"openmap pills {name}: " + "; ".join(failed)[:300])
    return good


if __name__ == "__main__":
    cs = run_checks()[0]
    for x in cs:
        print(("ok    " if x.ok else "FAIL  ") + x.name + (f"  [{x.detail}]" if x.detail else ""))
    print(f"{sum(x.ok for x in cs)}/{len(cs)} passed")
    good = all(x.ok for x in cs) and ("--prove" not in sys.argv or prove())
    sys.exit(0 if good else 1)
