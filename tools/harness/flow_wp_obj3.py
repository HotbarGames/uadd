"""Quest objective lines whatever draws the tracker (UADD/uall_obj.lua, docs/LESSONS17.md lesson 116).

The owner's tracker is Questie's: UALL Forever hooks no line of the game's own tracker, so there is no hook to borrow.
Its lines ("0/4 <NPC> slain") stayed English for weeks, though both sources know the names. The borrowed hook is a
bonus; the names answer at once. obj 16-20 run the real pinned ClassicUA and UALL Forever, with no tracker line drawn
(the English is the game's own; the Ukrainian is whatever the source says, read from it here):
  obj 16 both: a kill line and both item shapes, with and without the quest's id; 17 ClassicUA alone (UALLF switched
  off, or not there), its quest texts off: English; 18 UALLF alone, its objectives switched off: English; 19 neither:
  English, no wait; 20 combat: a line seen before keeps its Ukrainian with a grown count, a new one with the id is ours
  at once, a new one without it waits and is ours after; 21 UALLF's hook comes later: its line takes the place once and
  stays, in combat with a grown count too, also when the hook is gone again; 22 Waypoint UI over Questie's tracker: the
  pinpoint is ours, held and off English, the quest's id reaches ClassicUA's API; 23 a pin with no name (the client's
  MAP_PIN) in the footer; 24 a goal Shortest Path Forever gave to Waypoint UI: its quest's title or creature; 25 by who gave it.
python3 tools/harness/flow_wp_obj3.py [--prove]   the checks [each step with its fix cut in memory: each must FAIL]
"""
import gc
import os
import sys

import flow_classicua as F
import flow_cua_api as A
import flow_wp
import flow_wp_obj as O
import loader
import session
from flow_wp_texts import module_there, picks, rows, shipped
from loader import lua_str, txt

NPC, ITEM, NEW = "Razormane Dustrunner", "Linen Cloth", "Kobold Vermin"
QUEST = 850                                     # any real quest id: ClassicUA's API then knows the name by its English
NO_LINE = O.UALLF.replace('CreateFrame("Frame", nil, ObjectiveTrackerFrame)', 'CreateFrame("Frame")')
assert NO_LINE != O.UALLF
NAMES = r"""
local N = { ["Zorbel Medic"] = "Зорбельський медик", ["Zorbel Hunter"] = "Зорбельський мисливець",
            ["Zorbel Mage"] = "Зорбельський маг" }
UADD.UALL.Npc = function(en) return N[en], nil end
UADD.UALL.Item = function() return nil end
"""


def ask(c, line, quest=None):
    f = c.lua.eval("function(a, b) local ua, w = UADD.UALL.Objective(a, b) return ua, w and true or false end")
    ua, w = f(lua_str(line), quest)
    return (txt(ua) if ua is not None else None), bool(w)


def name(c, route, en):
    v = F.ask(c, route, en)[0]
    assert v, (route, en)
    return v


def lines(c, quest=None):
    """What the route says for the kill line and both item shapes, and what the names give."""
    got = [ask(c, t, quest) for t in (f"0/4 {NPC} slain", f"1/8 {ITEM}", f"{ITEM}: 1/8")]
    npc, item = name(c, "Npc", NPC), name(c, "Item", ITEM)
    return got, [(f"{npc}: 0/4 вбито", False), (f"1/8 {item}", False), (f"{item}: 1/8", False)]


