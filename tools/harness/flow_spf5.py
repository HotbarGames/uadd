"""Part of flow_spf.py (UADD_ShortestPathForever), kept apart only to keep that file small.

load(c): runs flow_spf4.lua (steps 17-19) and flow_spf5.lua (step 20: the addon's own UI/Broker.lua, its LibDataBroker
launcher's tooltip), and hands step 20 that file, read at run time from the pinned or installed addon (tools/spf_source.py,
addons_path: lesson 58); never kept in the repo. No file: step 20 is a named SKIP.
It runs flow_spf6.lua too (step 21: its section of the shared Forever tracker, on spf/.../Tracker.lua), and
flow_spf7.lua (step 22: the tracker's right-click menu in ForeverCore's own frames, on spf/.../Menu.lua).
flow_spf8.lua: steps 23-25 (its pins' tooltips, the arrow's quest lines, the cast prompt) and 26 (late(): the addon starts late).
MUTANTS: the cuts that must fail steps 20 to 25 (merged into flow_spf.MUTANTS).
"""
import os

from loader import lua_str, read_text

HERE = os.path.dirname(os.path.abspath(__file__))
BROKER = os.path.join("UI", "Broker.lua")
LATE = [False]      # True: the next game's stand-in makes nothing at its load or login (step 26)

MUTANTS = {
    # Chat.lua: U.TipLines no longer watches GameTooltip: its launcher's tooltip stays English
    "brokertips": ("Chat.lua", 'tips = { "GameTooltip" },', "tips = {},", 20),
    # Chat.lua: our words are wanted always: the launcher's tooltip is ours with the module off and the key held
    "brokerheld": ("Chat.lua", "words = TW, wanted = function() return not U.originalShown and ns.On() end",
                   "words = TW, wanted = function() return true end", 20),
    # step 21 (flow_spf6.lua), its tracker section: a text under the section no longer goes to Journey.lua
    "tracker": ("Screen.lua", 'if where == "in" then return ns.Journey.Translate(en) end', "", 21),
    # a line lent to another section (ForeverCore's shared pool) is no longer left as that section set it
    "trackout": ("Screen.lua", 'if not okT or where == "out" then return nil, false end',
                 "if not okT then return nil, false end", 21),
    # blocks lent from the shared pool are no longer walked after its layout: they stay English
    "trackwalk": ("Screen.lua", "    W.Walk(sec)\n", "", 21),
    # a step's "<step>   <time>" row is no longer split at its gap
    "trackgap": ("Journey.lua", "    if find(s, GAP, 1, true) then return Gap(s) end", "", 21),
    # a hazard note's level is no longer read: "<words> <zone> (level <n>)" stays English
    "tracklevel": ("Journey.lua", "        if Level(x) then", "        if false then", 21),
    # "Use <name>" no longer asks the item route only: a zone of the same English would fill it
    "kinded": ("Words.lua", "    if hit then return uk end", "", 21),
    # a distance with tenths ("1.2k yd") is no longer read: the header stays English
    "tenths": ("Journey.lua", "    local d = Tenths(dist)", "    local d = nil", 21),
    # the departures block (lesson 42 again): a row's destination ("<stop>, then <stop>", a zone) is no longer read
    "dockdest": ("Journey.lua", "    local head = Line(h) or Dest(h)", "    local head = Line(h)", 21),
    # a dock's title alone (the block's title), or in a ride's or a step's slot, is no longer read
    "docktitle": ("Journey.lua", "return Part(s) or Dock(s)", "return Part(s)", 21),
    "docked": ("Words.lua", "Places(s) or W.Docked(s) end", "Places(s) end", 21),
    # "<town> <way> tower" stops at "tower" alone; "your corpse" in a name's slot is no longer read
    "docktower": ("Docks.lua", "if town then return town .. COMMA .. w end", "do return town and (town .. COMMA .. w) or nil end", 21),
    "corpse": ("Docks.lua", "Our(inner, OWN) or Dock(inner)", "Dock(inner)", 21),
    # the same step with no colour in its goal pin's tooltip, a town not known yet there: no longer asked again
    "stepwait": ("Docks.lua", "if not uk and Waited() then W.P.asked = true end", "", 23),
    # a departure not seen yet (the whole row in grey) is no longer unwrapped
    "dockgrey": ("Journey.lua", "    if byte(s, 1) == 124 and byte(s, 2) == 99 then", "    if false then", 21),
    # a site known only with its article ("Great Lift": "The Great Lift") is no longer asked so
    "dockthe": ("Docks.lua", '    return Town("The " .. x)', "    return nil", 21),
    # a status with two countdowns ("leaves %s, then %s") is no longer filled: the row stays English
    "clocks": ("Docks.lua", "    if #vals < 2 then return nil end", "    do return nil end", 21),
    # a stop after a comma keeps its capital letter
    "docklower": ("Docks.lua", "    if s then return Lower1(s) end", "    if s then return s end", 21),
    # step 22 (flow_spf7.lua), ForeverCore's own menu: a row's text is no longer hooked, every row stays English
    "popup": ("ForeverMenu.lua", '    hooksecurefunc(row, "SetText", OnText)\n', "", 22),
    # a row's exact text no longer goes first: "Use Hearthstone" goes the "Use <item>" way and stays English
    "popexact": ("ForeverMenu.lua", "return W.P.Exact(en) or W.Translate(en)", "return W.Translate(en)", 22),
    # the hold key no longer gives the menu's English back
    "popheld": ("ForeverMenu.lua", "            elseif not want and t == r[2] then", "            elseif false then", 22),
    # step 23 (flow_spf8.lua), its map pins' tooltips: a dock's name is no longer let in, or no longer read
    "docky": ("Chat.lua", "return W.Maybe(s) or W.Docky(s) end", "return W.Maybe(s) end", 23),
    "landing": ("Docks.lua", "uk = Dock(s) or Landing(s) end", "uk = Dock(s) end", 23),
    # a bare game name on its pin (the owner's town name) is no longer let in; let in with no look at whose pin it is
    "pinname": ("Chat.lua", "(Pin(p) or Capped(p))", "Capped(p)", 23),
    "pinowner": ("Chat.lua", 'rawget(owner, "portal")) then return nil end', 'rawget(owner, "portal")) then return ANYONE end', 23),
    # a status it capitalised in code: no longer let in, or no longer read
    "capgate": ("Chat.lua", "(Pin(p) or Capped(p))", "Pin(p)", 23),
    "capline": ("Chat.lua", "uk = kinds and W.Capital(s)", "uk = nil", 23),
    # a name not known yet is no longer asked again while the tooltip shows
    "pinwait": ("Chat.lua", "Waited = function() return nameWait end", "Waited = function() return false end", 23),
    # step 24, the arrow's quest lines: no longer read by Objectives.lua
    "arrowlines": ("Screen.lua", 'if fs == rawget(p, "Lines") then', "if false then", 24),
    "arrivallines": ("Screen.lua", 'if fs == rawget(p, "ArrivalLines") then', "if false then", 24),
    # asked with no quest id (ClassicUA's own line needs it); a guide's action no longer read; no second ask
    "arrowid": ("Objectives.lua", "U.UALL.Objective(line, id)", "U.UALL.Objective(line)", 24),
    "action": ("Objectives.lua", "    if mine then return uk end\n", "", 24),
    "again": ("Objectives.lua", "            Again(s)\n", "", 24),
    "tries": ("Objectives.lua", "tries >= MAXTRIES or ", "", 24),
    # step 25: the cast prompt is no longer known for its own
    "prompt": ("Screen.lua", 'and not IsText(rawget(f, "Action")) then return end', "then return end", 25),
}
# step 26 (a game where the addon starts late): the layout hook is put in at our start only
LATE_MUTANTS = {
    "latehook": ("Screen.lua", "    if HookLayout then U.SafeCall(HookLayout) end\n", "", 26),
}


