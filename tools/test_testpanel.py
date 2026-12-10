"""/uadd test's window (UADD/TestPanel.lua): every label fits its place, measured (lesson 5).

Each button's labels (both of a toggle's, both of the clear button's) in the Cyrillic Friz Quadrata at the size of
the label's game font (GameFontNormal 12, GameFontNormalLarge 16; the client's SystemFont_Shadow_Med1 and _Large)
fit the button less 8 px a side. The state line fits beside the toggle; the title beside the X; the hint (size 10,
GameFontHighlightSmall) wraps into at most 2 lines. The flow (tools/harness/flow_testpanel.py) checks the window
in the offline client; this measures the real font, which the harness does not.
"""
import os
import re
import sys
import unittest

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)

SRC = os.path.join(os.path.dirname(HERE), "UADD", "TestPanel.lua")
SIZE = {"GameFontNormal": 12, "GameFontNormalLarge": 16, "GameFontHighlight": 12, "GameFontHighlightSmall": 10}
SIDE = 8          # px each side of a label inside its button
X_W = 24 + 6      # the X button and its gap (WinKit.lua)


def panel(src):
    """(L, BOX, W, PAD): the window's texts, its buttons {key: (w, h, font)}, its width and padding."""
    words = dict(re.findall(r'(\w+) = "((?:[^"\\]|\\.)*)"', src[src.index("local L = {"):src.index("local BOX")]))
    W = int(re.search(r'local NAME, W, H, SURE_S = "[^"]+", (\d+)', src).group(1))
    pad = 12
    box = {}
    for key, w, h, font in re.findall(r'(\w+) = \{ ([^,]+), (\d+)(?:, "(\w+)")? \}', src[src.index("local BOX"):]):
        width = W - 2 * pad if w.strip() == "W - 2 * PAD" else int(w)
        box[key] = (width, int(h), font or "GameFontNormal")
    return words, box, W, pad


def too_wide(words, box, W, pad, measure):
    """[(what, width, room)] for each text that does not fit. measure(text, size) -> px."""
    out = []
    labels = {"toggle": ("start", "stop"), "clear": ("clear", "sure"), "fonts": ("fonts",),
              "selftest": ("selftest",), "done": ("done",)}
    for key, keys in labels.items():
        w, _, font = box[key]
        for k in keys:
            got = measure(words[k], SIZE[font])
            if got > w - 2 * SIDE:
                out.append((words[k], round(got), w - 2 * SIDE))
    beside = W - 2 * pad - box["toggle"][0] - SIDE
    for k in ("on", "off"):
        if measure(words[k], 12) > beside:
            out.append((words[k], round(measure(words[k], 12)), beside))
    if measure(words["title"], 12) > W - pad - X_W - SIDE:
        out.append((words["title"], round(measure(words["title"], 12)), W - pad - X_W - SIDE))
    hint = measure(words["hint"], 10)
    if hint > 2 * (W - 2 * pad) * 0.9:          # word breaks leave room unused: 10% kept for them
        out.append(("hint", round(hint), round(2 * (W - 2 * pad) * 0.9)))
    return out


class Fits(unittest.TestCase):
    def setUp(self):
        try:
            from PIL import ImageFont
            from test_ofa_widths import FONT
            self.fonts = {s: ImageFont.truetype(str(FONT), s) for s in set(SIZE.values())}
        except Exception as e:  # noqa: BLE001
            self.skipTest(f"no font to measure ({type(e).__name__})")
        with open(SRC, encoding="utf-8") as f:
            self.words, self.box, self.W, self.pad = panel(f.read())

    def measure(self, text, size):
        return self.fonts[size].getlength(text)

    def test_read(self):
        self.assertEqual(set(self.box), {"toggle", "clear", "fonts", "selftest", "done"})
        self.assertEqual(set(self.words), {"title", "on", "off", "start", "stop", "clear", "sure", "fonts",
                                           "selftest", "done", "hint"})
        self.assertGreater(self.box["done"][0], self.box["fonts"][0], "the save button is the biggest")

    def test_every_label_fits(self):
        self.assertEqual(too_wide(self.words, self.box, self.W, self.pad, self.measure), [], "shorter words (lesson 5)")

    def test_a_long_label_is_caught(self):
        """Mutant: a longer word on a button must be found."""
        words = dict(self.words, selftest="Самоперевірка вікон модулів")
        self.assertTrue(too_wide(words, self.box, self.W, self.pad, self.measure))
        box = dict(self.box, toggle=(60, 22, "GameFontNormal"))
        self.assertTrue(too_wide(self.words, box, self.W, self.pad, self.measure))


if __name__ == "__main__":
    unittest.main()
