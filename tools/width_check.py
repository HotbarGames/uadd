"""Offline WIDTH gate (lesson 5): which of our Ukrainian labels are wider than their English in a place sized to it.

For each module, every pair (English from the installed addon, our Ukrainian from the module's data, paired by
tools/word_sources.py) gets two pixel widths from the client's own glyph table (tools/data/client_glyphs.json):
the English in frizqt__, ours in frizqt___cyr (what UADD draws), or both in Arial Narrow where the addon's code
near the text sets it. Where a text sits is read from the addon's code (tools/width_places.py).

Rule A2, a pair is flagged when all three hold:
  * a strong signal near its use: a tab, SetWidth(..GetStringWidth), a button template, no-wrap; in an .xml
    file also a tab (inherits="..Tab.." or a name ending Tab<digit>);
  * the English is a label: 25 characters or fewer, one line;
  * ours is wider than the English by more than 10% + 3 px (at the text's size).
It replaces the letter limits of tools/bgt_rules.py for Baganator's tabs, buttons and headers (see there).

A flag is known by (module, hash of the English / hash of our Ukrainian), hashes of tools/hashtext.py: a changed
Ukrainian that is still too wide is a new flag. tools/width_allow.py lists the known ones with a reason;
tools/test_width.py fails on a flag not listed and on a listed one no longer flagged. No English of an
all-rights-reserved addon is written anywhere tracked: the cache is git-ignored (tools/.cache/width.json).

    python3 tools/width_check.py                  flags per module (uses the cache)
    python3 tools/width_check.py --no-cache       read everything again
    python3 tools/width_check.py --seed           print width_allow.py entries for every flag not listed
    python3 tools/width_check.py UADD_BugSack     one module, with the texts
Standard library only (besides the repo's tools). Tests: python3 -m unittest tools.test_width
"""
import contextlib
import hashlib
import json
import multiprocessing
import os
import subprocess
import sys
from concurrent.futures import ProcessPoolExecutor, ThreadPoolExecutor
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent
sys.path.insert(0, str(HERE))
import glossary  # noqa: E402
import hashtext  # noqa: E402
import slots  # noqa: E402
import word_sources as WS  # noqa: E402
from drift_sources import MODULES  # noqa: E402
from width_places import (GLYPHS, Addon, addon_files, addon_folders, clean, measure)  # noqa: E402,F401

CACHE = Path(os.environ.get("UADD_WIDTH_CACHE", HERE / ".cache" / "width.json"))
MARGIN = 1.10        # ours may be 10% wider than the English
PX = 3               # and 3 px at its size
MAX_LABEL = 25       # a label: this many characters or fewer


def flagged(m, en):
    """Rule A2 on a measure (m["sig"] already only strong signals)."""
    short = len(clean(en)) <= MAX_LABEL and "\n" not in en
    return short and bool(m["sig"]) and m["uw"] > m["ew"] * MARGIN + PX


def flag_hash(en, uk):
    """What the allow list keys a flag by: the English's key and our Ukrainian's hash."""
    return f"{hashtext.key(en)}/{hashtext.djb2(uk)}"


# ── Pairs and records ──────────────────────────────────────────────────────────────────────────────────

def _gloss():
    g = glossary.Glossary(ROOT)
    return {gid: e["uk"] for gid, e in g.entries.items()}


def pairs(mod, rows, gloss, commit=None):
    """The (English, our Ukrainian) pairs of a module, from today's files or the files at a git commit."""
    if commit:
        names = subprocess.run(["git", "ls-tree", "-r", "--name-only", commit, mod], cwd=ROOT,
                               capture_output=True, text=True, check=True).stdout.split()
        blobs = {str(ROOT / n): subprocess.run(["git", "show", f"{commit}:{n}"], cwd=ROOT, capture_output=True,
                                               text=True, check=True).stdout for n in names if n.endswith(".lua")}
        real = WS._read
        WS._read = lambda path: blobs[str(path)]
        try:
            terms, alias = WS.parse_data(sorted(blobs), gloss)
        finally:
            WS._read = real
    else:
        terms, alias = WS.parse_data(sorted((ROOT / mod).rglob("*.lua")), gloss)
    return WS.pair(mod, rows, terms, alias)


def records(mod, commit=None):
    """The place index of a module: one dict per pair with a strong signal (any width; the rule is applied later).
    [{key, hash, en, uk, sig, narrow, size, ew, uw}]. `en` stays in memory and in the git-ignored cache only."""
    gloss = _gloss()
    rows, _notes = WS.installed_rows([mod])
    src = rows.get(mod) or WS.review_rows(mod, gloss, root=review_root())
    if not src:
        return None
    addon = Addon(mod)
    out = []
    for p in pairs(mod, src, gloss, commit):
        m = measure(p.en, p.uk, addon)
        if m["sig"]:
            out.append({"key": p.key, "hash": flag_hash(p.en, p.uk), "en": p.en, "uk": p.uk, **m})
    return out


# ── The cache: per module, keyed by every input it reads ─────────────────────────────────────────────

def code_closure():
    """The tools files this one reads (coverage_cache.tool_deps: imports, __import__("x") extractors, files loaded
    by path), by name: a file other agents edit that nothing here imports does not drop the cache."""
    import coverage_cache as CC
    return CC.tool_deps(["width_check"], skip=("width_allow",))


