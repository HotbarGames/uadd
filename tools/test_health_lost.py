"""tools/health_lost.py: why a text we had words for ended English (UADD/Lost.lua, lesson 108), in the «перевірив»
report. Alone: python3 -m unittest tools.test_health_lost"""
import contextlib
import io
import os
import sys
import unittest

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import health_lost  # noqa: E402


def run(rec, current=None):
    saved = [{"UADD_DB": {"health": {} if rec is None else {"lost": rec}}}]
    buf = io.StringIO()
    with contextlib.redirect_stdout(buf):
        n = health_lost.lost(saved, current=current)
    return n, buf.getvalue()


def row(why, en, mod="oneforall"):
    return {"why": why, "mod": mod, "en": en, "n": 2, "path": "OneForAllBuffReminder.FontString"}


class HealthLost(unittest.TestCase):
    def test_no_record(self):
        n, out = run(None)
        self.assertEqual(n, 0)
        self.assertIn("only while /uadd missed on", out)

    def test_rows_and_cap(self):
        rec = {"v": "1.6.2", "since": "a", "last": "b", "fonts": "64/3", "more": 4,
               "list": {"1": row("route", "Gizmo"), "2": row("cap", "Minor Wizard Oil"), "3": row("width", "Wide")}}
        n, out = run(rec, current="1.6.2")
        self.assertEqual(n, 2)                      # cap and width; route only reports
        self.assertIn("FONT CAP REACHED", out)
        self.assertIn("64/3 of 64", out)
        self.assertLess(out.index("cap    oneforall"), out.index("route  oneforall"))   # fixable kinds first
        self.assertIn("(OneForAllBuffReminder.FontString)", out)
        self.assertIn("4 more not kept", out)

    def test_width_numbers(self):                   # lesson 5 again: a "width" row says ours / room / English
        r = row("width", "Minor Wizard Oil")
        r["px"] = "180/176/146"
        n, out = run({"v": "1", "list": {"1": r, "2": row("width", "No numbers")}}, current="1")
        self.assertEqual(n, 2)
        self.assertIn("ours/room/en 180/176/146 px", out)
        self.assertEqual(out.count("ours/room/en"), 1)

    def test_refused_before_a_source(self):         # lesson 108: OneForAll's card titles say why (CardWait.lua T.No)
        n, out = run({"v": "1", "list": {str(i): row(w, "Gizmo") for i, w in enumerate(("nobuff", "other", "odd"))}}, current="1")
        self.assertEqual(n, 3)
        for why in ("its card shows no buff", "the title is not its card's buff", "the title is no bare game name"):
            self.assertIn(why, out)

    def test_no_cap_line_below_cap(self):
        n, out = run({"v": "1", "fonts": "12/0", "list": {"1": row("font", "x")}}, current="1")
        self.assertEqual(n, 1)
        self.assertNotIn("FONT CAP REACHED", out)

    def test_older_version_quiet(self):
        n, out = run({"v": "1.0", "list": {"1": row("cap", "x")}}, current="1.6.2")
        self.assertEqual(n, 0)
        self.assertIn("older than the installed 1.6.2", out)

    def test_odd_data(self):
        for rec in ({"list": "x"}, {"list": {"a": 5, "b": {"why": 3}}}, {"fonts": 7}, {}):
            run(rec)

    def test_in_game_health(self):
        here = os.path.dirname(os.path.abspath(__file__))
        with open(os.path.join(here, "health_report.py"), encoding="utf-8") as f:
            self.assertIn("health_lost.lost(parsed", f.read())


if __name__ == "__main__":
    unittest.main()
