"""The landing lock: one lander (tools/land.py) or one --register (tools/new_module.py) at a time in this checkout.

flock on <git common dir>/uadd-land.lock. The file says who holds it (pid, session, what), so a waiter prints
"waiting for <holder>". The pre-push hook takes the same lock for uadd unless UADD_LAND_LOCK_HELD=1 (land.py sets
it for its push: it holds the lock already). Not a git repo: no lock (nothing shares it). Lesson 65.
"""
import contextlib
import fcntl
import os
import subprocess
from pathlib import Path

ENV = "UADD_LAND_LOCK_HELD"
NAME = "uadd-land.lock"


def path(root):
    """The lock file, or None outside git."""
    r = subprocess.run(["git", "-C", str(root), "rev-parse", "--path-format=absolute", "--git-common-dir"],
                       capture_output=True, text=True, check=False)
    return Path(r.stdout.strip()) / NAME if r.returncode == 0 and r.stdout.strip() else None


def session():
    return os.environ.get("UADD_SESSION") or os.environ.get("CLAUDE_SESSION_ID") or f"ppid {os.getppid()}"


@contextlib.contextmanager
def held(root, what, say=lambda s: print(s, flush=True)):
    """Holds the lock for the with-block; waits (and says for whom) while another has it."""
    p = path(root)
    if p is None:
        yield
        return
    with open(p, "a+", encoding="utf-8") as f:
        try:
            fcntl.flock(f, fcntl.LOCK_EX | fcntl.LOCK_NB)
        except BlockingIOError:
            f.seek(0)
            say(f"waiting for {f.read().strip() or 'another lander'} (lock {p})")
            fcntl.flock(f, fcntl.LOCK_EX)
        f.seek(0)
        f.truncate()
        f.write(f"pid {os.getpid()}, session {session()}: {what}\n")
        f.flush()
        try:
            yield
        finally:
            f.seek(0)
            f.truncate()
            f.flush()
            fcntl.flock(f, fcntl.LOCK_UN)
