"""Two texts behind one data key (lesson 92, "Two texts, one hash key").

Our data keys another addon's English by its hash (UADD/Hash.lua, tools/hashtext.py). djb2 gives some short texts
one hash by construction ("h * 33 + byte": a 1 up in one byte and 33 down in the next), so two different texts of
one addon can read one Ukrainian. Such a hash is a twin: it goes into UADD/HashTwins.lua, and every text with it is
keyed by its 2nd hash instead. This check reads each module's data keys and the string literals of its pinned addon
(tools/addons_path.py), keys each literal as the game does (hashtext.djb2), and fails when one data key is hit by
two or more different texts, or is a raw twin hash (the game never asks it). A module whose addon is not in the pin
is a named skip (lesson 63).
Keys read: table keys (["<len>:<hash>"] = ...) and any other "<len>:<hash>" string (DialogueUI ui/hashes.lua's
e = / u = fields, ForeverXPBar's known list, template ids). A key hit by one text of its own addon but by another
text in another module's addon (a pair split across two addons: a shared tooltip line reaches every module) is a
named note (is_split): today's are code literals, not shown lines.
The result is cached in tools/.cache/hash_twins.json ($UADD_TWINS_CACHE: another path, empty = none) under a key
made of everything it reads: these tools, HashTwins.lua, every module's Lua and the stats of the pinned addons' files.
Usage: python3 tools/hash_twins.py   (prints the clashes; exit 1 when there is one)"""
import collections
import hashlib
import json
import os
import re
import sys
from pathlib import Path

TOOLS = Path(__file__).resolve().parent
REPO = TOOLS.parent
sys.path.insert(0, str(TOOLS))
import hashtext  # noqa: E402
import addons_path  # noqa: E402
import copy_scan  # noqa: E402
from drift_sources import MODULES  # noqa: E402
from luatok import STR, tokens  # noqa: E402

# a data line: ["Code.<hash>"] = ..., ["<len>:<hash>"] = ..., ["<hash>"] = ... (the prefix, the length, the hash)
KEY = re.compile(r'\[\s*"((?:[A-Za-z_]+\.)?)(?:(\d+):)?([0-9a-f]{8})"\s*\]\s*=', re.M)
# a "<len>:<hash>" string that is not a table key: a field (e = "5:0d048038") or a list item ("102:438b79dc",)
LEN_STR = re.compile(r'"()(\d+):([0-9a-f]{8})"(?!\s*\])')
CACHE = os.environ.get("UADD_TWINS_CACHE", str(TOOLS / ".cache" / "hash_twins.json"))   # "" = no cache
SPLIT = "over two addons, "
SOURCES = ("hash_twins.py", "hashtext.py", "luatok.py", "copy_scan.py", "drift_sources.py", "addons_path.py")
# addon folders a module's addon spreads over, when its name alone does not start them all
FOLDERS = {"DBM-Core": ("DBM-",), "BagBrother": ("BagBrother", "Bagnon"), "AtlasLootClassic": ("AtlasLoot",)}


def literals(folders):
    """Every string literal of the .lua and .xml files under `folders`, as bytes."""
    out = set()
    for top in folders:
        for dirpath, _, files in os.walk(top):
            for f in files:
                p = Path(dirpath) / f
                if f.endswith(".lua"):
                    src = p.read_text(encoding="utf-8", errors="replace")
                    try:
                        found = {t[1] for t in tokens(src) if t[0] == STR}
                    except Exception:            # a file luatok cannot read: copy_scan's plain reader
                        found = copy_scan.lua_strings(src)[0]
                elif f.endswith(".xml"):
                    v, _, k = copy_scan.xml_strings(p.read_text(encoding="utf-8", errors="replace"))
                    found = v | k
                else:
                    continue
                out |= {s.encode("utf-8") for s in found}
    return out


def data_keys(repo, module):
    """{hash: [(key as written, its length or None, file:line)]} of one module's Lua files."""
    out = collections.defaultdict(list)
    for p in sorted((repo / module).rglob("*.lua")):
        text = p.read_text(encoding="utf-8")
        for rx in (KEY, LEN_STR):
            for m in rx.finditer(text):
                where = "%s:%d" % (p.relative_to(repo).as_posix(), text.count("\n", 0, m.start()) + 1)
                out[m.group(3)].append((m.group(1) + (m.group(2) + ":" if m.group(2) else "") + m.group(3),
                                        int(m.group(2)) if m.group(2) else None, where))
    return out


def _texts(bs):
    return ", ".join(repr(b[:40]) for b in sorted(bs))


