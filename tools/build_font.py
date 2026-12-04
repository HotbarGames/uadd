"""Build UADD Sans (UADD/fonts/UADDSans.ttf): UADD's own fallback font with Cyrillic AND symbols in one file.

In WoW one text is drawn with one font file (no fallback per glyph), so a line like "Готово ✓" needs one file with
both. UADD/CharFix.lua (b) uses this file only for a text the client's own files (FRIZQT___CYR, ARIALN) cannot draw.

Base: the whole Noto Sans Regular (nothing cut). Added from Noto Sans Symbols 2, then Noto Sans Math for what
Symbols 2 lacks: only the BLOCKS below and the MATH characters, never a character the base has (the base wins),
never an emoji-style one (EMOJI). The added glyphs are copied as outlines only (no hinting instructions; see
HINTED), scaled to the base's units per em, symbols taller than a capital fitted to the capital's height (FIT).
Sources are pinned to one commit of notofonts.github.io and checked by sha256; they are cached in local/fonts-src/
(git-ignored). The output is byte-identical on each build; OUTPUT_SHA256 is its recorded hash
(tools/test_uadd_font.py checks the file against it and, with the sources cached, rebuilds it).

python3 tools/build_font.py            fetch (if needed), build, check, write UADD/fonts/UADDSans.ttf
python3 tools/build_font.py --check    build in memory and compare with the file (exit 1 when different)
python3 tools/build_font.py --stats    print each added glyph's box and advance (for a look)
"""
import hashlib
import io
import os
import sys
import urllib.request

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.dirname(HERE)
CACHE = os.path.join(REPO, "local", "fonts-src")
OUT = os.path.join(REPO, "UADD", "fonts", "UADDSans.ttf")
GAME_PATH = "Interface\\AddOns\\UADD\\fonts\\UADDSans.ttf"

COMMIT = "1849072fd17c2f59a818adde39331cddbbf77bec"      # notofonts/notofonts.github.io, 2026-12-04
RAW = "https://raw.githubusercontent.com/notofonts/notofonts.github.io/%s/fonts/" % COMMIT
# Hinted base, chosen from renders at 10, 12, 14 and 16 px, plain and outlined (FreeType through PIL, 2026-12-04):
# unhinted Noto Sans spaced letters unevenly there ("Гото во", "Ґанок"); hinted was even. The added glyphs come
# without instructions (Symbols 2 has none; Math's need its own fpgm/cvt, so mixing them in would break).
HINTED = True
BASES = {True: ("NotoSans/hinted/ttf/NotoSans-Regular.ttf",
                 "478c558ea716033cd60c03438f628dfa75694dcf6b5f6d505a2f05fd2b4f3823"),
         False: ("NotoSans/unhinted/ttf/NotoSans-Regular.ttf",
                 "f3961a9cde016d41a4879aecda1474d3a36d6bf54fa0e4643de029cc2248b0e8")}
SOURCES = {
    "base": BASES[HINTED],
    "sym2": ("NotoSansSymbols2/unhinted/ttf/NotoSansSymbols2-Regular.ttf",
             "c4a0a80f0041ce4be81e2478faad22776d23edb98ae3f0d19bd37044820ecf9d"),
    "math": ("NotoSansMath/unhinted/ttf/NotoSansMath-Regular.ttf",
             "b127e84699212b6b2ef50aff58e0ebebeec04ffe6db1b9eb9e209c8c3d97b4aa"),
    # The licence text (the same OFL 1.1 in all three source repos but for the copyright line).
    "ofl": ("https://raw.githubusercontent.com/notofonts/latin-greek-cyrillic/"
            "ffaec0a756877220dbf718ce08b8479a0be82479/OFL.txt",
            "cee9892f9f0cc8fe882c9e9537ee6a89621d86ee7ceaf70b02e2b2b1c25c061a"),
}
OFL_OUT = os.path.join(REPO, "UADD", "fonts", "OFL.txt")
OUTPUT_SHA256 = "f5fea2db641e520cd52cd24528143a59cd9b50a4ccbce506bbcee4da48684d75"

