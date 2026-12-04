"""Font facts read from a .ttf/.otf file with the standard library: which characters it has (its cmap), how wide
each is (hmtx), and whether a mapped glyph is really drawn or only the file's empty box (.notdef). Also what is
known about the game's own font files. Users: tools/scan_addon.py (cyr_status), tools/glyph_table.py (draws: the
ground truth of the client's glyph table, from loose copies of the game's files).

cyr_status(bytes) is "uk" (А-я and і ї є ґ), "ru-only" (А-я, no Ukrainian letters), "none" or "unreadable".
draws(bytes, want) is {cp: "glyph" | "blank" | "box"} for the code points the file maps, or None when unreadable.
"""
import re
import struct

RU = range(0x410, 0x450)
UK = (0x456, 0x457, 0x454, 0x491)
# The game's own files. The English client's default font (FRIZQT__) has no Cyrillic; UADD's candidates
# (UADD/Font.lua) are FRIZQT___CYR and ARIALN. Other files live in the game archive: unknown here.
GAME_CYR = {"FRIZQT___CYR.TTF", "ARIALN.TTF", "MORPHEUS_CYR.TTF", "SKURRI_CYR.TTF"}
GAME_LATIN = {"FRIZQT__.TTF", "MORPHEUS.TTF", "SKURRI.TTF"}
# Characters a font draws as nothing on purpose (spaces, format marks): "blank" is right for them, not a fault.
SPACES = {0x09, 0x0A, 0x20, 0xA0, 0xAD, 0x2028, 0x2029, 0x202F, 0x205F} | set(range(0x2000, 0x200F + 1)) \
    | set(range(0x202A, 0x202E + 1)) | set(range(0x2060, 0x2064 + 1))


def _fmt4(d, o, want):
    seg = struct.unpack_from(">H", d, o + 6)[0] // 2
    ends, starts = o + 14, o + 16 + seg * 2
    deltas, ranges = starts + seg * 2, starts + seg * 4
    have = {}
    for k in range(seg):
        end, start = struct.unpack_from(">H", d, ends + k * 2)[0], struct.unpack_from(">H", d, starts + k * 2)[0]
        delta, roff = struct.unpack_from(">h", d, deltas + k * 2)[0], struct.unpack_from(">H", d, ranges + k * 2)[0]
        for c in (range(start, min(end, 0xFFFE) + 1) if want is None else want):
            if start <= c <= end and c not in have:
                if roff == 0:
                    g = (c + delta) & 0xFFFF
                else:
                    at = ranges + k * 2 + roff + (c - start) * 2
                    g = struct.unpack_from(">H", d, at)[0] if at + 2 <= len(d) else 0
                    g = (g + delta) & 0xFFFF if g else 0
                if g:
                    have[c] = g
    return have


def _fmt12(d, o, want):
    n = struct.unpack_from(">I", d, o + 12)[0]
    have = {}
    for k in range(n):
        start, end, gid = struct.unpack_from(">III", d, o + 16 + k * 12)
        for c in (range(start, min(end, 0x10FFFF) + 1) if want is None else want):
            if start <= c <= end and c not in have and gid + c - start:
                have[c] = gid + c - start
    return have


def _tables(data):
    base = struct.unpack_from(">I", data, 12)[0] if data[:4] == b"ttcf" else 0
    ntab = struct.unpack_from(">H", data, base + 4)[0]
    out = {}
    for k in range(ntab):
        tag, _, off, length = struct.unpack_from(">4sIII", data, base + 12 + k * 16)
        out[tag] = (off, length)
    return out