def late(check, game, results, prove=False):
    """Step 26 on a game of its own whose stand-in starts late, then (prove) its mutants."""
    def run(cut=None):
        LATE[0] = True
        try:
            c, M, box = game(None, cut)
            return results(M, 26), bool(box.wasCut)
        finally:
            LATE[0] = False
    res, _ = run()
    for name, ok, detail in res:
        check(f"26 {name}", ok, detail)
    for name, (f, old, new, _) in (LATE_MUTANTS if prove else {}).items():
        got, was = run((f, old, new))
        bad = [n for n, ok, _ in got if ok is False]
        check(f"mutant {name}: {f} fix cut, step 26 fails", was and bool(bad), f"cut={was}; failing: {bad[:3]}")


def broker():
    """The addon's UI/Broker.lua as text, or None (no addon, no such file)."""
    try:
        import spf_source as S
        path = os.path.join(str(S.addon_dir()), BROKER)
    except BaseException:  # noqa: BLE001
        return None
    return read_text(path) if os.path.isfile(path) else None


def load(c):
    c.H.spfLate = LATE[0]
    for name in ("flow_spf4.lua", "flow_spf5.lua", "flow_spf6.lua", "flow_spf7.lua", "flow_spf8.lua"):
        c.lua.execute(read_text(os.path.join(HERE, name)))
    code = broker()
    if code is not None:
        c.H.spf.broker = lua_str(code)
