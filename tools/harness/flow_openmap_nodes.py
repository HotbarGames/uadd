"""UADD_OpenMap's flight master tooltip on the World Map (UADD_OpenMap/Nodes.lua through Tooltip.lua), on a light game
(UADD + the OpenMap stand-in with its node pins, tools/harness/openmap/Flights.lua + the module):

- line 1, the node's name ("<place>, <zone>"): each comma part through UADD.UALL.Zone; all known: Ukrainian in our
  font; one unknown (or an answer with Latin in it): the whole name English; a "wait" is not kept; an answer is
  kept by its text (a second hover asks nothing);
- the "From %s: about %s" line: Ukrainian when its slot (a node's short name) has a Ukrainian answer, else the
  whole line English (the slot is not free);
- the same name on a tooltip of a frame that is no node pin: left as it is (known by its source);
- held: English on both, released: ours; off: English and the lines' own font; on with no Cyrillic font taking:
  the whole English; a font again: ours.
- another addon's line on a map pin (Shortest Path's «<name> · <title>») drawn in ClassicUA's font, which has the dot:
  our font has none, so the line gets it with the dot swapped, also in combat and on a second Show; a player's note
  too, and nothing else in the note changes (docs/LESSONS8.md lesson 70, the owner's record of 2026-12-28).
Made-up nodes and words (no game names of ours).

  python3 tools/harness/flow_openmap_nodes.py [--prove]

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
PREFIX = "openmap nodes: "

LUA = r"""
local H, ns, U = HARNESS, HARNESS.ns.UADD_OpenMap, UADD
local M = H.om
local X = { asks = 0, ready = false }
H.omn = X
local function Cyr(fs) return U.IsCyrFont((fs:GetFont())) and true or false end
local WORDS = { ["Wobble Rest"] = "Хиткий Спочинок", ["Wobble Vale"] = "Хиткий Дол", ["Gizmo Post"] = "Пост Ґізмо",
                ["Gizmo Hills"] = "Ґізмо Hills" }   -- an answer with Latin in it: never shown
U.UALL.Zone = function(en)
    X.asks = X.asks + 1
    if en == "Quiet Perch" then if X.ready then return "Тихий Сідал" end return nil, true end
    return WORDS[en]
end
-- No Cyrillic font takes (a failed fix): ns.Fonts.Shared says no while X.nofont.
local shared = ns.Fonts.Shared
ns.Fonts.Shared = function(...) if X.nofont then return false end return shared(...) end
function X.tip(node, selected) OpenMapStandIn.NodeTip(node, selected) M.wait(0.1) end
function X.other(t) OpenMapStandIn.OtherTip(t) M.wait(0.1) end
function X.line(i)
    local fs = _G["GameTooltipTextLeft" .. i]
    return fs:GetText() or "", Cyr(fs)
