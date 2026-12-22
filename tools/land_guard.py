"""tools/land.py's stale --as guard: FILE must not drop a line HEAD's PATH has, unless --drop-ok PATH.

A session builds its --as FILE as "HEAD + my lines"; while its land.py waits for the lock other landings move HEAD,
so FILE goes stale and lands over their lines (commit 1b6fec7 deleted two UADD/CHANGELOG.md lines 4518795 had just
added). check() runs once the lock is held, on the would-be index (HEAD + the named paths, --as bytes in): each --as
path whose blob lacks a line HEAD's has is refused, naming the path, the count and the first 3 lines. A changed line
counts as a removal; --drop-ok PATH (once per file, after reading what drops) lets it through. --ok is not reused: it
confirms a FLAGGED split and refuses on any other path. Tests: tools/test_land_guard.py.
"""
import collections

from land_index import Refuse, _git


def _norm(p):
    return p.replace("\\", "/").strip("/")


def dropped(head, new):
    """The lines of head (bytes) that new (bytes) holds fewer times, in head's order."""
    left = collections.Counter(head.splitlines())
    left.subtract(collections.Counter(new.splitlines()))
    out = []
    for line in head.splitlines():
        if left[line] > 0:
            left[line] -= 1
            out.append(line)
    return out


def check(root, env, given, drop_ok=()):
    """Refuse (Refuse) when an --as file drops a HEAD line not covered by --drop-ok, or --drop-ok names a path that
    drops nothing or is no --as path (lesson 69)."""
    paths = {_norm(p) for p in (given or {})}
    ok, bad, used = {_norm(p) for p in drop_ok}, [], set()
    for p in sorted(paths):
        try:
            head = _git(root, "cat-file", "blob", f"HEAD:{p}")
        except Refuse:
            continue                                    # new to HEAD: nothing to drop
        gone = dropped(head, _git(root, "cat-file", "blob", f":{p}", env=env))
        if not gone:
            continue
        if p in ok:
            used.add(p)
            continue
        first = "\n".join("    " + x.decode("utf-8", "replace")[:200] for x in gone[:3])
        bad.append(f"{p}: the --as file drops {len(gone)} line(s) HEAD's {p} has (stale? another landing moved HEAD "
                   f"since the file was built). First {min(3, len(gone))}:\n{first}\n"
                   f"  rebuild the file from the current HEAD, or if the drop is meant: --drop-ok {p}")
    bad += [f"--drop-ok {p}: " + ("not an --as path" if p not in paths else "its --as file drops no HEAD line")
            for p in sorted(ok - used)]
    if bad:
        raise Refuse("\n".join(bad))
