"""tools/remap_lines.py moves every range of a line, not only its first (2026-12-29: half of Leatrix Plus's kept old numbers)."""
import unittest

import remap_lines as M


class Remap(unittest.TestCase):
    def test_two_ranges_on_one_line(self):
        old = [f"line {n}" for n in range(1, 41)]
        lines = M.mapping(old, ["new", "new"] + old)
        text = 'EXCLUDE = [\n    (3, 5, "a"), (8, 9, "b, (c"),\n    (20, 20, "d"),\n]\nAREAS = [(1, 30, 1, "x"), (31, 99999, 2, "y")]\n'
        out, check, moved = M.remap(text, lines)
        self.assertEqual(out, 'EXCLUDE = [\n    (5, 7, "a"), (10, 11, "b, (c"),\n    (22, 22, "d"),\n]\n'
                              'AREAS = [(3, 32, 1, "x"), (33, 99999, 2, "y")]\n')
        self.assertEqual((check, moved), ([], 5))


if __name__ == "__main__":
    unittest.main()
