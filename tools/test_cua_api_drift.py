"""tools/cua_api_drift.py flags each change of ClassicUA's API and each ClassicUA-family addon that translates an
addon we have a module for; the real pin is read (a note there is shown as a skip, never a failed push, because
the addon may change by itself). python3 -m unittest tools.test_cua_api_drift"""
import os
import sys
import tempfile
import unittest

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import addons_path  # noqa: E402
import cua_api_drift as C  # noqa: E402


def api_text(version=1, funcs=None):
    funcs = sorted(C.KNOWN_FUNCS) if funcs is None else funcs
    rows = "".join("    %s = safe(%s),\n" % (f, f) for f in funcs)
    return "local x = 1\nlocal ClassicUA_API = {\n    -- increments\n    version = %s,\n\n%s}\n\napi.prepare = 1\n" % (
        version, rows)


def make_addon(base, name, toc):
    os.makedirs(os.path.join(base, name))
    with open(os.path.join(base, name, name + ".toc"), "w", encoding="utf-8") as f:
        f.write(toc)


class CuaApiDrift(unittest.TestCase):
    def test_parse(self):
        self.assertEqual(C.parse_api(api_text()), (1, set(C.KNOWN_FUNCS)))

    def test_clean(self):
        self.assertEqual(C.api_notes(api_text()), [])

    def test_version(self):
        self.assertIn("API VERSION", "\n".join(C.api_notes(api_text(version=2))))

    def test_removed(self):
        out = "\n".join(C.api_notes(api_text(funcs=sorted(C.KNOWN_FUNCS - {"GetZoneName", "GetObjectName"}))))
        self.assertIn("API REMOVED (UADD USES IT): ClassicUA_API.GetZoneName", out)
        self.assertIn("API REMOVED: ClassicUA_API.GetObjectName", out)    # not used: the quieter line

    def test_added(self):
        out = "\n".join(C.api_notes(api_text(funcs=sorted(C.KNOWN_FUNCS) + ["GetMapName"])))
        self.assertIn("API ADDED: ClassicUA_API.GetMapName", out)

    def test_gone(self):
        self.assertIn("API GONE", "\n".join(C.api_notes(None)))

    def test_check_reads_the_file(self):
        with tempfile.TemporaryDirectory() as t:
            os.makedirs(os.path.join(t, "ClassicUA", "scripts"))
            self.assertIn("API GONE", "\n".join(C.check(t, None, ["Questie"])))
            with open(os.path.join(t, C.API_FILE), "w", encoding="utf-8") as f:
                f.write(api_text(version=3))
            self.assertIn("API VERSION", "\n".join(C.check(t, None, ["Questie"])))

    def test_family(self):
        with tempfile.TemporaryDirectory() as t, tempfile.TemporaryDirectory() as live:
            make_addon(live, "QuestieUkStandIn",
                       "## Title: Questie translation - Ukrainian\n## OptionalDeps: Questie, ClassicUA\nx.lua\n")
            make_addon(live, "SomethingElse", "## Title: Other\n## Dependencies: Questie\n")        # not Ukrainian
            make_addon(live, "UkrainianNoDeps", "## Title: Ukrainian pack\n## Dependencies: Nothing\n")
            make_addon(live, "UADD_Questie", "## Title: UADD Questie\n## OptionalDeps: Questie, ClassicUA\n")  # ours
            make_addon(t, "ClassicUA", "## Title: ClassicUA\n")
            os.makedirs(os.path.join(t, "ClassicUA", "scripts"))
            with open(os.path.join(t, C.API_FILE), "w", encoding="utf-8") as f:
                f.write(api_text())
            out = C.check(t, live, ["Questie"])
            self.assertEqual(len(out), 1, out)
            self.assertIn("NEW ADDON: QuestieUkStandIn", out[0])
            self.assertIn("Questie translation - Ukrainian", out[0])
            old = dict(C.FAMILY_KNOWN)
            C.FAMILY_KNOWN["QuestieUkStandIn"] = "read"
            try:
                self.assertEqual(C.check(t, live, ["Questie"]), [])
            finally:
                C.FAMILY_KNOWN.clear()
                C.FAMILY_KNOWN.update(old)

    def test_known_funcs_match_cua_api_lua(self):
        """UADD/cua_api.lua calls only names this tool knows."""
        p = os.path.join(HERE, "..", "UADD", "cua_api.lua")
        if not os.path.isfile(p):
            self.skipTest("no UADD/cua_api.lua yet")
        import re
        with open(p, encoding="utf-8") as f:
            used = set(re.findall(r"\b(Get[A-Z]\w+)\b", f.read())) & {n for n in C.KNOWN_FUNCS | C.USED}
        self.assertTrue(used <= C.KNOWN_FUNCS)
        self.assertTrue(C.USED <= C.KNOWN_FUNCS)

    def test_real_pin(self):
        root = os.environ.get("UADD_ADDONS_DIR") or (str(addons_path.pin_dir()) if addons_path.pin_dir() else None)
        if not root or not os.path.isfile(os.path.join(root, C.API_FILE)):
            self.skipTest("NOT CHECKED: no pinned ClassicUA scripts/api.lua (python3 tools/pin_addons.py --only ClassicUA)")
        lines = C.check(root, None)
        if lines:   # the addon changed by itself: a note for the update run, not a failed push
            self.skipTest("NOTE for update-translations:\n" + "\n".join(lines))


if __name__ == "__main__":
    unittest.main()
