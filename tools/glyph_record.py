"""The evidence for the glyph table: the record UADD/Glyphs.lua saves (UADD_DB.health.glyphs, and glyphsNext: a try
not finished yet) turned into the tracked table's shape, and the font files' own cmaps (loose copies) checked
against it. tools/glyph_table.py (the importer and the table's users) imports these; see its docstring.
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


def _widths(text):
    out = {}
    for item in str(text or "").split():
        cp, _, w = item.partition(":")
        if cp.isdigit() and _num(w) is not None:
            out[str(int(cp))] = _num(w)
    return dict(sorted(out.items(), key=lambda kv: int(kv[0])))


# The run test (Glyphs.lua RUN): RUN copies of a character measured box-wide at both sizes, against RUN boxes. A
# letter whose own width only rounds to the box's adds up to another run width; the box adds up to the box run.
RUN_EPS = 0.05


def run_glyphs(f):
    """{cp} the run test proved to be letters: their run of copies is not as wide as the run of boxes."""
    runbox = _num(f.get("runbox"))
    if not runbox or runbox <= 0:
        return set()
    return {int(cp) for cp, w in _widths(f.get("run")).items() if w > 0 and abs(w - runbox) > RUN_EPS}


def normalize(rec):
    """The saved record as the tracked table: {"version", "build", "client", "points", "at", "size", "size2",
    "count", "fonts": {key: {"ok", "box", "box2", "widths": {"cp": width}, "boxes": [cp], "verify": [cp],
    "unsure": [cp], "tie": [cp], "run": {"cp": width}, "runbox", "runglyph": [cp]}}}. A "box" verdict on a
    PROTECTED letter goes to "verify", never "boxes"; one the run test proved a letter goes to "runglyph"."""
    fonts = {}
    for name, f in sorted((rec.get("fonts") or {}).items()):
        if not isinstance(f, dict):
            continue
        out = {"ok": f.get("ok") is True}
        if out["ok"]:
            letters = run_glyphs(f)
            measured_boxes, unsure = set(_cps(f.get("boxes"))), set(_cps(f.get("unsure")))
            if _num(f.get("runbox")):
                # The run test decided each box-wide character it measured, also under a tie (Glyphs.lua moved
                # those boxes to "unsure"): a letter by its run, else a box.
                wide = set(_cps(f.get("wide"))) or measured_boxes | set(_cps(f.get("tie")))
                decided = {cp for cp in wide if str(cp) in _widths(f.get("run"))}
                measured_boxes, unsure = (measured_boxes | decided) - letters, unsure - decided
            out.update(box=_num(f.get("box")), box2=_num(f.get("box2")), widths=_widths(f.get("w")),
                       boxes=sorted(cp for cp in measured_boxes if not protected(cp) and cp not in letters),
                       verify=sorted(cp for cp in measured_boxes if protected(cp) and cp not in letters),
                       unsure=sorted(unsure), tie=_cps(f.get("tie")))
            if f.get("run") or f.get("runbox"):
                out.update(run=_widths(f.get("run")), runbox=_num(f.get("runbox")),
                           runglyph=sorted(letters))
        fonts[key(name)] = out
    return {"version": rec.get("version"), "build": rec.get("build"), "client": rec.get("client"),
            "points": rec.get("points"), "at": rec.get("at"), "size": rec.get("size") or 20,
            "size2": rec.get("size2"), "count": rec.get("count"), "fonts": fonts}


# ── The files themselves: loose copies, read in pure Python (tools/scan_font.py) ────────────────
# The client reads its fonts from its archive (.slug files nothing here can read). Loose copies of the same files
# ship in other addons. Each copy's cmap is checked against what Glyphs.lua measured: a copy that agrees with every
# measured verdict ("agrees") decides each character, also the ones the measure cannot tell apart from the box (a
# letter as wide as the box: # Ç Ч ы in FRIZQT___CYR). ClassicUA's file is the very file the client loads.
# UADD/Font.lua CANDIDATES, in order (tools/test_client_glyphs.py keeps them the same); FRIZ: BoxGuard.lua's.
# OURS: UADD Sans, the file UADD ships (tools/build_font.py): Cyrillic and symbols in one file, last, so the client's
# own files stay first. Its copy is the repo's own file (SHIPPED): its cmap is the truth until the game's record has it.
OURS = "Interface\\AddOns\\UADD\\fonts\\UADDSans.ttf"
CANDIDATES = ("Fonts\\FRIZQT___CYR.TTF", "Fonts\\ARIALN.TTF", OURS)
FRIZ = "Fonts\\FRIZQT__.TTF"
CLASSICUA = "Interface\\AddOns\\ClassicUA\\assets\\FRIZQT_UA.ttf"
CLASSICUA_MORPHEUS = "Interface\\AddOns\\ClassicUA\\assets\\Morpheus_UA.ttf"
FILE_FONTS = CANDIDATES + (FRIZ, CLASSICUA)          # UADD/Glyphs.lua FILES, in order
COPY_FONTS = FILE_FONTS + (CLASSICUA_MORPHEUS,)      # the last: its own cmap is enough, not measured in the game
COPIES = {
    key(CANDIDATES[0]): "DialogueUI/Fonts/frizqt___cyr.ttf",
    key(CANDIDATES[1]): "DialogueUI/Fonts/ARIALN.ttf",
    key(OURS): "UADD/fonts/UADDSans.ttf",
    key(FRIZ): "DialogueUI/Fonts/frizqt__.ttf",
    key(CLASSICUA): "ClassicUA/assets/FRIZQT_UA.ttf",
    key(CLASSICUA_MORPHEUS): "ClassicUA/assets/Morpheus_UA.ttf",
}
SHIPPED = {key(OURS)}      # read from this repo, not from the addons folder
MIN_AGREE = 50     # measured verdicts a copy must match before it decides anything
TIE_PX = 1.0       # a measured box the copy draws is a tie only when the copy's own width is this close to the box


def ranges(cps):
    """((first, last), ...) runs of the sorted code points."""
    out = []
    for cp in sorted(set(cps)):
        if out and cp == out[-1][1] + 1:
            out[-1][1] = cp
        else:
            out.append([cp, cp])
    return tuple((a, b) for a, b in out)


def _copy_path(rel):
    """The copy's path through tools/addons_path.py (env, pin, else live; lesson 58), matched without case."""
    import addons_path   # noqa: E402
    d = addons_path.addons_dir()
    if not d:
        return None
    for part in rel.split("/"):
        names = {n.lower(): n for n in os.listdir(d)} if os.path.isdir(d) else {}
        if part.lower() not in names:
            return None
        d = os.path.join(d, names[part.lower()])
    return d if os.path.isfile(d) else None