def glyph_ids(data, want=None):
    """{cp: glyph id} of the code points of want (None: all) the font maps to a glyph (Unicode subtables only), or
    None when the file cannot be read."""
    try:
        cmap = _tables(data).get(b"cmap")
        if cmap is None:
            return None
        cmap = cmap[0]
        have, nrec = {}, struct.unpack_from(">H", data, cmap + 2)[0]
        for k in range(nrec):
            plat, enc, off = struct.unpack_from(">HHI", data, cmap + 4 + k * 8)
            if (plat, enc) not in ((3, 1), (3, 10)) and plat != 0:
                continue
            fmt = struct.unpack_from(">H", data, cmap + off)[0]
            found = _fmt4(data, cmap + off, want) if fmt == 4 else _fmt12(data, cmap + off, want) if fmt == 12 \
                else {}
            for c, g in found.items():
                have.setdefault(c, g)
        return have
    except (struct.error, IndexError):
        return None


def chars(data, want):
    """The code points of want that the font maps to a glyph, or None when the file cannot be read."""
    ids = glyph_ids(data, want)
    return None if ids is None else set(ids)


def units(data):
    """The font's units per em (head), or None."""
    try:
        head = _tables(data)[b"head"][0]
        return struct.unpack_from(">H", data, head + 18)[0] or None
    except (KeyError, struct.error, IndexError):
        return None


def advance(data, gid):
    """The glyph's advance width in font units (hmtx), or None."""
    try:
        t = _tables(data)
        n = struct.unpack_from(">H", data, t[b"hhea"][0] + 34)[0]
        hmtx = t[b"hmtx"][0]
        return struct.unpack_from(">H", data, hmtx + 4 * min(gid, n - 1))[0]
    except (KeyError, struct.error, IndexError):
        return None


def outline(data, gid):
    """The glyph's outline bytes (glyf through loca; b"" for an empty glyph), or None (no glyf: CFF, unreadable)."""
    try:
        t = _tables(data)
        long_loca = struct.unpack_from(">h", data, t[b"head"][0] + 50)[0] == 1
        loca, glyf = t[b"loca"][0], t[b"glyf"][0]
        if long_loca:
            a, b = struct.unpack_from(">II", data, loca + 4 * gid)
        else:
            a, b = (2 * x for x in struct.unpack_from(">HH", data, loca + 2 * gid))
        return bytes(data[glyf + a:glyf + b]) if b > a else b""
    except (KeyError, struct.error, IndexError):
        return None


def draws(data, want=None):
    """{cp: verdict} for each code point of want (None: all) the file maps: "glyph" (an outline of its own), "blank" (an empty
    glyph: drawn as nothing; right for SPACES) or "box" (mapped to a glyph whose outline is the .notdef box's).
    A code point of want missing from the result is not in the file at all: the client draws the box. None when
    the file cannot be read."""
    ids = glyph_ids(data, want)
    if ids is None:
        return None
    notdef = outline(data, 0)
    out = {}
    for cp, gid in ids.items():
        shape = outline(data, gid)
        if shape is None:
            out[cp] = "glyph"                   # no glyf table (CFF): the cmap is all we know
        elif shape == b"":
            out[cp] = "blank"
        elif notdef and shape == notdef:
            out[cp] = "box"
        else:
            out[cp] = "glyph"
    return out


def drawn_points(data):
    """{cp} a font file draws: a glyph of its own, or a blank glyph for a space; never a control, never the box,
    never the private-use area (Glyphs.lua measures the box there; old symbol cmaps map a few glyphs into it).
    An empty glyph that is not a space draws the box in the client. None when the file cannot be read."""
    dr = draws(data)
    if dr is None:
        return None
    return {cp for cp, v in dr.items() if cp >= 0x20 and not 0x7F <= cp <= 0x9F and not 0xE000 <= cp <= 0xF8FF
            and (v == "glyph" or (v == "blank" and cp in SPACES))}


def cyr_status(data):
    want = list(RU) + list(UK)
    have = chars(data, want)
    if have is None:
        return "unreadable"
    if not any(c in have for c in RU):
        return "none"
    return "uk" if all(c in have for c in UK) else "ru-only"


def game_file(path):
    """For a font path outside the addon: 'game cyr', 'game latin-only' or 'game unknown'."""
    name = re.split(r"[\\/]", path)[-1].upper()
    if name in GAME_CYR:
        return "game cyr"
    if name in GAME_LATIN:
        return "game latin-only"
    return "game unknown"
