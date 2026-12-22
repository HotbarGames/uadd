"""UADD_WhatsTraining, 12.1.1's recipe sources (flow_whatstraining.py runs it after game A).

What's Training? 12.1.1 shows a recipe's sources in a popup (named, made on first open from a template: its
title is no CreateFontString, so only Screen.lua's ROOTS reach it), a pins window and a map pane (nameless frames
on UIParent: Unnamed.lua marks each by a title only it shows; rows made later under them are found through
Own.lua's ancestor test), and its map marks' tooltips (lines on the game tooltip from its own file: ns.Tips).
The English comes from the installed addon's Localization.lua (by its locale keys), never from this file.

Steps: on, each text ours in a Cyrillic font; another addon's nameless window with one of its labels stays
English; the hold key: the English in our font; released: ours; "/uadd whatstraining off": the English in the
addon's own font; "on": ours again. The mark tooltip: our lines under the source's name.

  python3 tools/harness/flow_whatstraining_reach.py --prove: each mutant cuts one part of the reach and wants
  its step to fail (`roots`: no ROOTS entry; `unnamed`: no MarkUnnamed call; `ancestor`: no ancestor test).
"""
import gc
import os
import re
import sys

import flow_whatstraining as fw
from flow_whatstraining_texts import NAME
from loader import lua_str, txt

KEYS = {"sources": "SOURCES", "pins": "RECIPE_SOURCE_PINS_TITLE", "nomap": "RECIPE_SOURCE_MAP_UNAVAILABLE",
        "shift": "RECIPE_SOURCE_HOLD_SHIFT", "remove": "RECIPE_SOURCE_CTRL_CLICK_REMOVE",
        "recipe": "RECIPE_SOURCE_MARK_RECIPE", "showmap": "RECIPE_SOURCE_SHOW_MAP"}
NAME_UK = "Квікс"

LUA = r"""
local H = HARNESS
local R = {}
H.wtr = R
local function S() return rawget(_G, "WhatsTrainingStandIn") end
function R.feed(k, v) WhatsTrainingStandInFeed[k] = v end
local fs = {}
function R.make(label)
    local quiet = H.quietTemplates
    H.quietTemplates = true                         -- template labels made as the client makes them (no Lua call)
    S().Sources()
    H.quietTemplates = quiet
    fs.sources = S().sources.Title
    fs.showmap = S().sources.map:GetFontString()
    fs.pins = S().Pins().title
    fs.nomap = S().Pane().message
    fs.pinrow = S().Row(S().pins, label)
    fs.stranger = S().Stranger(label).fs
    H.wt.wait(0.2)
    fs.panerow = S().Row(S().pane, label)          -- a row made after the pane was marked
    H.wt.wait(0.2)
end
function R.state()
    local t = {}
    for k, f in pairs(fs) do
        t[k] = (f:GetText() or "") .. "\1" .. (UADD.IsCyrFont((f:GetFont())) and "1" or "0")
    end
    return t
end
function R.markTip(name, ...)
    for i = 1, 4 do local l = rawget(_G, "GameTooltipTextLeft" .. i) if l then l:SetText("") end end
    S().MarkTip(name, ...)
    local out = {}
    for i = 1, 1 + select("#", ...) do
        local l = rawget(_G, "GameTooltipTextLeft" .. i)
        out[i] = (l and l:GetText() or "") .. "\1" .. (l and UADD.IsCyrFont((l:GetFont())) and "1" or "0")
    end
    return out
end
"""


def english():
    """{role: What's Training?'s English} read from the installed addon by locale key (its enUS block is first)."""
    with open(os.path.join(fw.addon_folder(), "Localization.lua"), encoding="utf-8") as f:
        src = f.read()
    out = {}
    for role, key in KEYS.items():
        m = re.search(r"\b" + key + r'\s*=\s*"((?:[^"\\]|\\.)*)"', src)
        if not m:
            raise ValueError(f"{key} not in What's Training?'s Localization.lua")
        out[role] = m.group(1)
    return out


def _state(c):
    got = {}
    for k, v in c.H.wtr.state().items():
        text, cyr = txt(v).split("\1")
        got[txt(k)] = (text, cyr == "1")
    return got


def _pre(en, cut=None):
    def pre(c, M):
        c.lua.execute(LUA)
        for k in ("sources", "pins", "nomap", "showmap"):
            c.H.wtr.feed(k, lua_str(en[k]))
        c.H.wtr.feed("zone", lua_str(NAME))
        if cut:                         # a mutant: one part of the reach cut out as the file loads
            file, old, new = CUTS[cut]
            M.addCut(lua_str(cut), lua_str(file), lua_str(old), lua_str(new))
            M.cut = lua_str(cut)
            c.H.boxQuiet = True         # a mutant's boxes are its point, not a finding
    return pre


