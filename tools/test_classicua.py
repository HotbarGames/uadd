"""ClassicUA as the first source of game names (UADD/uall_cua.lua, docs/LESSONS2.md lesson 25).

1. Every TOC that lists UALLF in ## OptionalDeps lists ClassicUA too, and UADD.toc loads uall_cua.lua after
   the files whose routes it wraps.
2. uall_cua.lua runs here in a small Lua world (no game, no ClassicUA): a zone text whose SetText hook writes
   Ukrainian back, under a chunk name the test picks. Only an answer from ClassicUA's chunk counts; text with
   "[", "(", "|", a line break or edge spaces is never asked; ClassicUA's options off means UALL Forever
   answers; a name in small letters gets the English's capital.
The mutant tests take a fix out (in memory) and want the check to fail.

python3 -m unittest tools.test_classicua
"""
import glob
import os
import re
import sys
import unittest

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.dirname(HERE)
CUA = os.path.join(REPO, "UADD", "uall_cua.lua")
sys.path.insert(0, os.path.join(HERE, "harness"))
from loader import lua_runtime  # noqa: E402
sys.path.insert(0, HERE)
import wip  # noqa: E402 - a module another session is still writing is skipped (never under CI=true)

LUA = lua_runtime()
AFTER = ("uall.lua", "QuestVariants.lua", "Routes.lua", "Collector.lua")

WORLD = r'''
STACK, CALLS, OUT = "", 0, {}
local hooks = {}
function hooksecurefunc(obj, name, fn)
    local old = obj[name]
    obj[name] = function(...) old(...) fn(...) end
end
function debugstack() return STACK end
local function FontString()
    local fs = {}
    function fs.SetText(self, t) self.text = t end
    function fs.IsForbidden() return false end
    return fs
end
local scripts = {}
function CreateFrame()
    local f = { Hide = function() end, RegisterEvent = function() end }
    function f.CreateFontString() return FontString() end
    function f.SetScript(_, _, fn) scripts[#scripts + 1] = fn end
    return f
end
C_Timer = { After = function(_, fn) fn() end }
C_AddOns = { IsAddOnLoaded = function(n) return n == "ClassicUA", true end }
function InCombatLockdown() return false end
function wipe(t) for k in pairs(t) do t[k] = nil end return t end
ClassicUA_Options = {}
WORDS = { Durotar = "Дуротар", ["Linen Cloth"] = "лляна тканина" }
ZoneTextString = FontString()
hooksecurefunc(ZoneTextString, "SetText", function(self, t)
    CALLS = CALLS + 1
    local uk = WORDS[t]
    if uk then self:SetText(uk) end
end)
local function uallf(en) return "UALLF:" .. tostring(en) end
UADD = { Meta = function() return "7.1.1" end, UALL = {
    Zone = uallf, Npc = uallf, Item = uallf, Text = uallf, Class = uallf, Spell = uallf,
    UallfAvailable = function() return true end, RouteOff = function() return true end,
    probe = { KINDS = {}, Settings = function() return {} end } } }
function FIRE() for _, fn in ipairs(scripts) do fn() end end
'''


def world(source, stack="Interface/AddOns/ClassicUA/scripts/frame_hooks.lua:870"):
    L = LUA.LuaRuntime(unpack_returned_tuples=True)
    L.execute(WORLD)
    L.globals().STACK = stack
    routes = read(os.path.join(REPO, "UADD", "Routes.lua"))       # the TOC loads it before uall_cua.lua; its pair rule
    L.execute("local U = UADD.UALL\n" + routes[routes.index("local COMMA"):])
    L.execute(source)
    L.execute("FIRE()")
    return L


def zone(L, en, route="Zone"):
    ua, _ = L.eval("function(r, en) local ua, w = UADD.UALL[r](en) return ua, w end")(route, en)
    return ua


def read(path):
    with open(path, encoding="utf-8") as f:
        return f.read()


def deps_problems(tocs):
    """[problem] for {path: text}: UALLF listed without ClassicUA, and uall_cua.lua loaded too early."""
    out = []
    for path, text in tocs.items():
        m = re.search(r"^## OptionalDeps:(.*)$", text, re.M)
        names = [x.strip() for x in m.group(1).split(",")] if m else []
        if "UALLF" in names and "ClassicUA" not in names:
            out.append(f"{path}: OptionalDeps lists UALLF but not ClassicUA")
        if path.endswith("UADD.toc"):
            files = [x.strip() for x in text.splitlines() if x.strip() and not x.startswith("#")]
            if "uall_cua.lua" not in files:
                out.append(f"{path}: uall_cua.lua is not loaded")
            elif any(f in files and files.index(f) > files.index("uall_cua.lua") for f in AFTER):
                out.append(f"{path}: uall_cua.lua must load after {', '.join(AFTER)}")
            elif "cua_api.lua" not in files[files.index("uall_cua.lua") + 1:]:
                out.append(f"{path}: cua_api.lua must load after uall_cua.lua (it extends U.cua; lesson 29)")
    return out


