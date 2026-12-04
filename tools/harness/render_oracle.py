"""The render oracle: which file the client draws each shown character in, and does that file have it.

boxes.lua sees a box mostly when UADD's own file is on a FontString and the text holds a letter it lacks. The client
picks the drawn file where Lua cannot see it: a font object is a FAMILY (one file per alphabet), and a line with
Cyrillic letters is drawn whole in the family's Cyrillic member (docs/LESSONS6.md lesson 54, LESSONS9.md lesson 70),
while GetFont names only the Latin file. render_oracle.lua models that at every HARNESS.step, over every shown text
(FontStrings and button labels, EditBox text, menu rows, tooltip lines added by AddLine/AddDoubleLine, MessageFrame
and chat lines), in two render setups:

  cua    ClassicUA's override_system_fonts on: the ~30 shared objects its scripts/fonts.lua names (read from the
         installed or pinned ClassicUA at run time, never copied) and every game object that inherits from one
         draw all alphabets in FRIZQT_UA.ttf / Morpheus_UA.ttf. The owner plays so.
  plain  UALL Forever only, or neither: UALL Forever ships no font, so both draw the same files (the game's families
         and members). The texts differ (UALL's names or English ones); the harness always loads UALLF, so its
         texts are in every run.

A hit names the setup, whose text it is (UADD, an addon folder, UALLF, harness), the step (the flow file:line that
stepped, and the frame number), the frame path, the character, the file, and a sample. Invalid UTF-8 is a hit too.

Modes (env UADD_ORACLE): "" off (not loaded: no cost); "list" collects hits and appends each new one to
tools/.cache/oracle_hits.tsv ($UADD_ORACLE_OUT; a test output, git-ignored); "fail" also sends each hit to
boxes.report, so run.py's "no boxes on screen" check fails on it (once the found cases are fixed, the lead may make
"fail" the default: DEFAULT below).

Blame: a hit whose text and whose drawn file another addon's own code set (not UADD's, not the harness's) is
"theirs": listed with that mark, never sent to boxes.report (its bug shows without UADD too; ForeverDungeonJournal
on an enUS client in Русский pins its family's Latin file by hand). Every other hit is "ours".

Which characters a file has: glyph_table.has(font, cp) when the client's table knows it (tools/data/
client_glyphs.json), else the lists here (FRIZQT___CYR: tools/font_chars.py's rule; addon files: their own cmap
through fontTools). A file none of these knows is not judged (counted in H.oracle.unjudged).

python3 tools/harness/render_oracle.py [hits.tsv]     sort and print the collected hits, one line per case
"""
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
TOOLS = os.path.dirname(HERE)
if TOOLS not in sys.path:
    sys.path.insert(0, TOOLS)

DEFAULT = ""
MODE = os.environ.get("UADD_ORACLE", DEFAULT).strip().lower()
OUT = os.environ.get("UADD_ORACLE_OUT") or os.path.join(TOOLS, ".cache", "oracle_hits.tsv")
COLS = ("setup", "owner", "step", "path", "font", "char", "sample", "why", "by", "blame")
PARTS = ("render_oracle.lua", "render_oracle_look.lua")       # the model, then tracking, blame and the look


def enabled():
    return MODE in ("list", "fail")


def lua_source():
    out = []
    for name in PARTS:
        with open(os.path.join(HERE, name), encoding="latin-1") as f:
            out.append(f.read())
    return "\n".join(out)


def _key(font):
    return str(font or "").lower().replace("/", "\\")


def _text(s):
    s = str(s)
    try:
        return s.encode("latin-1").decode("utf-8", "replace")   # Lua bytes came in as latin-1 (loader.py)
    except UnicodeEncodeError:
        return s


# ── What each file draws ────────────────────────────────────────────────────────────────────────

ASCII = ((0x20, 0x7E),)
LATIN1 = ((0xA0, 0xFF),)
CP1252 = tuple((c, c) for c in (0x152, 0x153, 0x160, 0x161, 0x178, 0x17D, 0x17E, 0x192, 0x2C6, 0x2DC, 0x2013, 0x2014,
                                0x2018, 0x2019, 0x201A, 0x201C, 0x201D, 0x201E, 0x2020, 0x2021, 0x2022, 0x2026,
                                0x2030, 0x2039, 0x203A, 0x20AC, 0x2122))