def sources(check):
    c = A.game(pump=2)
    (a, want), (b, _) = lines(c), lines(c, QUEST)
    miss = ask(c, "0/3 Quobble Snout slain", QUEST)
    check("obj 16: both sources, no tracker line to borrow: kill and item lines ours at once, with the id and without",
          a == want and b == [want[0], want[2], want[2]] and miss[0] is None, (a, b, want, miss))   # its item shape
    c.H.combat = True
    grown = ask(c, f"3/4 {NPC} slain")
    byid, new = ask(c, f"0/6 {NEW} slain", QUEST), ask(c, f"0/6 {NEW} slain")
    c.H.combat = False
    F.wait(c, 1)
    vermin = name(c, "Npc", NEW)
    after = ask(c, f"0/6 {NEW} slain")
    ours = (f"{vermin}: 0/6 вбито", False)
    check("obj 20: combat: a grown count ours, a new line ours by the quest's id, without it a wait, ours after",
          grown == (want[0][0].replace("0/4", "3/4"), False) and byid == ours and new == (None, True) and after == ours,
          (grown, byid, new, after))
    c.lua.execute("UALLFSettingsDB = UALLFSettingsDB or {} UALLFSettingsDB.enabled = false")
    F.wait(c, 1)
    a, want = lines(c)
    c.lua.globals().ClassicUA_Options.translate_quest = False
    F.wait(c, 1)
    off = (ask(c, f"0/4 {NPC} slain"), ask(c, f"0/4 {NPC} slain", QUEST))
    errs = F.uadd_errors(c)
    del c
    c = A.game(uallf=False, pump=2)
    b, want2 = lines(c)
    check("obj 17: ClassicUA alone (UALLF switched off; not there): ours; its quest texts off: a kill line English",
          a == want and b == want2 and off == ((None, False), (None, False)), (a, b, off))
    errs += F.uadd_errors(c)
    del c
    c = A.game(cua=False, pump=2)
    a, want = lines(c)
    c.lua.execute('UALLFSettingsDB = UALLFSettingsDB or {} UALLFSettingsDB["quests.objectives"] = false')
    F.wait(c, 1)
    off = ask(c, f"0/4 {NPC} slain"), ask(c, f"1/8 {ITEM}")
    check("obj 18: UALLF alone, no tracker line: ours; its objectives switched off: English",
          a == want and off == ((None, False), (None, False)), (a, off))
    errs += F.uadd_errors(c)
    del c
    c = A.game(cua=False, uallf=False)
    none = [ask(c, f"0/4 {NPC} slain", q) for q in (None, QUEST)] + [ask(c, f"1/8 {ITEM}")]
    check("obj 19: neither source: English, not a wait", none == [(None, False)] * 3, none)
    errs += F.uadd_errors(c)
    check("obj 16: no UADD errors with the real sources", not errs, errs[:3])
    del c
    gc.collect()


def later(check):
    """obj 21: UADD alone, made-up names; UALLF's stand-in with a tracker line that has no quest yet."""
    c = loader.Client([loader.Addon("UADD", os.path.join(session.REPO, "UADD"), session.FLAVOR)], None, "enUS")
    c.start()
    c.H.pump(60)
    c.lua.execute(O.UALLF.replace("block.id = 77", "WPBLOCK = block").encode("utf-8"))
    c.lua.execute(NAMES.encode("utf-8"))
    first = ask(c, O.EN[0])[0]
    c.lua.execute("WPBLOCK.id = 77")
    F.wait(c, 11)                                              # the next look for a tracker line
    hook = ask(c, O.EN[0])[0]
    c.H.combat = True
    fight = ask(c, "2/2 Zorbel Medic slain")[0]
    c.H.combat = False
    c.lua.execute("WPBLOCK.id = nil")
    F.wait(c, 11)
    last = ask(c, O.EN[0])[0]
    check("obj 21: the names' line at once; UALLF's own once its hook is there, kept from then on",
          (first, hook, fight, last) == ("Зорбельський медик: 1/2 вбито", O.UA[0], O.UA[0].replace("1/2", "2/2"), O.UA[0]),
          (first, hook, fight, last))


def pinpoint(check, p):
    c, M = flow_wp._game(p)
    L = c.lua
    L.execute(NO_LINE.encode("utf-8"))
    L.execute(NAMES.encode("utf-8"))
    L.execute("WPIDS = {} local q = UADD.UALL.cua.QuestLine "
              "UADD.UALL.cua.QuestLine = function(id, en) WPIDS[#WPIDS + 1] = id return q(id, en) end")
    G = L.globals()
    M.track(O.QID, lua_str("Zorbel Errand"))
    G.WPOBJ.quest(L.table_from([lua_str(x) for x in O.EN]))
    en = "\n".join(O.EN)
    ua = "\n".join(("Зорбельський медик: 1/2 вбито", "Зорбельський мисливець: 0/2 вбито", "Зорбельський маг: 0/2 вбито"))
    flow_wp.S.put(M, "pin", "Quix")
    got = flow_wp.S.put(M, "pin", en)
    ids = sorted(set(G.WPIDS.values()))
    M.key(True)
    held = flow_wp.S.t(M, "pin")
    M.key(False)
    let = flow_wp.S.t(M, "pin")
    M.uadd(lua_str("waypointui off"))
    off = flow_wp.S.t(M, "pin")
    M.uadd(lua_str("waypointui on"))
    on = flow_wp.S.t(M, "pin")
    check("obj 22: Waypoint UI over another addon's tracker: ours in a Cyrillic font; held, off: English; ours again",
          (got, held, let, off, on) == (ua, en, ua, en, ua) and M.cyr("pinpoint"), (got, held, let, off, on))
    check("obj 22: the quest's id is passed to ClassicUA's API", ids == [O.QID], ids)
    errs = c.errors()
    check("obj 22: no boxes, no Lua errors", not errs and not session.cyr_boxes(c), (errs[:2], session.cyr_boxes(c)[:2]))


