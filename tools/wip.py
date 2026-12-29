"""Modules still being written in this checkout (WIP): a UADD_X/ folder on disk whose UADD_X/UADD_X.toc git
does not track yet.

Several sessions may write new modules in one checkout at once. A local check run by one of them must not fail
on another's half-written module, so the checks that compare module folders with registries, or scan every
module folder, skip the WIP ones on both sides (the folder set and the registry names) and say so on stderr:
"skipped WIP: <names>". Never silent, and never in the pre-push check: under CI=true (the hook sets it; it runs
on a clean `git archive` export, where nothing is untracked) and outside a git repo the set is empty.
An untracked file outside the folder belongs to a WIP module too when its path or text names it: UADD_X, X, or
the addon folder its TOC's OptionalDeps names (tools/harness/lm/Leatrix_Maps/Stand.lua); check_repo.py skips it.
UADD_MINE=UADD_Foo[,Bar]: the modules this session writes; they are never skipped, so it checks its own work.

    import wip
    wip.wip_modules()               # frozenset({"UADD_Foo"})
    wip.skip(names, "test_x")       # names without the WIP ones; prints the skipped line once per (who, names)
    wip.in_wip(path)                # True for a path under a WIP folder (a repo-relative or absolute one)
    wip.names_wip(line)             # the WIP modules a line names (UADD_Foo or Foo as a word): a register stub
    wip.keep_untracked(paths, who)  # untracked paths less those of WIP modules (in or outside their folders)

Standard library only. Tests: tools/test_wip.py
"""
import os
import re
import subprocess
import sys

REPO = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
NOT_ADDONS = {"UALLF", "ClassicUA", "UADD"}     # in every module's TOC deps: not the translated addon
_cache, _owned = {}, {}
_said = set()


def _root(root):
    return os.path.abspath(root or REPO)


def ci():
    return os.environ.get("CI", "").lower() in ("1", "true", "yes")


def mine():
    return {m if m.startswith("UADD_") else "UADD_" + m
            for m in (x.strip() for x in os.environ.get("UADD_MINE", "").split(",")) if m}


def wip_modules(root=None):
    """frozenset of the WIP module folder names under root (default: this repo). Cached per process and root."""
    root = _root(root)
    if ci():
        return frozenset()
    if root not in _cache:
        _cache[root] = _find(root) - mine()
    return _cache[root]


def _git(root, *args):
    try:
        r = subprocess.run(["git", "-C", root, *args], capture_output=True)
    except OSError:
        return None
    return r.stdout.decode("utf-8", "surrogateescape").split("\0") if r.returncode == 0 else None


def _find(root):
    try:
        names = [d for d in os.listdir(root) if d.startswith("UADD_") and os.path.isdir(os.path.join(root, d))]
    except OSError:
        return frozenset()
    if not names:
        return frozenset()
    tocs = [f"{d}/{d}.toc" for d in names]
    have = _git(root, "ls-files", "-z", "--", *tocs)
    if have is None:
        return frozenset()      # not a git repo: nothing is WIP
    return frozenset(d for d, toc in zip(names, tocs) if toc not in set(have))


def say(names, who="", extra=""):
    """Prints `skipped WIP: <names>` to stderr, once per (who, names)."""
    names = tuple(sorted(names))
    if names and (who, names) not in _said:
        _said.add((who, names))
        print(f"skipped WIP{' (' + who + ')' if who else ''}: {', '.join(names)}{extra}", file=sys.stderr)


def skip(names, who="", root=None):
    """The names that are not WIP modules, in their order; says which were skipped."""
    w = wip_modules(root)
    names = list(names)
    say([n for n in names if n in w], who)
    return [n for n in names if n not in w]


def in_wip(path, root=None):
    """True when path (relative to root, or absolute under it) is inside a WIP module folder."""
    root = _root(root)
    rel = os.path.relpath(os.path.join(root, path), root).replace(os.sep, "/")
    return rel.split("/")[0] in wip_modules(root)


def _word(line, name):
    return bool(name) and re.search(r"(?<![\w])" + re.escape(name) + r"(?![\w])", line) is not None


def names_wip(line, root=None):
    """The WIP modules a line of text names (UADD_Foo, Foo, its addon folder or its TOC title as a whole word)."""
    return sorted(m for m, toks in tokens(root).items() if any(_word(line, t) for t in toks))


def tokens(root=None):
    """{module: {UADD_X, X, its addon folders, its title}}: the names that mark a WIP module's files outside its
    folder and its register stubs. Cached per root."""
    root = _root(root)
    mods = wip_modules(root)
    if ("tokens", root, mods) in _owned:
        return _owned[("tokens", root, mods)]
    out = _owned[("tokens", root, mods)] = {}
    for m in mods:
        toks = {m, m[len("UADD_"):]}
        out[m] = toks
        if not os.path.isfile(os.path.join(root, m, m + ".toc")):      # a folder made, its TOC not yet
            continue
        with open(os.path.join(root, m, m + ".toc"), encoding="utf-8-sig", errors="replace") as f:
            for line in f:
                key, _, value = line.lstrip("#").partition(":")
                if line.startswith("##") and key.strip() in ("OptionalDeps", "Dependencies", "RequiredDeps"):
                    toks |= {t.strip() for t in value.split(",") if t.strip()} - NOT_ADDONS
                elif line.startswith("##") and key.strip() == "Title":      # "UADD - Leatrix Maps": its title
                    toks |= {t for t in [re.sub(r"^UADD\s*-\s*", "", value.strip())] if len(t) > 3}
        out[m] = toks
    return out


def owned(root=None):
    """{untracked path: WIP module} for the untracked, not ignored files of WIP modules, in or outside their
    folders (outside: the path or the first 256 KB of the text names one of its tokens)."""
    root = _root(root)
    key = (root, wip_modules(root))
    if key in _owned:
        return _owned[key]
    toks, got = tokens(root), {}
    if toks:
        words = {t: m for m, ts in toks.items() for t in ts}
        rx = re.compile(r"(?<![\w])(" + "|".join(re.escape(t) for t in sorted(words, key=len, reverse=True))
                        + r")(?![\w])")
        for p in [p for p in _git(root, "ls-files", "--others", "--exclude-standard", "-z") or [] if p]:
            hit = next((words[c] for c in p.split("/") if c in words), None)    # UADD_X/..., or a folder named so
            if not hit:
                try:
                    with open(os.path.join(root, p), "rb") as f:
                        found = rx.search(f.read(262144).decode("utf-8", "replace"))
                except OSError:
                    found = None
                hit = found and words[found.group(1)]
            if hit:
                got[p] = hit
    _owned[key] = got
    return got


def keep_untracked(paths, who="", root=None):
    """paths less the untracked files of WIP modules; says which modules and how many files were skipped."""
    own = owned(root)
    out = [p for p in paths if p not in own]
    if len(out) < len(paths):
        outside = sum(1 for p in paths if p in own and p.split("/")[0] != own[p])
        say(set(own[p] for p in paths if p in own), who, f" (and {outside} untracked file(s) outside their folders "
                                                         "that name them)" if outside else "")
    return out
