"""The small Lua world for the name net's checks (tools/test_name_net.py): the real WalkFrames.lua, Missed.lua,
MissedText.lua, NameNet.lua and NameNetText.lua with made-up names (no addon's text), a screen of made-up
frames, and the checks the mutants must fail (found, combat, budget).
"""
import sys
from pathlib import Path

TOOLS = Path(__file__).resolve().parent
ROOT = TOOLS.parent
sys.path.insert(0, str(TOOLS / "harness"))
from loader import lua_runtime  # noqa: E402

LUA = lua_runtime()
CORE = ROOT / "UADD"

WORLD = r'''
UADD = {}
local U = UADD
UADD_DB = {}
STATS = { errors = 0, gets = 0, asks = 0, frames = 0, overflows = 0 }
COMBAT, INSTANCE, WAIT, NOW, CLOCK, COST = false, false, false, 100, 0, 0
function U.DB() return UADD_DB end
function U.Plain(v) return type(v) == "string" and v or nil end
function U.Meta(addon, field) if field == "Version" then return "1.0" end return addon end
function U.Hash(s) local h = 0 for i = 1, #s do h = (h * 31 + s:byte(i)) % 4294967296 end return ("%08x"):format(h) end
function U.Print() end
function U.ReportError(e) STATS.errors = STATS.errors + 1 STATS.err = tostring(e) end
-- As Guard.lua's: the frame's own list calls, which act like the client's (Frame below).
local function Forbidden(f) return type(f) ~= "table" or (f.IsForbidden and f:IsForbidden()) end
function U.Regions(f) if Forbidden(f) or not f.GetRegions then return {} end return { f:GetRegions() } end
function U.Children(f) if Forbidden(f) or not f.GetChildren then return {} end return { f:GetChildren() } end
function wipe(t) for k in pairs(t) do t[k] = nil end return t end
function date() return "2026-12-03" end
function InCombatLockdown() return COMBAT end
function IsInInstance() return INSTANCE end
function GetTime() return NOW end
function debugprofilestop() return CLOCK end
function CreateFrame() STATS.frames = STATS.frames + 1 return {} end
local queue = {}
-- LASTFN: the last function given to a timer (the net's step), for a hook that calls it again (re-entry chaos).
C_Timer = { After = function(sec, fn) LASTFN = fn queue[#queue + 1] = { sec = sec, fn = fn } end }
function RUN(n)                       -- n frames: each runs the timers due, the clock moves on
    for _ = 1, n or 1 do
        local list = queue queue = {}
        for _, t in ipairs(list) do NOW = NOW + math.max(t.sec, 0.02) t.fn() end
    end
end
function PENDING() return #queue end

function FS(text, parent)
    local fs = { text = text, parent = parent, shown = true }
    function fs:GetText()
        STATS.gets = STATS.gets + 1
        CLOCK = CLOCK + COST
        if self.boom then error("odd string") end
        return self.text
    end
    function fs:IsShown() return self.shown end
    function fs:GetParent() return self.parent end
    function fs:GetObjectType() return "FontString" end
    return fs
end
-- The client's C calls hand back at most about 8000 values (Lua 5.1's LUAI_MAXCSTACK): past it a list call fails
-- with a bare "stack overflow", no file:line, as the owner saw it (lesson 73). Counted: never ask for such a list.
local MAXCSTACK, unpack = 8000, unpack or table.unpack
local function Many(list)
    if #list >= MAXCSTACK then STATS.overflows = STATS.overflows + 1 error("stack overflow", 0) end
    return unpack(list)
end
function Frame(name, texts, kids, kind)
    local f = { name = name, regions = {}, children = kids or {}, shown = true, kind = kind or "Frame" }
    function f:GetRegions() return Many(self.regions) end
    function f:GetChildren() return Many(self.children) end
    function f:GetNumRegions() return #self.regions end
    function f:GetNumChildren() return #self.children end
    function f:IsVisible() local o = self while o do if not o.shown then return false end o = o.parent end return true end
    function f:IsShown() return self.shown end
    function f:GetName() return self.name end
    function f:GetObjectType() return self.kind end
    function f:IsForbidden() return false end
    function f:IsProtected() return false, false end
    function f:GetParent() return self.parent end
    for _, t in ipairs(texts or {}) do f.regions[#f.regions + 1] = FS(t, f) end
    for _, c in ipairs(f.children) do rawset(c, "parent", f) end
    if name then _G[name] = f end
    return f
end

-- Made-up names the routes know (each kind its own), and one UI word only the Text route knows.
local KNOWN = {
    Item = { ["Wobbly Cloth"] = "Хитка тканина", ["Shiny Gizmo"] = "Блискучий ґаджет", ["Hidden Thing"] = "Схована річ",
             ["Walk Gem"] = "Камінь ходу", ["Third Stone"] = "Третій камінь" },
    Npc = { ["Zork the Tall"] = "Зорк Високий", ["Bork the Small"] = "Борк Малий" },
    Zone = { ["Quux Vale"] = "Долина Квакс" },
    Spell = {},
    Text = { ["Close"] = "Закрити", ["The Wobbly Hunt"] = "Хитке полювання" },
}
U.UALL = {}
for kind, words in pairs(KNOWN) do
    U.UALL[kind] = function(en)
        STATS.asks = STATS.asks + 1
        if WAIT then return nil, true end
        return words[en]
    end
end
-- Walk.lua as the modules call it: the net wraps it at load and must hand back what it returns.
function U.Walk(spec) return { walked = spec.key } end
'''

