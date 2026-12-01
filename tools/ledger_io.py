"""Reading and writing the ledger file of tools/ledger.py (a TSV: a header, then one row per skill run).

Several sessions may add a row at the same time, so every write holds an exclusive lock (flock on a lock file in
the temp folder, where fcntl exists) and re-reads the file under it: append() adds one row to what is in the file
now, change() edits the rows as they are now. Neither loses a row another session wrote meanwhile.
Standard library only. Tests: tools/test_ledger.py
"""
import contextlib
import hashlib
import os
import tempfile

try:
    import fcntl
except ImportError:     # not on Linux or macOS: no lock (the ledger is written from WSL)
    fcntl = None

COLS = ["date", "skill", "addons", "tokens", "agents", "wall_min", "owner_min", "caught", "game_bugs", "note", "raw_tokens"]
NUM = {"raw_tokens": int, "tokens": int, "agents": int, "wall_min": float, "owner_min": float, "caught": int, "game_bugs": int}


def clean(s):
    return " ".join(str(s).replace("\t", " ").split())


def fmt(v):
    return ("%g" % v) if isinstance(v, float) else str(v)


def load(p):
    """[{col: value}] in file order (numbers as numbers). A missing file is an empty ledger."""
    if not os.path.exists(p):
        return []
    rows = []
    with open(p, encoding="utf-8") as f:
        for i, ln in enumerate(f):
            parts = ln.rstrip("\n").split("\t")
            if i == 0 and parts[0] == "date":
                continue
            row = dict(zip(COLS, parts + [""] * (len(COLS) - len(parts))))
            for k, kind in NUM.items():
                try:
                    row[k] = kind(row[k] or 0)
                except ValueError:
                    row[k] = kind(0)
            rows.append(row)
    return rows


def lock_path(p):
    """The lock file: in the temp folder (not next to the ledger, a git repo), one per ledger path."""
    return os.path.join(tempfile.gettempdir(), "uadd-ledger-%s.lock" % hashlib.sha1(os.path.abspath(p).encode()).hexdigest()[:12])


@contextlib.contextmanager
def locked(p):
    """Holds the ledger's lock (lock_path) for the block; the ledger's folder is made if missing."""
    os.makedirs(os.path.dirname(os.path.abspath(p)), exist_ok=True)
    with open(lock_path(p), "a", encoding="utf-8") as lock:
        if fcntl:
            fcntl.flock(lock, fcntl.LOCK_EX)
        try:
            yield
        finally:
            if fcntl:
                fcntl.flock(lock, fcntl.LOCK_UN)


def write(p, rows):
    """Writes every row (call it under locked(p)); a temporary file then a rename, so a reader never sees half."""
    tmp = os.path.abspath(p) + ".tmp"
    with open(tmp, "w", encoding="utf-8") as f:
        f.write("\t".join(COLS) + "\n")
        for r in rows:
            f.write("\t".join(clean(fmt(r[c])) for c in COLS) + "\n")
    os.replace(tmp, p)


def save(p, rows):
    """Writes these rows as the whole ledger, under the lock."""
    with locked(p):
        write(p, rows)


def append(p, row):
    """Adds row to the ledger as it is now (re-read under the lock); returns all rows."""
    return change(p, lambda rows: rows.append(row))


def change(p, fn):
    """Calls fn(rows) on the ledger as it is now, under the lock, then writes the rows; returns them."""
    with locked(p):
        rows = load(p)
        fn(rows)
        write(p, rows)
    return rows
