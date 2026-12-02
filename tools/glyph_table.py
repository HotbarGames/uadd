"""The client's glyph table: which characters each font file UADD draws with has, and how wide each is.

UADD/Glyphs.lua measures it in the real game once per UADD version and client build and saves it in
UADD_DB.health.glyphs (the owner only logs in; the game writes the file at logout). This tool copies the newest
complete record into a tracked table, tools/data/client_glyphs.json ($UADD_GLYPHS_JSON: another file), which
tools/font_chars.py (the characters we may ship) and the harness's text widths (wow_widgets.lua through
boxes.py `glyph_widths`) use. With no record yet it prints a note and changes nothing: the hand list in
font_chars.py stays the rule.

python3 tools/glyph_table.py [UADD.lua ...]      import the newest record (default: the owner's SavedVariables)
python3 tools/glyph_table.py --chars             print UADD/GlyphChars.lua as it should be
python3 tools/glyph_table.py --write-chars       write UADD/GlyphChars.lua (the extra characters the probe measures)

Standard library only. The table's font keys are lower case with backslashes ("fonts\\frizqt___cyr.ttf").
"""
import json
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.dirname(HERE)
sys.path.insert(0, HERE)

DEFAULT = os.path.join(HERE, "data", "client_glyphs.json")
CHARS_LUA = os.path.join(REPO, "UADD", "GlyphChars.lua")
# UADD/Font.lua CANDIDATES, in order (tools/test_client_glyphs.py keeps the two the same); FRIZ: BoxGuard.lua's.
CANDIDATES = ("Fonts\\FRIZQT___CYR.TTF", "Fonts\\ARIALN.TTF")
FRIZ = "Fonts\\FRIZQT__.TTF"
# What Glyphs.lua measures besides GlyphChars.lua: (first, last), both in. Kept the same as Points() there.
MEASURED = ((0x20, 0x7E), (0xA0, 0xFF), (0x400, 0x45F), (0x490, 0x491), (0x2010, 0x205E), (0x2190, 0x2193),
            (0xD7, 0xD7), (0xF7, 0xF7), (0x2116, 0x2116), (0x2039, 0x2039), (0x203A, 0x203A), (0x2022, 0x2022), (0xB7, 0xB7))
BYTE_ESCAPE = re.compile(r"(?<!\\)((?:\\\\)*)\\\d{1,3}")   # the same as tools/test_font_chars.py
# Reading the saved record and its shape (PROTECTED: letters a "box" verdict never takes out): tools/glyph_record.py.
from glyph_record import (PROTECTED, failures, key, latest, normalize, protected, records)  # noqa: E402,F401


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
                _CACHE[p] = (stamp, json.load(f))
        except (OSError, ValueError):
            _CACHE[p] = (stamp, None)
    return _CACHE[p][1]


# ── What the table says ───────────────────────────────────────────────────────────────────────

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


def ranges(cps):
    """((first, last), ...) runs of the sorted code points."""
    out = []
    for cp in sorted(set(cps)):
        if out and cp == out[-1][1] + 1:
            out[-1][1] = cp
        else:
            out.append([cp, cp])
    return tuple((a, b) for a, b in out)


def harness_widths(table):
    """One line per opened file for the harness (wow_widgets.lua): "font|size|box|cp:w cp:w ...|boxcp boxcp".
    For widths every box verdict counts ("verify" too: box-wide is how such a letter measures in that file)."""
    if not table:
        return ""
    lines = []
    for name, f in sorted(table.get("fonts", {}).items()):
        if not f.get("ok"):
            continue
        w = " ".join("%s:%g" % (cp, v) for cp, v in f.get("widths", {}).items())
        lines.append("%s|%g|%s|%s|%s" % (name, table.get("size") or 20, "%g" % f["box"] if f.get("box") else "",
                                         w, " ".join(str(c) for c in sorted(box_set(table, name)
                                                                            | verify_set(table, name)))))
    return "\n".join(lines)


