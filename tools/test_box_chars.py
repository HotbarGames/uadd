"""UADD/BoxChars.lua, the per-character box detector (lesson 75), in a real Lua 5.1 VM (lupa) with a small stand-in of
the client's fonts: a character a file lacks draws one fixed-width box (BOX at size 20, scaled); real letters that are
exactly box-wide (ties: Ч, ы, Ç in the Cyrillic file at every size, ¤ only at size 12) and a mark the glyph record
measured real (–) and a letter box-wide only alone, not as a run (№: pixel rounding), must not report; a family font
object draws Cyrillic through its Cyrillic member. Each mutant cuts one part and wants a case to fail.
U.Fault's "core" count (UADD/Safe.lua): tools/test_fault_core.py.
Alone: python3 -m unittest tools.test_box_chars
"""
import os
import unittest

HERE = os.path.dirname(os.path.abspath(__file__))
SRC = os.path.join(HERE, "..", "UADD", "BoxChars.lua")
GUARD = os.path.join(HERE, "..", "UADD", "BoxGuard.lua")

WORLD = r"""
BOX = 13.87
CYR, LAT, RUS, ARN = "Fonts\\FRIZQT___CYR.TTF", "Fonts\\FRIZQT__.TTF", "Fonts\\RUSONLY.TTF", "Fonts\\ARIALN.TTF"
local UKR = { [0x404] = 1, [0x406] = 1, [0x407] = 1, [0x454] = 1, [0x456] = 1, [0x457] = 1, [0x490] = 1, [0x491] = 1 }
local function latin(cp) return (cp >= 0x20 and cp < 0x7F) or (cp >= 0xC0 and cp <= 0xFF and cp ~= 0xD7 and cp ~= 0xF7)
    or cp == 0x2013 end
local function cyr(cp) return cp >= 0x410 and cp <= 0x44F end
FILES = {
    [LAT] = function(cp) return latin(cp) end,
    [CYR] = function(cp, size)
        if cp == 0x427 or cp == 0x44B or cp == 0xC7 or cp == 0x2013 then return "tie" end
        if cp == 0xA4 then return size == 12 and "tie" or true end
        if cp == 0x2116 then return "round" end      -- № rounds to the box's width alone, not as a run
        return latin(cp) or cyr(cp) or UKR[cp] ~= nil
    end,
    [RUS] = function(cp) return latin(cp) or cyr(cp) end,
    [ARN] = function(cp) return latin(cp) or cyr(cp) or UKR[cp] ~= nil or cp == 0xB7 end,
}
local function W1(file, size, cp, n)
    local has = FILES[file] and FILES[file](cp, size)
    if has == "round" then return BOX * size / 20 + (n > 1 and 0.05 or 0) end
    if has == "tie" or not has then return BOX * size / 20 end
    return (6 + cp % 7) * size / 20 + 0.37
end
function Decode(ch)
    local a, n = ch:byte(1), #ch
    if n == 1 then return a end
    local cp = a % (n == 2 and 32 or n == 3 and 16 or 8)
    for i = 2, n do cp = cp * 64 + ch:byte(i) % 64 end
    return cp
end

MEASURES, WRITES, LOCKED_READS = 0, 0, 0
local FS = {}
FSMT = { __index = FS }
LOCKED = { __index = FS, __newindex = {} }
function FS:SetFont(p, s, f)
    if rawget(self, "mine") then WRITES = WRITES + 1 end
    if not FILES[p] then return end
    self.path, self.size, self.flags, self.hand = p, s, f or "", true
end
function FS:SetFontObject(o)                 -- a file set by hand stays over any object (lesson 44)
    if rawget(self, "mine") then WRITES = WRITES + 1 end
    self.obj = o
    if not self.hand then self.path, self.size, self.flags = o.file, o.size, o.flags end
end
function FS:GetFont() if self.throws then error("odd font") end return self.path, self.size, self.flags end
function FS:GetFontObject()
    if getmetatable(self) == LOCKED then LOCKED_READS = LOCKED_READS + 1 error("Use of function is disallowed") end
    return self.obj
end
function FS:SetText(t)
    if rawget(self, "mine") then WRITES = WRITES + 1 end
    if self.probe and t ~= "" then MEASURES = MEASURES + 1 end
    self.text = t
end
function FS:GetText() return self.text end
function FS:GetUnboundedStringWidth()
    local w, t, pat = 0, (self.text:gsub("||", "|")), "[%z\1-\127\194-\244][\128-\191]*"
    local _, n = t:gsub(pat, "")
    for ch in t:gmatch(pat) do
        local cp, file = Decode(ch), self.path
        if self.obj and not self.hand and self.obj.cyr and cp >= 0x400 and cp <= 0x4FF then file = self.obj.cyr end
        w = w + W1(file, self.size, cp, n)
    end
    return w
end

local OBJ = { __index = { GetFont = function(o) return o.file, o.size, o.flags end,
    GetName = function(o) return o.name end } }
GameFontNormal = setmetatable({ name = "GameFontNormal", file = LAT, size = 12, flags = "", cyr = CYR }, OBJ)

function Text(text, path, size, locked, obj)
    local fs = { mine = true, text = text, path = path, size = size or 12, flags = "", name = "TestFrame" }
    if obj then fs.obj, fs.path, fs.size = obj, obj.file, obj.size end
    return setmetatable(fs, locked and LOCKED or FSMT)
end

CreateFrame = function()
    return { Hide = function() end, CreateFontString = function()
        return setmetatable({ probe = true, text = "", size = 12, flags = "" }, FSMT) end }
end
time = function() return 1764806400 end
TIMERS, COMBAT = {}, false
C_Timer = { After = function(_, f) TIMERS[#TIMERS + 1] = f end }
function RunTimers() local t = TIMERS TIMERS = {} for _, f in ipairs(t) do f() end end
InCombatLockdown = function() return COMBAT end

UADD = { version = "t" }
local U = UADD
function U.DB() if type(UADD_DB) ~= "table" then UADD_DB = {} end return UADD_DB end
function U.Plain(v) return type(v) == "string" and v or nil end
function U.Locked(fs) local mt = getmetatable(fs) return type(mt) == "table" and type(rawget(mt, "__newindex")) == "table" end
function U.SafeFontObject(fs)
    local o = fs:GetFontObject()
    if type(o) == "table" and rawget(_G, o.name) == o then return o end
end
function U.SetFontObject(fs, o) fs:SetFontObject(o) return true end
function U.BoxSample(fs) return tostring(rawget(fs, "name") or "?") .. ": " .. tostring(fs.text) end
"""

