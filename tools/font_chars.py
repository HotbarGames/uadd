"""The characters the game's fonts draw: one list for every check that needs it.

Allowed: tab, line break, ASCII, the Cyrillic letters U+0400-U+045F (Ѐ to џ) plus Ґ and ґ, and the punctuation
’ « » — … №. Anything else can show as a box in one of the game's fonts (U+00B7 "·" does in FRIZQT___CYR.TTF,
docs/LESSONS6.md lesson 51). Users: tools/test_font_chars.py (the strings we ship), tools/test_openmap_strings.py,
and the box check at run time (tools/harness/boxes.py `drawable`, boxes.lua: a text drawn in UADD's Cyrillic file).
"""
import re

# № is in the Cyrillic code page (UALL Forever item names use it).
PUNCTUATION = "’«»—…№"
# (first, last) code points, both in.
RANGES = ((0x09, 0x0A), (0x20, 0x7E), (0x400, 0x45F), (0x490, 0x491)) + tuple((ord(c), ord(c)) for c in PUNCTUATION)
ALLOWED = re.compile("[" + "".join(re.escape(chr(a)) + ("-" + re.escape(chr(b)) if b > a else "")
                                   for a, b in RANGES) + "]*")
