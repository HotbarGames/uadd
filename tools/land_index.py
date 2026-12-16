"""tools/land.py's would-be commit index: split blobs in, --ok and --as (lesson 65).

apply() runs on the temporary index land.py built (HEAD + the named paths). For each changed file whose changes
name another session's module (a UADD_*/ folder HEAD lacks, untracked or staged, the landing does not name), it
writes HEAD + this landing's hunks (tools/land_split.py) as a blob into that index and shows what lands; the working
tree is never touched. A split that met a change naming no module FLAGS the file: refused until --ok PATH;
--as PATH=FILE lands FILE's bytes instead. A tracked module with changes is not split by (its names are in about
half of all commits' shared lines, 2026-12-16): a changed line naming it gets a warning and the diff that lands.
A named path of which nothing lands is refused. Tests: tools/test_land_split.py.
"""
import difflib
import os
import subprocess
from pathlib import Path

from land_split import names, owners, split


class Refuse(Exception):
    pass


def _git(root, *args, env=None, data=None):
    r = subprocess.run(["git", "-C", str(root), *args], input=data, capture_output=True, check=False,
                       env=dict(os.environ, **(env or {})))
    if r.returncode:
        raise Refuse(f"git {args[0]} (split) failed: {r.stderr.decode('utf-8', 'replace').strip()}")
    return r.stdout


def head_tops(root):
    """The top-level names HEAD holds."""
    return set(_git(root, "ls-tree", "--name-only", "-z", "HEAD").decode().split("\0")) - {""}


def module_folders(root, paths):
    """(this landing's module folders: named UADD_X tops; the others: UADD_X/ folders with files git sees that HEAD
    lacks and the landing does not name, untracked or staged: a failed push's reset --soft, a session's git add;
    the dirty: UADD_X/ folders HEAD has, not named, with changes or new files: another session's update?)."""
    tops = {p.replace("\\", "/").strip("/").split("/")[0] for p in paths}
    mine = sorted(t for t in tops if t.startswith("UADD_") and (Path(root) / t).is_dir())
    head = head_tops(root)
    rest = sorted(p.name for p in Path(root).iterdir() if p.is_dir() and p.name.startswith("UADD_")
                  and p.name not in head | tops and _git(root, "ls-files", "-c", "-o", "--exclude-standard", "--",
                                                         p.name).strip())
    touched = (_git(root, "diff", "--name-only", "-z", "HEAD").decode().split("\0") +
               _git(root, "ls-files", "-o", "--exclude-standard", "-z").decode().split("\0"))
    dirty = sorted({f.split("/")[0] for f in touched if "/" in f} & {t for t in head if t.startswith("UADD_")} - tops)
    return mine, rest, dirty


def landing_diff(path, base, got):
    """What lands of path: unified diff HEAD -> the would-be blob, 60 lines at most."""
    d = list(difflib.unified_diff(base.splitlines(), got.splitlines(), f"HEAD:{path}", "lands", n=1, lineterm=""))
    return "\n".join(["    " + x[:200] for x in d[:60]] + (["    ..."] if len(d) > 60 else []))


def _put(root, env, path, data, filters):
    sha = _git(root, "hash-object", "-w", *(["--path", path] if filters else ["--no-filters"]), "--stdin",
               data=data).decode().strip()
    entry = _git(root, "ls-files", "-s", "--", path, env=env).decode().split()
    if not entry:
        raise Refuse(f"{path}: not in the would-be commit (deleted?), so it cannot land as given")
    _git(root, "update-index", "--cacheinfo", f"{entry[0]},{sha},{path}", env=env)


def report(path, unsure, got, mixed):
    out = [f"{path}: FLAGGED: {len(unsure)} change(s) name no module; the split took them as this landing's:"]
    out += [f"  {k}: {x.rstrip()[:200]}" for k, x in unsure[:20]] + (["  ..."] if len(unsure) > 20 else [])
    held = list(difflib.unified_diff(got.splitlines(), mixed.splitlines(), "lands", "working file", n=1,
                                     lineterm=""))
    out += ["  left in the working tree for the other sessions (what lands -> working file):"]
    out += ["    " + x[:200] for x in held[:60]] + (["    ..."] if len(held) > 60 else [])
    return "\n".join(out)


def apply(root, env, paths, ok=(), given=None, say=print):
    """Put HEAD + this landing's hunks into the temporary index env points at, for each changed file whose changes
    name another session's module. --as files go in as given. Refuses flagged files not confirmed by --ok, and any
    --ok/--as that names nothing to do (lesson 69)."""
    given = {p.replace("\\", "/").strip("/"): f for p, f in (given or {}).items()}
    ok = {p.replace("\\", "/").strip("/") for p in ok}
    landing = set(_git(root, "diff", "--cached", "--name-only", "-z", "HEAD", env=env).decode().split("\0")) - {""}
    changed = set(_git(root, "diff", "--cached", "--name-only", "--diff-filter=M", "-z", "HEAD",
                       env=env).decode().split("\0")) - {""}
    bad = [f"--as {p}: not a file this landing changes" for p in given if p not in landing]
    bad += [f"--as {p}={f}: no such file" for p, f in given.items() if not Path(f).is_file()]
    if bad:
        raise Refuse("\n".join(bad))
    for p, f in sorted(given.items()):
        _put(root, env, p, Path(f).read_bytes(), True)
        say(f"split: {p} lands as given (--as {f})")
    mine, rest, dirty = module_folders(root, paths)
    mine, rest, dirty = [names(root, f) for f in mine], [names(root, f) for f in rest], [names(root, f) for f in dirty]
    flagged, used = [], set()
    for path in sorted(changed - set(given)) if rest or dirty else []:
        try:
            base = _git(root, "cat-file", "blob", f"HEAD:{path}").decode("utf-8")
            mixed = _git(root, "cat-file", "blob", f":{path}", env=env).decode("utf-8")
        except UnicodeDecodeError:
            continue
        delta = set(base.splitlines()) ^ set(mixed.splitlines())
        if not any(o.rx.search(x) for x in delta for o in rest):
            hit = [o for o in dirty if any(o.rx.search(x) for x in delta)]
            if hit:     # a tracked module's names are in too many shared lines to split by them (measured): warn
                say(f"warning: {path}: changed lines name {', '.join(map(repr, hit))}, whose folder has changes this "
                    "landing does not name (another session's update?). They land whole; read what lands:\n" +
                    landing_diff(path, base, mixed))
            continue
        unsure = []
        got = split(base, mixed, mine, rest, unsure, path)
        if got != mixed:
            _put(root, env, path, got.encode("utf-8"), False)
            say(f"split: {path}: lines of {', '.join(map(repr, owners(mixed, rest))) or 'others'} stay in the "
                "working tree, not in this commit. What lands:\n" + landing_diff(path, base, got))
        if unsure and path in ok:
            used.add(path)
        elif unsure:
            flagged.append(report(path, unsure, got, mixed))
    bad = [f"--ok {p}: not a flagged file of this landing" for p in sorted(ok - used)]
    bad += [f"{p}: nothing of it lands (no change, or only other sessions' lines): leave it out (lesson 69)"
            for p in paths if not _git(root, "diff", "--cached", "--name-only", "HEAD", "--", p, env=env).strip()]
    if flagged:
        bad += flagged + ["read each diff; if the lines that land are right: --ok PATH (one per file); "
                          "else write the file as it should land and give --as PATH=FILE"]
    if bad:
        raise Refuse("\n".join(bad))
