"""tools/health_report.py: the guard's repairs from saved data reach the report, loudly, and odd data is safe."""
import contextlib
import io
import os
import sys
import unittest

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import health_report  # noqa: E402


def db(health):
    return {"UADD_DB": {"health": health}}


class HealthReport(unittest.TestCase):
    def run_report(self, *saved):
        out = io.StringIO()
        with contextlib.redirect_stdout(out):
            n = health_report.report(*health_report.collect(saved))
        return n, out.getvalue()

    def test_guard_repairs_are_loud(self):
        n, text = self.run_report(db({"guard": {"tip": 106, "line": 2}}), db({"guard": {"tip": 4}}))
        self.assertEqual(n, 112)
        self.assertIn("GAME HEALTH", text)
        self.assertIn("guard tip = 110", text)

    def test_quiet_without_repairs(self):
        n, text = self.run_report(db({"guard": {"tip": 0}}), {}, {"UADD_DB": 5}, db("x"))
        self.assertEqual((n, text), (0, ""))

    def test_odd_counts_ignored(self):
        n, _ = self.run_report(db({"guard": {"a": -1, "b": True, "c": "9", "d": float("nan"), "e": {}}}))
        self.assertEqual(n, 0)

    def test_last_newest_kept_and_shown(self):
        old = {"at": 1000, "version": "1.2.3", "sample": "OldFrame: a"}
        new = {"at": 1764144000, "version": "1.2.4", "sample": "LayerSwapPanel: Змінити лейер"}
        n, text = self.run_report(db({"guard": {"box": 2}, "guardLast": {"box": new}}),
                                  db({"guard": {"box": 1, "boxfail": 1}, "guardLast": {"box": old}}))
        self.assertEqual(n, 4)
        self.assertIn("guard box = 3: a text drew boxes", text)
        self.assertIn("guard boxfail = 1: a text drew boxes and nothing fixed it", text)
        self.assertIn("last: 2025-11-26 08:00 UTC, UADD 1.2.4, sample: LayerSwapPanel: Змінити лейер", text)
        self.assertNotIn("OldFrame", text)

    def test_older_version_quiet(self):
        saved = db({"guard": {"box": 5, "font": 1}, "guardLast": {"box": {"at": 9, "version": "1.2.3"},
                                                                 "font": {"at": 9, "version": "1.2.4"}}})
        out = io.StringIO()
        with contextlib.redirect_stdout(out):
            n = health_report.report(*health_report.collect([saved]), current="1.2.4")
        self.assertEqual(n, 1)
        self.assertIn("guard font = 1: UADD code changed", out.getvalue())
        self.assertIn("guard box = 5, last in UADD 1.2.3 (installed: 1.2.4): may be fixed", out.getvalue())
        with contextlib.redirect_stdout(io.StringIO()):          # no version known: every kind counts
            self.assertEqual(health_report.report(*health_report.collect([saved])), 6)

    def test_undated_counts_quiet(self):
        # 2026-11-27: "guard tip = 209" shouted, all from UADD before guardLast (2026-11-20..23, lesson 18 again).
        # An installed UADD that writes guardLast dates each repair, so a count with no record is old.
        saved = db({"guard": {"tip": 209, "box": 2}, "guardLast": {"box": {"at": 9, "version": "1.3.0"}}})
        out = io.StringIO()
        with contextlib.redirect_stdout(out):
            n = health_report.report(*health_report.collect([saved]), current="1.3.0", dated=True)
        self.assertEqual(n, 2)
        self.assertIn("guard box = 2: a text drew boxes", out.getvalue())
        self.assertIn("guard tip = 209, all counted by an older UADD (no record of when; installed: 1.3.0)",
                      out.getvalue())
        self.assertNotIn("guard tip = 209:", out.getvalue())
        with contextlib.redirect_stdout(io.StringIO()):          # an older UADD installed: no record is the norm
            self.assertEqual(health_report.report(*health_report.collect([saved]), current="1.3.0"), 211)

    def test_installed_dates(self):
        import tempfile
        with tempfile.TemporaryDirectory() as d:
            self.assertFalse(health_report.installed_dates(d))
            os.makedirs(os.path.join(d, "UADD"))
            with open(os.path.join(d, "UADD", "Guard.lua"), "w", encoding="utf-8") as f:
                f.write("h.guard[kind] = 1\n")
            self.assertFalse(health_report.installed_dates(d))
            with open(os.path.join(d, "UADD", "Guard.lua"), "a", encoding="utf-8") as f:
                f.write("h.guardLast = {}\n")
            self.assertTrue(health_report.installed_dates(d))
        self.assertFalse(health_report.installed_dates(None))
        with open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "UADD", "Guard.lua"),
                  encoding="utf-8") as f:                       # the shipped guard still writes the record
            self.assertIn("h.guardLast[kind] = {", f.read())

    def test_odd_last_safe(self):
        odd = {"a": 5, "b": {"at": -3, "version": 7, "sample": {}}, "c": {"at": float("nan"), "sample": "x\n|y" * 99},
               "d": {"at": "9", "version": "v\x00"}}
        guard, _, last = health_report.collect([db({"guard": {"a": 1, "c": 1, "zz": 1}, "guardLast": odd}),
                                                db({"guardLast": "x"})])
        self.assertEqual(sorted(last), ["c", "d"])
        self.assertEqual(last["c"]["at"], None)
        self.assertLessEqual(len(last["c"]["sample"]), health_report.SAMPLE)
        self.assertNotIn("\n", last["c"]["sample"])
        n, text = self.run_report(db({"guard": {"zz": 2}, "guardLast": odd}))
        self.assertEqual(n, 2)
        self.assertIn("guard zz = 2: a kind this tool does not know", text)

    def test_saved_file_parsed(self):
        import missed
        src = ('UADD_DB = {\n["health"] = {\n["guard"] = {\n["box"] = 1,\n},\n["guardLast"] = {\n["box"] = {\n'
               '["at"] = 1764144000,\n["version"] = "1.2.4",\n["sample"] = "Btn: \\"ой\\"",\n},\n},\n},\n}\n')
        guard, _, last = health_report.collect([missed.parse(src.encode("utf-8"))])
        self.assertEqual((guard, last["box"]["sample"]), ({"box": 1}, 'Btn: "ой"'))

    def test_installed_version(self):
        import tempfile
        with tempfile.TemporaryDirectory() as d:
            self.assertIsNone(health_report.installed_version(d))
            os.makedirs(os.path.join(d, "UADD"))
            with open(os.path.join(d, "UADD", "UADD.toc"), "w", encoding="utf-8") as f:
                f.write("﻿## Interface: 11507\n## Version: 1.2.4\n")
            self.assertEqual(health_report.installed_version(d), "1.2.4")
        self.assertIsNone(health_report.installed_version(None))

    def test_probe_printed(self):
        _, text = self.run_report(db({"probe": {"keepsFileOverObject": True, "build": 11507, "at": 1}}))
        self.assertIn("keepsFileOverObject=True", text)
        self.assertNotIn("at=", text)


