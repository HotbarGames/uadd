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

    def test_no_file(self):
        with tempfile.TemporaryDirectory() as d:
            out = io.StringIO()
            with contextlib.redirect_stdout(out):
                code = health_audit.main(["--audit", os.path.join(d, "UADD.lua")])
        self.assertEqual(code, 1)
        self.assertIn("cannot read", out.getvalue())


if __name__ == "__main__":
    unittest.main()
