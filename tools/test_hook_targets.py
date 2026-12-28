"""Hook targets (lesson 64): each name a UADD_* module hooks or reads in its addon is still in the pinned addon.

- test_pin_has_every_target: over every module whose addon is pinned, tools/drift_hooks.py finds no missing
  target and no stale ALLOW entry (an addon update that renamed a hooked function fails the push here);
- made-up module and addon (no real English): each shape (hooksecurefunc by global and by method, rawget of
  _G and of a field, _G.Name, a free global and its members, an alias, a listed frame, a built prefix, a name
  built from an addon string) is found while the addon has it and missing once the addon drops it; a name in a
  module comment, a game name, a field the module sets itself are no targets; an ALLOW entry hides one, and a
  stale one is named;
- drift.py: a missing target is drift (exit 1); an addon whose code changed while its texts did not gives the
  note "code changed, texts same".

python3 -m unittest tools.test_hook_targets
"""
import contextlib
import io
import json
import shutil
import sys
import tempfile
import unittest
from pathlib import Path
from unittest import mock

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import addons_path  # noqa: E402
import drift  # noqa: E402
import drift_hooks as DH  # noqa: E402

MOD = "UADD_DialogueUI"   # a real module name (MODULES maps it to the folder DialogueUI); its files are made up
LUA = """local _, ns = ...
local U = UADD
-- hooksecurefunc("ZorpInComment")   a comment: no target
local ROOTS = { "ZorpMainFrame", "ZorpSideFrame" }
local core = rawget(_G, "ZorpCore")
local function Go()
    hooksecurefunc("Zorp_Refresh", function() end)
    hooksecurefunc(ZorpAddon, "Wobble", function() end)
    local row = rawget(_G, "ZorpRow" .. 3)
    local tab = rawget(_G, "ZorpTabs_" .. "Gizmo")
    local f = rawget(_G, "ZorpTabs_Gizmo")
    local n = rawget(f, "glimmerCount")
    local d = ZorpAddon.db.kettle
    local x = core.flurb
    rawset(f, "uaddMark", true)
    local y = rawget(f, "uaddMark")
    _G.ZorpPanel:SetText("x")
    if ZorpGone == nil then return end
    for _, name in ipairs(ROOTS) do local r = rawget(_G, name) end
end
"""
ADDON = """ZorpAddon = { db = { kettle = 1 } }
ZorpCore = { flurb = 2 }
ZorpGone = 3
function ZorpAddon:Wobble() end
function Zorp_Refresh() glimmerCount = 1 end
local tab = CreateFrame("Frame", "ZorpTabs_" .. "x")
local name = "Gizmo"
for i = 1, 3 do CreateFrame("Frame", "ZorpRow" .. i) end
"""
XML = '<Ui><Frame name="ZorpMainFrame"/><Frame name="ZorpSideFrame"/><Frame name="ZorpPanel"/></Ui>\n'
# each name the module relies on, and a piece of the addon that holds it (removed: the name is missing)
DROPS = {"Zorp_Refresh": ("function Zorp_Refresh() glimmerCount = 1 end", "glimmerCount = 1"),
         "Wobble": ("function ZorpAddon:Wobble() end", ""),
         "ZorpCore": ("ZorpCore = { flurb = 2 }", ""),
         "ZorpGone": ("ZorpGone = 3", ""),   # read in a compare (==): still relied on
         "flurb": ("ZorpCore = { flurb = 2 }", "ZorpCore = {}"),
         "glimmerCount": ("glimmerCount = 1", ""),
         "kettle": ("db = { kettle = 1 }", "db = {}"),
         "ZorpRow": ('"ZorpRow" .. i', '"Row" .. i'),
         "ZorpTabs_Gizmo": ('"ZorpTabs_" .. "x"', '"Tabs_" .. "x"')}


