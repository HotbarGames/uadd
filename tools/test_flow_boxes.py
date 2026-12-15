"""Every harness flow with box_cases judges boxes by the drawn font, never by text shape (docs/LESSONS13.md, lesson 96).

For each tools/harness/flow_*.py that defines `box_cases` (read as code with ast, so a comment never counts):
- it calls `boxes.segment(...)`: a flow run alone (`python3 flow_x.py`, `--prove`) turns the game-wide glyph check's
  hits (boxes.lua) into "no boxes on screen"; under run.py, jobs.py does it per segment;
- its `box_cases` has no shape-only allowance: no `.startswith(` / `.endswith(` call and no `re.match` /
  `re.search` / `re.fullmatch` call anywhere inside it. A case is whole when it equals the text as core U.CharFix
  leaves it (lesson 76), or the glyph test names a box; never because it "looks like" the made-up text.
Untracked flows of a module another session is still writing are skipped (tools/wip.py; UADD_MINE keeps yours).

python3 -m unittest tools.test_flow_boxes
"""
import ast
import glob
import os
import sys
import unittest

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.dirname(HERE)
sys.path.insert(0, HERE)
import wip  # noqa: E402

SHAPE_ATTRS = {"startswith", "endswith"}
SHAPE_RE = {"match", "search", "fullmatch"}


def _is_segment(node):
    f = node.func
    return (isinstance(f, ast.Attribute) and f.attr == "segment"
            and isinstance(f.value, ast.Name) and f.value.id == "boxes")


def _is_shape(node):
    f = node.func
    if not isinstance(f, ast.Attribute):
        return False
    if f.attr in SHAPE_ATTRS:
        return True
    return f.attr in SHAPE_RE and isinstance(f.value, ast.Name) and f.value.id == "re"


def problems(source, name="<flow>"):
    """[problem, ...] for one flow's source; [] when it has no box_cases or keeps both rules."""
    tree = ast.parse(source, name)
    cases = [n for n in tree.body if isinstance(n, ast.FunctionDef) and n.name == "box_cases"]
    if not cases:
        return []
    out = []
    if not any(isinstance(n, ast.Call) and _is_segment(n) for n in ast.walk(tree)):
        out.append(f"{name}: no boxes.segment call (the game-wide glyph check never runs when it runs alone)")
    for n in ast.walk(cases[0]):
        if isinstance(n, ast.Call) and _is_shape(n):
            out.append(f"{name}:{n.lineno}: box_cases tests text shape ({n.func.attr}), not the drawn font's glyphs")
    return out


def flows():
    paths = sorted(os.path.relpath(p, REPO).replace(os.sep, "/")
                   for p in glob.glob(os.path.join(REPO, "tools", "harness", "flow_*.py")))
    return wip.keep_untracked(paths, "test_flow_boxes")


class FlowBoxes(unittest.TestCase):
    def test_flows(self):
        bad, seen = [], 0
        for rel in flows():
            with open(os.path.join(REPO, rel), encoding="utf-8") as f:
                src = f.read()
            seen += "def box_cases" in src
            bad += problems(src, rel)
        self.assertGreater(seen, 0, "no flow with box_cases found")
        self.assertEqual(bad, [], "\n".join(bad))


class SelfCheck(unittest.TestCase):
    """The rule itself: it fails on the shape allowance that let a real box pass (2026-12-15) and on a flow that
    never runs boxes.segment; a comment naming boxes.segment does not count."""
    LOOSE = '''
def box_cases(check, M):
    bad = []
    for text in M.BOX_MARKS.values():
        got, ours, want = M.boxcase(text)
        if ours and got and txt(want).startswith("Gadget") and txt(got).endswith(" 5"):
            continue
        if not ours or txt(want) not in txt(got):
            bad.append(text)
    check("box cases", not bad, bad[:3])

# boxes.segment("x", Check)
'''
    STRICT = '''
import boxes
def box_cases(check, M):
    bad = []
    for text in M.BOX_MARKS.values():
        got, ours, want = M.boxcase(text)
        if not ours or not got or txt(want) not in txt(got):
            bad.append(text)
    check("box cases", not bad, bad[:3])

if __name__ == "__main__":
    cs = boxes.segment("x", lambda name, ok, detail="": (name, ok))
'''

    def test_loose_fails(self):
        got = problems(self.LOOSE)
        self.assertTrue(any("no boxes.segment" in p for p in got), got)
        self.assertTrue(any("startswith" in p for p in got), got)
        self.assertTrue(any("endswith" in p for p in got), got)

    def test_regex_shape_fails(self):
        src = self.STRICT.replace("txt(want) not in txt(got)", 're.match(r"Gadget.* 5$", txt(got)) is None')
        self.assertTrue(any("(match)" in p for p in problems(src)))

    def test_strict_passes(self):
        self.assertEqual(problems(self.STRICT), [])

    def test_no_box_cases_ignored(self):
        self.assertEqual(problems("def steps(check):\n    pass\n"), [])


if __name__ == "__main__":
    unittest.main()
