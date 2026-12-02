"""Reading the glyph record UADD/Glyphs.lua saves (UADD_DB.health.glyphs, and glyphsNext: a try not finished yet)
and turning it into the tracked table's shape. tools/glyph_table.py (the importer and the table's users) imports
these; see its docstring for the whole picture.
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

# Letters no measured "box" may take out of the rule: the Ukrainian (Cyrillic) letters and the ASCII letters and
# digits of the hand list (tools/font_chars.py HAND_RANGES). Two sizes give little independence, so a real letter
# whose width is close to the box's can look like a box; such a verdict goes to "verify" (checked in the game by
# a person), never into "boxes" (docs/LESSONS6.md lesson 51).
PROTECTED = ((0x30, 0x39), (0x41, 0x5A), (0x61, 0x7A), (0x400, 0x45F), (0x490, 0x491))


def protected(cp):
    return any(a <= cp <= b for a, b in PROTECTED)


def key(font):
    return str(font).replace("/", "\\").lower()


def records(files, field="glyphs"):
    """[glyphs dict] from each readable UADD.lua in `files` ([(label, path)]); unreadable files are skipped.
    `field`: "glyphs" (the last complete record) or "glyphsNext" (a try that has not finished: its `err`)."""
    import missed   # noqa: E402  (find_files, parse: the same finder and reader as tools/missed.py)
    out = []
    for _label, p in files:
        try:
            with open(p, "rb") as f:
                saved = missed.parse(f.read())
        except (OSError, ValueError):
            continue
        db = saved.get("UADD_DB") if isinstance(saved, dict) else None
        health = db.get("health") if isinstance(db, dict) else None
        g = health.get(field) if isinstance(health, dict) else None
        if isinstance(g, dict):
            out.append(g)
    return out


def failures(argv=None):
    """["UADD <version>: try <n>: <err>"] of the tries that ended in an error."""
    import missed   # noqa: E402
    return ["UADD %s: try %s: %s" % (g.get("version"), g.get("tries"), g.get("err"))
            for g in records(missed.find_files(argv or []), "glyphsNext") if g.get("err")]


def latest(argv=None):
    """The newest complete record (done, largest `at`) in the owner's SavedVariables, or None."""
    import missed   # noqa: E402
    done = [g for g in records(missed.find_files(argv or [])) if g.get("done") is True]
    if not done:
        return None
    return max(done, key=lambda g: g.get("at") if isinstance(g.get("at"), (int, float)) else 0)


def _cps(text):
    return sorted({int(t) for t in str(text or "").split() if t.isdigit()})


def _num(v):
    try:
        return float(v)
    except (TypeError, ValueError):
        return None


def normalize(rec):
    """The saved record as the tracked table: {"version", "build", "client", "points", "at", "size", "size2",
    "count", "fonts": {key: {"ok", "box", "box2", "widths": {"cp": width}, "boxes": [cp], "verify": [cp],
    "unsure": [cp], "tie": [cp]}}}. A "box" verdict on a PROTECTED letter goes to "verify", never "boxes"."""
    fonts = {}
    for name, f in sorted((rec.get("fonts") or {}).items()):
        if not isinstance(f, dict):
            continue
        out = {"ok": f.get("ok") is True}
        if out["ok"]:
            widths = {}
            for item in str(f.get("w") or "").split():
                cp, _, w = item.partition(":")
                if cp.isdigit() and _num(w) is not None:
                    widths[str(int(cp))] = _num(w)
            measured_boxes = _cps(f.get("boxes"))
            out.update(box=_num(f.get("box")), box2=_num(f.get("box2")),
                       widths=dict(sorted(widths.items(), key=lambda kv: int(kv[0]))),
                       boxes=[cp for cp in measured_boxes if not protected(cp)],
                       verify=[cp for cp in measured_boxes if protected(cp)],
                       unsure=_cps(f.get("unsure")), tie=_cps(f.get("tie")))
        fonts[key(name)] = out
    return {"version": rec.get("version"), "build": rec.get("build"), "client": rec.get("client"),
            "points": rec.get("points"), "at": rec.get("at"), "size": rec.get("size") or 20,
            "size2": rec.get("size2"), "count": rec.get("count"), "fonts": fonts}