CASES = r"""
local U = UADD
local out = {}
local function ok(name, v) out[#out + 1] = { name, v and true or false } end
RECORD = { fonts = { [CYR] = { box = 13.87, w = "8211:9.4 183:13.87 1063:13.87" } } }
local function Reset() UADD_DB = { health = { glyphs = RECORD } } U.BoxCharsForget() MEASURES = 0 end
local function Keys()
    local n, list = 0, {}
    for k, e in pairs(UADD_DB.health.boxchars or {}) do n = n + 1 list[k] = e end
    return n, list
end
local function Only(text, path, key, obj)
    Reset()
    U.BoxChars(Text(text, path, 12, false, obj), nil, "wtw")
    local n, list = Keys()
    return n == 1 and list[key] ~= nil, list
end

Reset()
local n = U.BoxChars(Text("Чат · Показати", CYR), nil, "wtw")
local _, list = Keys()
local e = list["FRIZQT___CYR.TTF|U+00B7"]
ok("a mark our file lacks (·) is found, with its record", n == 1 and e and e.n == 1 and e.ch == "·" and e.mod == "wtw"
    and e.where:find("TestFrame", 1, true) and e.font == "FRIZQT___CYR.TTF" and e.size == 12 and e.at == 1764806400)
ok("tie letter Ч (box-wide in a file with Cyrillic) is no box", list["FRIZQT___CYR.TTF|U+0427"] == nil)
Reset()
U.BoxChars(Text("Привіт ы", CYR))
ok("tie letter ы is no box", (Keys()) == 0)
Reset()
U.BoxChars(Text("Ça Привіт", CYR))
ok("tie letter Ç (a file with Latin-1 letters) is no box", (Keys()) == 0)
Reset()
U.BoxChars(Text("¤ Привіт", CYR, 12))
ok("second size: ¤ box-wide only at size 12 is no box", (Keys()) == 0)
Reset()
U.BoxChars(Text("Привіт – так", CYR))
ok("glyph record: – measured real there is no box", (Keys()) == 0)
Reset()
U.BoxChars(Text("Привіт № 5", CYR))
ok("rounding tie: № box-wide alone but not as a run is no box", (Keys()) == 0)
local yes, l2 = Only("Привіт світ", LAT, "FRIZQT__.TTF|U+041F")
ok("one key for a file without any Cyrillic, marked all", yes and l2["FRIZQT__.TTF|U+041F"].all == true)
Reset()
U.BoxChars(Text("Їжак і єнот", RUS))
local c, l3 = Keys()
ok("Ukrainian letters a Russian-only file lacks are found, its other letters not",
    c == 3 and l3["RUSONLY.TTF|U+0407"] and l3["RUSONLY.TTF|U+0456"] and l3["RUSONLY.TTF|U+0454"])
ok("family object: Cyrillic through its Cyrillic member is no box, its · is",
    (Only("Привіт · ок", nil, "GameFontNormal|U+00B7", GameFontNormal)))
Reset()
local row = Text("Меню · пункт", CYR, 12, true)
U.BoxChars(row)
ok("menu row: no font object read on it, its file judged", LOCKED_READS == 0 and (Keys()) == 1)
ok("read only: no text or font of a looked-at text was changed", WRITES == 0)

Reset()
U.BoxChars(Text("Сховати · Показати", CYR))
MEASURES = 0
U.BoxChars(Text("Сховати · Показати", CYR))
ok("cache: the same font and characters are not measured again", MEASURES == 0)

local arrows = { "Стрілки" }
for cp = 0x2190, 0x21D5 do arrows[#arrows + 1] = string.char(0xE2, 0x80 + math.floor(cp / 64) % 64, 0x80 + cp % 64) end
local many = table.concat(arrows, " ")
Reset()
U.BoxChars(Text(many, CYR))
ok("budget: one look measures little", MEASURES > 0 and MEASURES <= 30)
for _ = 1, 40 do U.BoxChars(Text(many, CYR)) end
local k = Keys()
ok("cap: at most 50 keys, the rest counted", k == 50 and (UADD_DB.health.boxcharsMore or 0) > 0)

Reset()
local odd = Text("Привіт", CYR)
odd.throws = true
local fine = true
for _, args in ipairs({ { nil }, { {} }, { odd }, { Text("\208 Привіт \255\254 \226\130", CYR) },
    { Text("x", CYR), 5 }, { 5, "Привіт" } }) do
    local s, r = pcall(U.BoxChars, args[1], args[2])
    fine = fine and s and type(r) == "number"
end
local s2 = pcall(U.BoxCharsSoon, nil)
ok("odd input: never throws, gives a number", fine and s2)

Reset()
U.BoxChars(Text("Hello · world", CYR))
ok("English text: not looked at, nothing measured", MEASURES == 0 and UADD_DB.health.boxlook == nil)
Reset()
U.BoxChars(Text("Привіт", CYR), nil, "wtw")
U.BoxChars(Text("Привіт", CYR), nil, "wtw")
U.BoxChars(Text("Привіт", CYR))
local look = UADD_DB.health.boxlook
ok("look counts: texts and per module", look and look.texts == 3 and look.mods.wtw == 2 and look.version == "t")

Reset()
local tip = Text("Підказка · рядок", CYR)
U.BoxCharsSoon(tip, "wtw")
local before = (Keys())
RunTimers()
ok("soon: looked at one frame later", before == 0 and (Keys()) == 1)
Reset()
COMBAT = true
U.BoxCharsSoon(tip, "wtw")
RunTimers()
COMBAT = false
ok("soon: never in combat", (Keys()) == 0)
Reset() for _ = 1, 61 do U.BoxCharsSoon(Text("Привіт", CYR)) end RunTimers() local l1 = UADD_DB.health.boxlook.texts RunTimers()
ok("soon: 60 a frame, the rest the next frame (none dropped)", l1 == 60 and UADD_DB.health.boxlook.texts == 61)
return out
"""