# ── The extra characters the probe measures (UADD/GlyphChars.lua) ─────────────────────────────

def _measured(cp):
    return any(a <= cp <= b for a, b in MEASURED)


def extra_chars():
    """Sorted non-ASCII code points of every string we ship (string literals of the .lua files each TOC loads,
    each TOC's Title and Notes) that MEASURED does not cover already."""
    import luatok   # noqa: E402
    from test_ukrainian_letters import shipped_lua, tocs   # noqa: E402
    shown = re.compile(r"##\s*(Title|Notes)(-\w+)?\s*:(.*)", re.IGNORECASE)
    texts = []
    for toc in tocs():
        with open(os.path.join(REPO, toc), encoding="utf-8-sig", errors="replace") as f:
            for line in f:
                m = shown.match(line.strip())
                if m:
                    texts.append(m.group(3))
    for p in shipped_lua():
        full = os.path.join(REPO, p)
        if not os.path.isfile(full) or p.endswith("UADD/GlyphChars.lua"):
            continue
        text = BYTE_ESCAPE.sub(r"\1", luatok.read(full))
        texts.extend(v for kind, v, _line in luatok.tokens(text) if kind == luatok.STR)
    cps = {ord(ch) for t in texts for ch in t if ord(ch) > 0x7E}
    # Glyphs.lua Points() measures any code point but controls and surrogates (4-byte UTF-8 too): the same bounds.
    return sorted(cp for cp in cps if not _measured(cp) and cp != 0xFFFD and not 0xD800 <= cp <= 0xDFFF
                  and not 0x7F <= cp <= 0x9F and cp <= 0x10FFFF)


def chars_lua(cps=None):
    cps = extra_chars() if cps is None else cps
    rows = [", ".join(str(c) for c in cps[i:i + 16]) for i in range(0, len(cps), 16)]
    body = "".join("    %s,\n" % r for r in rows)
    return ("-- Made by tools/glyph_table.py --write-chars; do not edit. The code points of our shipped strings that\n"
            "-- UADD/Glyphs.lua does not measure already: it measures these too, so the glyph table covers every\n"
            "-- character we draw. tools/test_client_glyphs.py fails when this list is out of date.\n"
            "UADD.GLYPH_CHARS = {\n" + body + "}\n")


# ── Import ────────────────────────────────────────────────────────────────────────────────────

def hand_boxes(table):
    """Characters the hand list (font_chars.HAND_RANGES) allows that the client draws as boxes in UADD's file."""
    from font_chars import HAND_RANGES   # noqa: E402
    cyr = cyr_font(table)
    if not cyr:
        return []
    boxes = box_set(table, cyr)
    return sorted(cp for a, b in HAND_RANGES for cp in range(a, b + 1) if cp in boxes)


def main(argv):
    if "--chars" in argv:
        sys.stdout.write(chars_lua())
        return 0
    if "--write-chars" in argv:
        with open(CHARS_LUA, "w", encoding="utf-8", newline="\n") as f:
            f.write(chars_lua())
        print("wrote UADD/GlyphChars.lua")
        return 0
    for line in failures(argv):
        print("a measuring try failed in the game: " + line)
    rec = latest(argv)
    if rec is None:
        print("no glyph table recorded yet (log in once with this UADD version, wait about a minute out of "
              "combat, then log out); the hand list in tools/font_chars.py stays the rule")
        return 0
    table = normalize(rec)
    text = json.dumps(table, ensure_ascii=True, indent=1, sort_keys=True) + "\n"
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
            if f["verify"]:
                print("  %s: verify in game (measured box-wide, kept in the rule): %s" % (
                    name, ", ".join("U+%04X %s" % (cp, chr(cp)) for cp in f["verify"])))
        else:
            print("  %s: the client has no such file" % name)
    bad = hand_boxes(table)
    if bad:
        print("the hand list allows what the client draws as a box: "
              + ", ".join("U+%04X" % cp for cp in bad) + " (fix HAND_RANGES in tools/font_chars.py)")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