CYR = ((0x400, 0x45F), (0x490, 0x491))
HANGUL = ((0x1100, 0x11FF), (0x3130, 0x318F), (0xAC00, 0xD7A3))


def _cyr_rule():
    import font_chars
    return tuple(font_chars.RANGES)


# Game files (no copy on disk: the hand model, each an assumption until the client's table holds the file).
# FRIZQT__ is Latin (cp1252); ARIALN is WGL4-like (Latin, Latin Extended-A, Cyrillic, general punctuation).
GAME = {
    "fonts\\frizqt__.ttf": ASCII + LATIN1 + CP1252,
    "fonts\\arialn.ttf": ASCII + LATIN1 + ((0x100, 0x17F),) + CYR + CP1252 + ((0x2010, 0x2015), (0x2116, 0x2116)),
    "fonts\\morpheus.ttf": ASCII + LATIN1,
    "fonts\\skurri.ttf": ASCII + LATIN1,
    "fonts\\2002.ttf": ASCII + HANGUL,
}
CYR_RULE = ("fonts\\frizqt___cyr.ttf", "fonts\\morpheus_cyr.ttf", "fonts\\skurri_cyr.ttf")

_CMAP = {}


def _addon_cmap(font):
    """{cp} of an addon's own font file (its installed or pinned copy), or None."""
    if font not in _CMAP:
        _CMAP[font] = None
        try:
            import addons_path as AP
            from fontTools.ttLib import TTFont
            rel = font.replace("\\", "/").split("/", 2)[2]        # drop "interface/addons"
            base = AP.addons_dir()
            path = os.path.join(base, rel)
            if not os.path.isfile(path):                          # the key is lower case; find the real name
                d, want = base, rel.split("/")
                for part in want:
                    names = {n.lower(): n for n in os.listdir(d)} if os.path.isdir(d) else {}
                    d = os.path.join(d, names.get(part, part))
                path = d
            _CMAP[font] = set(TTFont(path, lazy=True).getBestCmap())
        except Exception:
            pass
    return _CMAP[font]


def _hand(font):
    if font in GAME:
        return {cp for a, b in GAME[font] for cp in range(a, b + 1)}
    if font in CYR_RULE:
        return {cp for a, b in _cyr_rule() for cp in range(a, b + 1)}
    if font.startswith("interface\\addons\\"):
        return _addon_cmap(font)
    return None


def has(font, cp):
    """True / False: `font` draws `cp`; None: nobody knows that file."""
    font = _key(font)
    try:
        import glyph_table
        fn = getattr(glyph_table, "has", None)
        if fn is not None:
            v = fn(font, cp)
            if v is not None:
                return bool(v)
    except Exception:
        pass
    pts = _hand(font)
    return None if pts is None else cp in pts


TOP = 0x3000


def ranges(font):
    """"a-b a-b ..." of what `font` draws below U+3000 plus Hangul syllables, or "" when nobody knows the file."""
    font = _key(font)
    if has(font, 0x41) is None:
        return ""
    pts = [cp for cp in list(range(0x09, TOP)) + list(range(0xAC00, 0xD7A4)) if has(font, cp)]
    out, i = [], 0
    while i < len(pts):
        j = i
        while j + 1 < len(pts) and pts[j + 1] == pts[j] + 1:
            j += 1
        out.append(f"{pts[i]}-{pts[j]}")
        i = j + 1
    return " ".join(out) or "0-0"


# ── The client's font objects (client_facts.py) and ClassicUA's override ─────────────────────────

