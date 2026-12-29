"""U.Regions and U.Children (UADD/Guard.lua) on a frame too big to list (lesson 73 again, Road to Sixty, 2026-12-03).

The owner's long journey gave Road to Sixty's map a path layer of thousands of line regions. Past about 8000 values
the client's list call throws a bare "stack overflow" (Lua 5.1 LUAI_MAXCSTACK); the core walker listed with
`{ f:GetRegions() }`, so each walk of the map was one error and the fifth turned the module off.

The real Guard.lua, FontObject.lua, ButtonFont.lua, WalkFrames.lua, Walk.lua and the module's own Screen.lua run in
the small world of tools/test_walk_shapes.py (made-up words only), with frames whose list call throws as the
client's does. Under the map: a layer of 9000 lines, a frame whose list call throws though it is small (another
addon's hook that calls itself), one whose count throws, one of 9000 child frames, then frames with our texts. Five
walks and the gear card's search over UIParent (9000 children) must give no error, no list over the cap, and our
texts in Ukrainian. Mutants: the old list, no count, no pcall around the count or the list, the cap's edge."""
import sys
import unittest
from pathlib import Path

TOOLS = Path(__file__).resolve().parent
ROOT = TOOLS.parent
sys.path.insert(0, str(TOOLS))
from test_walk_shapes import CORE, LUA, WALK_WORLD, raw, read_text  # noqa: E402

FILES = ["Access.lua", "Guard.lua", "FontObject.lua", "ButtonFont.lua", "WalkFrames.lua", "WalkJob.lua", "WalkFan.lua", "Walk.lua"]   # TOC order
SCREEN = ROOT / "UADD_RoadToSixty" / "Screen.lua"

WORLD = r'''
local U = UADD
STATS.overflows, STATS.reports = 0, 0
FAULTS = {}
function U.Fault(key, err) FAULTS[#FAULTS + 1] = tostring(key) .. ": " .. tostring(err) end
function U.ReportError() STATS.reports = STATS.reports + 1 end
local hooks = {}
function U.OnNewFrame(fn) hooks[#hooks + 1] = fn return true end
function NEWFRAME(...) for _, fn in ipairs(hooks) do fn(...) end end
function U.HookScript(f, s, fn) f:HookScript(s, fn) return true end
function U.CalledFrom() return true end
function U.Missed() end
function CreateFrame() return { RegisterEvent = function() end, SetScript = function() end } end   -- Guard.lua's own
-- The client's list call: past about 8000 values its C stack overflows, a bare message with no file or line.
local function Many(list)
    if #list >= 8000 then STATS.overflows = STATS.overflows + 1 error("stack overflow", 0) end
    return unpack(list)
end
function CFrame(regions, children, name, parent)
    local f = Frame("Frame", regions, children, name)
    f.parent = parent
    function f:GetRegions() return Many(self.regions) end
    function f:GetChildren() return Many(self.children) end
    function f:GetNumRegions() return #self.regions end
    function f:GetNumChildren() return #self.children end
    function f:GetParent() return self.parent end
    function f:IsVisible() return true end
    function f:IsForbidden() return false end
    return f
end
function Many9000(one) local t = {} for i = 1, 9000 do t[i] = one end return t end
LINE = { GetObjectType = function() return "Line" end }
NS = { On = function() return ON end, WordsWanted = function() return ON and not UADD.originalShown end,
    Journal = { Read = function() return nil, false end },
    Words = { Translate = function(en) return WORDS[en] end, Waited = function() return false end } }
function NS.Guard(fn)
    return function(...)
        local ok, err = pcall(fn, ...)
        if not ok then FAULTS[#FAULTS + 1] = "module: " .. tostring(err) end
    end
end
'''

