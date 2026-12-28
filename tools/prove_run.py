"""Runs one program with its workers for tools/test_prove.py: judged by CPU time, killed whole, reaped.

  * The program gets a session of its own, so its workers (a ProcessPoolExecutor's) are found and killed with it. Before
    2026-12-28 only the program itself was killed at a timeout: its workers lived on for over 10 minutes and took the
    CPU from the rest of the suite.
  * "Too slow" is the CPU time of the program and all its children, not the wall time: a busy PC (a game, a browser,
    another push) stretches the wall time several times over and the CPU time only a little. The wall time is only a
    guard against a program that hangs.
  * A session of its own is out of reach of whoever kills the test run (the push's `timeout`, testpool.py), so one small
    guard process (`prove_run.py --guard`) knows the running sessions and kills them when the test run is gone.
Linux: the CPU time while it runs is read from /proc; without it only the final count (wait4) is judged.
"""
import atexit
import collections
import os
import signal
import subprocess
import sys
import tempfile
import threading
import time

POLL = 0.25              # seconds between two looks at a running program
Run = collections.namedtuple("Run", "rc out why cpu wall")      # why: "" or what limit it ran past; rc None: killed
_SNAP = {"at": 0.0, "rows": []}
_LOCK = threading.Lock()
STOP = threading.Event()  # set: every running program is killed (the test run itself ends early)


def _rows():
    """[(pid, session, state, CPU seconds with its reaped children)] of every process; one read for all threads."""
    with _LOCK:
        if time.monotonic() - _SNAP["at"] < POLL / 2:
            return _SNAP["rows"]
        tick, rows = os.sysconf("SC_CLK_TCK"), []
        for pid in (os.listdir("/proc") if os.path.isdir("/proc") else []):
            if not pid.isdigit():
                continue
            try:
                with open(f"/proc/{pid}/stat", encoding="utf-8", errors="replace") as f:
                    s = f.read().rsplit(")", 1)[1].split()      # the name before it may hold spaces
            except (OSError, IndexError):
                continue                                        # it ended meanwhile
            rows.append((int(pid), int(s[3]), s[0], sum(map(int, s[11:15])) / tick))
        _SNAP["rows"], _SNAP["at"] = rows, time.monotonic()
        return rows


def alive(session):
    """The pids of that session that still run (a zombie does not)."""
    with _LOCK:
        _SNAP["at"] = 0.0
    return [pid for pid, sid, state, _ in _rows() if sid == session and state not in "ZX"]


def _kill(session):
    """Kills every process of the session. Called before its leader is reaped, so the number is still its own."""
    try:
        os.killpg(session, signal.SIGKILL)
    except (ProcessLookupError, PermissionError):
        pass
    end = time.monotonic() + 10
    while time.monotonic() < end:
        left = alive(session)
        if not left:
            return
        for pid in left:                                        # one that made a group of its own, or was just started
            try:
                os.kill(pid, signal.SIGKILL)
            except (ProcessLookupError, PermissionError):
                pass
        time.sleep(0.02)


def _ended(pid):
    return os.waitid(os.P_PID, pid, os.WEXITED | os.WNOHANG | os.WNOWAIT) is not None


_GUARD = {}


def _tell(sign, session):
    """Tells the guard that a session started ("+") or ended ("-"). The guard is started once in a process."""
    with _LOCK:
        if _GUARD.get("of") != os.getpid():
            g = subprocess.Popen([sys.executable, os.path.abspath(__file__), "--guard"], stdin=subprocess.PIPE, bufsize=0,
                                 stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, start_new_session=True)
            _GUARD.update(of=os.getpid(), p=g)
            atexit.register(g.communicate)                      # closes its input: it ends
        try:
            _GUARD["p"].stdin.write(f"{sign}{session}\n".encode())
        except OSError:                                         # somebody killed the guard: the limits still work
            pass


def guard(lines):
    """The guard's life: its input ends when the test run is gone, however it went. Then no session may live on."""
    live = set()
    for line in lines:
        (live.add if line[0] == "+" else live.discard)(int(line[1:]))
    for session in live:
        _kill(session)


def run(cmd, cpu_limit, wall_limit, cwd=None):
    """Runs cmd to its end or to a limit. No process of it is alive when this returns."""
    with tempfile.TemporaryFile() as out:                       # a file: a pipe would wait for a worker that holds it
        t0 = time.monotonic()
        p = subprocess.Popen(cmd, cwd=cwd, stdout=out, stderr=subprocess.STDOUT, stdin=subprocess.DEVNULL,
                             start_new_session=True)
        why, cpu = "", 0.0
        try:
            _tell("+", p.pid)
            while not _ended(p.pid):
                cpu = max(cpu, sum(c for _, sid, _, c in _rows() if sid == p.pid))
                if cpu > cpu_limit:
                    why = f"used over {cpu_limit:g} s of CPU: it became slow"
                elif time.monotonic() - t0 > wall_limit:
                    why = f"ran past {wall_limit:g} s with {cpu:.0f} s of CPU: it hangs"
                elif STOP.is_set():
                    why = "the test run was stopped"
                if why:
                    break
                time.sleep(POLL)
        finally:
            _kill(p.pid)                                        # also after a good end: no worker outlives it
            _tell("-", p.pid)                                   # before the number is free for another process
            _, status, use = os.wait4(p.pid, 0)
            p.returncode = os.waitstatus_to_exitcode(status)
        # The final count has only the workers the program itself waited for, not the killed ones: the look before has those.
        cpu, wall = max(cpu, use.ru_utime + use.ru_stime), time.monotonic() - t0
        if not why and cpu > cpu_limit:
            why = f"used {cpu:.0f} s of CPU, over {cpu_limit:g}: it became slow"
        out.seek(0)
        return Run(None if why else p.returncode, out.read().decode("utf-8", "replace"), why, cpu, wall)


if __name__ == "__main__" and "--guard" in sys.argv:
    guard(sys.stdin)