class MadeUp(unittest.TestCase):
    def setUp(self):
        self.tmp = Path(tempfile.mkdtemp())
        (self.tmp / MOD).mkdir()
        (self.tmp / MOD / "Screen.lua").write_text(LUA, encoding="utf-8")
        self.addons = self.tmp / "AddOns"
        (self.addons / "DialogueUI").mkdir(parents=True)
        (self.addons / "DialogueUI" / "DialogueUI.toc").write_text("## Version: 9.9\n", encoding="utf-8")
        (self.addons / "DialogueUI" / "Frames.xml").write_text(XML, encoding="utf-8")
        self.write(ADDON)

    def tearDown(self):
        shutil.rmtree(self.tmp)

    def write(self, src):
        (self.addons / "DialogueUI" / "Core.lua").write_text(src, encoding="utf-8")

    def got(self):
        return DH.check(MOD, self.addons, None, None, self.tmp)

    def names(self, got, allow=None):
        return [shown for shown, _ in DH.missing(MOD, got, {} if allow is None else allow)]

    def test_all_found(self):
        got = self.got()
        self.assertEqual(self.names(got), [])
        shown = {r[2] for r in got["rows"]}
        for want in ("Zorp_Refresh", "ZorpAddon:Wobble", "ZorpCore", "f.glimmerCount", "ZorpAddon.db.kettle",
                     "core.flurb (_G.ZorpCore)", "ZorpRow", "ZorpTabs_Gizmo", "ZorpPanel", "ZorpMainFrame"):
            self.assertIn(want, shown)
        self.assertNotIn("ZorpInComment", {r[1] for r in got["rows"]})
        self.assertNotIn("SetText", {r[1] for r in got["rows"] if r[4] == "missing"})
        self.assertEqual({r[4] for r in got["rows"] if r[1] == "uaddMark"}, {"ours"})
        self.assertEqual({r[0] for r in got["rows"] if r[1] == "ZorpRow"}, {"prefix"})
        self.assertEqual(got["version"], "9.9")

    def test_each_drop_is_missing(self):
        for name, (old, new) in DROPS.items():
            with self.subTest(name):
                self.write(ADDON.replace(old, new))
                self.assertTrue(any(name in s for s in self.names(self.got())), (name, self.names(self.got())))

    def test_listed_and_xml_frame(self):
        (self.addons / "DialogueUI" / "Frames.xml").write_text(XML.replace("ZorpSideFrame", "ZorpOtherFrame"),
                                                                encoding="utf-8")
        self.assertEqual(self.names(self.got()), ["ZorpSideFrame"])

    def test_allow_and_stale(self):
        self.write(ADDON.replace("function ZorpAddon:Wobble() end", ""))
        got = self.got()
        self.assertEqual(self.names(got, {"Wobble": "made up"}), [])
        self.assertEqual(DH.stale_allow(MOD, got, {"Wobble": "made up", "kettle": "made up"}), ["kettle"])
        for r in got["rows"]:                        # only another addon has it: its own still lacks it, not stale
            if r[1] == "Wobble":
                r[4] = "other"
        self.assertEqual(DH.stale_allow(MOD, got, {"Wobble": "made up"}), [])

    def test_problem_line(self):
        self.write(ADDON.replace("function ZorpAddon:Wobble() end", ""))
        with mock.patch.dict(DH.ALLOW, {MOD: {}}):
            lines = DH.problems({MOD: self.got()})
        self.assertEqual(len(lines), 1)
        self.assertRegex(lines[0], r"^UADD_DialogueUI: ZorpAddon:Wobble not found in DialogueUI 9\.9 \(UADD_Dial")


class DriftWiring(unittest.TestCase):
    def setUp(self):
        self.tmp = Path(tempfile.mkdtemp())
        self.addons, self.out, self.versions = self.tmp / "AddOns", self.tmp / "out", self.tmp / "v.json"
        d = self.addons / "DialogueUI"
        (d / "Locales").mkdir(parents=True)
        (d / "DialogueUI.toc").write_text("## Interface: 11509\n## Version: 1.0\n", encoding="utf-8")
        (d / "Locales" / "enUS.lua").write_text('L["ZORP"] = "Zorp the glimmer";\n', encoding="utf-8")
        (d / "Code.lua").write_text("local a = 1\n", encoding="utf-8")
        self.assertEqual(self.run_drift("--addons", str(self.addons), "--update-versions", "--all")[0], 0)

    def tearDown(self):
        shutil.rmtree(self.tmp)

    def run_drift(self, *args, hooks=None, problems=()):
        buf = io.StringIO()
        with contextlib.redirect_stdout(buf), mock.patch.object(drift.C, "addons_dir", return_value=str(self.addons)), \
                mock.patch("pin_addons.game_note", return_value=[]), \
                mock.patch.object(DH, "run", return_value=hooks or {}) as run, \
                mock.patch.object(DH, "problems", return_value=list(problems)):
            code = drift.main(["--module", "DialogueUI", "--versions", str(self.versions), "--out", str(self.out),
                               "--no-cache", *args])
        self.ran = run.called
        return code, buf.getvalue()

    def test_code_recorded(self):
        rec = json.loads(self.versions.read_text(encoding="utf-8"))["modules"][MOD]
        self.assertRegex(rec["code"], r"^[0-9a-f]{40}$")

    def test_missing_target_is_drift(self):
        code, text = self.run_drift(problems=["UADD_DialogueUI: Zorp:Wobble not found in DialogueUI 1.0 (x)"])
        self.assertTrue(self.ran)
        self.assertEqual(code, 1)
        self.assertIn("Zorp:Wobble not found", text)
        self.assertNotIn("no drift", text)

    def test_code_changed_texts_same(self):
        self.assertEqual(self.run_drift()[0], 0)
        self.assertNotIn("code changed, texts same:", self.run_drift()[1])   # the BLIND help text names it too
        (self.addons / "DialogueUI" / "Code.lua").write_text("local a = 2\n", encoding="utf-8")
        code, text = self.run_drift()
        self.assertEqual(code, 0)
        self.assertIn("UADD_DialogueUI: DialogueUI code changed, texts same", text)


class Pin(unittest.TestCase):
    def test_pin_has_every_target(self):
        addons = addons_path.pin_dir()
        if addons is None:
            self.skipTest("no addon pin (python3 tools/pin_addons.py)")
        got = DH.run(list(DH.MODULES), str(addons))
        self.assertGreater(len(got), 20)
        self.assertEqual(DH.problems(got), [], "a module hooks or reads a name its pinned addon lacks: fix the "
                         "module for the new name, or add an ALLOW entry with its reason in tools/drift_hooks.py")


if __name__ == "__main__":
    unittest.main()