SCENARIO = r'''
local out = {}
local function want(c, msg) if not c then out[#out + 1] = msg end end
local U = UADD
ON = true
local first, second, third, fourth = FS("Hello"), FS("Close"), FS("Wipe"), FS("Hello")
local layer = CFrame(Many9000(LINE), {})                         -- the path layer: 9000 lines
local pins = CFrame({}, Many9000(CFrame({}, {})))                -- 9000 child frames
local looping = CFrame({ FS("Hello") }, { CFrame({}, {}) })     -- small, but its list calls throw (a hook that loops)
function looping:GetRegions() error("stack overflow", 0) end
function looping:GetChildren() error("stack overflow", 0) end
local odd = CFrame({ FS("Hello") }, {})                         -- its count throws
function odd:GetNumRegions() error("count", 0) end
function odd:GetNumChildren() error("count", 0) end
local edge = CFrame({}, {})                                      -- exactly the cap: listed
for i = 1, 3999 do edge.regions[i] = LINE end
edge.regions[4000] = third
local plain = Frame("Frame", { fourth }, {})                     -- no count methods (an old mock): listed, under pcall
function plain:GetRegions() return unpack(self.regions) end
function plain:GetChildren() return unpack(self.children) end
local content = CFrame({}, { layer, pins, looping, odd, CFrame({ first }, {}), edge, plain })
RoadToSixtyJourneyFrame = CFrame({ second }, { content }, "RoadToSixtyJourneyFrame")
UIParent = CFrame({}, Many9000(CFrame({}, {})), "UIParent")
NS.Screen.Install()
for _ = 1, 5 do NS.Screen.Later() TICK() end                      -- five walks turned the module off
NEWFRAME("DressUpModel", nil, CFrame({}, {}, nil, UIParent))    -- its gear card: a search of UIParent next frame
TICK()
want(#FAULTS == 0 and STATS.reports == 0, "no error: " .. table.concat(FAULTS, " | ") .. " reports " .. STATS.reports)
want(STATS.overflows == 0, "never a list over the cap: " .. STATS.overflows)
want(first.text == "Привіт" and first.font == "CYR", "a text after the layer: " .. first.text .. " " .. first.font)
want(second.text == "Закрити", "the map's own text: " .. second.text)
want(third.text == "Стерти", "a frame of exactly the cap is walked: " .. third.text)
want(fourth.text == "Привіт", "a frame with no count is walked: " .. fourth.text)
local ok, err = pcall(function()
    want(#U.Regions(layer) == 0 and #U.Children(pins) == 0 and #U.Regions(looping) == 0 and #U.Children(odd) == 0,
        "over the cap, a throw: an empty list")
    want(#U.Regions(edge) == 4000 and #U.Regions(plain) == 1, "the cap and no count: listed")
    want(#U.Regions(nil) == 0 and #U.Children("x") == 0, "not a frame: an empty list")
end)
want(ok, "U.Regions or U.Children threw: " .. tostring(err))
return out
'''


def overflow(srcs=None):
    srcs = srcs or {}
    L = LUA.LuaRuntime(unpack_returned_tuples=True, encoding="latin-1")
    L.execute(raw(WALK_WORLD))
    L.execute(raw(WORLD))
    load = L.eval("function(src, name, ...) return assert(loadstring(src, name))(...) end")
    for name in FILES:              # read_text gives the bytes as latin-1, as the Lua state takes them
        load(srcs.get(name) or read_text(CORE / name), "@UADD/" + name)
    load(read_text(SCREEN), "@UADD_RoadToSixty/Screen.lua", "UADD_RoadToSixty", L.globals().NS)
    out = L.execute(raw(SCENARIO))
    return [out[i].encode("latin-1").decode("utf-8", "replace") for i in range(1, len(out) + 1)]


def caught(file, old, new):
    src = read_text(CORE / file)
    if old not in src:
        return f"{old!r} not in {file}"
    try:
        found = overflow({file: src.replace(old, new, 1)})
    except Exception as e:          # a mutant that breaks the file fails too
        found = [str(e)]
    return None if found else "survived"


@unittest.skipIf(LUA is None, "lupa is not installed")
class Overflow(unittest.TestCase):
    def test_big_frames(self):
        self.assertEqual(overflow(), [])

    def test_mutants_fail(self):
        old = "if Forbidden(f) or not f.Get{0} then return {{}} end return {{ f:Get{0}() }}"
        mutants = {
            "old regions": ('function U.Regions(f) return List(f, "GetNumRegions", "GetRegions") end',
                            "function U.Regions(f) " + old.format("Regions") + " end"),
            "old children": ('function U.Children(f) return List(f, "GetNumChildren", "GetChildren") end',
                             "function U.Children(f) " + old.format("Children") + " end"),
            "no count": ("if type(n) == \"number\" and n > U.MAX_KIDS then return nil end", ""),
            "cap edge": ("n > U.MAX_KIDS", "n >= U.MAX_KIDS"),
            "count pcall": ("local ok, get = pcall(Reader, f, count, read)", "local ok, get = true, Reader(f, count, read)"),
            "list pcall": ("return Pack(pcall(get, f))", "return { get(f) }"),
        }
        for name, (o, n) in mutants.items():
            with self.subTest(name):
                self.assertIsNone(caught("Guard.lua", o, n), name)


if __name__ == "__main__":
    unittest.main()
