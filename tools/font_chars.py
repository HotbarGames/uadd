"""The characters the game's fonts draw: one list for every check that needs it.

The client's glyph table (tools/data/client_glyphs.json, made by tools/glyph_table.py from what UADD/Glyphs.lua
measured in the game and the font files' own cmaps) is the rule: what UADD's Cyrillic file draws (Font.lua: the
first of glyph_table.CANDIDATES the client has), plus tab and line break. A file whose loose copy agrees with the
measure decides every character (glyph_table "full"): e.g. FRIZQT___CYR.TTF draws – “ ” „ ‘ • × and the no-break
space, and lacks · (docs/LESSONS6.md lesson 51). A file known only by its measure gives what it surely draws, plus
the hand list's characters it was not proven to lack. SOURCE: "client" when the table set the rule, else "hand".

The hand list is only the fallback when there is no table: tab, line break, ASCII, the Cyrillic letters Ё to џ
except Ѝ and ѝ (FRIZQT___CYR.TTF lacks Ѐ ѐ Ѝ ѝ), Ґ and ґ, and the punctuation ’ « » — … №. tools/test_client_glyphs.py
fails when the hand list allows a character the table proves UADD's file lacks. Users: tools/test_font_chars.py
(the strings we ship), tools/test_openmap_strings.py, and the box check at run time (tools/harness/boxes.py
`drawable`, boxes.lua: a text drawn in UADD's Cyrillic file).

RANGES, ALLOWED and SOURCE are worked out on first use, not at import, so a check's job cache sees the table
file as an input of the job that reads them (tools/jobinputs.py).
"""
import os
import re
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import glyph_table  # noqa: E402

# № is in the Cyrillic code page (UALL Forever item names use it).
PUNCTUATION = "’«»—…№"
# (first, last) code points, both in.
HAND_RANGES = ((0x09, 0x0A), (0x20, 0x7E), (0x401, 0x40C), (0x40E, 0x44F), (0x451, 0x45C), (0x45E, 0x45F),
               (0x490, 0x491)) + tuple((ord(c), ord(c)) for c in PUNCTUATION)
FORMAT = {0x09, 0x0A}      # tab and line break: layout, not glyphs; every rule keeps them


def _pattern(ranges):
    return re.compile("[" + "".join(re.escape(chr(a)) + ("-" + re.escape(chr(b)) if b > a else "")
                                    for a, b in ranges) + "]*")


def _hand_points():
    return {cp for a, b in HAND_RANGES for cp in range(a, b + 1)}


def client_ranges(table, font=None):
    """The rule for `font` (default: UADD's Cyrillic file) from the table (glyph_table._sets): with a deciding
    file, what it draws; else what it surely draws plus the hand list minus its proven boxes. Tab and line break
    always. None when the table knows nothing of that file."""
    font = font or glyph_table.cyr_font(table)
    sets = glyph_table._sets(table, font) if font else None
    if sets is None:
        return None
    yes, no, full = sets
    cps = set(yes) | FORMAT
    if not full:
        cps |= _hand_points() - no
    return glyph_table.ranges(cps)


def allowed(font=None):
    """A pattern for the characters `font` draws (default: UADD's Cyrillic file): the table's rule, else the hand
    list."""
    rng = client_ranges(glyph_table.load(), font)
    return _pattern(rng if rng else HAND_RANGES)


HAND_ALLOWED = _pattern(HAND_RANGES)


def _client():
    rng = client_ranges(glyph_table.load())
    return rng if rng and rng != glyph_table.ranges(_hand_points()) else None


# ── The characters we and the name sources draw: UADD/GlyphChars.lua (the extra points the probe measures), and
# per font file what of them it lacks (glyph_table.py --report) ─────────────────────────────────────
BYTE_ESCAPE = re.compile(r"(?<!\\)((?:\\\\)*)\\\d{1,3}")   # the same as tools/test_font_chars.py


def shipped_points():
    """{cp > 0x7E} of every string we ship: string literals of the .lua files each TOC loads (made tables aside:
    GlyphChars.lua, GlyphHave.lua), each TOC's Title and Notes."""
    import luatok   # noqa: E402
    from test_ukrainian_letters import shipped_lua, tocs   # noqa: E402
    shown = re.compile(r"##\s*(Title|Notes)(-\w+)?\s*:(.*)", re.IGNORECASE)
    texts = []
    for toc in tocs():
        with open(os.path.join(glyph_table.REPO, toc), encoding="utf-8-sig", errors="replace") as f:
            texts.extend(m.group(3) for m in (shown.match(line.strip()) for line in f) if m)
    for p in shipped_lua():
        full = os.path.join(glyph_table.REPO, p)
        if not os.path.isfile(full) or p.endswith(("UADD/GlyphChars.lua", "UADD/GlyphHave.lua")):
            continue
        text = BYTE_ESCAPE.sub(r"\1", luatok.read(full))
        texts.extend(v for kind, v, _line in luatok.tokens(text) if kind == luatok.STR)
    return {ord(ch) for t in texts for ch in t if ord(ch) > 0x7E}


