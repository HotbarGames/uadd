"""The one way to commit and push uadd while other sessions work in this same checkout.

  python3 tools/land.py -F <message file> PATH... [--ok PATH]... [--as PATH=FILE [--drop-ok PATH]]...   (paths from the repo root)

Under the landing lock (tools/land_lock.py; a second lander waits and says for whom):
1. refuse when not on main, or when origin/main..HEAD has a commit (nobody leaves one unpushed: the push would
   carry it);
2. refuse a glob or pathspec magic, a path that matches nothing, and an untracked file a path sweeps in without
   naming it (another session's module folder UADD_*/ gets its own line);
3. build the would-be commit in a temporary index (never the real one; the working tree is never touched): HEAD +
   the named paths; a named file whose changes name another session's module (a UADD_*/ HEAD lacks, not named) goes
   in split, as HEAD + this landing's hunks (tools/land_split.py, land_index.py), no hand strip or restore. A split
   that met a change naming no module FLAGS the file: refused until --ok PATH (after reading the printed diff) or
   --as PATH=FILE (FILE's bytes land as PATH), refused when FILE drops a line HEAD's PATH has (a stale FILE, commit
   1b6fec7) unless --drop-ok PATH (tools/land_guard.py). The working file keeps the others' lines (git status: modified);
4. check that tree: every UADD_* that install.bat MODS, tools/drift_sources.py MODULES and tools/make_zip.py FOLDERS
   name is a folder in it, and no file in it holds new_module's skeleton mark;
5. precheck: the tests in PRECHECK and every quick one (~2 min, side by side) on that same tree, exported the way the
   pre-push hook exports a commit (never the working tree; tools/land_export.py, its warm caches); one fails: refuse before any commit. It never replaces the hook;
6. git commit of that index (TZ=UTC; commit hooks run), the real index follows HEAD for the named paths, then git
   push origin main (the hook runs the full check, ~5-7 min, and installs into the game). A failed push:
   git reset --soft HEAD~1, so nothing stays unpushed; the landed changes stay staged.
Never stash, never --no-verify, never a whole-tree add. Lesson 65; tests: tools/test_land.py, test_land_split.py.
"""
import argparse
import os
import re
import subprocess
import sys
import tempfile
import time
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import land_export  # noqa: E402
import land_lock  # noqa: E402
import land_guard  # noqa: E402
import land_index  # noqa: E402
from land_index import Refuse  # noqa: E402

ROOT = HERE.parent
MARK = "TODO(" + "new_module)"          # in two parts, so this file does not hold the mark
GLOB = re.compile(r"[*?\[\]]")
# Tests that caught failed pushes, under ~2 min each, sorted; land_export.quick adds the quick ones. Never instead of the hook.
PRECHECK = ["test_alf_text", "test_banned_words", "test_check_repo", "test_coverage_list", "test_dj_prose",
            "test_drift", "test_font_chars", "test_game_names", "test_game_names_cover", "test_glossary",
            "test_glossary_follow", "test_halves", "test_hash_twins", "test_health_dead", "test_hook_guards",
            "test_hook_targets", "test_lessons_index", "test_listing", "test_load_bench_mods", "test_names_core",
            "test_new_module", "test_news", "test_open_boxes", "test_popups", "test_secret_order", "test_shared_state",
            "test_tip_fan", "test_tip_memo_all", "test_uall_routes", "test_width", "test_word_consistency"]
PRECHECK_TIMEOUT = 600


def git(root, *args, env=None, tries=5):
    """git in root; a write that meets another's index.lock is tried again (5 times, 1 s apart)."""
    full = dict(os.environ, **(env or {}))
    for n in range(tries):
        r = subprocess.run(["git", "-C", str(root), *args], capture_output=True, text=True, check=False, env=full)
        if r.returncode == 0 or "index.lock" not in r.stderr or n == tries - 1:
            return r
        time.sleep(1)
    return r


def must(r, what):
    if r.returncode:
        raise Refuse(f"{what} failed: {(r.stderr or r.stdout).strip()}")
    return r.stdout