SCREEN = r'''
local U = UADD
local btn = Frame(nil, { "Zork the Tall" }, nil, "Button")
local hidden = Frame("FakeHidden", { "Hidden Thing" })
hidden.shown = false
Frame("FakeRoot", { "Wobbly Cloth", "2x Shiny Gizmo - Quux Vale", "Хитка тканина", "Click here to sort",
                    "Close", "Вбити: Bork the Small" }, { btn, hidden })
FakeRoot.btn = btn
Frame("WalkRoot", { "Walk Gem" })
UIParent = Frame("UIParent", {}, { Frame("FakeThirdMain", { "Third Stone" }), Frame("OtherAddonFrame", { "Hidden Thing" }) })
GameTooltip = Frame("GameTooltip", {})
GameTooltip.AddLine = function() end
GameTooltip.shown = false
function GameTooltip:GetOwner() return btn end
function GameTooltip:NumLines() return 2 end
GameTooltipTextLeft1 = FS("Rewards: The Wobbly Hunt", GameTooltip)
GameTooltipTextRight1 = FS("", GameTooltip)
GameTooltipTextLeft2 = FS("Nothing to see", GameTooltip)
GameTooltipTextRight2 = FS("", GameTooltip)
WALK_RESULT = U.Walk({ key = "walked", roots = { "WalkRoot" } })
U.MissedModule("fake", { addon = "FakeAddon", roots = { "FakeRoot" } })
U.MissedModule("walked", { addon = "WalkAddon" })
U.MissedModule("third", { addon = "FakeThird" })
'''


def read(path):
    return Path(path).read_text(encoding="utf-8")


# In the core TOC's order (UADD/UADD.toc).
FILES = ("WalkFrames.lua", "Missed.lua", "MissedText.lua", "NameNet.lua", "NameNetText.lua")
SOURCES = {name: read(CORE / name) for name in FILES}


def world(on=True, over=None, screen=True):
    """A Lua world with the real core files; over: {file name: source} to load instead (a mutant)."""
    over = over or {}
    L = LUA.LuaRuntime(unpack_returned_tuples=True)
    L.execute(WORLD)
    if on:
        L.execute("UADD_DB.missed = { on = true }")
    for name in FILES:
        L.execute(over.get(name, SOURCES[name]))
    if screen:
        L.execute(SCREEN)
    return L


def game(L, key="fake"):
    """{name: (kind, path, whole)} from the saved game bucket of module `key`."""
    out = {}
    db = L.globals().UADD_DB
    mods = db.missed and db.missed.mods
    mod = mods and mods[key]
    bucket = mod and mod.game
    if bucket is None:
        return out
    for _, e in bucket.items():
        out[e.t] = (e.k, e.p, e.w)
    return out


def found_problems(over=None):
    """[problem] when the net misses a name on screen or notes one it must not."""
    L = world(over=over)
    L.execute("RUN(40) GameTooltip.shown = true RUN(10)")
    got, out = game(L), []
    for name in ("Wobbly Cloth", "Shiny Gizmo", "Quux Vale", "Zork the Tall", "The Wobbly Hunt", "Bork the Small"):
        if name not in got:
            out.append("not noted: " + name)
    for name in ("Hidden Thing", "Close", "Хитка тканина", "Click here to sort"):
        if name in got:
            out.append("noted, but must not be: " + name)
    if "Walk Gem" not in game(L, "walked"):
        out.append("a root given to U.Walk was not read")
    if set(game(L, "third")) != {"Third Stone"}:
        out.append("roots by folder name: %s" % sorted(game(L, "third")))
    return out


