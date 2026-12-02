"""The characters the game's fonts draw: one list for every check that needs it.

The hand list below is the rule. The client's glyph table (tools/data/client_glyphs.json, made by
tools/glyph_table.py from what UADD/Glyphs.lua measured in the game) may only tighten it, never add to it: a
character the hand list allows that the client proved to be a box in UADD's Cyrillic file leaves the rule. A
"proven box" is never a Ukrainian letter or an ASCII letter or digit (glyph_table.PROTECTED: such a verdict is
"verify in game", printed by the importer, and the letter stays). Unsure or unmeasured characters stay as the hand
list says. SOURCE says whether the table tightened anything ("client") or not ("hand").

Hand list: tab, line break, ASCII, the Cyrillic letters U+0400-U+045F (Ѐ to џ) plus Ґ and ґ, and the punctuation
’ « » — … №. Anything else can show as a box in one of the game's fonts (U+00B7 "·" does in FRIZQT___CYR.TTF,
docs/LESSONS6.md lesson 51). tools/test_client_glyphs.py fails when the hand list allows a character the client
draws as a box. Users: tools/test_font_chars.py (the strings we ship), tools/test_openmap_strings.py,
and the box check at run time (tools/harness/boxes.py `drawable`, boxes.lua: a text drawn in UADD's Cyrillic file).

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
HAND_RANGES = ((0x09, 0x0A), (0x20, 0x7E), (0x400, 0x45F), (0x490, 0x491)) + tuple((ord(c), ord(c)) for c in PUNCTUATION)


def _pattern(ranges):
    return re.compile("[" + "".join(re.escape(chr(a)) + ("-" + re.escape(chr(b)) if b > a else "")
                                    for a, b in ranges) + "]*")


def _hand_points():
    return {cp for a, b in HAND_RANGES for cp in range(a, b + 1)}


def client_ranges(table, font=None):
    """The rule for `font` (default: UADD's Cyrillic file): the hand list minus the client's proven boxes there
    (glyph_table.box_set never holds a PROTECTED letter). None when the table has no such file."""
    font = font or glyph_table.cyr_font(table)
    if not font or glyph_table.font_entry(table, font) is None:
        return None
    return glyph_table.ranges(_hand_points() - glyph_table.box_set(table, font))


def allowed(font=None):
    """A pattern for the characters `font` draws (default: UADD's Cyrillic file): the hand list, tightened by the
    client's table when it has that file."""
    rng = client_ranges(glyph_table.load(), font)
    return _pattern(rng if rng else HAND_RANGES)


HAND_ALLOWED = _pattern(HAND_RANGES)


def _client():
    rng = client_ranges(glyph_table.load())
    return rng if rng and rng != glyph_table.ranges(_hand_points()) else None


def __getattr__(name):
    # Lazy: RANGES, ALLOWED, SOURCE read the table now (its mtime: a new table is seen without a restart).
    if name == "RANGES":
        return _client() or HAND_RANGES
    if name == "ALLOWED":
        return _pattern(_client() or HAND_RANGES)
    if name == "SOURCE":
        return "client" if _client() else "hand"
    raise AttributeError(name)
