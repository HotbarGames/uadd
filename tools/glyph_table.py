"""The client's glyph table: which characters each font file UADD draws with has, and how wide each is.

UADD/Glyphs.lua measures it in the real game once per UADD version and client build and saves it in
UADD_DB.health.glyphs (the owner only logs in; the game writes the file at logout). This tool copies the newest
complete record into a tracked table, tools/data/client_glyphs.json ($UADD_GLYPHS_JSON: another file), and checks
loose copies of the same font files (DialogueUI's, ClassicUA's) against it: a copy that agrees decides every
character, the ties too ("file" in each entry; tools/glyph_record.py). Users: tools/font_chars.py (the characters
we may ship), the harness's text widths (wow_widgets.lua through boxes.py `glyph_widths`), and the per-font answer
below (has, missing, best_font; UADD/GlyphHave.lua in the game). With no record it prints a note and changes nothing.

python3 tools/glyph_table.py [UADD.lua ...]      import the newest record (default: the owner's SavedVariables)
python3 tools/glyph_table.py --chars             print UADD/GlyphChars.lua as it should be
python3 tools/glyph_table.py --write-chars       write UADD/GlyphChars.lua (the extra characters the probe measures)
python3 tools/glyph_table.py --lua               print UADD/GlyphHave.lua as it should be
python3 tools/glyph_table.py --write-lua         write UADD/GlyphHave.lua (per file: what it draws, for the game)
python3 tools/glyph_table.py --report            per file: what of our strings and ClassicUA's/UALLF's data it lacks

Standard library only. The table's font keys are lower case with backslashes ("fonts\\frizqt___cyr.ttf").
"""
import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.dirname(HERE)
sys.path.insert(0, HERE)

DEFAULT = os.path.join(HERE, "data", "client_glyphs.json")
CHARS_LUA = os.path.join(REPO, "UADD", "GlyphChars.lua")
GLYPH_LUA = os.path.join(REPO, "UADD", "GlyphHave.lua")
# What Glyphs.lua measures besides GlyphChars.lua: (first, last), both in. Kept the same as Points() there.
MEASURED = ((0x20, 0x7E), (0xA0, 0xFF), (0x400, 0x45F), (0x490, 0x491), (0x2010, 0x205E), (0x2190, 0x2193),
            (0xD7, 0xD7), (0xF7, 0xF7), (0x2116, 0x2116), (0x2039, 0x2039), (0x203A, 0x203A), (0x2022, 0x2022), (0xB7, 0xB7))
# The record, the files and their checks: tools/glyph_record.py (PROTECTED: letters a "box" verdict never takes out).
from glyph_record import (CANDIDATES, CLASSICUA, COPIES, COPY_FONTS, FILE_FONTS, FRIZ, OURS, PROTECTED,  # noqa: E402,F401
                          SHIPPED, failures, file_facts, key, latest, normalize, protected, ranges, records, shipped_widths,
                          with_files, with_shipped)


def path():
    return os.environ.get("UADD_GLYPHS_JSON") or DEFAULT


_CACHE = {}


def load():
    """The tracked table, or None when there is none (or it cannot be read)."""
    p = path()
    try:
        stamp = os.path.getmtime(p)
    except OSError:
        return None
    if _CACHE.get(p, (None,))[0] != stamp:
        try:
            with open(p, encoding="utf-8") as f:
                _CACHE[p] = (stamp, with_shipped(json.load(f)))
        except (OSError, ValueError):
            _CACHE[p] = (stamp, None)
    return _CACHE[p][1]


# ── What the measure says ─────────────────────────────────────────────────────────────────────

def font_entry(table, font):
    f = (table or {}).get("fonts", {}).get(key(font))
    return f if isinstance(f, dict) and f.get("ok") else None


def glyph_set(table, font):
    """{cp} the file surely draws: measured, wider than 0, not a box and not unsure. None: no such file."""
    f = font_entry(table, font)
    if f is None:
        return None
    bad = box_set(table, font) | set(f.get("unsure") or ())
    return {int(cp) for cp, w in f.get("widths", {}).items() if w and w > 0 and int(cp) not in bad}


def box_set(table, font):
    """{cp} proven boxes in `font`: never a PROTECTED letter, also in a table written by hand or by an older
    importer (such a verdict is verify_set's)."""
    f = font_entry(table, font)
    return {cp for cp in f.get("boxes") or () if not protected(cp)} if f else set()


