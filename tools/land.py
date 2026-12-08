"""The one way to commit and push uadd while other sessions work in this same checkout.

  python3 tools/land.py -F <message file> PATH...        (paths from the repo root)

Under the landing lock (tools/land_lock.py; a second lander waits and says for whom):
1. refuse when not on main, or when origin/main..HEAD has a commit (nobody leaves one unpushed: the push would
   carry it);
2. refuse a glob or pathspec magic, a path that matches nothing, and an untracked file a path sweeps in without
   naming it (another session's module folder UADD_*/ gets its own line);
3. check the would-be commit's tree in a temporary index (never the real one): every UADD_* that install.bat MODS,
   tools/drift_sources.py MODULES and tools/make_zip.py FOLDERS name is a folder in it, and no file in it holds
   new_module's skeleton mark;
4. precheck: the fast tests in PRECHECK (about 30 s) on that same would-be tree, exported the way the pre-push
   hook exports a commit (never the working tree, so other sessions' unfinished files do not count); one fails:
   refuse before any commit. It saves a 5-7 min hook run on a failure these catch; it never replaces the hook;
5. git add + git commit --only of just those paths (TZ=UTC), then git push origin main (the pre-push hook runs the
   full check, ~5-7 min, and installs into the game). A failed push: git reset --soft HEAD~1, so nothing stays
   unpushed; the changes stay staged.
Never stash, never --no-verify, never a whole-tree add. Lesson 65; tests: tools/test_land.py.
"""
import argparse
import os
import re
import subprocess
import sys
import tarfile
import tempfile
import time
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import land_lock  # noqa: E402

ROOT = HERE.parent
MARK = "TODO(" + "new_module)"          # in two parts, so this file does not hold the mark
GLOB = re.compile(r"[*?\[\]]")
# Fast tests that failed pushes in the hook (2 of 7 update runs): run before the commit, in the hook's own order
# (sorted, as unittest discover runs them). Lesson 41: the same checks as the hook, never instead of it.
PRECHECK = ["test_banned_words", "test_game_names", "test_game_names_cover", "test_lessons_index",
            "test_uall_routes", "test_word_consistency"]
PRECHECK_TIMEOUT = 600


class Refuse(Exception):
    pass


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
    named = {norm(p) for p in paths}
    new_dirs = {d for d in named if not git(root, "ls-files", "-c", "--", d).stdout.strip()}
    for f in git(root, "ls-files", "-o", "--exclude-standard", "--", *paths).stdout.split("\n"):
        if not f or f in named or any(f.startswith(d + "/") for d in new_dirs):
            continue
        top = f.split("/")[0]
        if top.startswith("UADD_") and not git(root, "ls-files", "-c", "--", top).stdout.strip():
            out.append(f"{top}/ is another module's untracked folder (another session's?); name {top} to land it")
        else:
            out.append(f"{f} is untracked and a path sweeps it in unnamed: name new files (or their new folder)")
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


def would_be(root, paths):
    """(problems, changed?, tree id) of HEAD plus these paths, in a throwaway index; the real index is not touched."""
    with tempfile.TemporaryDirectory() as d:
        env = {"GIT_INDEX_FILE": str(Path(d) / "index")}
        must(git(root, "read-tree", "HEAD", env=env), "git read-tree HEAD (temporary index)")
        must(git(root, "add", "--all", "--", *paths, env=env), "git add (temporary index, named paths only)")
        changed = git(root, "diff", "--cached", "--quiet", "HEAD", env=env).returncode != 0
        problems = consistency(root, env)
        tree = must(git(root, "write-tree", env=env), "git write-tree (temporary index)").strip()
        return problems, changed, tree


def run_tests(cwd, modules, env):
    """(exit code, output) of python3 -m unittest tools.<module>... in cwd. Tests replace it."""
    try:
        r = subprocess.run([sys.executable, "-m", "unittest", *("tools." + m for m in modules)], cwd=str(cwd),
                           env=env, stdin=subprocess.DEVNULL, capture_output=True, text=True, check=False,
                           timeout=PRECHECK_TIMEOUT)
    except subprocess.TimeoutExpired:
        return 124, f"timed out after {PRECHECK_TIMEOUT} s"
    return r.returncode, r.stdout + r.stderr