def _repo_path(rel):
    p = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), *rel.split("/"))
    return p if os.path.isfile(p) else None


def shipped_widths(font, size=20):
    """({cp: width at size}, box width) of a SHIPPED file from its own hmtx (the box: .notdef), or None."""
    import scan_font   # noqa: E402
    p = _repo_path(COPIES[key(font)]) if key(font) in SHIPPED else None
    if not p:
        return None
    with open(p, "rb") as fh:
        data = fh.read()
    units = scan_font.units(data) or 1000
    ids = scan_font.glyph_ids(data, sorted(scan_font.drawn_points(data) or ())) or {}
    px = {cp: round(scan_font.advance(data, gid) * size / units, 2) for cp, gid in sorted(ids.items())}
    return px, round(scan_font.advance(data, 0) * size / units, 2)


def file_facts(font, measured=None, size=20, data=None):
    """{"copy", "md5", "units", "draws": [[first, last]], and with a measured entry "agrees", "conflict", "settled"}
    for `font`'s loose copy, or None when there is none. conflict: what the copy lacks but the client drew as a
    letter, or a measured box the copy draws far wider or narrower than the box; settled: {cp: copy width at size}
    for measured boxes the copy draws about box-wide (ties)."""
    import hashlib
    import scan_font   # noqa: E402
    rel = COPIES.get(key(font))
    if data is None:
        p = _repo_path(rel) if key(font) in SHIPPED else _copy_path(rel) if rel else None
        if not p:
            return None
        with open(p, "rb") as fh:
            data = fh.read()
    yes = scan_font.drawn_points(data)
    if yes is None:
        return None
    units = scan_font.units(data) or 1000
    out = {"copy": rel, "md5": hashlib.md5(data).hexdigest(), "units": units,
           "draws": [list(r) for r in ranges(yes)]}
    if isinstance(measured, dict) and measured.get("ok"):
        boxy = set(measured.get("boxes") or ()) | set(measured.get("verify") or ())
        bad = boxy | set(measured.get("unsure") or ())
        glyphs = {int(cp) for cp, w in (measured.get("widths") or {}).items() if w and w > 0 and int(cp) not in bad}
        conflict = {cp for cp in glyphs if cp not in yes}
        settled = {}
        ids = scan_font.glyph_ids(data, sorted(boxy & yes)) or {}
        for cp in sorted(boxy & yes):
            adv = scan_font.advance(data, ids.get(cp, 0))
            px = adv * size / units if adv is not None else None
            if px is not None and measured.get("box") and abs(px - measured["box"]) <= TIE_PX:
                settled[str(cp)] = round(px, 2)
            else:
                conflict.add(cp)
        out.update(agrees=not conflict and len(glyphs) + len(boxy) >= MIN_AGREE, conflict=sorted(conflict),
                   settled=settled)
    return out


def with_shipped(table):
    """The table with the facts of each file UADD ships (SHIPPED: UADD Sans) from the repo's own file, where the
    table has none yet: until the game's record measures it, its own cmap is the truth (it is the very file).
    tools/glyph_table.py load() applies it."""
    fonts = table.get("fonts") if isinstance(table, dict) else None
    if isinstance(fonts, dict):
        for k in SHIPPED:
            entry = fonts.get(k)
            if not (isinstance(entry, dict) and entry.get("file")):
                facts = file_facts(k, entry, table.get("size") or 20)
                if facts is not None:
                    fonts[k] = dict(entry or {}, file=facts)
    return table


def with_files(table):
    """The table with each known file's loose copy checked against its measure ("file"; see file_facts). A file
    the record does not hold (ClassicUA's) gets an entry with only "file"."""
    fonts = table.setdefault("fonts", {})
    for font in COPY_FONTS:
        k = key(font)
        facts = file_facts(font, fonts.get(k), table.get("size") or 20)
        if facts is None:
            continue
        if k in fonts:
            fonts[k]["file"] = facts
        else:
            fonts[k] = {"file": facts}
    return table
