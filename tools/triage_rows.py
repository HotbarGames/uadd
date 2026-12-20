"""Rows of the player's saved UADD.lua for tools/triage.py (lesson 107): each English row a module noted, with a stable
id, its frame path, first seen day (d) and last seen time (l, UTC); the session load times; the files read once.
Narrowed: a module's STAY texts and game-bucket rows read on the game's shared tooltips (other addons' lines) are out.
Standard library only."""
import hashlib
import os
import re
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import missed  # noqa: E402
from svread import parse  # noqa: E402

SHARED = re.compile(r"^(GameTooltip|GameCooltip|ItemRefTooltip|ShoppingTooltip)")


def row_id(mod, kind, text):
    return hashlib.sha1(("%s\0%s\0%s" % (mod, kind, text)).encode("utf-8")).hexdigest()[:8]


def rows_of(mods, watches, stay):
    """[row dict]: mod, kind (text, name, game, watch-<kind>), text, path, d (first day), l (last seen UTC), n, id,
    older (an older addon version's)."""
    out = []
    for key, m in sorted(mods.items()):
        texts, names, older, _ = missed.sort_out(key, m, stay)
        for kind, group in (("text", texts), ("name", names), ("text", older)):
            for t, e in group:
                out.append({"mod": key, "kind": kind, "text": t, "path": e.get("p") or "", "d": e.get("d") or "?",
                            "l": e.get("l") or "", "n": e.get("n") or 0, "older": group is older})
        for t, e in m.get("game", {}).items():
            if SHARED.match(e.get("p") or ""):
                continue
            out.append({"mod": key, "kind": "game", "text": t, "path": e.get("p") or "", "d": e.get("d") or "?",
                        "l": e.get("l") or "", "n": e.get("n") or 0, "older": False})
    for e in watches:
        out.append({"mod": e["mod"], "kind": "watch-" + e["kind"], "text": e["text"], "path": e["path"],
                    "d": (e["l"] or e["at"] or "?")[:10], "l": e["l"], "n": e["n"], "older": False,
                    "ident": "%s|%s|%s" % (e["kind"], e["mod"], e["path"])})
    for r in out:
        r["id"] = row_id(r["mod"], r["kind"] if r["kind"] in ("game",) or r["kind"].startswith("watch")
                         else "text", r.get("ident") or r["text"])
    return out


def _s(v):
    return v if isinstance(v, str) else ""


def watch_rows(parsed):
    out = []
    for saved in parsed:
        db = saved.get("UADD_DB") if isinstance(saved, dict) else None
        h = db.get("health") if isinstance(db, dict) else None
        w = h.get("watch") if isinstance(h, dict) else None
        lst = w.get("list") if isinstance(w, dict) else None
        for e in (lst.values() if isinstance(lst, dict) else ()):
            if isinstance(e, dict) and _s(e.get("mod")) and _s(e.get("kind")):
                out.append({"mod": _s(e.get("mod")), "kind": _s(e.get("kind")), "path": _s(e.get("path")),
                            "text": _s(e.get("text")), "l": _s(e.get("l")), "at": _s(e.get("at")),
                            "n": e.get("n") if isinstance(e.get("n"), (int, float)) else 1})
    return out


def loads_of(parsed):
    """Sorted UTC load times of the sessions that noted something (UADD_DB.missed.loads)."""
    got = set()
    for saved in parsed:
        db = saved.get("UADD_DB") if isinstance(saved, dict) else None
        m = db.get("missed") if isinstance(db, dict) else None
        lo = m.get("loads") if isinstance(m, dict) else None
        got.update(x for x in (lo.values() if isinstance(lo, dict) else lo or ()) if isinstance(x, str))
    return sorted(x for x in got if re.match(r"^\d{4}-\d\d-\d\d \d\d:\d\d$", x))


def load(files):
    """(modules merged as tools/missed.py reads them, each file parsed, problems): each file read once."""
    mods, parsed, problems = {}, [], []
    for label, path in files:
        try:
            with open(path, "rb") as f:
                one = parse(f.read())
            missed.collect_db(one, mods)
            parsed.append(one)
        except Exception as e:      # noqa: BLE001 - any broken file: say so, read the others
            problems.append("%s: cannot read (%s)" % (label, type(e).__name__))
    return mods, parsed, problems
