"""One budget of busy processes for every pool of these tools, in every run on this PC.

The suite starts pools inside pools: a process per test file (testpool.py), one per harness job (harness/pool.py) and
one per module in the coverage check (coverage_list.py). Each had its own limit (6 + 8 + 8 on 8 CPUs), so one push ran
14 to 22 at a time, two sessions' pushes twice that, and each holds 50 to 500 MB. Now a process that works holds one
of size() slots, whoever started it.

A slot is a POSIX lock on one byte of a file outside the repo, so it needs no server and no clean-up: the system
frees it when its process ends, also when it is killed. A pool whose parent only waits lends its own slot: its first
job needs none (`lent`), so every pool always moves and pools in pools cannot block each other.

UADD_SLOTS: how many slots (default: 1.5 per CPU, as some wait on the disk or on each other: on 8 CPUs 12 took a
third less time than 8 for 0.6 GB more, 2026-12-23; 0: no shared budget, each pool's own limit alone).
Test: python3 -m unittest tools.test_slots
"""
import contextlib
import os
import time

LENT = 1 << 20           # a parent's own slot, lent to one child of its pool: the byte LENT + the parent's pid
_FD = {}                 # {(pid, path): file descriptor}: a lock belongs to one process, so each opens the file itself
_MINE = {}               # {(pid, path): bytes this process holds}


def size():
    try:
        return max(0, int(os.environ["UADD_SLOTS"]))
    except (KeyError, ValueError):
        return (os.cpu_count() or 1) * 3 // 2


def path():
    base = os.environ.get("XDG_CACHE_HOME") or os.path.join(os.path.expanduser("~"), ".cache")
    return os.environ.get("UADD_SLOTS_FILE") or os.path.join(base, "uadd", "slots.lock")


def _lock(at):
    """Locks byte `at` for this process, or returns False when another process (or this one) has it."""
    import fcntl
    me = (os.getpid(), path())
    if me not in _FD:
        os.makedirs(os.path.dirname(me[1]), exist_ok=True)
        _FD[me], _MINE[me] = os.open(me[1], os.O_RDWR | os.O_CREAT | os.O_CLOEXEC, 0o644), set()
    if at in _MINE[me]:
        return False         # the system would say yes: a process never blocks itself
    try:
        fcntl.lockf(_FD[me], fcntl.LOCK_EX | fcntl.LOCK_NB, 1, at)
    except OSError:
        return False
    _MINE[me].add(at)
    return True


def take():
    """A free slot (an int to give back with free()), or None when all are busy. With no budget: -1."""
    n = size()
    if not n:
        return -1
    try:
        return next((i for i in range(n) if _lock(i)), None)
    except (ImportError, OSError):   # no locks here (Windows, a read-only home): each pool's own limit is what is left
        return -1


def free(slot):
    if slot is None or slot < 0:
        return
    import fcntl
    me = (os.getpid(), path())
    if slot in _MINE.get(me, ()):
        fcntl.lockf(_FD[me], fcntl.LOCK_UN, 1, slot)
        _MINE[me].discard(slot)


@contextlib.contextmanager
def held():
    """Waits for a slot and holds it: for a pool's child whose parent only waits (it may use the parent's own)."""
    lent, got = LENT + os.getppid(), None
    while got is None:
        got = -1 if not size() else take()
        if got is None and _lock(lent):
            got = lent
        if got is None:
            time.sleep(0.05)
    try:
        yield
    finally:
        free(got)
