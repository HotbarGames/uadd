"""tools/health_audit.py (health_report.py --audit): main() reads a real-shaped saved file from disk (bytes: a str
reader crashed with TypeError, 2026-12-20), lists the English left with its frame path, the unmeasured cut texts, and
reads the audit's own slot so a later plain /uadd selftest cannot hide it."""
import contextlib
import io
import os
import sys
import tempfile
import unittest

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import health_audit  # noqa: E402

# Shaped as the client writes UADD.lua: tabs, ["key"] = value, trailing commas, a Cyrillic sample, made-up English.
AUDIT = """\t["%s"] = {
\t\t["audit"] = true,
\t\t["at"] = %d,
\t\t["done"] = true,
\t\t["version"] = "1.6.2",
\t\t["only"] = "bgt",
\t\t["modules"] = {
\t\t\t["bgt"] = {
\t\t\t\t["checked"] = 248,
\t\t\t\t["tips"] = 3,
\t\t\t\t["opened"] = {
\t\t\t\t\t"open", -- [1]
\t\t\t\t\t"options 2", -- [2]
\t\t\t\t},
\t\t\t\t["left"] = {
\t\t\t\t\t{
\t\t\t\t\t\t["p"] = "WobblyFrame.Button (tooltip)",
\t\t\t\t\t\t["t"] = "%s",
\t\t\t\t\t\t["k"] = "has words",
\t\t\t\t\t}, -- [1]
\t\t\t\t},
\t\t\t\t["counts"] = {
\t\t\t\t\t["left"] = 1,
\t\t\t\t\t["clipOpen"] = 4,
\t\t\t\t},
\t\t\t\t["english"] = {
\t\t\t\t\t"WobblyFrame: Гаджет", -- [1]
\t\t\t\t},
\t\t\t},
\t\t},
\t},
"""


def saved(*slots):
    body = "".join(AUDIT % s for s in slots)
    return ("\nUADD_DB = {\n\t[\"health\"] = {\n%s\t},\n\t[\"version\"] = \"1.6.2\",\n}\n" % body).encode("utf-8")


class Main(unittest.TestCase):
    def run_main(self, data, *extra):
        with tempfile.TemporaryDirectory() as d:
            path = os.path.join(d, "UADD.lua")
            with open(path, "wb") as f:
                f.write(data)
            out = io.StringIO()
            with contextlib.redirect_stdout(out):
                code = health_audit.main(["--audit", *extra, path])
        return code, out.getvalue()

    def test_reads_a_saved_file_from_disk(self):
        code, text = self.run_main(saved(("selftest", 1797758984, "Wobbly gizmo shelf")), "bgt")
        self.assertEqual(code, 1, text)
        self.assertIn("English: Wobbly gizmo shelf  @ WobblyFrame.Button (tooltip) (has words)", text)
        self.assertIn("3 tooltips", text)
        self.assertIn("maybe cut, not measured: 4", text)
        self.assertNotIn("cannot read", text)

    def test_own_slot_beats_a_later_plain_selftest(self):
        data = saved(("audit", 1797758000, "Wobbly gizmo shelf")).replace(
            b'["health"] = {\n', b'["health"] = {\n\t["selftest"] = {\n\t\t["at"] = 1797759999,\n\t\t["done"] = true,\n\t},\n')
        code, text = self.run_main(data)
        self.assertEqual(code, 1, text)
        self.assertIn("Wobbly gizmo shelf", text)

    def test_each_modules_newest_run(self):
        """The owner's run of 2026-12-21: bgt, rts, then mastercraft audited; one slot kept only mastercraft's, and
        `--audit bgt` printed nothing. health.audits keeps one entry per module; each is listed with its own time."""
        def entry(key, at, text, skip=None):
            m = ('\t\t\t\t["skip"] = "%s",\n' % skip) if skip else (
                '\t\t\t\t["checked"] = 10,\n\t\t\t\t["left"] = { { ["p"] = "WobblyFrame.Title", ["t"] = "%s", }, },\n'
                % text)
            return ('\t\t["%s"] = {\n\t\t\t["audit"] = true,\n\t\t\t["at"] = %d,\n\t\t\t["done"] = true,\n'
                    '\t\t\t["version"] = "1.6.2",\n\t\t\t["modules"] = {\n\t\t\t\t["%s"] = {\n%s\t\t\t\t},\n'
                    '\t\t\t},\n\t\t},\n' % (key, at, key, m))
        audits = entry("bgt", 1797758000, "Wobbly bgt label") + entry("rts", 1797759000, "Wobbly rts label")
        newer = ('\t["selftest"] = {\n\t\t["audit"] = true,\n\t\t["at"] = 1797760000,\n\t\t["done"] = true,\n'
                 '\t\t["modules"] = {\n\t\t\t["mastercraft"] = { ["left"] = { { ["p"] = "MFrame.Title", '
                 '["t"] = "Wobbly mc label", }, }, },\n\t\t\t["bgt"] = { ["skip"] = "off", },\n\t\t},\n\t},\n')
        data = ("\nUADD_DB = {\n\t[\"health\"] = {\n\t[\"audits\"] = {\n%s\t},\n%s\t},\n}\n" % (audits, newer)).encode()
        code, text = self.run_main(data)
        self.assertEqual(code, 1, text)
        for t in ("Wobbly bgt label", "Wobbly rts label", "Wobbly mc label"):
            self.assertIn(t, text)
        self.assertIn("audit: the newest run of each module (3)", text)
        self.assertIn("bgt (2026-12-20 09:13 UTC, UADD 1.6.2", text)              # its own run, not the newest one
        code, text = self.run_main(data, "bgt")
        self.assertEqual(code, 1, text)
        self.assertIn("Wobbly bgt label", text)                                  # a later skip of bgt hides nothing
        self.assertNotIn("Wobbly rts label", text)
        code, text = self.run_main(data, "gizmo")
        self.assertEqual(code, 0, text)
        self.assertIn("no /uadd audit run of gizmo saved", text)

    def test_no_file(self):
        with tempfile.TemporaryDirectory() as d:
            out = io.StringIO()
            with contextlib.redirect_stdout(out):
                code = health_audit.main(["--audit", os.path.join(d, "UADD.lua")])
        self.assertEqual(code, 1)
        self.assertIn("cannot read", out.getvalue())


if __name__ == "__main__":
    unittest.main()