def precheck(root, tree, say):
    """Run PRECHECK on the would-be tree, exported as the pre-push hook exports a commit: git archive into a temp
    folder, a git repo there whose objects borrow ours (alternates, so tools/addons_path.py finds our addon pin) and
    whose index is that tree. CI=true and no GIT_* of ours, as in the hook. The folder is always deleted."""
    start = time.monotonic()
    root = Path(root).resolve()
    objects = Path(must(git(root, "rev-parse", "--path-format=absolute", "--git-common-dir"),
                        "git rev-parse --git-common-dir").strip()) / "objects"
    local = set(git(root, "rev-parse", "--local-env-vars").stdout.split())
    env = {k: v for k, v in os.environ.items() if k not in local}
    env.update(CI="true", GIT_AUTHOR_NAME="land precheck", GIT_AUTHOR_EMAIL="precheck@localhost",
               GIT_COMMITTER_NAME="land precheck", GIT_COMMITTER_EMAIL="precheck@localhost")
    with tempfile.TemporaryDirectory(prefix="uadd-precheck.") as d:
        w = Path(d) / "tree"
        w.mkdir()
        tar = Path(d) / "tree.tar"
        must(git(root, "archive", "--format=tar", "-o", str(tar), tree), "git archive (precheck)")
        with tarfile.open(tar) as t:
            t.extractall(w, **({"filter": "fully_trusted"} if hasattr(tarfile, "fully_trusted_filter") else {}))
        tar.unlink()

        def wgit(*args):
            r = subprocess.run(["git", "-C", str(w), *args], capture_output=True, text=True, check=False, env=env)
            return must(r, "git " + args[0] + " (precheck copy)")
        wgit("init", "-q")
        (w / ".git" / "objects" / "info" / "alternates").write_text(str(objects) + "\n", encoding="utf-8")
        commit = wgit("commit-tree", tree, "-m", "land precheck").strip()
        wgit("update-ref", "--no-deref", "HEAD", commit)
        wgit("read-tree", "HEAD")
        subprocess.run(["git", "-C", str(w), "update-index", "-q", "--refresh"], capture_output=True, check=False,
                       env=env)
        rc, out = run_tests(w, PRECHECK, env)
    secs = time.monotonic() - start
    if rc:
        lines = out.rstrip().split("\n")
        fails = [x for x in lines if re.match(r"(FAIL|ERROR): ", x)][:15]
        raise Refuse(f"precheck failed (exit {rc}, {secs:.0f} s; the hook would fail the same way). "
                     f"Failing tests:\n  " + "\n  ".join(fails or ["(none named)"]) +
                     "\nLast lines:\n" + "\n".join(lines[-30:]))
    ran = re.findall(r"^Ran (\d+) tests?", out, re.M)
    say(f"precheck: {ran[-1] if ran else '?'} tests ({len(PRECHECK)} modules), {secs:.1f} s, ok")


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


def land(root, paths, msg, say=print):
    if not Path(msg).is_file():
        raise Refuse(f"-F {msg}: no such message file")
    why = unpushed(root)
    if why:
        raise Refuse(why)
    bad = swept(root, paths)
    if bad:
        raise Refuse("\n".join(bad[:12] + ([f"... and {len(bad) - 12} more"] if len(bad) > 12 else [])))
    bad, changed, tree = would_be(root, paths)
    if bad:
        raise Refuse("the would-be commit is not whole:\n" + "\n".join(bad))
    if not changed:
        raise Refuse("nothing to commit in those paths")
    precheck(root, tree, say)
    # a path already staged as a deletion (a retry after a failed push) is gone from index and tree: add would refuse it
    live = [p for p in paths if git(root, "ls-files", "-c", "-o", "--exclude-standard", "--", p).stdout.strip()]
    if live:
        must(git(root, "add", "--all", "--", *live), "git add (named paths only)")
    must(git(root, "commit", "--only", "-q", "-F", str(Path(msg).resolve()), "--", *paths, env={"TZ": "UTC"}),
         "git commit --only")
    return push(root, say)


def main(argv):
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("paths", nargs="+")
    ap.add_argument("-F", dest="msg", required=True, metavar="FILE")
    ap.add_argument("--root", default=str(ROOT))
    a = ap.parse_args(argv)
    try:
        with land_lock.held(a.root, "land " + " ".join(a.paths)):
            return land(a.root, a.paths, a.msg)
    except Refuse as e:
        print(f"land: refused: {e}")
        return 2


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
