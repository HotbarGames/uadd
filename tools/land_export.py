"""The precheck's export of the would-be tree (tools/land.py, lesson 65), made the way the pre-push hook exports a
commit: git archive into a folder, a git repo there whose objects borrow ours (alternates, so tools/addons_path.py
finds our addon pin) and whose index is that tree (the repo guards read git ls-files). Never the working tree.

Warm caches: the WARM files of our tools/.cache are copied in, nothing else that git ignores. Only a cache whose key
holds the content of every tree file it reads may be listed, so a changed tree never gets an old answer. What the
run writes to them is kept in tools/.cache/land/ (keep(); valid JSON only) and the next export takes that copy
first. Before 2026-12-23 it died with the export, and a check in the checkout, whose tools hold other sessions' new
extractors (another key), made every landing cold: test_check_repo 130 s instead of 13. The checkout's own
tools/.cache/*.json are never written.
- copy_check.json (tools/copy_scan.py): keyed by the sha1 of copy_scan.py + copy_code.py (the code that decides),
  the pin's path and its files' path, size and time (the pin is outside the tree: the files the working tree reads
  too). Measured 2026-12-16: test_check_repo 31 s cold, 10 s warm; copy_code.py changed in a warm copy: the scan
  follows the file (77720 texts -> 0), not the cache.
- coverage.json (tools/coverage_list.py, the coverage gate): keyed by the content of tools/*.py, data/*.json,
  UADD/HashTwins.lua and each module's folder; the pin by path, size and time. It also keeps each addon's texts as
  scanned, keyed by the files that read them (coverage_cache.texts_digest), so a word list's change reads no addon again.
- width.json (tools/width_check.py, tools/test_width.py): the same keys (coverage_cache), plus the glyph table,
  the glossary and the review files of local/ (read from the main checkout, addons_path.roots()).
Not listed: drift.json and drift_hooks.json (keyed by absolute path, size and time of our tools: never a hit in an
export, and not content), jobs/ (off under CI).
- hash_twins.json (tools/hash_twins.py stamp()): its tools, HashTwins.lua, every module's Lua, the pin's file stats.
"""
import json
import os
import shutil
import subprocess
import tarfile
from pathlib import Path

from land_index import Refuse

WARM = ["copy_check.json", "coverage.json", "width.json", "hash_twins.json"]
# The pre-push hook copies these from the pushing checkout's tools/.cache into its export of each commit (it reads
# this list from that commit's own tools/land_export.py).
HOOK_WARM = WARM
KEPT = "land"                      # tools/.cache/land/: the exports' own copies


def keep(root, w):
    """Keep the WARM caches the export's run wrote for the next export. A run that was killed may leave half a file:
    only one that reads as JSON is kept, and it is swapped in whole."""
    to = Path(root) / "tools" / ".cache" / KEPT
    for name in WARM:
        src = w / "tools" / ".cache" / name
        try:
            data = src.read_bytes()
            json.loads(data)
            if (to / name).is_file() and (to / name).read_bytes() == data:
                continue
            to.mkdir(parents=True, exist_ok=True)
            tmp = to / f"{name}.{os.getpid()}.tmp"
            tmp.write_bytes(data)
            os.replace(tmp, to / name)
        except (OSError, ValueError):
            pass                   # not kept: the next export is only slower


def quick(w, fixed, secs=2.0):
    """fixed, and each test file of the export w that last took under `secs` (testpool.py's record) or has no time yet
    (a new one), sorted: on 2026-12-28 a push failed after 713 s on a test of 0.03 s. No record at all: fixed only."""
    import testpool                # here: the pre-push hook imports this file only for HOOK_WARM
    took = testpool.load_times(testpool.times_path())
    if not took:
        return sorted(fixed)
    more = {p.stem for p in (Path(w) / "tools").glob("test_*.py") if took.get(p.stem, 0) < secs}
    return sorted((set(fixed) | more) - {"test__parallel"})


def export(root, tree, w, env):
    """Export tree into the new folder w as a git repo whose index is that tree; copy the WARM caches in."""
    def run(*args, cwd=None):
        r = subprocess.run(["git", "-C", str(cwd or w), *args], capture_output=True, text=True, check=False, env=env)
        if r.returncode:
            raise Refuse(f"git {args[0]} (precheck export) failed: {(r.stderr or r.stdout).strip()}")
        return r.stdout
    objects = Path(run("rev-parse", "--path-format=absolute", "--git-common-dir", cwd=root).strip()) / "objects"
    w.mkdir()
    tar = w.parent / "tree.tar"
    run("archive", "--format=tar", "-o", str(tar), tree, cwd=root)
    with tarfile.open(tar) as t:
        t.extractall(w, **({"filter": "fully_trusted"} if hasattr(tarfile, "fully_trusted_filter") else {}))
    tar.unlink()
    run("init", "-q")
    (w / ".git" / "objects" / "info" / "alternates").write_text(str(objects) + "\n", encoding="utf-8")
    run("update-ref", "--no-deref", "HEAD", run("commit-tree", tree, "-m", "land precheck").strip())
    run("read-tree", "HEAD")
    subprocess.run(["git", "-C", str(w), "update-index", "-q", "--refresh"], capture_output=True, check=False, env=env)
    for name in WARM:
        cache = Path(root) / "tools" / ".cache"
        src = cache / KEPT / name
        if not src.is_file():
            src = cache / name
        if src.is_file():
            (w / "tools" / ".cache").mkdir(parents=True, exist_ok=True)
            shutil.copyfile(src, w / "tools" / ".cache" / name)
