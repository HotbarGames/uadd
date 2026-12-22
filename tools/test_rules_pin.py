"""Rules files with line-number ranges (tools/*_rules.py with a PIN and (first, last, ...) tuples) against the pinned
addon: its version must be the PIN, else the ranges point at the wrong lines (docs/LESSONS18.md, lesson 111).
Each rules file is paired with tools/<prefix>_source.py, which names the addon's FOLDER and TOC."""
import re
import unittest
from pathlib import Path

TOOLS = Path(__file__).resolve().parent
PINNED = TOOLS.parent / "local" / "addons-pinned"
PIN_RX = re.compile(r'^PIN = "([^"]+)"', re.M)
RANGE_RX = re.compile(r"^\s*\(\d+, \d+, ", re.M)
SOURCE_RX = re.compile(r'^FOLDER, TOC = "([^"]+)", "([^"]+)"', re.M)


def ranged(rules_text):
    """The PIN of a rules file that holds line ranges, else None."""
    m = PIN_RX.search(rules_text)
    return m.group(1) if m and RANGE_RX.search(rules_text) else None


def problem(name, pin, version):
    """What is wrong when the pinned addon's version is not the rules file's PIN (None when it is)."""
    if version is None or version == pin:
        return None
    return (f"{name}: PIN {pin} but the pinned addon is {version}: its line ranges (EXCLUDE, AREAS ...) now point at "
            f"other lines. Move each range to the new file by its section (anchor text), then set PIN = \"{version}\"")


def toc_version(toc):
    m = re.search(r"^## Version:\s*(\S+)", toc.read_text(encoding="utf-8", errors="replace"), re.M)
    return m.group(1) if m else None


def found():
    """[(rules file name, PIN, pinned TOC path or None)] for every rules file with line ranges."""
    out = []
    for rules in sorted(TOOLS.glob("*_rules.py")):
        pin = ranged(rules.read_text(encoding="utf-8"))
        if pin is None:
            continue
        src = TOOLS / rules.name.replace("_rules.py", "_source.py")
        m = SOURCE_RX.search(src.read_text(encoding="utf-8")) if src.is_file() else None
        out.append((rules.name, pin, PINNED / m.group(1) / m.group(2) if m else None))
    return out


class RulesPin(unittest.TestCase):
    def test_each_ranged_rules_file_has_its_source(self):
        rules = found()
        self.assertTrue({"lp_rules.py", "lm_rules.py", "ls_rules.py"} <= {r[0] for r in rules}, rules)
        for name, _, toc in rules:
            self.assertIsNotNone(toc, f"{name}: no FOLDER, TOC in its _source.py, so its PIN is never checked")

    def test_pin_matches_the_pinned_addon(self):
        bad = [problem(name, pin, toc_version(toc)) for name, pin, toc in found() if toc and toc.is_file()]
        self.assertEqual([b for b in bad if b], [])

    def test_it_finds_faults(self):
        text = 'PIN = "1.2.3"\nEXCLUDE = [\n    (10, 20, "gizmo notes"),\n]\n'
        self.assertEqual(ranged(text), "1.2.3")
        self.assertIsNone(ranged('PIN = "1.2.3"\nSTAY = {}\n'), "no line ranges: nothing to move")
        self.assertIn("move each range".lower(), problem("x_rules.py", "1.2.3", "1.2.4").lower())
        self.assertIsNone(problem("x_rules.py", "1.2.3", "1.2.3"))


if __name__ == "__main__":
    unittest.main()