def combat_problems(over=None):
    L = world(over=over)
    L.execute("COMBAT = true RUN(30)")
    out = []
    if L.globals().STATS.gets or game(L):
        out.append("read %d texts in combat" % L.globals().STATS.gets)
    L.execute("COMBAT = false INSTANCE = true RUN(30)")
    if L.globals().STATS.gets or game(L):
        out.append("read texts in an instance")
    L.execute("INSTANCE = false RUN(30)")
    if "Wobbly Cloth" not in game(L):
        out.append("nothing read after combat")
    return out


ODD = r'''
-- Lesson 73: odd frames beside plain ones, each throwing the bare "stack overflow" the client gives.
local function Throw() error("stack overflow", 0) end
local many = {}
for i = 1, 8000 do many[i] = {} end
local big = Frame("OddBig", {}, many)                          -- its list call fails in the client
local loop = Frame(nil, { "Shiny Gizmo" }, { Frame(nil, { "Bork the Small" }) })
loop.GetRegions = Throw                                        -- an addon's hook that looped: its child still read
local texts = Frame(nil, { "Quux Vale", "Hidden Thing", "Zork the Tall" })
texts.regions[1].GetText = Throw                               -- a text's read throws: its siblings still read
texts.regions[2].IsShown = Throw
local weird = Frame(nil, { "Walk Gem" })
setmetatable(weird, { __index = Throw })                       -- any missing field throws: the frame is skipped
Frame("OddRoot", { "Wobbly Cloth" }, { big, loop, texts, weird })
GameTooltip = Frame("GameTooltip", {})
GameTooltip.AddLine = function() end
GameTooltip.GetOwner = Throw                                   -- the tooltip's read throws: skipped, the walk goes on
UADD.MissedModule("odd", { addon = "OddAddon", roots = { "OddRoot" } })
'''


def odd_problems(over=None):
    """[problem] when an odd frame or text stops the net, hides its neighbours, or the client is asked for a list it
    cannot hand back (lesson 73). The owner's chat showed "UADD NameNet: stack overflow" and the net went off."""
    L = world(over=over, screen=False)
    L.execute(ODD + "RUN(40)")
    g, out = L.globals(), []
    if g.STATS.overflows:
        out.append("asked the client %d times for a list of 8000 or more (it fails there)" % g.STATS.overflows)
    running, broken = g.UADD.NameNet.State()[:2]
    if broken or not running or g.STATS.errors:
        out.append("an odd frame turned the net off: %s" % g.STATS.err)
    got = game(L, "odd")
    for name in ("Wobbly Cloth", "Bork the Small", "Zork the Tall"):
        if name not in got:
            out.append("not noted beside an odd frame: " + name)
    for name in ("Quux Vale", "Hidden Thing", "Walk Gem"):
        if name in got:
            out.append("noted, but its read threw: " + name)
    if g.PENDING() != 1:
        out.append("%d timers pending, not 1" % g.PENDING())
    return out


def reentry_problems(over=None):
    """[problem] when a step runs inside a step. Chaos: an addon's hook on every text's GetText calls the net's
    timer step again (LASTFN), as a hook that leads back into our code would (lesson 73)."""
    L = world(over=over, screen=False)
    L.execute(r'''
        local kids = {}
        for i = 1, 150 do kids[i] = Frame(nil, { "Row " .. i }) end
        kids[#kids + 1] = Frame(nil, { "Wobbly Cloth" })
        for _, k in ipairs(kids) do
            local fs = k.regions[1]
            local get = fs.GetText
            fs.GetText = function(self) if LASTFN then LASTFN() end return get(self) end
        end
        Frame("LoopRoot", {}, kids)
        UADD.MissedModule("loop", { addon = "LoopAddon", roots = { "LoopRoot" } })
        MOST = 0                -- each nested step starts a timer chain of its own: they multiply, so stop at once
        for _ = 1, 20 do RUN(1) MOST = math.max(MOST, PENDING()) if MOST > 1 then break end end
    ''')
    g, out = L.globals(), []
    if g.MOST > 1:
        out.append("a step ran inside a step: %d timers pending at once" % g.MOST)
    running, broken = g.UADD.NameNet.State()[:2]
    if broken or not running or g.STATS.errors:
        out.append("re-entry turned the net off: %s" % g.STATS.err)
    if g.UADD.NameNet.stats.odd:
        out.append("re-entry skipped %d frames or texts: %s" % (g.UADD.NameNet.stats.odd, g.UADD.NameNet.stats.why))
    if "Wobbly Cloth" not in game(L, "loop"):
        out.append("not noted under a re-entrant hook: Wobbly Cloth")
    return out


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
