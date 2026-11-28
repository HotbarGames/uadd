"""Steps 14-19 of flow_dj_pvp.py: the review of 2026-11-28 (each fix of UADD_DungeonJournal's PvP.lua, Whole.lua,
Head.lua and ui/strings_pvp.lua), with their mutants. Read by flow_dj_pvp_review.lua, which flow_dj_pvp.py loads
after flow_dj_pvp.lua.
  14 P.Slot throws: the line whole English, the error counted (UADD.Safe, lesson 19)
  15 no word of ours for the Malcin line (an NPC's name, lesson 9), no dead keys
  16 each slot asks the route of its own kind (lesson 20): an item, an NPC, a place or an NPC
  17 a battleground's name while Search.lua searches in Ukrainian: lower case, its capitals back on the row
  18 P.Redraw keeps the page's scroll, and draws nothing while the journal is closed
  19 another addon's wrappers on ours, then off and on: no loop (lesson 37), no error
"""
import json
import subprocess
import sys

from loader import lua_str, txt

CAP = 60      # seconds for one game in its own process (a game takes about 3); a mutant over it loops: caught


def capped(flow, step, name=None):
    """flow_dj_pvp.reach() in its own process (`flow --reach STEP [NAME]`), so a mutant that loops (the loopwhole
    one did, 2026-11-28) cannot hang the run. None: over CAP."""
    cmd = [sys.executable, flow, "--reach", str(step)] + ([name] if name else [])
    try:
        out = subprocess.run(cmd, capture_output=True, text=True, timeout=CAP).stdout
    except subprocess.TimeoutExpired:
        return None
    line = [x for x in out.splitlines() if x.startswith("REACH ")]
    return json.loads(line[-1][6:]) if line else (False, False, ["no result: " + out[-300:]])

# name: (file, old text, new text, the step that must fail); flow_dj_pvp.py adds them to its MUTANTS
MUTANTS = {
    # P.Slot not under UADD.Safe: its error reaches the journal, uncounted
    "safe": ("Whole.lua", 'local Slot = UADD.Safe("dj", function(out, key, ...) return ns.PvP.Slot(out, key, origL, English, ...) end)',
             "local function Slot(out, key, ...) return ns.PvP.Slot(out, key, origL, English, ...) end", 14),
    # a fix that threw gives FDJ's half line
    "fallback": ("Whole.lua", "    if type(whole) == \"string\" then return whole end\n",
                 "    if true then return type(whole) == \"string\" and whole or out end\n", 14),
    # our word for a line that is an NPC's name
    "malcin": ("ui/strings_pvp.lua", "    RFD_MALCIN_PLACES = ", '    RFD_KILL_MALCIN = "Вбийте посла",\n    RFD_MALCIN_PLACES = ', 15),
    # every slot asks every map and the Item route (the old PartUk)
    "kinds": ("PvP.lua", "    item = function(p) return ns.Names.Item(p) or Route(\"Item\", p) end,\n"
              "    npc = function(p) return ns.Names.Boss(p) or Route(\"Npc\", p) end,\n",
              "    item = function(p) return ns.Names.Boss(p) or ns.Names.Item(p) or Route(\"Item\", p) end,\n"
              "    npc = function(p) return ns.Names.Boss(p) or ns.Names.Item(p) or Route(\"Item\", p) end,\n", 16),
    # the name in its capitals while the search is folded
    "fold": ("PvP.lua", "    local shown, low = pcall(ns.Content.Show, uk)\n    return shown and type(low) == \"string\" and low or uk\n",
             "    return uk\n", 17),
    # OpenPvPRewards puts the scroll at the top
    "scroll": ("PvP.lua", "            scroll:SetVerticalScroll(at)\n", "            local _ = at\n", 18),
    # a page IsShown in a closed journal drawn again
    "visible": ("PvP.lua", "    if Seen(page) and type(fdj.IsPvPRewardsShown)", "    if type(fdj.IsPvPRewardsShown)", 18),
    # an Install after an off with another addon's wrapper on ours takes that wrapper as FDJ's own: a loop
    "loopname": ("PvP.lua", "        origName = origName or fdj.PvPBattlegroundName\n",
                 "        origName = fdj.PvPBattlegroundName\n", 19),
    "loopwhole": ("Whole.lua", "    had = had or fdj[name]\n", "    had = fdj[name]\n", 19),
    "loophead": ("Head.lua", "orig[name], fdj[name] = orig[name] or fdj[name], wrap", "orig[name], fdj[name] = fdj[name], wrap", 19),
}

DROPPED = ("RFD_KILL_MALCIN", "PVP_ARENA_TEXT", "PVP_Q_INSIGNIA", "PVP_STANDING_NOW")


def review(s, P):
    """Yields (step, name, ok, detail) for steps 14-19."""
    s.new_errors()
    gizmo = "Wobbly Gizmo"
    ran, out, counted, off = (list(P.slotThrows(lua_str(gizmo))) + [None] * 4)[:4]
    out = txt(out)
    s.new_errors()        # (the error it threw on purpose)
    ok = bool(ran) and bool(out) and gizmo in out and not P.cyr(lua_str(out)) and int(counted or 0) == 1 and not off
    yield 14, "P.Slot throws: the line whole English, the error counted (UADD.Safe)", ok, (ran, out, counted, off)
    ours = {k: txt(P.ours(k)) for k in DROPPED if P.ours(k) is not None}
    malcin = txt(P.line("RFD_KILL_MALCIN"))
    ok = not ours and bool(malcin) and not P.cyr(lua_str(malcin))
    yield 15, "no word of ours with an NPC's name, no dead keys; the Malcin line English", ok, (ours, malcin)
    item, npc = "Штуковина", "Дивак"
    got = [txt(x) if x is not None else "" for x in (list(P.kinds(lua_str(gizmo), lua_str(item), lua_str(npc))) +
                                                     [None] * 9)[:9]]

    def has(line, word):
        return word in line and not P.half(lua_str(line))

    def eng(line):
        return bool(line) and not P.cyr(lua_str(line))
    ok = has(got[0], item) and has(got[1], npc) and has(got[2], npc) \
        and has(got[3], item) and eng(got[4]) and eng(got[5]) \
        and eng(got[6]) and has(got[7], npc) and has(got[8], npc)
    yield 16, "each slot asks its own kind: an item, an NPC, a place or an NPC", ok, got
    uk = "Тестова Долина"
    low, back, fold = (txt(x) for x in (list(P.folded("WSG", lua_str(uk))) + [""] * 3)[:3])
    ok = low == fold and low != uk and back == uk
    yield 17, "a battleground's name in a Ukrainian search: lower case, its capitals back on the row", ok, \
        (low, back, fold)
    kept, calls, still, closed = (list(P.redraw()) + [None] * 4)[:4]
    ok = kept == 120 and int(calls or 0) == 0 and bool(still) and bool(closed)
    yield 18, "a redraw keeps the scroll; none while the journal is closed", ok, \
        {"scroll": kept, "calls": calls, "page shown": still, "journal closed": closed}
    wrapped = P.stack()
    s.uadd("dj off")
    s.pump(10)
    s.uadd("dj on")
    s.pump(20)
    loops, bg, rank = (txt(x) for x in (list(P.calls()) + [""] * 3)[:3])
    errs = s.new_errors()
    ok = int(wrapped or 0) >= 5 and not loops and bool(bg) and bool(rank) and not errs
    yield 19, "another addon's wrappers on ours, off, on: no loop, no error", ok, \
        {"wrapped": wrapped, "loops": loops, "bg": bg, "rank": rank, "errors": errs[:3]}
