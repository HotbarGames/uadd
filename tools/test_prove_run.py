"""The limits of tools/prove_run.py really stop a prove, with all its workers (docs/LESSONS7.md, lesson 63): small limits
and a stand-in prove, the same code and the same judge as the real ones in tools/test_prove.py."""
import os
import re
import subprocess
import sys
import tempfile
import time
import unittest

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import prove_run  # noqa: E402
import test_prove  # noqa: E402

# 2 workers as in a ProcessPoolExecutor; they and the program itself then do what they are told.
FAKE = """import os, sys, time
from concurrent.futures import ProcessPoolExecutor
def work(how):
    end = time.time() + 60
    while time.time() < end:
        if how == "sleep": time.sleep(1)
if __name__ == "__main__":
    ex = ProcessPoolExecutor(2)
    for _ in range(2): ex.submit(work, sys.argv[1])
    print("session", os.getpid(), flush=True)
    print("proof ok", flush=True)
    time.sleep(0.5)
    if sys.argv[2] == "leave": os._exit(0)
    work(sys.argv[1])
"""


def children(pid):
    out = []
    for t in os.listdir(f"/proc/{pid}/task"):
        with open(f"/proc/{pid}/task/{t}/children", encoding="ascii") as f:
            out += map(int, f.read().split())
    return out


@unittest.skipUnless(os.path.isdir("/proc/self"), "reads /proc")
class TestLimits(unittest.TestCase):
    def setUp(self):
        d = tempfile.TemporaryDirectory()
        self.addCleanup(d.cleanup)
        self.fake = os.path.join(d.name, "fake.py")
        with open(self.fake, "w", encoding="utf-8") as f:
            f.write(FAKE)

    def fake_run(self, how, then, cpu, wall):
        r = prove_run.run([sys.executable, self.fake, how, then], cpu, wall)
        session = int(re.search(r"session (\d+)", r.out)[1])
        self.assertEqual(prove_run.alive(session), [], "a process outlived its run")
        return r, test_prove.judge("flow_safe", r.rc, r.out, r.why, True)

    def test_busy(self):
        """A busy loop: over the CPU limit, its workers' CPU counted, long before the wall limit."""
        r, (kind, msg) = self.fake_run("spin", "stay", 2, 50)
        self.assertEqual(kind, "fail")
        self.assertIn("over 2 s of CPU", msg)
        self.assertGreater(r.cpu, 2)
        self.assertLess(r.wall, 30)

    def test_hangs(self):
        """A sleeper uses no CPU: the wall limit ends it."""
        r, (kind, msg) = self.fake_run("sleep", "stay", 50, 2)
        self.assertEqual(kind, "fail")
        self.assertIn("ran past 2 s", msg)
        self.assertLess(r.cpu, 2)

    def test_left_behind(self):
        """A program that ends well and leaves its workers: they are gone too, and its result counts."""
        r, (kind, _) = self.fake_run("sleep", "leave", 50, 50)
        self.assertEqual((r.rc, r.why, kind), (0, "", "ok"))

    def test_slow_at_the_end(self):
        """Over the CPU limit between two looks: the final count says so."""
        r = prove_run.run([sys.executable, "-c", "print('proof ok')"], 0.0001, 50)
        self.assertEqual(test_prove.judge("flow_safe", r.rc, r.out, r.why, True)[0], "fail")

    def test_test_run_killed(self):
        """The test run killed from outside (the push's timeout): its proves die with it."""
        code = ("import sys; sys.path.insert(0, sys.argv[1]); import prove_run; "
                "prove_run.run([sys.executable, sys.argv[2], 'sleep', 'stay'], 50, 50)")
        p = subprocess.Popen([sys.executable, "-c", code, HERE, self.fake])
        mine, end = [], time.monotonic() + 20
        while len(mine) < 2 and time.monotonic() < end:         # the guard and the prove, a session each
            time.sleep(0.2)
            mine = children(p.pid)
        time.sleep(1)                                           # its workers are up
        p.kill()
        p.wait()
        self.assertEqual(len(mine), 2)
        while any(map(prove_run.alive, mine)) and time.monotonic() < end + 20:
            time.sleep(0.2)
        self.assertEqual([prove_run.alive(s) for s in mine], [[], []])


if __name__ == "__main__":
    unittest.main()
