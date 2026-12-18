"""The cache keys of tools/coverage_list.py (tools/.cache/coverage.json): by content, not by path and time, so the
precheck's land export (tools/land_export.py WARM, lesson 65) hits a cache the checkout made.

  inputs_digest()              once per run: what every module's answer reads besides its own files
  stamp(mod, addons, digest)   one module's key
Test: python3 -m unittest tools.test_coverage_list
"""
import hashlib
import re
import subprocess
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
REPO = HERE.parent
sys.path.insert(0, str(HERE))
import coverage_src as SRC  # noqa: E402

IMPORTS = re.compile(r'^\s*from\s+(\w+)\s+import|^\s*import\s+([\w ,.]+)|__import__\("(\w+)"\)|import_module\("(\w+)"\)'
                     r'|HERE\s*/\s*"(\w+)\.py"', re.M)
ROOTS = ["coverage_list", "coverage_src", "coverage_cache", "coverage_allow", "drift_sources"]


def _content(h, paths):
    for p in paths:
        h.update(("%s\0" % p.relative_to(REPO).as_posix()).encode())
        h.update(hashlib.sha1(p.read_bytes()).digest() if p.is_file() else b"-")


def tool_deps(roots=None, skip=()):
    """The tools/*.py files an answer can depend on: what the roots (coverage_*.py and drift_sources.py; width_check
    passes its own) import, every extractor and rules file (read as text), and what those import (static, by name;
    __import__("x"), a file loaded by its path as HERE / "x.py" too). Not every tools file: another session's new
    tool in the checkout must not make a cold run. skip: names left out (a test, an allow list the answer never reads)."""
    have = {p.stem: p for p in HERE.glob("*.py")}
    todo = list(roots or ROOTS) + [n for n in have if re.match(r"make_[a-z0-9]+_|[a-z0-9]+_rules", n)]
    seen = set()
    while todo:
        n = todo.pop()
        if n in seen or n not in have or n in skip or n.startswith("test_"):
            continue
        seen.add(n)
        for m in IMPORTS.finditer(have[n].read_text(encoding="utf-8", errors="replace")):
            for g in m.groups():
                todo += [x.strip().split()[0].split(".")[0] for x in (g or "").split(",") if x.strip()]
    return sorted(have[n] for n in seen)


def inputs_digest():
    """The content of tool_deps(), the harness file of item classes, data/*.json, UADD/HashTwins.lua, lupa there
    or not; the sources' folders (the pin is outside the tree: by relative path, size and time, copy_scan.stamp)."""
    import copy_scan as C
    import drift_sources as DS
    h = hashlib.sha1(DS.lupa_state().encode())
    _content(h, tool_deps() + [SRC.CLASSES_FROM] + sorted((REPO / "data").glob("*.json")) + [
        REPO / "UADD" / "HashTwins.lua"])
    for src in ("UALLF", "ClassicUA"):
        d = SRC.addons_root() / src
        h.update(("%s %s\n" % (src, C.stamp(str(d)) if d.is_dir() else "-")).encode())
    return h.hexdigest()


def files(*dirs):
    """The files of these repo folders that a commit holds: tracked, and untracked ones git does not ignore (an
    ignored one, like tools/dj_prose/en_*.lua made from the pin, is not in an export). No git: every file."""
    r = subprocess.run(["git", "-C", str(REPO), "ls-files", "-co", "--exclude-standard", "-z", "--", *dirs],
                       capture_output=True)
    if r.returncode:
        return sorted(p for d in dirs for p in (REPO / d).rglob("*") if p.is_file())
    return sorted(REPO / x for x in set(r.stdout.decode("utf-8", "surrogateescape").split("\0")) if x
                  and (REPO / x).is_file())


def stamp(mod, addons, digest):
    """One module's key: inputs_digest, the content of its folder (and drift_sources' extra folders), and its
    addon folders by copy_scan.stamp."""
    import copy_scan as C
    import drift_sources as DS
    base, h = SRC.addons_root(), hashlib.sha1(digest.encode())
    extra = DS.MODULES[mod][3] if mod in DS.MODULES else ()
    _content(h, files(mod, *extra))
    for a in addons:
        h.update(("%s %s\n" % (a, C.stamp(str(base / a)) if (base / a).is_dir() else "-")).encode())
    return h.hexdigest()
