"""tools/health_boxes.py: the boxed characters (UADD/BoxChars.lua) first and loud, module errors loud (the owner's
{rts = 6} was silent until 2026-12-04), the detector's looks shown. Alone: python3 -m unittest tools.test_health_boxes"""
import contextlib
import io
import os
import sys
import unittest

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import health_boxes  # noqa: E402
import health_report  # noqa: E402


def db(health):
    return {"UADD_DB": {"health": health}}


def out_of(fn, *args, **kw):
    buf = io.StringIO()
    with contextlib.redirect_stdout(buf):
        n = fn(*args, **kw)
    return n, buf.getvalue()


class BoxesAndErrors(unittest.TestCase):
    def test_errors_loud(self):
        n, text = out_of(health_boxes.errors_report, *health_boxes.collect_errors([db({"errors": {"rts": 6}}),
                                                                                  db({"errors": {"core": 2}})]))
        self.assertEqual(n, 8)
        self.assertIn("!!! GAME HEALTH: UADD code failed 8 times", text)
        self.assertIn("errors rts = 6", text)
        self.assertIn("errors core = 2: an error of no module (core)", text)

    def test_errors_old_and_undated_quiet(self):
        saved = db({"errors": {"rts": 6, "wtw": 1, "core": 3},
                    "errorsLast": {"rts": {"at": 9, "version": "1.4.0", "sample": "stack overflow"},
                                   "wtw": {"at": 1764806400, "version": "1.4.1"}}})
        n, text = out_of(health_boxes.errors_report, *health_boxes.collect_errors([saved]), current="1.4.1",
                         dated=True)
        self.assertEqual(n, 1)
        self.assertIn("errors wtw = 1", text)
        self.assertIn("errors rts = 6, last in UADD 1.4.0 (installed: 1.4.1): may be fixed", text)
        self.assertIn("errors core = 3, all counted by an older UADD", text)
        n, _ = out_of(health_boxes.errors_report, *health_boxes.collect_errors([db({"errors": {"a": -1, "b": "x"}}),
                                                                                db({"errors": 5}), {}]))
        self.assertEqual(n, 0)

    def test_shipped_safe_writes_record(self):
        with open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "UADD", "Safe.lua"),
                  encoding="utf-8") as f:
            src = f.read()
        self.assertIn("h.errorsLast[key] = {", src)
        self.assertIn('pcall(Count, "core", err)', src)       # an error of no module is kept, under "core"

    def test_box_chars_loud(self):
        saved = db({"boxchars": {
            "FRIZQT___CYR.TTF|U+00B7": {"n": 3, "ch": "·", "font": "FRIZQT___CYR.TTF", "size": 12, "mod": "wtw",
                                        "where": "WTWFrame: Сховати · Показати", "at": 1764806400},
            "GameFontNormal|U+02BC": {"n": 1, "ch": "ʼ", "font": "GameFontNormal", "at": 5},
            "FRIZQT__.TTF|U+0436": {"n": 2, "font": "FRIZQT__.TTF", "all": True, "at": 6},
            "bad key": {"n": 1}, "x|U+ZZZZ": 5}, "boxcharsMore": 4})
        n, text = out_of(health_boxes.box_chars, [saved, db({"boxchars": {"FRIZQT___CYR.TTF|U+00B7": {"n": 2}}})])
        self.assertEqual(n, 4)                                  # 3 characters and the ones past the cap
        lines = text.splitlines()
        self.assertTrue(lines[0].startswith("!!! BOXES: UADD saw 4 characters"))
        self.assertEqual(lines[1], "  · U+00B7 in FRIZQT___CYR.TTF 12, module wtw, 5 times")
        self.assertIn("where: WTWFrame: Сховати · Показати; last: 2025-12-04 00:00 UTC", lines[2])
        self.assertIn("ж U+0436 in FRIZQT__.TTF, module ?, 2 times (the font lacks that whole script)", text)
        self.assertIn("ʼ U+02BC in GameFontNormal", text)
        self.assertIn("4 more over the cap", text)
        self.assertEqual(out_of(health_boxes.box_chars, [db({"boxchars": "x"}), {}, db({"guard": {}})]), (0, ""))

    def test_box_look(self):
        saved = db({"boxlook": {"texts": 40, "mods": {"wtw": 30, "rts": 4}, "last": 1764806400, "version": "1.4.2"}})
        _, text = out_of(health_boxes.box_look, [saved, db({"boxlook": {"texts": 2, "mods": {"wtw": 1}}})])
        self.assertEqual(text.strip(), "box detector looked at 42 texts (wtw 31, rts 4); last: 2025-12-04 00:00 UTC, "
                                       "UADD 1.4.2")
        self.assertIn("no boxes found proves nothing", out_of(health_boxes.box_look, [db({})], installed=True)[1])
        self.assertEqual(out_of(health_boxes.box_look, [db({})])[1], "")      # an older UADD: no detector, silent
        self.assertEqual(out_of(health_boxes.box_look, [{}], installed=True)[1], "")   # never ran: nothing to say

    def test_game_health_boxes_first(self):
        import tempfile
        from unittest import mock
        import addons_path
        saved = db({"guard": {"tip": 1}, "errors": {"rts": 6},
                    "boxchars": {"ARIALN.TTF|U+2116": {"n": 1, "ch": "№", "font": "ARIALN.TTF"}}})
        with tempfile.TemporaryDirectory() as live:
            env = {k: v for k, v in os.environ.items() if k != "UADD_ADDONS_DIR"}
            with mock.patch.dict(os.environ, env, clear=True), mock.patch.object(addons_path, "live_dir", lambda: live):
                n, text = out_of(health_report.game_health, [saved])
        self.assertEqual(n, 8)                                  # 1 character, 6 errors, 1 repair
        lines = text.splitlines()
        self.assertTrue(lines[0].startswith("!!! BOXES"), lines[0])
        self.assertLess(text.index("errors rts = 6"), text.index("guard tip = 1"))


if __name__ == "__main__":
    unittest.main()