def verify_set(table, font):
    """{cp} PROTECTED letters measured box-wide in `font`: to look at in the game, never taken out of the rule."""
    f = font_entry(table, font)
    if not f:
        return set()
    return set(f.get("verify") or ()) | {cp for cp in f.get("boxes") or () if protected(cp)}


def unsure_set(table, font):
    f = font_entry(table, font)
    return set(f.get("unsure") or ()) if f else set()


def cyr_font(table):
    """The file UADD draws Cyrillic with (Font.lua U.CyrFontPath: the first candidate the client has), or None."""
    for c in CANDIDATES:
        if font_entry(table, c):
            return key(c)
    return None


def harness_widths(table):
    """One line per opened file for the harness (wow_widgets.lua): "font|size|box|cp:w cp:w ...|boxcp boxcp".
    The box list: each measured character the file lacks; with no deciding file, every box verdict ("verify" too:
    box-wide is how such a letter measures in that file)."""
    if not table:
        return ""
    lines = []
    for name, f in sorted(table.get("fonts", {}).items()):
        if not f.get("ok") and name in SHIPPED:      # not measured yet: its own hmtx at the table's size
            got = shipped_widths(name, table.get("size") or 20)
            if got:
                lines.append("%s|%g|%g|%s|" % (name, table.get("size") or 20, got[1],
                                               " ".join("%d:%g" % kv for kv in got[0].items())))
            continue
        if not f.get("ok"):
            continue
        w = " ".join("%s:%g" % (cp, v) for cp, v in f.get("widths", {}).items())
        sets = _sets(table, name)
        if sets and sets[2]:
            lack = {int(cp) for cp in f.get("widths", {}) if int(cp) not in sets[0]}
        else:
            lack = box_set(table, name) | verify_set(table, name)
        lines.append("%s|%g|%s|%s|%s" % (name, table.get("size") or 20, "%g" % f["box"] if f.get("box") else "",
                                         w, " ".join(str(c) for c in sorted(lack))))
    return "\n".join(lines)


# ── The per-font answer (render_oracle.py, font_chars.py, the in-game per-character pick) ───────
_SETS = {}


def _sets(table, font):
    """(yes, no, full) for `font`: what it surely draws, what it surely lacks, and whether everything outside `yes`
    is lacking (a file that decides). None when the table knows nothing of that file."""
    if not table:
        return None
    k = key(font)
    hit = _SETS.get((id(table), k))
    if hit and hit[0] is table:
        return hit[1]
    entry = (table.get("fonts") or {}).get(k)
    res = None
    if isinstance(entry, dict):
        f = entry.get("file")
        if isinstance(f, dict) and f.get("draws") is not None and f.get("agrees") is not False:
            res = ({cp for a, b in f["draws"] for cp in range(a, b + 1)}, set(), True)
        elif entry.get("ok"):
            res = (glyph_set(table, k) - verify_set(table, k), box_set(table, k), False)
        elif entry.get("ok") is False:
            res = (set(), set(), True)                     # the client has no such file: it draws nothing
    if len(_SETS) > 64:
        _SETS.clear()
    _SETS[(id(table), k)] = (table, res)
    return res


def has(font, cp, table=None):
    """True: `font` draws `cp`; False: it shows a box (or nothing); None: not known (no record, no agreeing copy,
    an unsure or "verify" measure). `font` as the game names it, any case and slashes."""
    s = _sets(load() if table is None else table, font)
    if s is None:
        return None
    yes, no, full = s
    if cp in yes:
        return True
    if full or cp in no:
        return False
    return None


def missing(font, text, table=None):
    """Sorted code points of `text` (tab and line break aside) that `font` is not known to draw (has() not True)."""
    table = load() if table is None else table
    return sorted({ord(ch) for ch in text if ch not in "\t\n" and has(font, ord(ch), table) is not True})


def best_font(text, fonts=CANDIDATES, table=None):
    """The first of `fonts` (default: UADD/Font.lua CANDIDATES, in order) that draws every character of `text`, as
    the table's key, or None when none does."""
    table = load() if table is None else table
    for f in fonts:
        if not missing(f, text, table):
            return key(f)
    return None


def lack_set(table, font, cps):
    """{cp} of `cps` that `font` surely lacks (has() False)."""
    return {cp for cp in cps if has(font, cp, table) is False}