def unpushed(root):
    """Refusal text when HEAD is not main or main has commits origin/main lacks, else ""."""
    branch = git(root, "branch", "--show-current").stdout.strip()
    if branch != "main":
        return f"HEAD is on {branch or 'no branch'}, not main: land from main"
    out = must(git(root, "rev-list", "--oneline", "origin/main..HEAD"), "git rev-list origin/main..HEAD")
    if out.strip():
        return ("main has commits origin/main lacks; a push would carry them. Push or undo them first "
                "(git reset --soft origin/main keeps their changes):\n  " + "\n  ".join(out.split("\n")).rstrip())
    return ""


def norm(p):
    return p.replace("\\", "/").strip("/") or "."


def swept(root, paths):
    """Refusals for the paths themselves and for untracked files they would sweep in unnamed."""
    out = []
    for p in paths:
        if GLOB.search(p) or p.startswith(":") or os.path.isabs(p) or ".." in Path(p).parts:
            out.append(f"{p}: name plain paths in this repo (no glob, no pathspec magic)")
        elif not (git(root, "ls-files", "-c", "-o", "--exclude-standard", "--", p).stdout.strip()
                  or git(root, "diff", "--name-only", "--diff-filter=D", "HEAD", "--", p).stdout.strip()):
            out.append(f"{p}: matches nothing git can commit (typo? ignored?)")
    if out:
        return out
    named, head = {norm(p) for p in paths}, land_index.head_tops(root)
    new_dirs = {d for d in named if not git(root, "ls-tree", "--name-only", "HEAD", "--", d).stdout.strip()}
    new = (git(root, "ls-files", "-o", "--exclude-standard", "--", *paths).stdout.split("\n") +   # new to HEAD:
           git(root, "diff", "--cached", "--name-only", "--diff-filter=A", "HEAD", "--", *paths).stdout.split("\n"))
    for f in new:                                                     # untracked, or staged (a failed push's undo)
        if not f or f in named or any(f.startswith(d + "/") for d in new_dirs) or not (Path(root) / f).exists():
            continue
        top = f.split("/")[0]
        if top.startswith("UADD_") and top not in head:
            out.append(f"{top}/ is another module's folder HEAD lacks (another session's?); name {top} to land it")
        else:
            out.append(f"{f} is new to HEAD and a path sweeps it in unnamed: name new files (or their new folder)")
    return sorted(set(out))


def names(text, start, end, pat):
    a = text.find(start)
    if a < 0:
        return []
    b = text.find(end, a + len(start))
    return re.findall(pat, text[a:b if b >= 0 else len(text)], re.M)


LISTS = [("install.bat", "MODS", lambda t: [x for line in re.findall(r'^set "MODS=(.*?)"\r?$', t, re.M)
                                             for x in re.findall(r"(?<![\w%])UADD\w*", line)]),
         ("tools/drift_sources.py", "MODULES", lambda t: names(t, "\nMODULES = {", "\n}", r'^ {4}"(UADD\w*)"\s*:')),
         ("tools/make_zip.py", "FOLDERS", lambda t: names(t, "FOLDERS = [", "]", r'"(UADD\w*)"'))]


def consistency(root, env):
    """Problems in the tree of the index env points at: a listed module folder missing, a file with the mark."""
    files = must(git(root, "ls-files", env=env), "git ls-files").split("\n")
    tops = {f.split("/")[0] for f in files if "/" in f}
    out = []
    for rel, what, read in LISTS:
        r = git(root, "show", f":{rel}", env=env)
        for mod in [] if r.returncode else sorted(set(read(r.stdout))):
            if mod not in tops:
                out.append(f"{rel} {what} names {mod}, but {mod}/ is not in this commit "
                           "(another session's line? land its folder with it, or leave that line out)")
    r = git(root, "grep", "--cached", "-l", "-F", MARK, env=env)
    if r.returncode > 1:
        raise Refuse(f"git grep failed: {r.stderr.strip()}")
    out += [f"{f} holds {MARK}: finish the skeleton first" for f in r.stdout.split()]
    return out


