"""tools/modules.py names each test and generator file's module. Lesson 69: "lm" gave LiteMount Leatrix Maps's files."""
import re
import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import modules  # noqa: E402


def folders():
    return sorted(p.name for p in modules.REPO.glob("UADD_*") if p.is_dir())


class ModulesTest(unittest.TestCase):
    def test_capitals_shared_by_two_modules_are_in_alias(self):
        """Two modules with the same capitals ("lm") make a short key name the wrong one, with no error."""
        seen = {}
        for f in folders():
            caps = "".join(w[0] for w in re.findall(r"[A-Z][a-z0-9]*", f[5:])).lower()
            seen.setdefault(caps, []).append(f)
        # one letter ("a": Attune, Auctionator) is no key: every file key is 2 letters or more
        clash = {c: fs for c, fs in seen.items() if len(c) > 1 and len(fs) > 1 and c not in modules.ALIAS}
        self.assertEqual(clash, {}, "add each short key to ALIAS in tools/modules.py")

    def test_lm_is_leatrix_maps(self):
        fs = folders()
        if "UADD_LeatrixMaps" not in fs:
            self.skipTest("no UADD_LeatrixMaps")
        self.assertEqual(modules.owner("lm", fs, True), "UADD_LeatrixMaps")
        self.assertEqual(modules.owner("litemount", fs, False), "UADD_LiteMount")

    def test_alias_points_at_real_modules(self):
        fs = folders()
        for key, f in modules.ALIAS.items():
            self.assertIn(f, fs, f"ALIAS {key!r}")


if __name__ == "__main__":
    unittest.main()
