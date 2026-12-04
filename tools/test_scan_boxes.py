"""Tests for the box-risk finder (tools/scan_boxes.py) through tools/scan_addon.py.

    python3 -m unittest tools.test_scan_boxes
"""
import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import scan_addon  # noqa: E402

BOXY = {
    "Boxy.toc": "## Title: Boxy\nMain.lua\nUI.xml\n",
    "Main.lua": "\n".join([
        "local f = CreateFrame('Frame')",                                           # 1
        "UIDropDownMenu_AddButton(info)",                                           # 2
        "local fs = f:CreateFontString()",                                          # 3
        "fs:SetFont('x.ttf', 12)",                                                  # 4 top level: at load, fine
        "function Show()",                                                          # 5
        "    fs:SetFont(GameFontNormal:GetFont())",                                 # 6 fontcopy
        "    fs:SetFontObject(SomeObj)",                                            # 7 setfont
        "    fs:SetText('Fluffy ' .. 'a \\u{b7} b')",                               # 8 plain text (no mark char)
        "    fs:SetText('Fluffy · × sprocket')",                          # 9 marks
        "    local e = CreateFrame('EditBox', nil, f, 'InputBoxTemplate')",         # 10
        "    fs:SetText(label:sub(1, 20))",                                         # 11 cut
        "    fs:SetText('line one\\nline two')",                                    # 12 multi-line
        "    -- UIDropDownMenu_AddButton in a comment, ·",                     # 13 comment: nothing
        "end", ""]),
    "UI.xml": '<Ui>\n<SimpleHTML name="BoxyHtml"/>\n<!-- <EditBox name="Gone"/> -->\n</Ui>\n',
}


class Boxes(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.tmp = tempfile.TemporaryDirectory()
        root = Path(cls.tmp.name) / "Boxy"
        for rel, text in BOXY.items():
            (root / rel).parent.mkdir(parents=True, exist_ok=True)
            (root / rel).write_text(text, encoding="utf-8")
        cls.root = root
        cls.ctx = scan_addon.scan(root)
        cls.rows = sorted((r, n, t.split(":")[0]) for k, r, n, t in cls.ctx.found if k == "boxes")

    @classmethod
    def tearDownClass(cls):
        cls.tmp.cleanup()

    def test_each_risk_at_its_line(self):
        want = [("Main.lua", 2, "menu"), ("Main.lua", 6, "fontcopy"), ("Main.lua", 7, "setfont"),
                ("Main.lua", 9, "mark"), ("Main.lua", 10, "input"), ("Main.lua", 11, "cut"),
                ("Main.lua", 12, "long"), ("UI.xml", 2, "input")]
        self.assertEqual(self.rows, want)

    def test_no_false_positives(self):
        lines = {n for r, n, _ in self.rows if r == "Main.lua"}
        self.assertTrue(lines.isdisjoint({1, 3, 4, 5, 8, 13}), lines)

    def test_marks_named_by_code_point(self):
        tag = next(t for k, r, n, t in self.ctx.found if k == "boxes" and n == 9)
        self.assertEqual(tag, "mark: U+00B7 U+00D7")

    def test_main_prints_counts(self):
        import contextlib
        import io
        out = io.StringIO()
        with contextlib.redirect_stdout(out):
            scan_addon.main([str(self.root), "--kind", "boxes"])
        self.assertIn("per risk: cut 1, fontcopy 1, input 2, long 1, mark 1, menu 1, setfont 1", out.getvalue())
        self.assertNotIn("Fluffy", out.getvalue())

    def test_mutant_menu_pattern_cut(self):         # without the menu pattern the menu line is not found
        import re
        from unittest import mock
        with mock.patch.object(scan_addon.scan_boxes, "MENU", re.compile(r"(?!)")):
            ctx = scan_addon.scan(self.root)
        self.assertFalse([1 for k, r, n, t in ctx.found if k == "boxes" and t.startswith("menu")])


if __name__ == "__main__":
    unittest.main()
