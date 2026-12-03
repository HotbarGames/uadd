"""The name net's tools: tools/missed.py's "game names shown English" section and tools/scan_addon.py's name sites.

1. tools/missed.py prints the "game names shown English" section, with kind and frame path, exit 1.
2. tools/scan_addon.py lists name sites with where the result goes.
The name net itself (Lua): tools/test_name_net.py.

python3 -m unittest tools.test_name_net_tools
"""
import contextlib
import io
import os
import sys
import tempfile
import unittest
from pathlib import Path

TOOLS = Path(__file__).resolve().parent
sys.path.insert(0, str(TOOLS))
sys.path.insert(0, str(TOOLS / "harness"))
import missed  # noqa: E402
import scan_addon  # noqa: E402

SAVED = rb"""
UADD_DB = {
	["missed"] = {
		["mods"] = {
			["fake"] = {
				["gameDropped"] = 2,
				["game"] = {
					["12:00000001"] = { ["t"] = "Wobbly Cloth", ["n"] = 3, ["d"] = "2026-12-03", ["k"] = "item",
						["p"] = "FakeRoot.list.Text", ["w"] = "2x Wobbly Cloth - Quux Vale", },
				},
			},
		},
	},
}
"""


class MissedPy(unittest.TestCase):
    def test_section(self):
        with tempfile.TemporaryDirectory() as tmp:
            path = os.path.join(tmp, "UADD.lua")
            with open(path, "wb") as f:
                f.write(SAVED)
            old_out, old_stay = missed.OUT, missed.stay_sets
            missed.OUT, missed.stay_sets = os.path.join(tmp, "out"), lambda: {}
            buf = io.StringIO()
            try:
                with contextlib.redirect_stdout(buf):
                    code = missed.main([path])
            finally:
                missed.OUT, missed.stay_sets = old_out, old_stay
            out = buf.getvalue()
            with open(os.path.join(tmp, "out", "fake.txt"), encoding="utf-8") as f:
                body = f.read()
        self.assertEqual(code, 1)
        self.assertIn("fake: 1 missed; 1 game names shown English, 2 over the limit", out)
        self.assertIn("  game names shown English (1):", out)
        self.assertIn("Wobbly Cloth  (2026-12-03)  [item]  at FakeRoot.list.Text  in: 2x Wobbly Cloth - Quux Vale", out)
        self.assertTrue(body.startswith("# game names shown English (1)\n"))


ADDON_LUA = """local f = CreateFrame("Frame")
local name, link = GetItemInfo(123)
f.text:SetText(name)
local zone = GetRealZoneText()
GameTooltip:AddLine(C_Map.GetMapInfo(5).name)
local spell = GetItemSpell(7)
local row = "|cff9d9d9d|Hitem:" .. 5 .. "|h[" .. "x" .. "]|h|r"
print(UnitName("target"))
"""


class NameSites(unittest.TestCase):
    def test_sites(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp) / "FakeAddon"
            root.mkdir()
            (root / "FakeAddon.toc").write_text("## Interface: 11506\nMain.lua\n", encoding="utf-8")
            (root / "Main.lua").write_text(ADDON_LUA, encoding="utf-8")
            ctx = scan_addon.scan(root)
        rows = {(line, tag) for kind, rel, line, tag in ctx.found if kind == "namesite"}
        self.assertIn((2, "GetItemInfo <item> name -> SetText @3"), rows)
        self.assertIn((4, "GetRealZoneText <zone> -> kept in zone"), rows)
        self.assertIn((5, "C_Map.GetMapInfo <map> -> AddLine (same line)"), rows)
        self.assertIn((6, "GetItemSpell <spell> -> kept in spell"), rows)
        self.assertIn((7, "link built |Hitem: <item> -> kept in row"), rows)
        self.assertIn((8, "UnitName <npc> -> print (same line)"), rows)


if __name__ == "__main__":
    unittest.main()