ROWS = ("sources", "showmap", "pins", "nomap", "pinrow", "panerow")


def windows(check, c, M, p, en):
    """The window step (2 checks); True when both pass."""
    c.H.wtr.make(lua_str(p["label"]))
    eng = {"sources": en["sources"], "showmap": en["showmap"], "pins": en["pins"], "nomap": en["nomap"], "pinrow": p["label"],
           "panerow": p["label"]}
    ours = {k: fw._want(M, v) for k, v in eng.items()}
    on = _state(c)
    ok_on = all(on[k] == (ours[k], True) for k in ROWS) and on["stranger"] == (p["label"], False) and \
        all(ours[k] and ours[k] != eng[k] for k in ROWS)
    M.key(True)
    held = _state(c)
    M.key(False)
    back = _state(c)
    M.uadd("whatstraining off")
    off = _state(c)
    M.uadd("whatstraining on")
    M.wait(0.2)
    again = _state(c)
    ok_cycle = (all(held[k] == (eng[k], True) for k in ROWS) and all(back[k] == (ours[k], True) for k in ROWS)
                and all(off[k] == (eng[k], False) for k in ROWS) and all(again[k] == (ours[k], True) for k in ROWS)
                and all(s["stranger"] == (p["label"], False) for s in (held, back, off, again)))
    bad = {k: on[k] for k in on if k in ROWS and on[k] != (ours[k], True)}
    check("recipe sources: popup title and its template button (ROOTS), pins window title and its later row (nameless, by its title), the "
          "map pane's line and a later row: ours in a Cyrillic font; another addon's nameless window English",
          ok_on, bad or on.get("stranger"))
    check("recipe sources: held, the English in our font; released, ours; off, the English in its own font; "
          "on, ours again (another addon's window English throughout)", ok_cycle,
          {k: (held[k], off[k], again[k]) for k in ROWS if (held[k], off[k], again[k]) !=
           ((eng[k], True), (eng[k], False), (ours[k], True))})
    return ok_on and ok_cycle


def tooltip(check, c, M, en):
    """The map mark's tooltip: our lines under the source's name, through ns.Tips (no code of the reach)."""
    want_shift, want_remove = fw._want(M, en["shift"]), fw._want(M, en["remove"])
    recipe_en = en["recipe"] % NAME
    t = c.H.wtr.markTip(lua_str(NAME), lua_str(recipe_en), lua_str(en["shift"]), lua_str(en["remove"]))
    got = [txt(t[i]).split("\1") for i in range(1, 5)]
    lines = [(t, cyr == "1") for t, cyr in got]
    ok = (lines[2] == (want_shift, True) and lines[3] == (want_remove, True) and want_shift and want_remove
          and lines[1][1] and NAME_UK in lines[1][0] and NAME not in lines[1][0])
    check("map mark tooltip: its recipe line (with the recipe's name from the game names), its hint lines: ours, "
          "in our font", ok, lines)


def game(check, p, cut=None):
    en = english()
    c, M = fw._game([fw._stand_in(), fw._addon("UADD"), fw._addon(fw.MODULE)], "enUS", p, pre=_pre(en, cut))
    M.names(lua_str(NAME), lua_str(NAME_UK))
    ok = windows(check, c, M, p, en)
    if cut is None:
        tooltip(check, c, M, en)
        fw._errors(c, check, "recipe sources")
    return c, M, ok


def run(check, p):
    c, M, _ = game(check, p)
    del c, M
    gc.collect()


CUTS = {
    # the popup's ROOTS entry gone: its template title is never walked
    "roots": ("Screen.lua", '"WhatsTrainingCraftingPage",\n    "WhatsTrainingRecipeSources" }',
              '"WhatsTrainingCraftingPage" }'),
    # no look for a nameless window of its own: the pins window and the map pane stay English
    "unnamed": ("Screen.lua", "local top = ns.Own.MarkUnnamed(f)", "local top = nil"),
    # no ancestor test: frames under a marked window (the pins header, rows made later) are not its
    "ancestor": ("Own.lua", "        if owned[p] then                                -- an ancestor already known",
                 "        if false then"),
}


def prove():
    import flow_whatstraining_objs as fo
    p = fo._setup()
    if not p:
        print("skipped: What's Training? or our Ukrainian is missing, nothing to prove")
        return 0
    bad = []
    for name in CUTS:
        c, M, ok = game(lambda *_: None, p, name)
        cut = bool(M.wasCut)
        print(("ok    " if cut and not ok else "FAIL  ") + f"cut {name}: cut={cut}, recipe-sources step ok={ok}")
        if not (cut and not ok):
            bad.append(name)
        del c, M
        gc.collect()
    print(f"{len(CUTS) - len(bad)}/{len(CUTS)} cuts break their step")
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(prove())
