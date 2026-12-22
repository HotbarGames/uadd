"""Tests for tools/slots.py: one budget of busy processes for every pool of the tools (docs/TEST-MEMORY.md).

python3 -m unittest tools.test_slots
"""
import multiprocessing as MP
import os
import signal
import sys
import tempfile
import time
import unittest
from pathlib import Path
from unittest import mock

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "harness"))
import pool  # noqa: E402
import slots  # noqa: E402


def busy(folder, name, secs=0.3):
    """A job that notes how many jobs of the test were at work with it."""
    mine = os.path.join(folder, "on-" + name)
    open(mine, "w").close()
    time.sleep(secs / 2)
    n = sum(x.startswith("on-") for x in os.listdir(folder))
    with open(os.path.join(folder, "saw-" + name), "w") as f:
        f.write(str(n))
    time.sleep(secs / 2)
    os.remove(mine)
    return [], {}


def a_pool(folder, name, jobs=4):
    p = pool.Pool(lambda n, ok, d="": (n, ok, d))
    for i in range(jobs):
        p.add(busy, folder, f"{name}{i}")
    p.run()


def holds(conn):
    conn.send(slots.take())
    time.sleep(60)


def in_child(q):
    q.put([slots.take(), slots.take()])


def lent_child(folder, name):
    with slots.held():
        busy(folder, name)


@unittest.skipUnless(hasattr(os, "fork"), "the pools fork")
class Slots(unittest.TestCase):
    def setUp(self):
        t = tempfile.TemporaryDirectory()
        self.addCleanup(t.cleanup)
        self.dir = t.name
        p = mock.patch.dict(os.environ, {"UADD_SLOTS": "3", "UADD_JOBS": "8",
                                         "UADD_SLOTS_FILE": os.path.join(t.name, "slots.lock")})
        p.start()
        self.addCleanup(p.stop)

    def saw(self):
        return [int(Path(self.dir, x).read_text()) for x in os.listdir(self.dir) if x.startswith("saw-")]

    def test_take_until_full_and_free(self):
        got = [slots.take() for _ in range(4)]
        self.assertEqual(got, [0, 1, 2, None])
        slots.free(1)
        self.assertEqual(slots.take(), 1)
        for i in range(3):
            slots.free(i)

    def test_another_process_sees_them_taken(self):
        ctx, mine = MP.get_context("fork"), [slots.take(), slots.take()]
        q = ctx.Queue()
        p = ctx.Process(target=in_child, args=(q,))
        p.start()
        self.assertEqual(q.get(timeout=20), [2, None])
        p.join()
        for i in mine:
            slots.free(i)

    def test_a_killed_process_gives_its_slot_back(self):
        ctx = MP.get_context("fork")
        a, b = ctx.Pipe(False)
        p = ctx.Process(target=holds, args=(b,))
        p.start()
        self.assertEqual(a.recv(), 0)
        self.assertEqual(slots.take(), 1)
        os.kill(p.pid, signal.SIGKILL)
        p.join()
        self.assertEqual(slots.take(), 0)
        slots.free(0)
        slots.free(1)

    def test_the_default_is_one_and_a_half_per_cpu(self):
        for cpus, want in ((1, 1), (2, 3), (8, 12)):
            with mock.patch.dict(os.environ, {"UADD_SLOTS": ""}), mock.patch("os.cpu_count", return_value=cpus):
                self.assertEqual(slots.size(), want)

    def test_no_budget(self):
        with mock.patch.dict(os.environ, {"UADD_SLOTS": "0"}):
            self.assertEqual([slots.take() for _ in range(20)], [-1] * 20)

    def test_two_pools_share_the_budget(self):
        """Two runs with 8 jobs each: at most 3 slots, and the first job of each needs none."""
        ctx = MP.get_context("fork")
        ps = [ctx.Process(target=a_pool, args=(self.dir, n, 6)) for n in "ab"]
        for p in ps:
            p.start()
        for p in ps:
            p.join(60)
        saw = self.saw()
        self.assertEqual(len(saw), 12)
        self.assertLessEqual(max(saw), 5)

    def test_all_slots_taken_still_moves(self):
        """Every slot busy elsewhere: a pool still runs, one job at a time."""
        mine = [slots.take() for _ in range(3)]
        a_pool(self.dir, "c", 3)
        self.assertEqual(self.saw(), [1, 1, 1])
        ctx = MP.get_context("fork")
        ps = [ctx.Process(target=lent_child, args=(self.dir, f"d{i}")) for i in range(3)]
        for p in ps:
            p.start()
        for p in ps:
            p.join(60)
        self.assertEqual(self.saw(), [1] * 6)
        for i in mine:
            slots.free(i)


if __name__ == "__main__":
    unittest.main()