def tocs():
    return {p: read(p) for p in glob.glob(os.path.join(REPO, "UADD*", "*.toc")) if not wip.in_wip(p, REPO)
            or wip.say([os.path.basename(os.path.dirname(p))], "test_classicua")}


def behaviour_problems(source):
    """[problem] when uall_cua.lua's source, run in the small world, misses one of lesson 25's rules."""
    out = []
    L = world(source)
    if zone(L, "Durotar") != "Дуротар":
        out.append("ClassicUA's answer is not used first")
    if zone(L, "Linen Cloth", "Item") != "Лляна тканина":
        out.append("a name in small letters keeps them though the English has a capital")
    if zone(L, "Zorbel, Durotar") != "UALLF:Zorbel, Дуротар":
        out.append("'<town>, <zone>' is not made of its parts, ClassicUA's word first")
    calls = L.globals().CALLS
    for en in ("[Durotar]", "Durotar (1-10)", "Durotar|r", "Duro\ntar", " Durotar", "Durotar "):
        zone(L, en)
    if L.globals().CALLS != calls:
        out.append("text with [, (, |, a line break or edge spaces was asked")
    for key, value in (("disable_all_translation", True), ("translate_zone", False), ("dev_mode", True)):
        L.globals().ClassicUA_Options[key] = value
        if zone(L, "Durotar") != "UALLF:Durotar":
            out.append(f"ClassicUA option {key}={value} is not honoured")
        L.globals().ClassicUA_Options[key] = None
    if L.eval("UADD.UALL.RouteOff('zones')"):
        out.append("a route stays off while ClassicUA answers")
    L = world(source, stack="Interface/AddOns/UALLF/Hooks.lua:12")
    if zone(L, "Durotar") != "UALLF:Durotar":
        out.append("Ukrainian written by another addon's hook was taken as ClassicUA's")
    return out


API = os.path.join(REPO, "UADD", "cua_api.lua")
STUB = os.path.join(HERE, "harness", "cua_api_stub.lua")
# What cua_api.lua reads of the core, and ClassicUA's API as it is after login (the stub's made-up words).
API_WORLD = r'''
LOGGED, DBT = true, {}
function IsLoggedIn() return LOGGED end
UADD.Secret = function() return false end
UADD.Yes = function(v) return v and true or false end
UADD.Plain = function(v) if type(v) == "string" then return v end end
UADD.DB = function() return DBT end
UADD.UALL.Quest = function(id, en) return "UALLF:" .. tostring(en) end
ClassicUA_API = CUA_STUB.Make(1)
for _, k in ipairs({ "npc", "item", "spell", "quest" }) do ClassicUA_Options["translate_" .. k] = true end   -- its defaults
'''


def api_world(cua_src, api_src, before=""):
    """uall_cua.lua then cua_api.lua (UADD.toc's order) in the small world, with ClassicUA's API set."""
    L = LUA.LuaRuntime(unpack_returned_tuples=True)
    L.execute(WORLD)
    L.globals().STACK = "Interface/AddOns/ClassicUA/scripts/frame_hooks.lua:870"
    L.execute(read(STUB))
    L.execute(API_WORLD + before)
    L.execute(cua_src)
    L.execute(api_src)
    L.execute("FIRE()")
    return L


def ask(L, route, en, id=None):
    """(Ukrainian or None, wait or None)"""
    got = L.eval("function(r, en, id) local ua, w if r == 'Quest' then ua, w = UADD.UALL.Quest(id, en) "
                 "else ua, w = UADD.UALL[r](en, id) end return ua, w or nil end")(route, en, id)
    return (tuple(got) + (None, None))[:2] if isinstance(got, tuple) else (got, None)