def clashes(repo=REPO, pin=None, key_of=hashtext.djb2, modules=None, twins=None):
    """(clashes, skips): clashes are (module, key, where, why) for each data key hit by 2+ texts of the module's
    addon (texts of the key's length when the key has one), or by one there and another in another module's addon,
    or keyed by a raw twin hash, which the game never asks; skips name the modules with no addon."""
    twins = hashtext.TWINS if twins is None else twins
    pin = Path(pin or addons_path.addons_dir())
    tops = sorted(p for p in pin.iterdir() if p.is_dir()) if pin.is_dir() else []
    found, skips, mods, read = [], [], [], {}
    for module, spec in sorted((modules or MODULES).items()):
        starts = FOLDERS.get(spec[0], (spec[0],))
        folders = [p for p in tops if p.name.startswith(starts)]
        if not folders:
            skips.append("%s: no %s in %s" % (module, spec[0], pin))
            continue
        for f in folders:                       # each folder read and hashed once, for every module that has it
            if f not in read:
                read[f] = {b: (key_of(b), hashtext.djb2_piece(b) if twins else None) for b in literals([f])}
        mods.append((module, folders, data_keys(repo, module)))
    every = set().union(*(keys for _, _, keys in mods))
    anywhere = collections.defaultdict(set)     # hash -> texts of every module's addon (pairs split over two)
    for hashed in read.values():
        for b, (h, _) in hashed.items():
            if h in every:
                anywhere[h].add(b)
    for module, folders, keys in mods:
        by, raw = collections.defaultdict(set), collections.defaultdict(set)
        for f in folders:
            for b, (h, r) in read[f].items():
                if h in keys:
                    by[h].add(b)
                if r is not None and int(r, 16) in twins:
                    raw[r].add(b)
        for h, uses in sorted(keys.items()):
            for key, n, where in uses:
                hit = sorted(b for b in by.get(h, ()) if n is None or len(b) == n)
                wide = sorted(b for b in anywhere.get(h, ()) if n is None or len(b) == n)
                if len(hit) > 1:
                    found.append((module, key, where, "%d texts: %s" % (len(hit), _texts(hit))))
                elif int(h, 16) in twins:
                    found.append((module, key, where, "a twin hash (UADD/HashTwins.lua): key %s by U.HashAlt"
                                  % (_texts(raw.get(h, ())) or "its text")))
                elif hit and len(wide) > 1:
                    found.append((module, key, where, SPLIT + "%d texts: %s (ours) and %s" % (
                        len(wide), _texts(hit), _texts(set(wide) - set(hit)))))
    return found, skips


def is_split(clash):
    """A pair split over two addons: a note, not a failure (2026-12-13: 8 today, code literals like "D57" or a
    foreign-locale line, none a whole line of a shared tooltip). A real one: its hash into HashTwins.lua."""
    return clash[3].startswith(SPLIT)


def stamp(repo=REPO, pin=None, modules=None):
    """The cache key: a hash of the tools and HashTwins.lua, every module's Lua and the pinned addons' file stats."""
    pin = Path(pin or addons_path.addons_dir())
    h = hashlib.sha1(str(pin).encode())
    for name in SOURCES:
        h.update((TOOLS / name).read_bytes())
    h.update((repo / "UADD" / "HashTwins.lua").read_bytes() if (repo / "UADD" / "HashTwins.lua").is_file() else b"")
    for module in sorted(modules or MODULES):
        for p in sorted((repo / module).rglob("*.lua")):
            h.update(p.relative_to(repo).as_posix().encode() + b"\0" + p.read_bytes())
    if pin.is_dir():
        for dirpath, dirs, files in os.walk(pin):
            dirs.sort()
            for f in sorted(files):
                if f.endswith((".lua", ".xml")):
                    st = os.stat(os.path.join(dirpath, f))
                    h.update(("%s/%s %d %d\0" % (dirpath, f, st.st_size, st.st_mtime_ns)).encode())
    return h.hexdigest()


def cached(repo=REPO, pin=None, modules=None, cache=CACHE):
    """clashes() with the default keys, from the cache while nothing it reads has changed: (found, skips, hit)."""
    key = stamp(repo, pin, modules)
    if cache:
        try:
            with open(cache, encoding="utf-8") as f:
                old = json.load(f)
            if old.get("key") == key:
                return [tuple(c) for c in old["found"]], old["skips"], True
        except (OSError, ValueError, KeyError):
            pass
    found, skips = clashes(repo, pin, modules=modules)
    if cache:
        try:
            os.makedirs(os.path.dirname(cache), exist_ok=True)
            with open(cache, "w", encoding="utf-8") as f:
                json.dump({"key": key, "found": found, "skips": skips}, f)
        except OSError:
            pass   # a cache that cannot be written only costs time
    return found, skips, False


def main():
    found, skips, _ = cached()
    for s in skips:
        print("skip", s)
    bad = [c for c in found if not is_split(c)]
    for c in found:
        print("%s %s %s (%s): %s" % (("note" if is_split(c) else "TWIN",) + c))
    print("%d data keys behind two texts or keyed by a raw twin hash; %d split over two addons (notes)"
          % (len(bad), len(found) - len(bad)))
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())
