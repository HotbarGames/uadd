"""Finding and reading the saved UADD.lua files for tools/missed.py (which re-exports these names).

find_files: the files to read, labelled "account N" (never the folder name). collect / collect_db: their
missed entries merged per module. Standard library only.
"""
import glob
import math
import os

from svread import parse

DEFAULT_WTF = ["/mnt/c/Program Files (x86)/World of Warcraft/_forever_/WTF",
               "C:/Program Files (x86)/World of Warcraft/_forever_/WTF"]


# ── Finding and reading the files ──────────────────────────────────────────────────────────────

def find_files(argv):
    """[(label, path)]: the UADD.lua files to read, labelled "account N" (never the folder name)."""
    if argv:
        return [("file %d" % (i + 1), p) for i, p in enumerate(argv)]
    roots = [os.environ["UADD_WTF_DIR"]] if os.environ.get("UADD_WTF_DIR") else DEFAULT_WTF
    for root in roots:
        files = sorted(glob.glob(os.path.join(root, "Account", "*", "SavedVariables", "UADD.lua")))
        if files:
            return [("account %d" % (i + 1), p) for i, p in enumerate(files)]
    return []


def collect(files, problems=None):
    """{module: {"v", "dropped", "namesDropped", "texts": {text: {"n", "d", "v"}}, "names": {same}}}, all
    files merged. A file that cannot be read is skipped; its label and the error's kind (never its path or
    message: the account folder is private) go to `problems`."""
    mods = {}
    for label, path in files:
        try:
            with open(path, "rb") as f:
                collect_db(parse(f.read()), mods)
        except Exception as e:      # noqa: BLE001 - any broken file: say so, read the others
            if problems is not None:
                problems.append("%s: cannot read (%s)" % (label, type(e).__name__))
    return mods


def _count(v):
    """A count from someone else's data: a finite whole number >= 0, else 0."""
    if isinstance(v, bool) or not isinstance(v, (int, float)) or not math.isfinite(v) or v < 0:
        return 0
    return int(v)


def _str(v):
    return v if isinstance(v, str) else None if v is None or isinstance(v, (dict, list)) else str(v)


def collect_db(saved, mods=None):
    """Adds the entries of one parsed file ({global: value}) to mods; returns mods."""
    mods = {} if mods is None else mods
    db = saved.get("UADD_DB") if isinstance(saved, dict) else None
    missed = db.get("missed") if isinstance(db, dict) else None
    all_mods = missed.get("mods") if isinstance(missed, dict) else None
    for key, m in (all_mods.items() if isinstance(all_mods, dict) else ()):
        if not isinstance(m, dict):
            continue
        mod = mods.setdefault(str(key), {"v": None, "dropped": 0, "namesDropped": 0, "texts": {}, "names": {}})
        mod.setdefault("game", {})
        mod.setdefault("gameDropped", 0)
        mod["v"] = _str(m.get("v")) or mod["v"]
        mod["dropped"] += _count(m.get("dropped"))
        mod["namesDropped"] += _count(m.get("namesDropped"))
        mod["gameDropped"] += _count(m.get("gameDropped"))
        for bucket in ("texts", "names", "game"):
            entries = m.get(bucket)
            for e in (entries.values() if isinstance(entries, dict) else ()):
                if not isinstance(e, dict) or not isinstance(e.get("t"), str):
                    continue
                had, n, d = mod[bucket].get(e["t"]), _count(e.get("n")), _str(e.get("d")) or "?"
                l, lv, p = _str(e.get("l")), _str(e.get("lv")), _str(e.get("p"))
                if had:
                    had["n"] += n
                    had["d"] = min(had["d"], d)
                    if l and l > (had["l"] or ""):       # last seen (lesson 107): the latest, with its version
                        had["l"], had["lv"] = l, lv
                    had["p"] = had["p"] or p
                else:
                    mod[bucket][e["t"]] = {"n": n, "d": d, "v": _str(e.get("v")), "l": l, "lv": lv, "p": p}
                    if bucket == "game":     # the name net's notes: kind, frame path, the whole line
                        mod[bucket][e["t"]].update({x: _str(e.get(x)) for x in ("k", "w")})
    return mods