GOAL = r"""
MAP_PIN = "Map Pin"
WPNAV, TomTom = nil, { private = { GetCrazyArrowTarget = function() return WPWAY end } }
WaypointUIAPI = { Navigation = { GetUserNavigation = function() return WPNAV end } }
function WPGOAL(name, flags) WPNAV = name and { name = name, flags = flags } or nil end
function WPARROW(name, from) WPGOAL(name, "TomTom_Waypoint") WPWAY = { 7001, 0, 0, title = name, from = from } end
function WaypointUIAPI.Navigation.NewUserNavigation(o)      -- as the real one: its name is drawn inside the call
    WPGOAL(o.name, o.flags) WUIWaypointFrame.Footer.InfoText:SetText(o.name) end
UADD.UALL.IsAvailable = function() return true end
HARNESS.ns.UADD_WaypointUI.WatchPins()
"""


def goals(check, p):
    """The owner's rows of 2026-12-29: the client's own word for a pin with no name in the footer, and a quest's title
    Shortest Path Forever gave Waypoint UI as its goal (no quest super-tracked). Made-up names."""
    c, M = flow_wp._game(p)
    L, S = c.lua, flow_wp.S
    L.execute(GOAL.encode("utf-8"))
    L.execute(NAMES.encode("utf-8"))
    G, grey = L.globals(), "\n|cff9d9d9d45.2, 61.0|r"
    M.quest(lua_str("Zibble's Lost Glove"), lua_str("Рукавиця Зіббла"))
    M.track(None)
    pin = [S.put(M, "info", "Map Pin"), S.put(M, "pin", "Map Pin" + grey)]
    M.key(True)
    held = S.t(M, "info")
    M.key(False)
    check("obj 23: a pin with no name: the footer and the pinpoint say our word, held: English",
          pin == ["Позначка", "Позначка" + grey] and held == "Map Pin" and S.t(M, "info") == "Позначка", (pin, held))

    def shown(name_, flag):
        G.WPGOAL(lua_str(name_), lua_str(flag) if flag else None)
        M.place(7001 if flag else 7002)             # a kept answer hangs on the map: another map, asked again
        got = [S.put(M, "info", name_), S.put(M, "pin", name_ + grey)]
        S.put(M, "info", "Quix")
        S.put(M, "pin", "Quix")
        return got
    typed, goal = shown("Zibble's Lost Glove", None), [shown(n, "ShortestPathForever") for n in ("Zibble's Lost Glove", "Zorbel Medic", "Quobble Snout")]
    ua = ["Рукавиця Зіббла", "Зорбельський медик", "Quobble Snout"]
    check("obj 24: Shortest Path Forever's goal: a quest's title and a creature ours, an unknown and a typed name kept",
          goal == [[x, x + grey] for x in ua] and typed == ["Zibble's Lost Glove", "Zibble's Lost Glove" + grey],
          (goal, typed))
    en, got = "Zibble's Lost Glove", {}
    M.wait4(True)
    L.execute("UADD.NameForget()")                  # the names core knows it by now
    G.WPGOAL(lua_str(en), lua_str("ShortestPathForever"))
    first = S.put(M, "info", en)
    M.wait4(False)
    M.wait(4)
    check("obj 24: a title not known yet: English, then ours with no new text from the addon",
          (first, S.t(M, "info")) == (en, ua[0]), (first, S.t(M, "info")))
    for who in ("Questie", "TomTom/way", "?", "TomTom/Quix", "OpenMap"):      # one text, one map: only its giver changes
        G.WPARROW(lua_str(en), lua_str(who))
        got[who] = [S.put(M, "pin", "Quix"), S.put(M, "pin", en + grey), S.put(M, "info", "Quix"), S.put(M, "info", en)][1::2]
    check("obj 25: TomTom's arrow through Waypoint UI: an addon's title ours, one the player typed or was sent kept",
          got == {w: [x + grey, x] for w, x in zip(got, (ua[0], en, ua[0], en, en))}, got)
    G.WPGOAL(lua_str(en), None)
    typed = S.put(M, "info", en)
    L.execute('WaypointUIAPI.Navigation.NewUserNavigation({ name = "Zorbel Medic" })')
    api, flag = S.t(M, "info"),[shown(en, f)[0] for f in ("Pathlab_Destination", "GuidePin")]
    check("obj 25: a pin with no flag: ours when an addon gave it through the API; typed, or PathLab's: kept",
          (typed, api, flag) == (en, ua[1], [en, ua[0]]), (typed, api, flag))
    check("obj 24: no Lua errors", not c.errors(), c.errors()[:2])


