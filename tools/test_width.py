"""The width gate (docs/LESSONS.md, lesson 5): a Ukrainian label wider than its English in a place sized to it.

tools/width_check.py finds the flags; tools/width_allow.py lists the known ones (hashes of the English only).
This test fails on a flag that is not listed (shorten the words, or list it with a real reason) and on a listed
entry that is not flagged any more (delete it). The English is read from the installed addons (the pin); a module
whose addon is not there is a named skip, and without any addon the comparison is skipped.

Also: a mutant (a long tab word must be flagged; a short one, a long text, a place with no signal must not),
and Baganator's options tabs at commit 3fa841a, which were cut in the game, must still be flagged.

python3 -m unittest tools.test_width
"""
import os
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path
from unittest import mock

sys.path.insert(0, str(Path(__file__).resolve().parent))
import width_allow as A  # noqa: E402
import width_check as W  # noqa: E402
import coverage_cache as CC  # noqa: E402

ROOT = W.ROOT
TAB_CODE = ["local tab = CreateFrame('Button', nil, parent, 'PanelTopTabButtonTemplate')",
            "tab:SetText(\"Icons\")", "PanelTemplates_TabResize(tab, 0)"]
BAGANATOR_TABS = ("Code.041e406b", "Code.668bf7f0")    # the options tabs the owner saw cut (bgt_rules.TABS)
BAGANATOR_COMMIT = "3fa841a"


def one(en, uk, code, name="x.lua"):
    """The measure and the verdict of one pair in a made-up addon."""
    m = W.measure(en, uk, W.Addon(files={name: code}))
    return m, W.flagged(m, en)


class Rule(unittest.TestCase):
    def test_long_tab_word_is_flagged(self):
        m, hit = one("Icons", "Налаштування значків і піктограм", TAB_CODE)
        self.assertEqual(m["sig"], ["tab"])
        self.assertTrue(hit, m)

    def test_same_width_is_not_flagged(self):
        m, hit = one("Icons", "Icons", TAB_CODE)
        self.assertFalse(hit, m)
        m, hit = one("Sorting", "Сортуй", TAB_CODE[:1] + ['tab:SetText("Sorting")'])
        self.assertFalse(hit, m)

    def test_no_signal_is_not_flagged(self):
        m, hit = one("Icons", "Налаштування значків і піктограм", ['frame:SetText("Icons")'])
        self.assertEqual(m["sig"], [])
        self.assertFalse(hit, m)

    def test_long_english_is_not_a_label(self):
        en = "Show the icons of every single bag in one row"
        m, hit = one(en, "Показувати значки кожної окремої сумки в одному рядку підряд", [f'tab:SetText("{en}")', TAB_CODE[2]])
        self.assertTrue(m["sig"])
        self.assertFalse(hit, m)

    def test_fits_the_english_to_the_width(self):
        code = ['local w = fs:GetStringWidth()', 'btn:SetWidth(fs:GetStringWidth() + 20)', 'fs:SetText("Wipe")']
        m, hit = one("Wipe", "Стерти все назавжди", code)
        self.assertIn("fit-en", m["sig"])
        self.assertTrue(hit, m)

    def test_xml_tab_signal(self):
        xml = ['<Button name="MyFrameTab1" inherits="MyTabTemplate">',
               '<Text text="Icons"/>', "</Button>"]
        m, hit = one("Icons", "Налаштування значків і піктограм", xml, "x.xml")
        self.assertEqual(m["sig"], ["tab"])
        self.assertTrue(hit, m)
        m, hit = one("Icons", "Налаштування значків і піктограм", xml, "x.lua")   # the same lines in Lua: no signal
        self.assertFalse(hit, m)

    def test_narrow_font_is_measured_in_arial_narrow(self):
        m, _ = one("Icons", "Значки", TAB_CODE + ['fs:SetFont("Fonts\\\\ARIALN.TTF", 12)'])
        self.assertTrue(m["narrow"])

    def test_hash_is_the_texts_key(self):
        self.assertEqual(W.flag_hash("Icons", "Значки"), "5:0d602d41/" + W.hashtext.djb2("Значки"))


class Known(unittest.TestCase):
    def test_flags_are_all_known(self):
        got, missing = W.flags()
        if len(missing) == len(W.MODULES):
            self.skipTest("no addon installed (pin: python3 tools/pin_addons.py)")
        problems = []
        for mod, by in sorted(got.items()):
            allowed = A.ALLOW.get(mod, {})
            for h, rs in sorted(by.items()):
                if h not in allowed:
                    r = rs[0]
                    problems.append(f"{mod} {h} ({r['key']}, {r['sig']}, {r['uw'] / max(1, r['ew']):.2f}x wider; "
                                    f"ours: {r['uk']!r}): too wide for its place. Shorten it (lesson 5), or add it to "
                                    f"tools/width_allow.py with the reason. See: python3 tools/width_check.py {mod}")
            for h in sorted(set(allowed) - set(by)):
                problems.append(f"{mod} {h}: in width_allow.py but not flagged now. Delete the entry.")
        for mod in sorted(set(A.ALLOW) - set(MOD for MOD in W.MODULES)):
            problems.append(f"width_allow.py: {mod} is not a module")
        for mod in missing:
            print(f"width: {mod}: addon not installed, not measured", file=sys.stderr)
        self.assertEqual(problems, [], "\n" + "\n".join(problems))

    def test_every_entry_has_a_reason(self):
        for mod, entries in A.ALLOW.items():
            for h, why in entries.items():
                self.assertRegex(h, r"^\d+:[0-9a-f]{8}/[0-9a-f]{8}$", f"{mod} {h}: not a hash")
                self.assertTrue(why and why.strip(), f"{mod} {h}: no reason")


