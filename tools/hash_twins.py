"""Two texts behind one data key (lesson 92, "Two texts, one hash key").

Our data keys another addon's English by its hash (UADD/Hash.lua, tools/hashtext.py). djb2 gives some short texts
one hash by construction ("h * 33 + byte": a 1 up in one byte and 33 down in the next), so two different texts of
one addon can read one Ukrainian. Such a hash is a twin: it goes into UADD/HashTwins.lua, and every text with it is
keyed by its 2nd hash instead. This check reads each module's data keys and the string literals of its pinned addon
(tools/addons_path.py), keys each literal as the game does (hashtext.djb2), and fails when one data key is hit by
two or more different texts, or is a raw twin hash (the game never asks it). A module whose addon is not in the pin
is a named skip (lesson 63).
Usage: python3 tools/hash_twins.py   (prints the clashes; exit 1 when there is one)"""
import collections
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
        for m in KEY.finditer(text):
            where = "%s:%d" % (p.relative_to(repo).as_posix(), text.count("\n", 0, m.start()) + 1)
            out[m.group(3)].append((m.group(1) + (m.group(2) + ":" if m.group(2) else "") + m.group(3),
                                    int(m.group(2)) if m.group(2) else None, where))
    return out


def clashes(repo=REPO, pin=None, key_of=hashtext.djb2, modules=None, twins=None):
    """(clashes, skips): clashes are (module, key, where, why) for each data key hit by 2+ texts of the module's
    addon (texts of the key's length when the key has one), or keyed by a raw twin hash, which the game never
    asks; skips name the modules with no addon."""
    twins = hashtext.TWINS if twins is None else twins
    pin = Path(pin or addons_path.addons_dir())
    tops = sorted(p for p in pin.iterdir() if p.is_dir()) if pin.is_dir() else []
    found, skips = [], []
    for module, spec in sorted((modules or MODULES).items()):
        starts = FOLDERS.get(spec[0], (spec[0],))
        folders = [p for p in tops if p.name.startswith(starts)]
        if not folders:
            skips.append("%s: no %s in %s" % (module, spec[0], pin))
            continue
        keys = data_keys(repo, module)
        by, raw = collections.defaultdict(set), collections.defaultdict(set)
        for b in literals(folders):
            h = key_of(b)
            if h in keys:
                by[h].add(b)
            if twins:
                r = hashtext.djb2_piece(b)
                if int(r, 16) in twins:
                    raw[r].add(b)
        for h, uses in sorted(keys.items()):
            for key, n, where in uses:
                hit = sorted(b for b in by.get(h, ()) if n is None or len(b) == n)
                if len(hit) > 1:
                    found.append((module, key, where, "%d texts: %s" % (len(hit), ", ".join(repr(b[:40]) for b in hit))))
                elif int(h, 16) in twins:
                    texts = ", ".join(repr(b[:40]) for b in sorted(raw.get(h, ())))
                    found.append((module, key, where, "a twin hash (UADD/HashTwins.lua): key %s by U.HashAlt"
                                  % (texts or "its text")))
    return found, skips


def main():
    found, skips = clashes()
    for s in skips:
        print("skip", s)
    for module, key, where, why in found:
        print("TWIN %s %s (%s): %s" % (module, key, where, why))
    print("%d data keys behind two texts or keyed by a raw twin hash" % len(found))
    return 1 if found else 0


if __name__ == "__main__":
    sys.exit(main())