# (first, last): arrows, box drawing, block elements and geometric shapes, misc symbols, dingbats.
BLOCKS = ((0x2190, 0x21FF), (0x2500, 0x257F), (0x2580, 0x25FF), (0x2600, 0x26FF), (0x2700, 0x27BF))
# Math operators we name (only where the base lacks them): minus-or-plus, asterisk, bullet, root, proportional,
# infinity, and, or, cap, cup, integral, therefore, because, ratio, almost equal, not equal, identical, less/greater
# or equal, n-ary product and sum, partial, increment, nabla.
MATH = (0x2213, 0x2217, 0x2219, 0x221A, 0x221D, 0x221E, 0x2227, 0x2228, 0x2229, 0x222A, 0x222B, 0x2234,
        0x2235, 0x2236, 0x2248, 0x2260, 0x2261, 0x2264, 0x2265, 0x220F, 0x2211, 0x2202, 0x2206, 0x2207)
# Emoji_Presentation=Yes in those blocks (Unicode emoji-data.txt): a player's system shows them as colour emoji,
# so a plain outline would mislead; the text-style twins stay (✓ ✗ ★ ☠ ♥).
EMOJI = ((0x25FD, 0x25FE), (0x2614, 0x2615), (0x2648, 0x2653), (0x267F, 0x267F), (0x2693, 0x2693),
         (0x26A1, 0x26A1), (0x26AA, 0x26AB), (0x26BD, 0x26BE), (0x26C4, 0x26C5), (0x26CE, 0x26CE),
         (0x26D4, 0x26D4), (0x26EA, 0x26EA), (0x26F2, 0x26F3), (0x26F5, 0x26F5), (0x26FA, 0x26FA),
         (0x26FD, 0x26FD), (0x2705, 0x2705), (0x270A, 0x270B), (0x2728, 0x2728), (0x274C, 0x274C),
         (0x274E, 0x274E), (0x2753, 0x2755), (0x2757, 0x2757), (0x2795, 0x2797), (0x27B0, 0x27B0),
         (0x27BF, 0x27BF))
# Box drawing and block elements join cell to cell, so they keep their full height; any other added glyph taller
# than FIT x the base's capital height is scaled down about its middle to that height.
FULL_HEIGHT = ((0x2500, 0x259F),)
FIT = 1.05
WIDE = 1.2           # and any wider than this many em is scaled down to it (long arrows)
FAMILY = "UADD Sans"
VERSION = "1.000"
NOTE = ("UADD Sans: Noto Sans with symbols from Noto Sans Symbols 2 and Noto Sans Math, for UADD (Ukrainian for "
        "WoW addons). Based on Noto Sans and Noto Sans Symbols 2 (OFL 1.1).")
OFL = ("This Font Software is licensed under the SIL Open Font License, Version 1.1. This license is available "
       "with a FAQ at: https://openfontlicense.org")


def _in(cp, ranges):
    return any(a <= cp <= b for a, b in ranges)


def wanted():
    """The code points to add (before the base wins), in order."""
    cps = [cp for a, b in BLOCKS for cp in range(a, b + 1)] + list(MATH)
    return [cp for cp in cps if not _in(cp, EMOJI)]


def _url(name):
    rel, sha = SOURCES[name]
    url = rel if rel.startswith("https://") else RAW + rel
    return url, sha, os.path.join(CACHE, sha[:12] + "-" + os.path.basename(rel))


def cached(name):
    """The source's bytes when the cache holds the pinned file, else None (no network)."""
    _u, sha, p = _url(name)
    if not os.path.isfile(p):
        return None
    with open(p, "rb") as f:
        data = f.read()
    return data if hashlib.sha256(data).hexdigest() == sha else None


def fetch(name):
    """The source's bytes, from the cache or the pinned URL; refuses a wrong sha256."""
    data = cached(name)
    if data is None:
        url, sha, p = _url(name)
        with urllib.request.urlopen(url, timeout=60) as r:
            data = r.read()
        got = hashlib.sha256(data).hexdigest()
        if got != sha:
            raise SystemExit("%s: sha256 %s, want %s (%s)" % (name, got, sha, url))
        os.makedirs(CACHE, exist_ok=True)
        with open(p, "wb") as f:
            f.write(data)
    return data