class GameHealthDir(unittest.TestCase):
    """Lesson 68: health_report.game_health reads UADD's install from the live folder, not the pin."""

    def test_live_dir_not_pin(self):
        import tempfile
        from unittest import mock
        import addons_path
        with tempfile.TemporaryDirectory() as pin, tempfile.TemporaryDirectory() as live:
            os.makedirs(os.path.join(live, "UADD"))
            with open(os.path.join(live, "UADD", "Guard.lua"), "w", encoding="utf-8") as f:
                f.write("h.guardLast = {}\n")
            with open(os.path.join(live, "UADD", "UADD.toc"), "w", encoding="utf-8") as f:
                f.write("## Version: 1.3.0\n")
            saved = db({"guard": {"tip": 209}})
            env = {k: v for k, v in os.environ.items() if k != "UADD_ADDONS_DIR"}
            with mock.patch.dict(os.environ, env, clear=True), \
                    mock.patch.object(addons_path, "addons_dir", lambda: pin), \
                    mock.patch.object(addons_path, "live_dir", lambda: live), \
                    contextlib.redirect_stdout(io.StringIO()) as out:
                n = health_report.game_health([saved])
            self.assertEqual(n, 0)                               # undated count of an older UADD: quiet
            self.assertIn("older UADD", out.getvalue())
            self.assertIn("installed: 1.3.0", out.getvalue())


def selftest_out(*saved):
    out = io.StringIO()
    with contextlib.redirect_stdout(out):
        n = health_report.selftest(saved)
    return n, out.getvalue()