end
function X.boxes() return table.concat(H.cyrBoxes(3), " | ") end
-- Boxes of a character our file lacks ("glyph U+00B7") on the tooltip's lines.
function X.glyphs()
    local out = {}
    for i = 1, GameTooltip:NumLines() do out[#out + 1] = H.boxGlyph(_G["GameTooltipTextLeft" .. i]) or nil end
    return table.concat(out, " | ")
end
-- ClassicUA's override_system_fonts: its own file on the tooltip's font object (Cyrillic and the dot, not a file of ours).
function X.classicua(on)
    X.font = X.font or { GameTooltipText:GetFont() }
    GameTooltipText:SetFont(on and "Interface\\AddOns\\ClassicUA\\assets\\frizqt_ua.ttf" or X.font[1], X.font[2], X.font[3])
end
function X.note(t) OpenMapStandIn.OtherTip("x") OpenMapStandIn.other.data = t and { note = t } or nil if t then X.other(t) end end
function X.again() GameTooltip:Show() M.wait(0.1) end
function X.fight(on) M.combat(on) end
function X.count() return U.OpenMapTooltip.Count() end
function X.key(down) M.key(down) M.wait(0.3) end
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
    X = c.H.omn

    def line(i):
        t, cyr = X.line(i)
        return txt(t), cyr
    X.tip(901)
    t, cyr = line(1)
    boxes = txt(X.boxes())
    check("1 name, every part known: Ukrainian in a Cyrillic font, no boxes",
          t == "Хиткий Спочинок, Хиткий Дол" and cyr and not boxes, [t, cyr, boxes])
    X.asks = 0
    X.tip(901)
    check("2 the same node again: kept by its text, no look-up", X.asks == 0 and line(1)[0] == "Хиткий Спочинок, Хиткий Дол",
          [X.asks, line(1)[0]])
    X.tip(902)
    t = line(1)[0]
    check("3 one part with no clean answer (Latin in it): the whole name English", t == "Gizmo Post, Gizmo Hills", t)
    X.tip(904)
    t = line(1)[0]
    check("4 one part unknown: the whole name English", t == "Slow Landing, Wobble Vale", t)
    X.tip(903)
    first = line(1)[0]
    X.ready = True
    X.tip(903)
    t, cyr = line(1)
    check("5 a wait: English, not kept; the next hover: Ukrainian", first == "Quiet Perch" and t == "Тихий Сідал" and cyr,
          [first, t, cyr])
    X.tip(901, 903)
    t, cyr = line(3)
    check("6 From line, the slot known: Ukrainian in a Cyrillic font", t == "Звідки: Тихий Сідал, близько 5:00" and cyr,
          [t, cyr])
    X.tip(901, 904)
    t = line(3)[0]
    check("7 From line, the slot unknown: the whole line English", t == "From Slow Landing: about 5:00", t)
    X.other("Wobble Rest, Wobble Vale")
    t = line(1)[0]
    check("8 a node's name on a frame that is no node pin: left as it is", t == "Wobble Rest, Wobble Vale", t)
    X.tip(901, 903)
    X.key(True)
    held = [line(1)[0], line(3)[0]]
    X.key(False)
    (t1, c1), (t3, c3) = line(1), line(3)
    boxes = txt(X.boxes())
    check("9 held: English on both; released: Ukrainian in our font",
          held == ["Wobble Rest, Wobble Vale", "From Quiet Perch: about 5:00"]
          and [t1, t3] == ["Хиткий Спочинок, Хиткий Дол", "Звідки: Тихий Сідал, близько 5:00"] and c1 and c3 and not boxes,
          [held, t1, t3, c1, c3, boxes])
    c.H.om.uadd(lua_str("openmap off"))
    c.H.om.wait(0.3)
    (t1, c1), (t3, c3) = line(1), line(3)
    check("10 off: English on every line (L's too) in their own font, none counted",
          [t1, t3, line(2)[0]] == ["Wobble Rest, Wobble Vale", "From Quiet Perch: about 5:00", "Learned"]
          and not c1 and not c3 and X.count() == 0, [t1, t3, c1, c3, X.count(), line(2), line(4)])
    X.nofont = True
    c.H.om.uadd(lua_str("openmap on"))
    c.H.om.wait(0.3)
    X.tip(901, 903)
    (t1, c1), (t3, c3) = line(1), line(3)
    boxes = txt(X.boxes())
    check("11 on, but no Cyrillic font took: the whole English on both, never boxes",
          [t1, t3] == ["Wobble Rest, Wobble Vale", "From Quiet Perch: about 5:00"] and not boxes, [t1, t3, boxes])
    X.nofont = False
    X.tip(901, 903)
    (t1, c1), (t3, c3) = line(1), line(3)
    check("12 a font again: Ukrainian in our font",
          [t1, t3] == ["Хиткий Спочинок, Хиткий Дол", "Звідки: Тихий Сідал, близько 5:00"] and c1 and c3, [t1, t3])
    X.classicua(True)
    X.other(lua_str("Хиткий Гном · Tailor"))
    t, cyr = line(1)
    boxes = txt(X.glyphs()) or txt(X.boxes())
    check("13 another addon's line with a dot, in ClassicUA's font: no box for the dot", t == "Хиткий Гном, Tailor" and cyr
          and not boxes, [t, cyr, boxes])
    X.note(lua_str("Level 25 · Вивчено"))
    X.again()
    t, cyr = line(1)
    boxes = txt(X.glyphs()) or txt(X.boxes())
    check("14 a player's note with a dot, shown twice: only the dot changes, no box", t == "Level 25, Вивчено" and cyr
          and not boxes, [t, cyr, boxes])
    X.note(None)
    X.fight(True)
    X.other(lua_str("Хиткий Гном · Tailor"))
    t, cyr = line(1)
    boxes = txt(X.glyphs()) or txt(X.boxes())
    check("15 the same line in combat: no box for the dot", t == "Хиткий Гном, Tailor" and cyr and not boxes, [t, cyr, boxes])
    X.fight(False)
    X.other(lua_str("Wobble · Tailor"))
    t = line(1)[0]
    check("16 an English line with a dot: as it is", t == "Wobble · Tailor", t)
    X.classicua(False)
    errs = c.errors()
    check("no Lua errors", not errs, "; ".join(f"{w}: {m[:160]}" for w, m, _ in errs[:3]))
    return checks, {}                      # (checks, facts), as every segment flow (jobs.segment_job)


MUTANTS = {
    # The whole name asked as one: the sources know each part alone, so it stays English.
    "split": ("Nodes.lua", "        local j = en:find(SEP, i, true)\n", "        local j = nil\n", "1 "),
    # Kept answers gone: each hover asks again.
    "memo": ("Nodes.lua", "    if kept then return kept end\n", "", "2 "),
    # An answer with Latin in it taken: a half name.
    "latin": ("Nodes.lua", "uk == \"\" or U.HasLatin(uk) or", "uk == \"\" or", "3 "),
    # One unknown part kept in English: a half name.
    "whole": ("Nodes.lua", "        if not uk then return nil end", "        uk = uk or en:sub(i, j and j - 1 or -1)", "4 "),
    # The From line not through Nodes.From: whole English though its slot is known.
    "from": ("Tooltip.lua", "local from = not mine and node and ns.Nodes.From(t)", "local from = nil", "6 "),
    # Line 1 by its words, not its source: any tooltip's English name on the map is changed.
    "source": ("Tooltip.lua", 'elseif node and i == 1 and side == "Left" and t == node then',
               'elseif i == 1 and side == "Left" and type(t) == "string" and not t:find(CYR) then', "8 "),
    # No English back while held.
    "held": ("Tooltip.lua", "            if now == r.uk then fs:SetText(r.en) end\n", "", "9 "),
    # Not ours again on release.
    "release": ("Tooltip.lua", "            fs:SetText(r.uk)\n", "", "9 "),
    # L's lines of a node pin not put back: off leaves «Вивчено» in our font (its font cannot go back over Cyrillic).
    "keys": ("Tooltip.lua", "if (node or launcher and i > 1) and", "if (launcher and i > 1) and", "10 "),
    # No font for the name: Ukrainian left in a font with no Cyrillic.
    "nofont": ("Tooltip.lua", "                        fs:SetText(t)                    -- no font", "                        -- no font", "11 "),
    # No font for the From line: its English rebuilt from ours, a half line.
    "fromfont": ("Tooltip.lua", "local en = fromEn or ns.Locale.English(now)", "local en = ns.Locale.English(now)", "11 "),
    # Our font on a line with a dot, the dot left: a box.
    "dot": ("Tooltip.lua", "    if UADD.Glue.Once(fs) and mine then", "    if mine then", "13 "),
    # The same in combat only.
    "dotfight": ("Tooltip.lua", "elseif Take(fs, mine) then", "elseif ns.Fonts.Shared(fs) then", "15 "),
    # The note's swapped text not known on its second Show: half of it translated.
    "noted": ("Tooltip.lua", " or t == noted[fs]", "", "14 "),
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
        print(("proof ok  " if failed else "PROOF BAD ") + f"openmap nodes {name}: " + "; ".join(failed)[:300])
    return good


if __name__ == "__main__":
    cs = run_checks()[0]
    for x in cs:
        print(("ok    " if x.ok else "FAIL  ") + x.name + (f"  [{x.detail}]" if x.detail else ""))
    print(f"{sum(x.ok for x in cs)}/{len(cs)} passed")
    good = all(x.ok for x in cs) and ("--prove" not in sys.argv or prove())
    sys.exit(0 if good else 1)