def licence(ofl):
    """UADD/fonts/OFL.txt: the copyright lines of all three sources, then the OFL text of Noto Sans."""
    body = ofl.decode("utf-8").replace("\r\n", "\n").split("\n", 1)[1]
    return ("".join("Copyright 2022 The Noto Project Authors (https://github.com/notofonts/%s)\n" % r
                    for r in ("latin-greek-cyrillic", "symbols", "math"))
            + "\nUADD Sans (UADDSans.ttf) is a Modified Version of Noto Sans, Noto Sans Symbols 2 and Noto Sans Math,\n"
            "made by tools/build_font.py in the UADD repo. It is shared under the same licence:\n" + body)


def _glyph(src, gname, scale, base_cap, base_em, full):
    """(TTGlyph with no instructions, advance) of src's glyph, decomposed, scaled to the base's em; fitted to the
    capital band unless `full`."""
    from fontTools.pens.recordingPen import DecomposingRecordingPen
    from fontTools.pens.transformPen import TransformPen
    from fontTools.pens.ttGlyphPen import TTGlyphPen
    from fontTools.pens.boundsPen import BoundsPen
    gs = src.getGlyphSet()
    rec = DecomposingRecordingPen(gs)
    gs[gname].draw(rec)
    bp = BoundsPen(gs)
    rec.replay(bp)
    adv = src["hmtx"][gname][0]
    k, dy = scale, 0.0
    if bp.bounds and not full:
        y0, y1 = bp.bounds[1], bp.bounds[3]
        if (y1 - y0) * scale > FIT * base_cap:
            k = base_cap / (y1 - y0)                    # to the capital's height, its middle kept, advance too
        k = min(k, WIDE * base_em / adv)                # and no wider than WIDE em (long arrows)
        dy = (scale - k) * (y0 + y1) / 2
    pen = TTGlyphPen(None)
    rec.replay(TransformPen(pen, (k, 0, 0, k, 0, dy)))
    return pen.glyph(), int(round(adv * k))


def build(sources):
    """The merged font's bytes and a list of (cp, glyph name, source, advance, bounds) of what was added."""
    from fontTools.ttLib import TTFont
    base = TTFont(io.BytesIO(sources["base"]), recalcTimestamp=False, lazy=False)
    em = base["head"].unitsPerEm
    cap = base["OS/2"].sCapHeight
    have = set(base.getBestCmap())
    srcs = [(n, TTFont(io.BytesIO(sources[n]), lazy=False)) for n in ("sym2", "math")]
    glyf, hmtx, order = base["glyf"], base["hmtx"], list(base.getGlyphOrder())
    names, made, added = set(order), {}, []
    for cp in wanted():
        if cp in have:
            continue
        for sname, src in srcs:
            g = src.getBestCmap().get(cp)
            if g is None or src["hmtx"][g][0] == 0:
                continue
            if (sname, g) not in made:
                new = "uni%04X" % cp
                while new in names:
                    new += ".uadd"
                scale = em / src["head"].unitsPerEm
                glyph, adv = _glyph(src, g, scale, cap, em, _in(cp, FULL_HEIGHT))
                glyph.recalcBounds(glyf)
                names.add(new)
                order.append(new)
                glyf.glyphs[new] = glyph
                hmtx.metrics[new] = (adv, getattr(glyph, "xMin", 0))
                made[(sname, g)] = new
            new = made[(sname, g)]
            for st in base["cmap"].tables:
                if st.isUnicode() and st.format in (4, 12):
                    st.cmap[cp] = new
            gl = glyf.glyphs[new]
            added.append((cp, new, sname, hmtx.metrics[new][0],
                          (gl.xMin, gl.yMin, gl.xMax, gl.yMax) if hasattr(gl, "xMin") else None))
            break
    base.setGlyphOrder(order)
    glyf.glyphOrder = order
    for t in ("hdmx", "LTSH", "VDMX", "DSIG"):
        if t in base:
            del base[t]
    _names(base, [s for _n, s in srcs])
    base["OS/2"].achVendID = "UADD"
    base["head"].fontRevision = float(VERSION)
    base["head"].modified = base["head"].created
    out = io.BytesIO()
    base.save(out)
    return out.getvalue(), added