MUTANTS = {
    "ukr": ("if lacks == nil or not UKR[cp] then return lacks end", "if lacks == nil then return lacks end",
            "tie letter Ч"),
    "size2": ("    return math.abs(w2 - b2) <= EPS\n", "    return true\n", "second size"),
    "run": ("    if math.abs(rw - rb) > EPS then return false end\n", "", "rounding tie"),
    "record": ("    if Real(src.path, cp) then return false end\n", "", "glyph record"),
    "latin": ("elseif cp >= 0xC0 and cp <= 0xFF and cp ~= 0xD7 and cp ~= 0xF7 then", "elseif false then",
              "tie letter Ç"),
    "object": ("src.obj, src.name, src.key = o, name, name .. \"|\" .. src.key", "local _ = o", "family object"),
    "allonce": ("if v and not (script and allDone[script]) then", "if v then", "one key"),
    "cache": ("    local v = verdict[k]\n", "    local v = nil\n", "cache"),
    "cap": ("if keys >= MAX_KEYS then", "if false then", "cap"),
    "budget": ("if spent >= MAX_NEW then return nil end", "", "budget"),
    "locked": ("if U.Locked(fs) or not U.SafeFontObject then", "if not U.SafeFontObject then", "menu row"),
    "pcall": ("local ok, n = pcall(Look, fs, text, mod)", "local ok, n = true, Look(fs, text, mod)", "odd input"),
    "rest": ("if next(pending) then queued = true C_Timer.After(0, function() queued = false pcall(Flush) end) end", "", "60 a frame"),
    "combat": ("    if InCombatLockdown and InCombatLockdown() then return end\n", "", "never in combat"),
    "english": ("if not text or not text:find(CYR) then return 0 end", "if not text then return 0 end",
                "English text"),
}


