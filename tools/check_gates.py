"""The gates tools/check_repo.py runs after its own checks, one job each; each gives (problems, notes).

  coverage   tools/coverage_allow.gate: a new GAP, a stale entry, or an empty source fails
  words      tools/coverage_globals.gate: a game word an addon draws, parked in coverage_todo or built, fails (lesson 1)
  width      python3 -m unittest tools.test_width: a Ukrainian label too wide for its place fails (lesson 5)

All read the addons through tools/addons_path.py and run only in this repo (a test's fake repo has no modules).
Test: python3 -m unittest tools.test_check_repo (it runs check_repo on this repo).
"""
import os
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)


def coverage(root):
    import coverage_allow
    return coverage_allow.gate(root)


def words(root):
    import coverage_globals
    return coverage_globals.gate(root)


def width(root):
    if os.path.realpath(root) != os.path.realpath(ROOT):
        return [], []
    r = subprocess.run([sys.executable, "-m", "unittest", "tools.test_width"], cwd=root, capture_output=True,
                       text=True, encoding="utf-8", errors="replace", stdin=subprocess.DEVNULL)
    if r.returncode == 0:
        return [], []
    tail = [x for x in (r.stderr or r.stdout).splitlines() if x.strip()][-25:]
    return ["width: python3 -m unittest tools.test_width failed:"] + ["width:   " + x for x in tail], []


JOBS = [coverage, words, width]


def run(root):
    problems, notes = [], []
    for job in JOBS:
        p, n = job(root)
        problems += p
        notes += n
    return problems, notes
