"""Part of flow_spf.py (UADD_ShortestPathForever), kept apart only to keep that file small.

load(c): runs flow_spf4.lua (steps 17-19) and flow_spf5.lua (step 20: the addon's own UI/Broker.lua, its LibDataBroker
launcher's tooltip), and hands step 20 that file, read at run time from the pinned or installed addon (tools/spf_source.py,
addons_path: lesson 58); never kept in the repo. No file: step 20 is a named SKIP.
It runs flow_spf6.lua too (step 21: its section of the shared Forever tracker, on spf/.../Tracker.lua).
MUTANTS: the cuts that must fail step 20 or 21 (merged into flow_spf.MUTANTS).
"""
import os

from loader import lua_str, read_text

HERE = os.path.dirname(os.path.abspath(__file__))
BROKER = os.path.join("UI", "Broker.lua")

MUTANTS = {
    # Chat.lua: U.TipLines no longer watches GameTooltip: its launcher's tooltip stays English
    "brokertips": ("Chat.lua", 'tips = { "GameTooltip" },', "tips = {},", 20),
    # Chat.lua: our words are wanted always: the launcher's tooltip is ours with the module off and the key held
    "brokerheld": ("Chat.lua", "words = W, wanted = function() return ns.WordsWanted() end",
                   "words = W, wanted = function() return true end", 20),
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
}


def broker():
    """The addon's UI/Broker.lua as text, or None (no addon, no such file)."""
    try:
        import spf_source as S
        path = os.path.join(str(S.addon_dir()), BROKER)
    except BaseException:  # noqa: BLE001
        return None
    return read_text(path) if os.path.isfile(path) else None


def load(c):
    for name in ("flow_spf4.lua", "flow_spf5.lua", "flow_spf6.lua"):
        c.lua.execute(read_text(os.path.join(HERE, name)))
    code = broker()
    if code is not None:
        c.H.spf.broker = lua_str(code)