def api_problems(cua_src, api_src):
    """[problem] when the API path (lesson 103) breaks: routes with and without an id, Providers, ProviderSig."""
    out = []
    L = api_world(cua_src, api_src)
    want = {("Zone", "Wobbly Gizmo Vale", None): "Хиткий Ґизмо-дол", ("Npc", "Gizmo Grump", 101): "Ґизмо Бурчун",
            ("Item", "Wobbly Gadget", 201): "Хиткий ґаджет", ("Spell", "Rusty Spark", 301): "Іржавий вогник",
            ("Quest", "Gadget Hunt", 401): "Пошук ґаджета",
            ("Item", "Wobbly Gadget", None): "UALLF:Wobbly Gadget",      # no id: the API is not asked
            ("Item", "Linen Cloth", 999): "Лляна тканина",               # the API misses: the probe answers
            ("Item", "Durotar Gadget", 999): "UALLF:Durotar Gadget"}     # both miss: UALL Forever
    for (r, en, i), w in want.items():
        got = ask(L, r, en, i)[0]
        if got != w:
            out.append(f"{r}({en!r}, {i}) gave {got!r}, not {w!r}")
    if list(L.eval("UADD.UALL.Providers()").values()) != ["ClassicUA", "UALLF"]:
        out.append("Providers() is not ClassicUA, then UALLF")
    if L.eval("UADD.UALL.ProviderSig()") != "ClassicUA=7.1.1+api1" or L.eval("DBT.cuaApi") != "7.1.1":
        out.append("ProviderSig() has no +api1 with the API on, or UADD_DB.cuaApi is not kept")
    L.globals().ClassicUA_Options.translate_item = False
    if ask(L, "Item", "Wobbly Gadget", 201)[0] != "UALLF:Wobbly Gadget":
        out.append("translate_item off: ClassicUA's word still given")
    L = api_world(cua_src, api_src, "LOGGED, ClassicUA_API, DBT.cuaApi = false, nil, '7.1.1'")
    if ask(L, "Zone", "Wobbly Gizmo Vale") != (None, True) or L.eval("UADD.UALL.cua.Settled()"):
        out.append("before login, with ClassicUA loaded and no API yet, a name is not 'not now'")
    if L.eval("UADD.UALL.ProviderSig()") != "ClassicUA=7.1.1+api1":
        out.append("before login, ProviderSig() is not the one saved last time (UADD_DB.cuaApi)")
    L.globals().LOGGED = True
    if L.eval("UADD.UALL.ProviderSig()") != "ClassicUA=7.1.1" or L.eval("DBT.cuaApi") is not None:
        out.append("after login with no API, ProviderSig() keeps +api1 or UADD_DB.cuaApi stays")
    if ask(L, "Zone", "Durotar") != ("Дуротар", None):
        out.append("after login with no API (an old ClassicUA), the probe does not answer")
    return out


@unittest.skipIf(LUA is None, "lupa is not installed")
class ClassicUA(unittest.TestCase):
    def test_api_path(self):
        self.assertEqual(api_problems(read(CUA), read(API)), [])

    def _api_mutant(self, path, old, new):
        src = {CUA: read(CUA), API: read(API)}
        self.assertEqual(src[path].count(old), 1, f"{os.path.basename(path)} changed; update this mutant")
        src[path] = src[path].replace(old, new)
        return api_problems(src[CUA], src[API])

    def test_mutant_api_ignored_fails(self):
        self.assertTrue(self._api_mutant(CUA, "local function Word(kind, en, id)\n    local a = Api()\n",
                                         "local function Word(kind, en, id)\n    local a = nil\n"))

    def test_mutant_id_dropped_fails(self):
        self.assertTrue(self._api_mutant(CUA, 'Wrap("item", U.Item, true)', 'Wrap("item", U.Item)'))

    def test_mutant_no_api_sig_fails(self):
        self.assertTrue(self._api_mutant(API, '"+api" .. VERSION', '""'))

    def test_mutant_no_wait_fails(self):
        self.assertTrue(self._api_mutant(
            API, "    return not dead and not LoggedIn() and Loaded() and OptionsOk() and Api() == nil\n",
            "    return false\n"))

    def test_mutant_toc_api_first_fails(self):
        t = tocs()
        path = next(p for p in t if p.endswith(os.sep + "UADD.toc"))
        t[path] = t[path].replace("uall_cua.lua\ncua_api.lua", "cua_api.lua\nuall_cua.lua")
        self.assertTrue(deps_problems(t))

    def test_tocs_list_classicua(self):
        self.assertEqual(deps_problems(tocs()), [])

    def test_behaviour(self):
        self.assertEqual(behaviour_problems(read(CUA)), [])

    def _mutant(self, old, new):
        src = read(CUA)
        self.assertIn(old, src, "uall_cua.lua changed; update this mutant")
        return behaviour_problems(src.replace(old, new, 1))

    def test_mutant_no_source_check_fails(self):
        self.assertTrue(self._mutant("if FromClassicUA() then captured = text end", "captured = text"))

    def test_mutant_no_refusal_fails(self):
        self.assertTrue(self._mutant('en:find("[%[%(|%c]")', "false"))

    def test_mutant_options_ignored_fails(self):
        self.assertTrue(self._mutant("o.translate_zone == false or o.disable_all_translation or o.dev_mode",
                                     "false"))

    def test_mutant_no_capital_fails(self):
        self.assertTrue(self._mutant("ua = ua and Cap(en, ua)", ""))

    def test_mutant_toc_without_classicua_fails(self):
        t = tocs()
        path = next(p for p in t if p.endswith("UADD_Questie.toc"))
        t[path] = t[path].replace(", ClassicUA", "")
        self.assertTrue(deps_problems(t))


if __name__ == "__main__":
    unittest.main()