# UADD/GlyphHave.lua (have_lua) and UADD/GlyphChars.lua (chars_lua) are made in tools/font_chars.py.


# ── Import ────────────────────────────────────────────────────────────────────────────────────

def dump(table):
    """The table as JSON text: compact, a line break after a comma (outside strings) once a line passes 200
    characters (the repo's size limits)."""
    text = json.dumps(table, ensure_ascii=True, separators=(",", ":"), sort_keys=True)
    out, start, in_str, esc = [], 0, False, False
    for i, ch in enumerate(text):
        if in_str:
            esc, in_str = (False, in_str) if esc else (ch == "\\", ch != '"')
        elif ch == '"':
            in_str = True
        elif ch == "," and i - start >= 200:
            out.append(text[start:i + 1])
            start = i + 1
    out.append(text[start:])
    return "\n".join(out) + "\n"


def hand_boxes(table):
    """Characters the hand list (font_chars.HAND_RANGES) allows that the client draws as boxes in UADD's file."""
    from font_chars import HAND_RANGES   # noqa: E402
    cyr = cyr_font(table)
    if not cyr:
        return []
    return sorted(cp for a, b in HAND_RANGES for cp in range(a, b + 1)
                  if cp >= 0x20 and has(cyr, cp, table) is False)


def _write(p, text, what):
    with open(p, "w", encoding="utf-8", newline="\n") as f:
        f.write(text)
    print("wrote " + what)
    return 0


def main(argv):
    import font_chars   # noqa: E402  (it imports this module)
    if "--chars" in argv:
        sys.stdout.write(font_chars.chars_lua())
        return 0
    if "--write-chars" in argv:
        return _write(CHARS_LUA, font_chars.chars_lua(), "UADD/GlyphChars.lua")
    if "--lua" in argv:
        sys.stdout.write(font_chars.have_lua(load()))
        return 0
    if "--write-lua" in argv:
        return _write(GLYPH_LUA, font_chars.have_lua(load()), "UADD/GlyphHave.lua")
    if "--report" in argv:
        print(font_chars.report(load()))
        return 0
    for line in failures(argv):
        print("a measuring try failed in the game: " + line)
    rec = latest(argv)
    if rec is None:
        print("no glyph table recorded yet (log in once with this UADD version, wait about a minute out of "
              "combat, then log out); the hand list in tools/font_chars.py stays the rule")
        return 0
    table = with_files(normalize(rec))
    text = dump(table)
    p = path()
    old = None
    if os.path.isfile(p):
        with open(p, encoding="utf-8") as f:
            old = f.read()
    if old != text:
        os.makedirs(os.path.dirname(p), exist_ok=True)
        with open(p, "w", encoding="utf-8", newline="\n") as f:
            f.write(text)
    print("glyph table: UADD %s, build %s, %d files%s" % (table["version"], table["build"], len(table["fonts"]),
                                                         "" if old != text else " (no change)"))
    for name, f in table["fonts"].items():
        if f.get("ok"):
            print("  %s: %d measured, %d boxes, %d unsure%s" % (name, len(f["widths"]), len(f["boxes"]),
                                                                len(f["unsure"]), ", tie" if f["tie"] else ""))
            if f["verify"] and not (f.get("file") or {}).get("agrees"):    # an agreeing copy decided them
                print("  %s: verify in game (measured box-wide, kept in the rule): %s" % (
                    name, ", ".join("U+%04X %s" % (cp, chr(cp)) for cp in f["verify"])))
        elif not f.get("file"):
            print("  %s: the client has no such file" % name)
        ff = f.get("file")
        if ff:
            state = {True: "agrees", False: "DISAGREES (not used)"}.get(ff.get("agrees"), "not measured: used as is")
            print("  %s: file copy %s %s%s%s" % (
                name, ff["copy"], state, "; ties settled: " + ", ".join(
                    "U+%04X %s" % (int(cp), chr(int(cp))) for cp in ff["settled"]) if ff.get("settled") else "",
                "; conflicts: " + ", ".join("U+%04X" % cp for cp in ff["conflict"]) if ff.get("conflict") else ""))
    bad = hand_boxes(table)
    if bad:
        print("the hand list allows what the client draws as a box: "
              + ", ".join("U+%04X" % cp for cp in bad) + " (fix HAND_RANGES in tools/font_chars.py)")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
