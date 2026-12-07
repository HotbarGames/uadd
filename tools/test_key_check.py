"""Tests of `check FILE` (make_code_text.check_file) and the grouped refusals of `stats` (key_text.refusal_kinds)."""
import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import key_text as K  # noqa: E402
import make_code_text as C  # noqa: E402


class Spec:
    NAME = "Fake"
    LOCAL = None

    @staticmethod
    def check(key, en, ua):
        out = []
        if "«" in ua:
            out.append("no angle quotes")
        if key == "Code.a":
            out.append("slot 1 is not sorted")
        if key == "Code.b":
            out.append("slot 22 is not sorted")
        return out


ROWS = [("Code.a", "Hello %s", 1, [], ""), ("Code.b", "Bye %s", 1, [], ""), ("Code.c", "Yes", 1, [], "")]


class CheckFile(unittest.TestCase):
    def run_check(self, text, skip):
        with tempfile.TemporaryDirectory() as d:
            p = Path(d) / "draft_01.txt"
            p.write_text(text, encoding="utf-8")
            lines = []
            res = C.check_file(Spec, ROWS, p, skip, out=lines.append)
        return res, lines

    def test_refusals_and_missing(self):
        text = "EN: Hello %s\nUA: Привіт %s\n\nEN: Yes\nUA: «Так»\n\nEN: Nope\nUA: Ні\n\nEN: Bye %s\nUA:\n"
        res, lines = self.run_check(text, False)
        self.assertEqual(res, (2, 2, 1))
        self.assertIn("Code.a | slot 1 is not sorted", lines)
        self.assertIn("Code.c | no angle quotes", lines)
        self.assertEqual(lines[-1], "2 rows, 2 refused, 1 EN lines not found")

    def test_skip_unsorted(self):
        res, lines = self.run_check("EN: Hello %s\nUA: Привіт %s\n", True)
        self.assertEqual(res, (1, 0, 0))
        self.assertEqual(lines, ["1 rows, 0 refused, 0 EN lines not found"])


class EdgeSpaces(unittest.TestCase):
    """An editor strips the spaces at a line's ends: a fragment glued in code ("Wobble " + name) loses them in
    the draft's EN and UA. The row must still reach its own key, never the standalone key of the stripped text."""
    ROWS = [(C.draft_key(en), en, 1, [], "") for en in ("Wobble ", " Gizmo", "Wobble", "Gizmo", "Plain")]
    WOBBLE, GIZMO, WOBBLE_ALONE, GIZMO_ALONE = (r[0] for r in ROWS[:4])

    class Spec(Spec):
        @staticmethod
        def check(key, en, ua):
            return ["the spaces at a line's ends differ"] if K.ends(en) != K.ends(ua) else []

    def write(self, d, text):
        (Path(d) / "draft_01.txt").write_text(text, encoding="utf-8")

    def test_fills_restore_edges_and_skip_standalone(self):
        rows = [r for r in self.ROWS if r[1] in ("Wobble ", " Gizmo", "Plain")]
        with tempfile.TemporaryDirectory() as d:
            self.write(d, "EN: Wobble\nUA: Хитання\n\nEN: Gizmo\nUA: Штука\n\nEN: Plain\nUA: Простий\n")
            fills, unmatched = C.draft_fills(rows, d)
        self.assertEqual(fills, {self.WOBBLE: "Хитання ", self.GIZMO: " Штука", rows[2][0]: "Простий"})
        self.assertEqual(unmatched, [])

    def test_standalone_key_keeps_its_row(self):
        with tempfile.TemporaryDirectory() as d:
            self.write(d, "EN: Wobble\nUA: Хитання\n")
            fills, _ = C.draft_fills(self.ROWS, d)
        self.assertEqual(fills, {self.WOBBLE_ALONE: "Хитання"})

    def test_key_header_picks_the_fragment(self):
        with tempfile.TemporaryDirectory() as d:
            self.write(d, f"#1 exact  [{self.WOBBLE}]\nEN: Wobble\nUA: Хитання\n\n#2 exact  [{self.GIZMO}]\nEN: Gizmo\nUA: Штука\n")
            fills, unmatched = C.draft_fills(self.ROWS, d)
        self.assertEqual(fills, {self.WOBBLE: "Хитання ", self.GIZMO: " Штука"})
        self.assertEqual(unmatched, [])

    def test_key_and_en_disagree_is_refused(self):
        with tempfile.TemporaryDirectory() as d:
            self.write(d, f"#1 exact  [{self.WOBBLE}]\nEN: Gizmo\nUA: Штука\n")
            fills, unmatched = C.draft_fills(self.ROWS, d)
        self.assertEqual((fills, unmatched), ({}, ["Gizmo"]))

    def test_check_file_restores_edges(self):
        rows = [r for r in self.ROWS if r[1] in ("Wobble ", " Gizmo")]
        with tempfile.TemporaryDirectory() as d:
            self.write(d, "EN: Wobble\nUA: Хитання\n\nEN: Gizmo\nUA: Штука\n")
            lines = []
            res = C.check_file(self.Spec, rows, Path(d) / "draft_01.txt", out=lines.append)
        self.assertEqual(res, (2, 0, 0), lines)

    def test_build_restores_edges_from_the_key(self):
        class Gl:
            @staticmethod
            def text(_):
                return None

        class S(self.Spec):
            LOCAL = None

            @staticmethod
            def sorts(key, en):
                return []
        rows = [r for r in self.ROWS if r[1] in ("Wobble ", " Gizmo")]
        with tempfile.TemporaryDirectory() as d:
            Path(d, "review_01.txt").write_text(
                f"#1 exact  [{self.WOBBLE}]\nEN: Wobble\nUA: Хитання\n\n#2 exact  [{self.GIZMO}]\nEN: Gizmo\nUA: Штука\n",
                encoding="utf-8")
            entries, res = K.build(S, rows, Gl, d)
        self.assertEqual((res["done"], res["bad"]), (2, []))
        self.assertTrue(any('"Хитання "' in e for e in entries) and any('" Штука"' in e for e in entries))


class StatsKinds(unittest.TestCase):
    def test_numbers_folded(self):
        with tempfile.TemporaryDirectory() as d:
            (Path(d) / "review_01.txt").write_text(
                "#1 template  [Code.a]\nEN: Hello %s\nUA: Привіт %s\n\n#2 template  [Code.b]\nEN: Bye %s\n"
                "UA: «Бувай» %s\n\n#3 exact  [Code.c]\nEN: Yes\nUA: Так\n", encoding="utf-8")
            kinds = K.refusal_kinds(Spec, ROWS, d)
        self.assertEqual(kinds, {"slot N is not sorted": 2, "no angle quotes": 1})


if __name__ == "__main__":
    unittest.main()