def lua51():
    try:
        from lupa import lua51 as lupa
    except ImportError:
        return None
    return lupa


def run(world, src, name, cases):
    """[(case, ok)]; a Lua error in the cases is one failed case."""
    L = lua51().LuaRuntime(unpack_returned_tuples=True)
    L.execute(world)
    load = L.eval("function(s, n) return assert(loadstring(s, n)) end")
    try:
        load(src, "@UADD/" + name)()
        out = load(cases, "@cases")()
    except Exception as e:  # noqa: BLE001 - a thrown case is a failed case
        return [("threw: %s" % e, False)]
    return [(str(out[i][1]), bool(out[i][2])) for i in range(1, len(out) + 1)]


def read(path):
    with open(path, "rb") as f:
        return f.read()


@unittest.skipIf(lua51() is None, "lupa (Lua 5.1) is not installed")
class BoxChars(unittest.TestCase):
    def test_cases(self):
        res = run(WORLD, read(SRC), "BoxChars.lua", CASES)
        self.assertEqual([n for n, ok in res if not ok], [])
        self.assertGreaterEqual(len(res), 20)                   # every case ran (none lost to an early throw)

    def test_wired(self):
        """BoxGuard hands each text it measures, and each menu row and tooltip line it will not watch, to BoxChars."""
        src = read(GUARD).decode("utf-8")
        self.assertIn("if U.BoxChars then U.BoxChars(fs, t) end", src)
        self.assertEqual(src.count("return U.BoxCharsSoon and U.BoxCharsSoon(fs) end"), 2)

    def test_mutants(self):
        src = read(SRC).decode("utf-8")
        for name, (old, new, case) in MUTANTS.items():
            with self.subTest(mutant=name):
                self.assertEqual(src.count(old), 1, f"{name}: its part is in BoxChars.lua once")
                res = run(WORLD, src.replace(old, new).encode("utf-8"), "BoxChars.lua", CASES)
                failed = [n for n, ok in res if not ok]
                self.assertTrue(any(case in n for n in failed),
                                f"{name}: cut, yet no case about {case!r} fails ({failed})")


if __name__ == "__main__":
    unittest.main()
