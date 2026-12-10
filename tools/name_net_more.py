"""More of the name net's checks (tools/test_name_net.py), in the Lua world of tools/name_net_world.py: the step's
clock budget and the lent frames (NameNetLent.lua: popups and menus a module's window opened).
"""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from name_net_world import game, world  # noqa: E402


def budget_problems(over=None):
    """Each GetText costs 0.25 ms on the clock: a 2 ms step reads a few, never the whole window at once."""
    L = world(over=over, screen=False)
    L.execute(r'''
        local kids = {}
        for i = 1, 200 do kids[i] = Frame(nil, { "Row text " .. i }) end
        Frame("BigRoot", {}, kids)
        UADD.MissedModule("big", { addon = "BigAddon", roots = { "BigRoot" } })
        COST = 0.25
        PER = {}
        RUN(1)                                     -- the start timer: the first step
        for i = 1, 200 do local was = STATS.gets RUN(1) PER[#PER + 1] = STATS.gets - was end
    ''')
    per = list(L.globals().PER.values())
    out = []
    if max(per) > 10:
        out.append("one step read %d texts (budget 2 ms = about 8)" % max(per))
    if sum(per) < 200:
        out.append("the pass did not finish over many frames: %d of 200" % sum(per))
    return out


# Lent frames (NameNetLent.lua: popups and menus a module's window opened). U.Popups and the game menu manager as the
# client and Popups.lua have them, in short; hooksecurefunc as a post-hook. Loaded before the core files.
LENT_PRE = r'''
local unpack = unpack or table.unpack
function hooksecurefunc(t, name, fn)
    HOOKS = (HOOKS or 0) + 1
    local old = t[name]
    t[name] = function(...) local r = { old(...) } fn(...) return unpack(r) end
end
UADD.Popups = { Register = function() return true end }
MENU_OPEN = nil
MGR = { OpenMenu = function(self, owner) MENU_OPEN = MENU end,
        OpenContextMenu = function(self, owner) MENU_OPEN = MENU end,
        GetOpenMenu = function() return MENU_OPEN end }
Menu = { GetManager = function() return MGR end }
'''

LENT_SCREEN = r'''
local U = UADD
local btn = Frame(nil, { "Plain row" }, nil, "Button")
Frame("LentRoot", {}, { btn })
LentRoot.btn = btn
U.MissedModule("lent", { addon = "LentAddon", roots = { "LentRoot" } })
U.MissedModule("pfx", { addon = "PfxAddon", roots = {} })
U.Popups.Register("lent", { names = { LENT_CONFIRM = true } })
U.Popups.Register("pfx", { prefix = "lentpfx_" })
local row = Frame(nil, {}, nil, "Button")
Frame("StaticPopup1", { "Wobbly Cloth" }, { row }).which = "LENT_CONFIRM"
GameTooltip = Frame("GameTooltip", {})           -- shown, owned by the popup's button
GameTooltip.AddLine = function() end
function GameTooltip:GetOwner() return row end
function GameTooltip:NumLines() return 1 end
GameTooltipTextLeft1 = FS("Rewards: The Wobbly Hunt", GameTooltip)
Frame("StaticPopup2", { "Quux Vale" }).which = "LENTPFX_ASK"
Frame("StaticPopup3", { "Hidden Thing" }).which = "SOMEONE_ELSES"
Frame("DropDownList1", { "Zork the Tall" }).dropdown = btn
Frame("DropDownList2", { "Shiny Gizmo" }).dropdown = Frame(nil, {})
MENU = Frame(nil, { "Bork the Small" })
MGR:OpenMenu(btn)
'''


def lent_problems(over=None, odd=""):
    """[problem] when a popup, list or menu a module's window opened is not read as its own, or another's is.
    odd: Lua run after the screen is made (chaos: throwing frames, odd `which`, huge counts)."""
    L = world(over=over, screen=False, pre=LENT_PRE)
    L.execute(LENT_SCREEN)
    L.execute(odd)
    L.execute("RUN(40)")
    lent, pfx, out = game(L, "lent"), game(L, "pfx"), []
    for name in ("Wobbly Cloth", "Zork the Tall", "Bork the Small"):
        if name not in lent:
            out.append("not noted: " + name)
    if "The Wobbly Hunt" not in lent:
        out.append("not noted: The Wobbly Hunt (a popup row's tooltip)")
    if "Quux Vale" not in pfx:
        out.append("not noted: Quux Vale (a popup by name start)")
    for name in ("Hidden Thing", "Shiny Gizmo"):
        if name in lent or name in pfx:
            out.append("noted, but another's: " + name)
    g = L.globals()
    if g.UADD.NameNet.State()[1] or g.STATS.errors:
        out.append("the net turned off: %s" % g.STATS.err)
    return out
