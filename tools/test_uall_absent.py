"""A name source that surely never comes gives a plain miss, which callers keep; one that may still come gives
"not now" (UADD/uall.lua Absent; docs/LESSONS3.md lesson 34 "no kept wait", LESSONS4.md lesson 40; the
Mastercraft line of tools/test_load_bench_mods.py).

The real uall.lua and uall_cua.lua run here in a small Lua world (no game). UALL Forever not loaded:
- logged in, not load-on-demand, no ClassicUA: a plain miss (nil, no wait), so Mastercraft keeps it;
- before login, UALL Forever load-on-demand, or no IsAddOnLoadOnDemand to ask: "not now";
- ClassicUA loaded but off (translate_zone false, disable_all_translation, dev_mode): "not now", since its option
  can be turned on without a /reload; then on: ClassicUA's word, no "not now" left in anyone's cache.
The mutants take each part out (in memory) and want a case to fail.

python3 -m unittest tools.test_uall_absent
"""
import os
import sys
import unittest

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.dirname(HERE)
sys.path.insert(0, os.path.join(HERE, "harness"))
from loader import lua_runtime  # noqa: E402

LUA = lua_runtime()
UALL = os.path.join(REPO, "UADD", "uall.lua")
CUA = os.path.join(REPO, "UADD", "uall_cua.lua")

# All names made up. LOADED: addon -> true; LOD: UALLF load-on-demand; NOLOD: no IsAddOnLoadOnDemand at all.
WORLD = r'''
LOGGED, LOADED, LOD, NOW = true, {}, false, 100
local scripts = {}
function hooksecurefunc(obj, name, fn)
    local old = obj[name]
    obj[name] = function(...) old(...) fn(...) end
end
function debugstack() return "Interface/AddOns/ClassicUA/scripts/frame_hooks.lua:870" end
local function FontString()
    local fs = {}
    function fs.SetText(self, t) self.text = t end
    function fs.IsForbidden() return false end
    return fs
end
function CreateFrame()
    local f = { Hide = function() end, RegisterEvent = function() end }
    function f.CreateFontString() return FontString() end
    function f.SetScript(_, _, fn) scripts[#scripts + 1] = fn end
    return f
end
C_Timer = { After = function(_, fn) fn() end }
C_AddOns = { IsAddOnLoaded = function(n) return LOADED[n] == true, LOADED[n] == true end,
             IsAddOnLoadOnDemand = function(n) return n == "UALLF" and LOD end }
function IsLoggedIn() return LOGGED end
function GetTime() return NOW end
function InCombatLockdown() return false end
function wipe(t) for k in pairs(t) do t[k] = nil end return t end
ClassicUA_Options = {}
ZoneTextString = FontString()
local WORDS = { Durotar = "Дуротар", ["Wobbly Gizmo Vale"] = "Хиткий Ґизмо-дол" }
hooksecurefunc(ZoneTextString, "SetText", function(self, t)
    if LOADED.ClassicUA and WORDS[t] then self:SetText(WORDS[t]) end
end)
UADD = { Meta = function() return "1.0" end }
function FIRE() for _, fn in ipairs(scripts) do fn() end end
function ASK(en) local ua, wait = UADD.UALL.Zone(en) return ua or false, wait or false end
'''


def world(uall, cua, setup):
    L = LUA.LuaRuntime(unpack_returned_tuples=True)
    L.execute(WORLD)
    L.execute(setup)
    L.execute(uall)
    L.execute(cua)
    L.execute("FIRE()")
    return L


def read(path):
    with open(path, encoding="utf-8") as f:
        return f.read()


# (name, setup Lua, then Lua run before the ask or "", want (Ukrainian or False, wait))
CASES = [
    ("no source, logged in", "", "", (False, False)),
    ("before login", "LOGGED = false", "", (False, True)),
    ("UALL Forever load-on-demand", "LOD = true", "", (False, True)),
    ("no IsAddOnLoadOnDemand", "C_AddOns.IsAddOnLoadOnDemand = nil IsAddOnLoadOnDemand = nil", "", (False, True)),
    ("ClassicUA loaded, translate_zone off", "LOADED.ClassicUA = true ClassicUA_Options.translate_zone = false", "",
     (False, True)),
    ("ClassicUA loaded, all off", "LOADED.ClassicUA = true ClassicUA_Options.disable_all_translation = true", "",
     (False, True)),
    ("ClassicUA loaded, dev mode", "LOADED.ClassicUA = true ClassicUA_Options.dev_mode = true", "", (False, True)),
    ("ClassicUA turned on live", "LOADED.ClassicUA = true ClassicUA_Options.translate_zone = false",
     "ASK('Wobbly Gizmo Vale') ClassicUA_Options.translate_zone = nil", ("Хиткий Ґизмо-дол", False)),
    ("ClassicUA on, a name it lacks", "LOADED.ClassicUA = true", "", (False, False)),
]


def problems(uall, cua):
    out = []
    for name, setup, before, want in CASES:
        L = world(uall, cua, setup)
        if before:
            L.execute(before)
        en = "Nope Glade" if "lacks" in name or want == (False, False) else "Wobbly Gizmo Vale"
        got = tuple(L.eval(f"ASK({en!r})"))
        if got != want:
            out.append(f"{name}: got {got}, want {want}")
    return out


MUTANTS = {
    "classicua off kept": ('or Loaded() or Loaded("ClassicUA") then', "or Loaded() then"),
    "no lod function": ('return type(lod) == "function" and not lod("UALLF")', 'return not (lod and lod("UALLF"))'),
    "absent always": ("local ok, gone = pcall(Absent)", "local ok, gone = true, true"),
    "absent never": ("local ok, gone = pcall(Absent)", "local ok, gone = true, false"),
}


@unittest.skipIf(LUA is None, "lupa is not installed")
class Absent(unittest.TestCase):
    def test_cases(self):
        self.assertEqual(problems(read(UALL), read(CUA)), [])

    def test_mutants_fail(self):
        src = read(UALL)
        for name, (old, new) in MUTANTS.items():
            with self.subTest(mutant=name):
                self.assertIn(old, src, f"{name}: uall.lua changed; update this mutant")
                self.assertTrue(problems(src.replace(old, new, 1), read(CUA)), f"{name}: no case failed")


if __name__ == "__main__":
    unittest.main()
