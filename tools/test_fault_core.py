"""UADD/Safe.lua U.Fault, in a real Lua 5.1 VM (lupa): an error of no module (nil key) is counted under "core" with
its record (health.errors, health.errorsLast) and turns nothing off; a module's error keeps its record. One mutant
cuts the core count and wants a case to fail. Alone: python3 -m unittest tools.test_fault_core"""
import os
import sys
import unittest

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from test_box_chars import lua51, read, run  # noqa: E402

SAFE = os.path.join(HERE, "..", "UADD", "Safe.lua")

WORLD = r"""
UADD = { modules = {}, RegisterModule = function() end, Print = function() end }
local U = UADD
function U.DB() if type(UADD_DB) ~= "table" then UADD_DB = {} end return UADD_DB end
CreateFrame = function() return { RegisterEvent = function() end, SetScript = function() end } end
debugstack = function() return "" end
time = function() return 1764806400 end
"""

CASES = r"""
local U = UADD
local out = {}
local function ok(name, v) out[#out + 1] = { name, v and true or false } end
U.version = "t"
U.Fault(nil, "Interface/AddOns/UADD/Walk.lua:1: boom")
local h = U.DB().health or {}
local last = h.errorsLast and h.errorsLast.core or {}
ok("core: an error of no module is counted under core", h.errors and h.errors.core == 1
    and tostring(last.sample):find("boom", 1, true) and last.version == "t")
ok("core: nothing turned off", not U.IsTurnedOff("core") and h.off == nil)
U.Fault("wtw", "x")
h = U.DB().health
ok("module: counted with its record", h.errors.wtw == 1 and h.errorsLast.wtw.at == 1764806400)
return out
"""

MUTANT = ('if not key then pcall(Count, "core", err) return end', "if not key then return end", "core: an error")


@unittest.skipIf(lua51() is None, "lupa (Lua 5.1) is not installed")
class FaultCore(unittest.TestCase):
    def test_cases(self):
        res = run(WORLD, read(SAFE), "Safe.lua", CASES)
        self.assertEqual([n for n, ok in res if not ok], [])
        self.assertEqual(len(res), 3)

    def test_mutant(self):
        safe = read(SAFE).decode("utf-8")
        old, new, case = MUTANT
        self.assertEqual(safe.count(old), 1)
        failed = [n for n, ok in run(WORLD, safe.replace(old, new).encode("utf-8"), "Safe.lua", CASES) if not ok]
        self.assertTrue(any(n.startswith(case) for n in failed), failed)


if __name__ == "__main__":
    unittest.main()