class Fixture(unittest.TestCase):
    def test_baganator_options_tabs_at_3fa841a(self):
        have = subprocess.run(["git", "cat-file", "-e", f"{BAGANATOR_COMMIT}^{{commit}}"], cwd=ROOT,
                              capture_output=True).returncode == 0
        if not have:
            self.skipTest(f"commit {BAGANATOR_COMMIT} is not in this clone")
        base, names = W.addon_folders("UADD_Baganator")
        if "Baganator" not in names:
            self.skipTest("Baganator is not installed")
        recs = W.records("UADD_Baganator", commit=BAGANATOR_COMMIT)
        hit = {r["key"] for r in recs or () if W.flagged(r, r["en"])}
        for key in BAGANATOR_TABS:
            self.assertIn(key, hit, f"{key}: an options tab cut in the game is not flagged any more")


class Key(unittest.TestCase):
    """The cache key is content, so the land export hits it (review MED 3), and follows __import__ (MED 4)."""

    def test_stamp_is_content_not_path_or_time(self):
        with tempfile.TemporaryDirectory() as d:
            mod, f = Path(d).name, Path(d) / "a.lua"
            f.write_text("x", encoding="utf-8")
            with mock.patch.object(CC, "REPO", Path(d).parent), mock.patch.object(W, "ROOT", Path(d).parent), \
                    mock.patch.dict(W.MODULES, {mod: ("NoAddon", None, None, ())}), \
                    mock.patch.object(W, "addon_folders", lambda m: (Path(d), [])):
                one = W.module_stamp(mod)
                os.utime(f, (1, 1))
                self.assertEqual(W.module_stamp(mod), one)
                f.write_text("y", encoding="utf-8")
                self.assertNotEqual(W.module_stamp(mod), one)

    def test_closure_has_dunder_import_extractors(self):
        names = {p.name for p in W.code_closure()}
        self.assertTrue({"drift_dci.py", "drift_lt.py", "drift_wtw.py", "word_sources.py"} <= names, names)
        self.assertNotIn("width_allow.py", names)


class Cache(unittest.TestCase):
    def test_cached_equals_fresh(self):
        base, names = W.addon_folders("UADD_BugSack")
        if "BugSack" not in names:
            self.skipTest("BugSack is not installed")
        real = W.CACHE
        with tempfile.TemporaryDirectory() as d:
            W.CACHE = Path(d) / "width.json"
            try:
                fresh = W.index(["UADD_BugSack"], use_cache=True)     # miss: writes
                self.assertTrue(W.CACHE.is_file())
                cached = W.index(["UADD_BugSack"], use_cache=True)    # hit
                self.assertEqual(fresh, cached)
                self.assertEqual(fresh, W.index(["UADD_BugSack"], use_cache=False))
            finally:
                W.CACHE = real

    def test_side_by_side_equals_one_by_one(self):
        mods = [m for m in ("UADD_BugSack", "UADD_TomTom", "UADD_Scrap") if m in W.MODULES]
        self.assertEqual(W._all_records(mods), [W.records(m) for m in mods])

    def test_two_runs_at_once_read_the_addons_once(self):
        with tempfile.TemporaryDirectory() as d:
            log = Path(d) / "log"
            code = ("import sys, time; from pathlib import Path; sys.path.insert(0, sys.argv[1]); import width_check as W\n"
                    "W.CACHE = Path(sys.argv[2]) / 'width.json'\n"
                    "def slow(m):\n    open(sys.argv[2] + '/log', 'a').write(m + '\\n'); time.sleep(1.5); return []\n"
                    "W.records = slow\nprint(W.index(['UADD_BugSack', 'UADD_TomTom']))")
            two = [subprocess.Popen([sys.executable, "-B", "-c", code, str(Path(W.__file__).parent), d],
                                    stdout=subprocess.PIPE, text=True) for _ in range(2)]
            out = [p.communicate(timeout=120)[0] for p in two]
            self.assertEqual(out[0], out[1])
            self.assertIn("UADD_TomTom", out[0])
            self.assertEqual(sorted(log.read_text().split()), ["UADD_BugSack", "UADD_TomTom"])


if __name__ == "__main__":
    unittest.main()