class SelfTest(unittest.TestCase):
    """The /uadd selftest record (UADD/SelfTest.lua) reaches the report: counts, samples, failed checks, skips."""
    REC = {"version": "1.4.0", "client": "69913", "at": 1764144000, "done": True, "modules": {
        "oneforall": {"checked": 40, "pages": 2, "counts": {"boxes": 1, "cut": 1},
                      "boxes": ["MainFrame: Звичайний [U+00B7]"], "cut": {1: "Tab: Довга назва"}, "english": [],
                      "hold": {"result": "fail", "texts": 3, "bad": 1, "lines": ["held, still ours: Row: Рядок"]},
                      "offon": {"result": "ok", "texts": 3, "bad": 0, "lines": []}},
        "questie": {"skip": "no recipe"}, "wtw": {"skip": "off"}}}

    def test_problems_counted_and_shown(self):
        n, text = selftest_out(db({"selftest": self.REC}))
        self.assertEqual(n, 3)
        self.assertIn("!!! selftest (2025-11-26 08:00 UTC, UADD 1.4.0, client 69913): done, 3 problems", text)
        self.assertIn("!!! oneforall: 40 texts, 2 pages; boxes 1, cut 1, English 0, errors 0, key fail, off/on ok",
                      text)
        for line in ("BOXES: MainFrame: Звичайний [U+00B7]", "cut: Tab: Довга назва", "key: held, still ours",
                     "no recipe: questie", "off: wtw", "docs/OPEN-BOXES.md"):
            self.assertIn(line, text)

    CLEAN = {"at": 1764200000, "done": True, "modules": {
        "oneforall": {"checked": 5, "counts": {}, "hold": {"result": "ok"}, "offon": {"result": "none"}}}}

    def test_clean_run_quiet_and_newest_kept(self):
        n, text = selftest_out(db({"selftest": self.REC}), db({"selftest": self.CLEAN}))
        self.assertEqual(n, 0)
        self.assertIn("done, 0 problems", text)
        self.assertNotIn("!!!", text)
        self.assertNotIn("BOXES", text)

    def test_stopped_unfinished_and_error_count(self):
        # A run that checked less than it should is a problem, though each module it reached was clean (review item 7).
        cases = (({"done": False, "stopped": "combat"}, 1, "stopped: combat, 1 problems"),
                 ({"done": False}, 1, "stopped: not finished, 1 problems"),
                 ({"err": "Tick: boom"}, 1, "done; error: Tick: boom, 1 problems"),
                 ({"done": False, "stopped": "combat", "err": "x"}, 2, "stopped: combat; error: x, 2 problems"))
        for change, want, line in cases:
            n, text = selftest_out(db({"selftest": dict(self.CLEAN, **change)}))
            self.assertEqual(n, want, change)
            self.assertIn("!!! selftest (", text)
            self.assertIn(line, text)

    def test_odd_data_safe(self):
        odd = {"at": "x", "err": 5, "modules": {"a": "x", 1: {"counts": "x", "hold": 3, "boxes": "x"},
                                                 "b": {"counts": {"boxes": -2, "cut": True}, "err": "boom"}}}
        n, text = selftest_out(db({"selftest": odd}), db({"selftest": "x"}), {"UADD_DB": 5}, {})
        self.assertEqual(n, 2)                                   # "boom", and a run with no done: true
        self.assertIn("error: boom", text)
        self.assertEqual(selftest_out(db({}), {}), (0, ""))

    def test_saved_file_parsed(self):
        import missed
        src = ('UADD_DB = {\n["health"] = {\n["selftest"] = {\n["at"] = 1764144000,\n["done"] = true,\n'
               '["modules"] = {\n["oneforall"] = {\n["checked"] = 2,\n["counts"] = {\n["english"] = 1,\n},\n'
               '["english"] = {\n"Row: Plain words", -- [1]\n},\n},\n},\n},\n},\n}\n')
        n, text = selftest_out(missed.parse(src.encode("utf-8")))
        self.assertEqual(n, 1)
        self.assertIn("English: Row: Plain words", text)

    def test_swept_module(self):
        # Piece 7: a module with no recipe is swept (UADD/SelfTestSweep.lua); another's text under off is no problem.
        rec = {"at": 1764300000, "done": True, "modules": {
            "pawn": {"how": "sweep", "roots": 2, "checked": 9, "counts": {}, "hold": {"result": "ok"},
                     "offon": {"result": "ok", "other": 2, "lines": []}},
            "questie": {"how": "sweep", "skip": "not shown"}}}
        n, text = selftest_out(db({"selftest": rec}))
        self.assertEqual(n, 0)
        self.assertIn("  pawn (swept): 9 texts, 2 windows shown; boxes 0, cut 0, English 0, errors 0, key ok, "
                      "off/on ok (2 another's)", text)
        self.assertIn("  not shown: questie", text)


if __name__ == "__main__":
    unittest.main()