def run(check, facts=None, cuts=None):
    plain = None
    if cuts:
        plain, loader.read_text = O._cut(cuts)
    try:
        gone = F.missing()
        if gone:
            check("obj: skipped the real sources (not installed: " + ", ".join(gone) + ")", True, "")
        else:
            sources(check)
        later(check)
        src = module_there() and rows()
        p = src and picks(src, *shipped())
        if p:
            pinpoint(check, p)
            goals(check, p)
        else:
            check("obj: skipped (Waypoint UI is not installed or too little shipped)", True, "")
    finally:
        if plain:
            loader.read_text = plain


def run_checks(cuts=None):
    checks = []

    def check(name_, ok, detail=""):
        checks.append(O.Check("wp: " + name_, bool(ok), str(detail)))
    run(check, None, cuts)
    return checks, {}


W, U = "UADD_WaypointUI/Words.lua", "UADD/uall_obj.lua"
NO_BUILD = {U: ("ours, ua, w = w, Build(en)", "ours, ua, w = w, nil, nil")}


def proofs():
    """(step, cuts): each step with its fix taken out, in memory only."""
    return [("obj 16", NO_BUILD), ("obj 17", NO_BUILD), ("obj 18", NO_BUILD), ("obj 22", NO_BUILD),
            ("obj 17", {U: ("U.cua.QuestsOn ~= nil and U.cua.QuestsOn()\n", "true\n")}),        # its option ignored
            ("obj 18", {U: ("then return not Gone() end", "then return true end")}),            # its switch ignored
            ("obj 20", {U: ("if questId ~= nil and", "if false and")}),                         # the API never asked
            ("obj 20", {U: ("if not ua and wait then return nil, true end", "")}),              # a wait kept
            ("obj 21", {U: ("if hit ~= nil and soft[key] then", "if false then")}),             # the hook never asked again
            ("obj 21", {U: ("if ua then Keep(en, ua) return ua end", "if ua then return ua end")}),   # back to ours: flicker
            ("obj 21", {U: ("local key, count = Key(en)\n    if ua and", "local key, count = en, nil\n    if ua and")}),
            ("obj 22", {W: ("pcall(route, part, id)", "pcall(route, part)")}),                  # no id passed
            ("obj 23", {W: ('if en == rawget(_G, "MAP_PIN") then', "if false then")}),
            ("obj 24", {W: ("if isGoal then return", "if false then return")}),                 # the goal never read
            ("obj 24", {W: ("if FLAGS[flag or \"\"] or pin.flags == nil and noted[pin] then", "if true then")}),   # typed too
            ("obj 24", {W: ("if uk or wait then return true, uk, wait end", "if uk then return true, uk end")}),   # wait kept
            ("obj 25", {W: ('if flag == "TomTom_Waypoint" then', "if false then")}),
            ("obj 25", {W: ('tostring(Tracked()) .. ":" .. GoalKey()', "tostring(Tracked())")}),   # one text, another giver
            ("obj 25", {W: ("noted[pin] = true\n", "\n")}),
            ("obj 25", {W: ("then U.SafeCall(ns.Screen.Apply) end      --", "then end --")})]      # drawn inside the call


if __name__ == "__main__":
    if "--prove" in sys.argv:
        bad = 0
        for step, cuts in proofs():
            try:
                cs, _ = run_checks(cuts)
                failed = [x.name for x in cs if x.name.startswith("wp: " + step + ":") and not x.ok]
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