def source_points(folder):
    """{cp > 0x7E} of the .lua files of one installed addon (ClassicUA, UALLF: the game names UADD draws), read
    through tools/addons_path.py; an empty set when it is not there."""
    import addons_path   # noqa: E402
    cps = set()
    for d, _dirs, files in os.walk(os.path.join(addons_path.addons_dir() or "", folder)):
        for n in files:
            if n.lower().endswith(".lua"):
                with open(os.path.join(d, n), encoding="utf-8", errors="replace") as f:
                    cps.update(ord(ch) for ch in f.read() if ord(ch) > 0x7E)
    cps.discard(0xFFFD)
    return cps


def extra_chars():
    """Sorted code points of our shipped strings that glyph_table.MEASURED does not cover: Glyphs.lua Points()
    measures any code point but controls and surrogates (4-byte UTF-8 too), so the same bounds."""
    return sorted(cp for cp in shipped_points() if not any(a <= cp <= b for a, b in glyph_table.MEASURED)
                  and cp != 0xFFFD and not 0xD800 <= cp <= 0xDFFF and not 0x7F <= cp <= 0x9F and cp <= 0x10FFFF)


def chars_lua(cps=None):
    cps = extra_chars() if cps is None else cps
    rows = [", ".join(str(c) for c in cps[i:i + 16]) for i in range(0, len(cps), 16)]
    body = "".join("    %s,\n" % r for r in rows)
    return ("-- Made by tools/glyph_table.py --write-chars; do not edit. The code points of our shipped strings that\n"
            "-- UADD/Glyphs.lua does not measure already: it measures these too, so the glyph table covers every\n"
            "-- character we draw. tools/test_client_glyphs.py fails when this list is out of date.\n"
            "UADD.GLYPH_CHARS = {\n" + body + "}\n")


def _pairs(rs, indent):
    flat = ["%d, %d," % r for r in rs]
    return "".join("\n" + indent + " ".join(flat[i:i + 12]) for i in range(0, len(flat), 12))


def have_lua(table):
    """UADD/GlyphHave.lua as it should be: per file, the ranges it draws, for the in-game per-character pick."""
    rows = []
    for font in glyph_table.FILE_FONTS:
        s = glyph_table._sets(table, font)
        if s is not None:
            rows.append('    ["%s"] = { full = %s, lack = {%s\n        },%s\n    },\n' % (
                glyph_table.key(font).replace("\\", "\\\\"), "true" if s[2] else "false",
                _pairs(glyph_table.ranges(s[1]), " " * 12), _pairs(glyph_table.ranges(s[0]), " " * 8)))
    return ("-- Made by tools/glyph_table.py --write-lua; do not edit. Per font file (lower case, backslashes): the\n"
            "-- code point ranges it draws (first, last, ...), from tools/data/client_glyphs.json (the client's measure\n"
            "-- and the files' own cmaps). full: anything outside the ranges is a box; else `lack` holds the proven\n"
            "-- boxes and the rest is not known. tools/test_client_glyphs.py fails when this file is out of date.\n"
            "UADD.GLYPH_HAVE = {\n" + "".join(rows) + "}\n\n"
            "local function In(t, cp)\n"
            "    local lo, hi = 1, math.floor(#t / 2)\n"
            "    while lo <= hi do\n"
            "        local mid = math.floor((lo + hi) / 2)\n"
            "        if cp < t[2 * mid - 1] then hi = mid - 1 elseif cp > t[2 * mid] then lo = mid + 1 else return true end\n"
            "    end\n"
            "    return false\n"
            "end\n\n"
            "-- true: the file draws cp; false: a box; nil: not known (or a bad argument).\n"
            "function UADD.GlyphHas(path, cp)\n"
            "    if type(path) ~= \"string\" or type(cp) ~= \"number\" then return nil end\n"
            "    local t = UADD.GLYPH_HAVE[(path:gsub(\"/\", \"\\\\\")):lower()]\n"
            "    if type(t) ~= \"table\" then return nil end\n"
            "    if In(t, cp) then return true end\n"
            "    if t.full or In(t.lack, cp) then return false end\n"
            "    return nil\n"
            "end\n")


def report(table):
    """Per font file: which characters of our strings and of ClassicUA's and UALLF's data it lacks (or is not
    known to draw)."""
    lines = []
    sets = {"ours": shipped_points(), "ClassicUA": source_points("ClassicUA"), "UALLF": source_points("UALLF")}
    for font in glyph_table.FILE_FONTS:
        if glyph_table._sets(table, font) is None:
            lines.append("%s: not known" % glyph_table.key(font))
            continue
        for name, cps in sets.items():
            no = sorted(cp for cp in cps if glyph_table.has(font, cp, table) is False)
            unk = sum(1 for cp in cps if glyph_table.has(font, cp, table) is None)
            lines.append("%s, %s (%d chars): lacks %d%s%s" % (
                glyph_table.key(font), name, len(cps), len(no),
                ": " + " ".join("U+%04X" % c for c in no[:40]) + (" ..." if len(no) > 40 else "") if no else "",
                "; not known %d" % unk if unk else ""))
    return "\n".join(lines)


def __getattr__(name):
    # Lazy: RANGES, ALLOWED, SOURCE read the table now (its mtime: a new table is seen without a restart).
    if name == "RANGES":
        return _client() or HAND_RANGES
    if name == "ALLOWED":
        return _pattern(_client() or HAND_RANGES)
    if name == "SOURCE":
        return "client" if _client() else "hand"
    raise AttributeError(name)