def classicua_override():
    """{object name: file} that ClassicUA's override_system_fonts re-fonts, read from its scripts/fonts.lua."""
    try:
        import addons_path as AP
        base = AP.addons_dir()
        with open(os.path.join(base, "ClassicUA", "scripts", "fonts.lua"), encoding="utf-8", errors="replace") as f:
            src = f.read()
        with open(os.path.join(base, "ClassicUA", "scripts", "assets.lua"), encoding="utf-8", errors="replace") as f:
            assets = f.read()
    except (OSError, ImportError):
        return {}
    files = {m.group(1): m.group(2) for m in re.finditer(r'assets\.(font_\w+)\s*=\s*"([^"]+)"', assets)}
    out = {}
    for m in re.finditer(r'name\s*=\s*"(\w+)"\s*,\s*file\s*=\s*assets\.(font_\w+)', src):
        if m.group(2) in files:
            out[m.group(1)] = files[m.group(2)].replace("\\\\", "\\")
    return out


def lua_facts():
    """One string for render_oracle.lua: lines "base|obj|parent", "game|obj", "member|latin|alphabet|file",
    "cua|obj|file", "default|kind|obj"."""
    import client_facts as CF
    lines = [f"base|{k}|{v}" for k, v in sorted(CF.GAME_FONT_BASE.items())]
    lines += [f"game|{k}" for k in sorted(CF.game_families())]
    for latin, members in sorted(CF.FAMILY_MEMBERS.items()):
        lines += [f"member|{latin}|{a}|{f}" for a, f in sorted(members.items())]
    lines += [f"cua|{k}|{v}" for k, v in sorted(classicua_override().items())]
    lines += [f"default|{k}|{v}" for k, v in sorted(CF.DEFAULT_OBJECT.items())]
    return "\n".join(lines)


# ── Hits ─────────────────────────────────────────────────────────────────────────────────────────

INFRA = {"render_oracle.py", "boxes.py", "loader.py", "session.py", "pool.py", "jobs.py", "jobcache.py"}
_SEEN = set()


def _step():
    """The flow file:line that stepped (the two nearest frames outside the harness core)."""
    out, f = [], sys._getframe(2)
    while f is not None and len(out) < 2:
        name = os.path.basename(f.f_code.co_filename)
        if name.endswith(".py") and name not in INFRA:
            out.append(f"{name}:{f.f_lineno}")
        f = f.f_back
    return " < ".join(out) or "?"


def report(setup, owner, path, font, char, sample, why, frame, by="-", blame="ours"):
    row = [_text(setup), _text(owner), f"{_step()} f{int(frame or 0)}", _text(path), _text(font), _text(char),
           _text(sample).replace("\t", " ").replace("\n", "\\n")[:60], _text(why), _text(by), _text(blame)]
    key = (row[0], row[1], row[3], row[4], row[5], row[6])
    if key in _SEEN:
        return
    _SEEN.add(key)
    if MODE == "fail" and row[9] != "theirs":
        import boxes
        boxes.report(f"oracle[{row[0]}] {row[1]} {row[3]}", f"{row[4]} {row[5]}", row[6])
    try:
        os.makedirs(os.path.dirname(OUT), exist_ok=True)
        with open(OUT, "a", encoding="utf-8") as f:
            f.write("\t".join(row) + "\n")
    except OSError:
        pass


def summary(path=OUT):
    """[(case key, count, first row)] of a hits file: one case per setup, owner, frame path, font and character."""
    cases = {}
    try:
        with open(path, encoding="utf-8") as f:
            for line in f:
                row = dict(zip(COLS, line.rstrip("\n").split("\t")))
                if "char" not in row:
                    continue
                row.setdefault("blame", "ours")
                k = (row["owner"], re.sub(r"\d+", "#", row["path"]), row["font"], row["char"], row["setup"])
                if k in cases:
                    cases[k][1] += 1
                else:
                    cases[k] = [k, 1, row]
    except OSError:
        return []
    return sorted(cases.values(), key=lambda c: c[0])


if __name__ == "__main__":
    got = summary(sys.argv[1] if len(sys.argv) > 1 else OUT)
    for (owner, path, font, char, setup), n, row in got:
        print(f"{row['blame']:6} {setup:5} {owner:22} {char:10} {font:45} {path}  x{n}  [{row['step']}] "
              f"«{row['sample']}» {row['why']} (font by {row.get('by', '-')})")
    print(f"{len(got)} cases")