def global_stamp():
    """The code this file reads (content), the glyph table, the glossary, the hash twins. By content and the path
    inside the repo, never the absolute path or time: the land export (tools/land_export.WARM) hits it."""
    h = hashlib.sha1()
    paths = code_closure() + [GLYPHS, ROOT / "UADD" / "HashTwins.lua"]
    paths += sorted((ROOT / "UADD" / "glossary").rglob("*.lua"))
    for p in paths:
        try:
            h.update(p.relative_to(ROOT).as_posix().encode() + b"\0" + p.read_bytes())
        except OSError:
            pass
    return h.hexdigest()


def module_stamp(mod):
    """Everything one module's records read, as coverage_cache.stamp keys it: the addon folders (the pin, outside
    the tree: path inside it, size and time, copy_scan.stamp), our files and the review files by content."""
    import copy_scan as C
    import coverage_cache as CC
    h = hashlib.sha1()
    base, names = addon_folders(mod)
    for n in names:
        h.update(f"{n} {C.stamp(str(base / n))}\n".encode())
    CC._content(h, CC.files(mod, *(MODULES[mod][3] or ())))
    rv = review_root()
    for p in [p for pat in WS.REVIEWS.get(mod, ()) for p in sorted((rv / "local").glob(pat))]:
        h.update(p.relative_to(rv).as_posix().encode() + b"\0" + hashlib.sha1(p.read_bytes()).digest())
    return h.hexdigest()


def review_root():
    """Where the git-ignored review files (local/) are read: this checkout, else the main one (lesson 63: the land
    export and the hook's copy have no local/), so both read, and key, the same files."""
    import addons_path as AP
    return next((r for r in AP.roots(ROOT) if (Path(r) / "local").is_dir()), ROOT)


def _load():
    try:
        return json.loads(CACHE.read_text(encoding="utf-8"))
    except (OSError, ValueError):
        return {}


def _save(data):
    try:
        CACHE.parent.mkdir(parents=True, exist_ok=True)
        CACHE.write_text(json.dumps(data), encoding="utf-8")
    except OSError:
        pass   # a cache that cannot be written only costs time


@contextlib.contextmanager
def _alone():
    """One run at a time per cache file: a landing's precheck runs check_repo's width gate and tools/test_width.py side
    by side, and both read all modules from cold (55 s of work twice, 2026-12-28). The second waits and reads the
    first one's answers. No lock file possible: both work, as before."""
    try:
        import fcntl
        CACHE.parent.mkdir(parents=True, exist_ok=True)
        f = open(CACHE.with_name(CACHE.name + ".lock"), "w")
    except (ImportError, OSError):
        yield
        return
    with f:
        fcntl.flock(f, fcntl.LOCK_EX)
        yield


def _held_records(mod):
    with slots.held():
        return records(mod)


def _all_records(mods):
    """records() of several modules, side by side: one process per CPU, each with a slot (tools/slots.py)."""
    if len(mods) < 2:
        return [records(m) for m in mods]
    fork = multiprocessing.get_context("fork")     # as coverage_list._one_held: the children share what is read here
    with ProcessPoolExecutor(min(8, os.cpu_count() or 1, len(mods)), mp_context=fork) as pool:
        return list(pool.map(_held_records, mods))


def index(mods=None, use_cache=True):
    """{module: [record] or None (its English is not installed)}, from the cache where nothing changed."""
    if not use_cache:
        return _index(mods, False)
    with _alone():
        return _index(mods, True)


def _index(mods, use_cache):
    mods = list(mods or MODULES)
    cache = _load() if use_cache else {}
    g = global_stamp()
    if cache.get("global") != g:
        cache = {"global": g}
    out = {}
    with ThreadPoolExecutor(8) as pool:
        stamps = dict(zip(mods, pool.map(module_stamp, mods)))
    miss = [m for m in mods if (cache.get(m) or {}).get("stamp") != stamps[m]]
    for mod, recs in zip(miss, _all_records(miss)):
        cache[mod] = {"stamp": stamps[mod], "records": recs}
    if miss and use_cache:
        _save(cache)
    for mod in mods:
        out[mod] = cache[mod]["records"]
    return out


def flags(mods=None, use_cache=True):
    """({module: {flag hash: [record]}} of the flagged pairs, [modules whose English is not read])."""
    got = index(mods, use_cache)
    out, missing = {}, []
    for mod, recs in got.items():
        if recs is None:
            missing.append(mod)
            continue
        by = {}
        for r in recs:
            if flagged(r, r["en"]):
                by.setdefault(r["hash"], []).append(r)
        out[mod] = by
    return out, missing


def main(argv):
    use_cache = "--no-cache" not in argv
    mods = [a for a in argv if a.startswith("UADD_")]
    got, missing = flags(mods or None, use_cache)
    for m in missing:
        print(f"note: {m}: its addon is not installed, not measured", file=sys.stderr)
    if "--seed" in argv:
        import width_allow as A
        for mod in sorted(got):
            new = [h for h in sorted(got[mod]) if h not in A.ALLOW.get(mod, {})]
            if new:
                print(f'    "{mod}": {{')
                for i in range(0, len(new), 2):
                    print("        " + " ".join(f'"{h}": BASE,' for h in new[i:i + 2]))
                print("    },")
        return 0
    total = 0
    for mod in sorted(got, key=lambda k: -len(got[k])):
        if not got[mod]:
            continue
        total += len(got[mod])
        print(f"{mod}: {len(got[mod])}")
        if mods:
            for h, rs in sorted(got[mod].items()):
                r = rs[0]
                print(f"   {h} {r['key']} {r['sig']} {r['uw'] / max(1, r['ew']):.2f}x {r['en']!r} -> {r['uk']!r}")
    print(f"{total} flags in {sum(1 for v in got.values() if v)} modules")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