def _names(font, others):
    name = font["name"]
    rights = []
    for f in [font] + others:
        r = f["name"].getDebugName(0)
        if r and r not in rights:
            rights.append(r)
    name.names = [n for n in name.names if n.nameID in (7, 8, 9, 11, 12)]
    ps = FAMILY.replace(" ", "") + "-Regular"
    for nid, text in ((0, "; ".join(rights)), (1, FAMILY), (2, "Regular"), (3, "%s;%s;UADD" % (VERSION, ps)),
                      (4, FAMILY + " Regular"), (5, "Version " + VERSION), (6, ps), (10, NOTE), (13, OFL),
                      (14, "https://openfontlicense.org")):
        name.setName(text, nid, 3, 1, 0x409)


def check(data, added):
    """Problems of the built font (empty: fine): reopens, cmap format 4 holds every added BMP character, glyph
    names unique, advances sane, no added symbol taller than a capital by more than FIT (box drawing aside)."""
    from fontTools.ttLib import TTFont
    bad = []
    f = TTFont(io.BytesIO(data))
    order = f.getGlyphOrder()
    if len(set(order)) != len(order):
        bad.append("glyph names clash")
    fmt4 = [st for st in f["cmap"].tables if st.format == 4 and st.isUnicode()]
    if not fmt4:
        bad.append("no cmap format 4")
    em, cap = f["head"].unitsPerEm, f["OS/2"].sCapHeight
    for cp, g, _s, adv, box in added:
        if fmt4 and fmt4[0].cmap.get(cp) != g:
            bad.append("U+%04X not in cmap format 4" % cp)
        if not 0.15 * em <= adv <= 1.25 * em:
            bad.append("U+%04X advance %d" % (cp, adv))
        if box and not _in(cp, FULL_HEIGHT) and box[3] - box[1] > FIT * cap + 1:
            bad.append("U+%04X height %d over %d" % (cp, box[3] - box[1], FIT * cap))
    for n in (1, 4, 6):
        if "Noto" in str(f["name"].getDebugName(n)):
            bad.append("name %d still Noto" % n)
    return bad


def main(argv):
    srcs = {n: fetch(n) for n in SOURCES}
    data, added = build(srcs)
    bad = check(data, added)
    if "--stats" in argv:
        for cp, g, s, adv, box in added:
            print("U+%04X %s %s %s adv %d box %s" % (cp, chr(cp), g, s, adv, box))
    if bad:
        print("\n".join(bad))
        return 1
    sha = hashlib.sha256(data).hexdigest()
    print("UADD Sans: %d bytes, %d characters added (%d glyphs), sha256 %s%s" % (
        len(data), len(added), len({a[1] for a in added}), sha,
        "" if sha == OUTPUT_SHA256 else " (NOT the recorded OUTPUT_SHA256: update it)"))
    text = licence(srcs["ofl"]).encode("utf-8")
    if "--check" in argv:
        same = []
        for p, want in ((OUT, data), (OFL_OUT, text)):
            with open(p, "rb") as f:
                same.append(f.read() == want)
        print("the font is %s, OFL.txt is %s" % tuple("the same" if s else "DIFFERENT" for s in same))
        return 0 if all(same) and sha == OUTPUT_SHA256 else 1
    if "--stats" not in argv:
        os.makedirs(os.path.dirname(OUT), exist_ok=True)
        for p, b in ((OUT, data), (OFL_OUT, text)):
            with open(p, "wb") as f:
                f.write(b)
        print("wrote UADD/fonts/UADDSans.ttf and UADD/fonts/OFL.txt")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
