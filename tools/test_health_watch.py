"""tools/health_watch.py: the passive watch's notes in the «перевірив» report. Alone: python3 -m unittest
tools.test_health_watch"""
import contextlib
import io
import os
import sys
import unittest

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import health_watch  # noqa: E402


def db(watch):
    return [{"UADD_DB": {"health": {"watch": watch}}}]


def out_of(*args, **kw):
    buf = io.StringIO()
    with contextlib.redirect_stdout(buf):
        n = health_watch.watch(*args, **kw)
    return n, buf.getvalue()


REC = {"v": "1.5", "since": "2026-12-10 10:00", "last": "2026-12-10 11:00", "looks": 40, "n": 4, "more": 3,
       "list": {"half|wm|A": {"kind": "half", "mod": "wm", "path": "A", "text": "Продати junk", "n": 1, "maybe": True},
                "box|wm|B": {"kind": "box", "mod": "wm", "path": "B", "text": "Сумка", "n": 2,
                             "font": "Fonts\\FRIZQT___CYR.TTF", "size": 12},
                "cut|wm|C": {"kind": "cut", "mod": "wm", "path": "C", "text": "Сортувати", "en": "Sort", "n": 1},
                "english|wm|D": {"kind": "english", "mod": "wm", "path": "D", "text": "Sort bags", "n": 1}}}


class HealthWatch(unittest.TestCase):
    def test_notes_in_order(self):
        n, out = out_of(db(REC), current="1.5")
        self.assertEqual(n, 3)          # box, english, cut; the half line only reports
        lines = out.splitlines()
        self.assertIn("40 texts judged, 4 notes", lines[0])
        kinds = [x.split()[0] for x in lines[1:5]]
        self.assertEqual(kinds, ["box", "english", "cut", "half"])
        self.assertIn("FRIZQT___CYR.TTF 12", out)
        self.assertIn("EN «Sort»", out)
        self.assertIn("3 more not kept", out)

    def test_older_version_is_no_problem(self):
        n, out = out_of(db(REC), current="1.6")
        self.assertEqual(n, 0)
        self.assertIn("older than the installed 1.6", out)

    def test_never_looked_and_no_record(self):
        n, out = out_of(db({"v": "1.5", "looks": 0, "list": {}}), current="1.5")
        self.assertEqual(n, 0)
        self.assertIn("never looked", out)
        n, out = out_of([{"UADD_DB": {}}], current="1.5")
        self.assertIn("no record", out)

    def test_odd_values(self):
        n, out = out_of(db({"v": 3, "looks": "x", "list": {"a": 5, "b": {"kind": None, "n": "q"}}}))
        self.assertEqual(n, 0)
        n, out = out_of(db({"list": [1, 2]}))
        self.assertEqual(n, 0)

    def test_keyjudge(self):
        kj = {"v": 1, "presses": 2, "looked": 30, "held": 30, "back": 29, "short": 0, "stopped": 1, "dropped": 2,
              "fails": [{"kind": "held-uk", "path": "A.B", "text": "Сумка", "n": 2, "font": "Fonts\\X.TTF", "obj": "O"},
                        {"kind": "back-en", "path": "C", "text": "Bag", "n": 1}]}
        buf = io.StringIO()
        with contextlib.redirect_stdout(buf):
            n = health_watch.keyjudge([{"UADD_DB": {"health": {"keyjudge": kj}}}])
            none = health_watch.keyjudge([{"UADD_DB": {"health": {}}}])
            odd = health_watch.keyjudge([{"UADD_DB": {"health": {"keyjudge": {"fails": "x", "presses": "y"}}}}])
        out = buf.getvalue()
        self.assertEqual((n, none, odd), (2, 0, 0))
        self.assertIn("2 presses, 30 texts of ours before", out)
        self.assertIn("held-uk   A.B  x2  «Сумка»  held, stayed Ukrainian  (X.TTF O)", out)
        self.assertIn("2 more fails not kept", out)
        self.assertIn("Key judge: no record", out)

    def test_called_by_the_report(self):
        with open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "health_report.py"), encoding="utf-8") as f:
            src = f.read()
        self.assertIn("health_watch.watch(parsed", src)
        self.assertIn("health_watch.keyjudge(parsed", src)


if __name__ == "__main__":
    unittest.main()