def run_tests(cwd, modules, env):
    """(exit code, output) of these test modules in cwd, side by side as in the hook (testpool.py). Tests replace it."""
    rest = {p.stem for p in (Path(cwd) / "tools").glob("test_*.py")} - set(modules) - {"test__parallel"}
    env = dict(env, UADD_SKIP_MODULES=" ".join(sorted(rest)))
    try:
        r = subprocess.run([sys.executable, "-m", "unittest", "discover", "-s", "tools"], cwd=str(cwd),
                           env=env, stdin=subprocess.DEVNULL, capture_output=True, text=True, check=False,
                           timeout=PRECHECK_TIMEOUT)
    except subprocess.TimeoutExpired:
        return 124, f"timed out after {PRECHECK_TIMEOUT} s"
    return r.returncode, r.stdout + r.stderr


def precheck(root, tree, say):
    """Run PRECHECK on the would-be tree, exported as the pre-push hook exports a commit (tools/land_export.py, with
    its content-keyed warm caches) into a temp folder under the user's home, always deleted. CI=true and no GIT_* of
    ours, as in the hook."""
    start = time.monotonic()
    root = Path(root).resolve()
    local = set(git(root, "rev-parse", "--local-env-vars").stdout.split())
    env = {k: v for k, v in os.environ.items() if k not in local}
    env.update(CI="true", GIT_AUTHOR_NAME="land precheck", GIT_AUTHOR_EMAIL="precheck@localhost",
               GIT_COMMITTER_NAME="land precheck", GIT_COMMITTER_EMAIL="precheck@localhost")
    (Path.home() / ".cache").mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(prefix="uadd-precheck.", dir=str(Path.home() / ".cache")) as d:
        land_export.export(root, tree, Path(d) / "tree", env)
        names = land_export.quick(Path(d) / "tree", PRECHECK)
        rc, out = run_tests(Path(d) / "tree", names, env)
        land_export.keep(root, Path(d) / "tree")
    secs = time.monotonic() - start
    if rc:
        lines = out.rstrip().split("\n")
        fails = [x for x in lines if re.match(r"(FAIL|ERROR): ", x)][:15]
        raise Refuse(f"precheck failed (exit {rc}, {secs:.0f} s; the hook would fail the same way). "
                     f"Failing tests:\n  " + "\n  ".join(fails or ["(none named)"]) +
                     "\nLast lines:\n" + "\n".join(lines[-30:]))
    ran = re.findall(r"^Ran (\d+) tests?", out, re.M)
    say(f"precheck: {ran[-1] if ran else '?'} tests ({len(names)} modules), {secs:.1f} s, ok")
    passed(tree, names)


PASSED = Path.home() / ".cache" / "uadd" / "prechecked"


def passed(tree, names, keep=40):
    """Record that these tests passed on this tree: the pre-push hook does not run those modules again on a commit with
    this very tree (tools/testpool.py, UADD_SKIP_MODULES); on any other tree it runs everything. The newest `keep`."""
    try:
        PASSED.mkdir(parents=True, exist_ok=True)
        (PASSED / tree).write_text("\n".join(names) + "\n", encoding="utf-8")
        for old in sorted(PASSED.iterdir(), key=lambda p: p.stat().st_mtime)[:-keep]:
            old.unlink()
    except OSError:
        pass                       # no record: the hook runs every module, as before


def push(root, say):
    """git push origin main, its output shown; on failure the landed commit is undone. Returns the exit code."""
    head = git(root, "rev-parse", "HEAD").stdout.strip()
    rc = subprocess.run(["git", "-C", str(root), "push", "origin", "main"], check=False,
                        env=dict(os.environ, **{land_lock.ENV: "1"})).returncode
    if rc == 0:
        say(f"landed {head[:8]}: pushed to origin/main")
        return 0
    if git(root, "merge-base", "--is-ancestor", head, "origin/main").returncode == 0:
        say(f"push exited {rc}, but origin/main has {head[:8]}: nothing to undo")
        return 0
    if git(root, "rev-parse", "HEAD").stdout.strip() != head:
        say(f"push failed (exit {rc}) and HEAD moved since; {head[:8]} NOT undone: undo it by hand")
        return 1
    r = git(root, "reset", "-q", "--soft", "HEAD~1")
    say(f"push failed (exit {rc}): commit {head[:8]} undone (git reset --soft HEAD~1), its changes are staged"
        if r.returncode == 0 else f"push failed (exit {rc}) and the undo failed: {r.stderr.strip()}")
    return 1


