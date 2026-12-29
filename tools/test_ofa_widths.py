"""Widths of OneForAll's words of ours where its frame gives them a fixed room (lesson 5), measured with PIL in the
client's Cyrillic Friz Quadrata (as test_ofa_text.RareRowWidth). The owner's check of 2026-11-30: two Quality of
Life sidebar names ran over their counters; the recipe page's "DETAILS" small-caps title stayed English, its twin
wider than the English. Skips when the game's files are missing.

    python3 -m unittest tools.test_ofa_widths
"""
import re
import sys
import unittest
from pathlib import Path

TOOLS = Path(__file__).resolve().parent
ROOT = TOOLS.parent
sys.path.insert(0, str(TOOLS))
import addons_path as AP  # noqa: E402

import hashtext as H  # noqa: E402

MOD = ROOT / "UADD_OneForAll"
ADDONS = Path(AP.addons_dir())
FONT = ADDONS / "DialogueUI/Fonts/frizqt___cyr.ttf"


def ours():
    data = "".join(p.read_text(encoding="utf-8") for p in sorted((MOD / "data").glob("text*.lua")))
    return dict(re.findall(r'^T\["(Code\.[0-9a-f]+)"\] = "((?:[^"\\]|\\.)*)"$', data, re.M))


def fonts(*sizes):
    try:
        from PIL import ImageFont
        return [ImageFont.truetype(str(FONT), s) for s in sizes]
    except (ImportError, OSError) as e:
        raise unittest.SkipTest(f"not here: {e}")


def source(rel):
    try:
        return (ADDONS / "OneForAll" / rel).read_text(encoding="utf-8")
    except OSError as e:
        raise unittest.SkipTest(f"not here: {e}")


class NavNames(unittest.TestCase):
    """UI/QoL.lua: each group's name on a sidebar entry (UI.NAV entryW 156; the label starts 29 in, at size 12) with
    its "12/12" counter at size 10 on the right, 5 in. Ours must end 4 before the widest counter."""

    def test_names_fit(self):
        name, small = fonts(12, 10)
        qol = source("UI/QoL.lua")
        labels = re.findall(r'category\("\w+", N"([^"]+)"', qol)
        self.assertIn("Loot & Vendors", labels)
        self.assertIn("Popups & Alerts", labels)
        room = 156 - 29 - 5 - small.getlength("12/12") - 4
        T = ours()
        wide = []
        for en in labels:
            uk = T.get("Code." + H.djb2(en))
            if uk and name.getlength(uk) > room:
                wide.append(f"{en} -> {uk} ({name.getlength(uk):.1f} > {room:.1f})")
        self.assertEqual(wide, [])


class SmallCapsTitles(unittest.TestCase):
    """UI/ProfessionRecipes.lua section(): UI.SmallCaps(b, title, 15, 11): a big first letter, the rest at 11, from 12
    in on a box 400 wide. Caps.lua shows our twin when it fits that room (Fit.lua's rule, lesson 5 again; every site:
    flow_ofa.py step 30, harness/ofa_room.py)."""

    def caps(self, big, small, text):
        return sum(big.getlength(w[0].upper()) + small.getlength(w[1:].upper()) for w in text.split())

    def test_details_fits(self):
        big, small = fonts(15, 11)
        recipes = source("UI/ProfessionRecipes.lua")
        self.assertIn('section(L["Details"]', recipes)
        self.assertIn("b:SetWidth(400)", recipes)
        uk = ours().get("Code." + H.djb2("Details"))
        self.assertTrue(uk)
        uk_w, room = self.caps(big, small, uk), 400 - 12 - 4
        self.assertLessEqual(uk_w, room + 2, f"{uk}: {uk_w:.1f} against its room {room}")


class BuffHint(unittest.TestCase):
    """UI/QoL.lua: the grey example in the buff reminder's name box (150 wide, 6 and 4 in, no wrap, size 10). It named
    a spell, so it was left English (the owner's shot of 2026-12-28); ours says what to type, with no game name."""

    def test_hint_fits(self):
        en = "any buff, e.g. Demon Skin"
        self.assertIn(f'hint:SetText(L["{en}"])', source("UI/QoL.lua"))
        uk = ours().get("Code." + H.djb2(en))
        self.assertTrue(uk)
        self.assertLessEqual(fonts(10)[0].getlength(uk), 150 - 10, uk)


if __name__ == "__main__":
    unittest.main()