def hook_problem(root):
    """Refusal text when git would skip the pre-push hook (missing or not executable: git only prints a hint and
    pushes with no checks, 2026-12-20, commit d1df4de), else ""."""
    path = git(root, "config", "--get", "core.hooksPath").stdout.strip()
    if path:
        hooks = Path(os.path.expanduser(path))
        if not hooks.is_absolute():
            hooks = Path(root) / hooks
    else:
        hooks = Path(must(git(root, "rev-parse", "--git-path", "hooks"), "git rev-parse --git-path hooks").strip())
        if not hooks.is_absolute():
            hooks = Path(root) / hooks
    hook = hooks / "pre-push"
    if not hook.is_file():
        return f"git would skip the pre-push hook: {hook} is missing (no checks, no game install)"
    if not os.access(hook, os.X_OK):
        return f"git would skip the pre-push hook: {hook} is not executable (no checks, no game install). Fix: chmod +x {hook}"
    return ""


def land(root, paths, msg, say=print, ok=(), given=None, drop_ok=()):
    if not Path(msg).is_file():
        raise Refuse(f"-F {msg}: no such message file")
    why = hook_problem(root)
    if why:
        raise Refuse(why)
    why = unpushed(root)
    if why:
        raise Refuse(why)
    bad = swept(root, paths)
    if bad:
        raise Refuse("\n".join(bad[:12] + ([f"... and {len(bad) - 12} more"] if len(bad) > 12 else [])))
    head = must(git(root, "rev-parse", "HEAD"), "git rev-parse HEAD").strip()
    with tempfile.TemporaryDirectory() as d:        # the would-be commit's index; the real one is not touched
        env = {"GIT_INDEX_FILE": str(Path(d) / "index")}
        must(git(root, "read-tree", "HEAD", env=env), "git read-tree HEAD (temporary index)")
        must(git(root, "add", "--all", "--", *paths, env=env), "git add (temporary index, named paths only)")
        land_index.apply(root, env, paths, ok, given, say)
        land_guard.check(root, env, given, drop_ok)
        bad = consistency(root, env)
        if bad:
            raise Refuse("the would-be commit is not whole:\n" + "\n".join(bad))
        if git(root, "diff", "--cached", "--quiet", "HEAD", env=env).returncode == 0:
            raise Refuse("nothing to commit in those paths")
        precheck(root, must(git(root, "write-tree", env=env), "git write-tree (temporary index)").strip(), say)
        if git(root, "rev-parse", "HEAD").stdout.strip() != head:
            raise Refuse("HEAD moved while landing (a commit not by land.py?): land again")
        must(git(root, "commit", "-q", "-F", str(Path(msg).resolve()), env=dict(env, TZ="UTC")),
             "git commit (the would-be index)")
    must(git(root, "reset", "-q", "--", *paths), "git reset (the real index follows HEAD for the named paths)")
    return push(root, say)


def main(argv):
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("paths", nargs="+")
    ap.add_argument("-F", dest="msg", required=True, metavar="FILE")
    ap.add_argument("--ok", action="append", default=[], metavar="PATH",
                    help="a FLAGGED file's split is right (read its diff first); once per file")
    ap.add_argument("--drop-ok", dest="drop_ok", action="append", default=[], metavar="PATH",
                    help="the --as file for PATH may drop lines HEAD's PATH has (read what drops first); once per file")
    ap.add_argument("--as", dest="given", action="append", default=[], metavar="PATH=FILE",
                    help="PATH lands with FILE's bytes instead of its working file or split")
    ap.add_argument("--root", default=str(ROOT))
    a = ap.parse_args(argv)
    given = dict(g.split("=", 1) for g in a.given if "=" in g)
    if len(given) != len(a.given):
        print("land: refused: --as wants PATH=FILE, once per PATH")
        return 2
    try:
        with land_lock.held(a.root, "land " + " ".join(a.paths)):
            return land(a.root, a.paths, a.msg, ok=a.ok, given=given, drop_ok=a.drop_ok)
    except Refuse as e:
        print(f"land: refused: {e}")
        return 2


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
