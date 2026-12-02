"""The symptom check for boxes (boxes.lua; docs/LESSONS2.md lesson 18, LESSONS3.md 32, LESSONS4.md 44), per segment.

Each Client loads boxes.lua (from wow_fontfam.lua), which sends here every hit: a FontString shown and placed at a
HARNESS.step with Cyrillic text in a font that has none, or a text in UADD's Cyrillic file with a character that file
lacks (drawable(), LESSONS6.md lesson 51): a box in the game. Built like tipfont.py: take() hands over
what came in and starts again, merge() joins the parts of one segment that ran in other processes (pool.py), and
segment() turns them into one check. A client loaded with a cut (a mutant) sets H.boxQuiet and reports nothing.
A crash of the real client the harness acts out (H.Crash in wow_core.lua: a font object that inherits from itself,
a setter re-entered through its own hook; LESSONS4.md lesson 47) comes in through crash() and fails the same way.
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import addons_path as AP  # noqa: E402

HERE = os.path.dirname(os.path.abspath(__file__))
STATE = {"hits": [], "crash": []}
MAX = 20


def lua_source():
    with open(os.path.join(HERE, "boxes.lua"), encoding="latin-1") as f:
        return f.read()


def by_source():
    """boxes_by.lua (who put UADD's file on a text), loaded right before boxes.lua; its own function, so a mutant's
    swap of lua_source (flow_dj_pvp_dots.py) still swaps only boxes.lua."""
    with open(os.path.join(HERE, "boxes_by.lua"), encoding="latin-1") as f:
        return f.read()


def _text(s):
    s = str(s)
    try:
        return s.encode("latin-1").decode("utf-8", "replace")   # the Lua bytes came in as latin-1 (loader.py)
    except UnicodeEncodeError:
        return s


ADDONS = AP.addons_dir()
_CYR = {}


def file_cyr(path):
    """True when an addon's own font file ("Interface\\AddOns\\<addon>\\...") has і, є and ж; else False."""
    path = _text(path)
    if path not in _CYR:
        rel = path.replace("\\", "/").split("/", 2)[2:]       # drop "Interface/AddOns"
        _CYR[path] = False
        try:
            from fontTools.ttLib import TTFont
            cmap = TTFont(os.path.join(ADDONS, rel[0]), lazy=True).getBestCmap()
            _CYR[path] = all(c in cmap for c in (0x456, 0x454, 0x436))
        except Exception:
            pass                                                 # no fontTools or no file: strict
    return _CYR[path]


def drawable():
    """The code points UADD's Cyrillic file draws, as "first-last ..." (tools/font_chars.py, the one list)."""
    import sys
    tools = os.path.dirname(HERE)
    if tools not in sys.path:
        sys.path.insert(0, tools)
    from font_chars import RANGES
    return " ".join(f"{a}-{b}" for a, b in RANGES)


def glyph_widths():
    """The client's per-character widths for wow_widgets.lua (tools/glyph_table.py `harness_widths`), or "" when
    no table was recorded: then the harness keeps its old 6 per byte."""
    import sys
    tools = os.path.dirname(HERE)
    if tools not in sys.path:
        sys.path.insert(0, tools)
    import glyph_table
    return glyph_table.harness_widths(glyph_table.load())


def report(name, path, sample):
    hit = f"{_text(name)} {_text(path)}: {_text(sample)}"
    if hit not in STATE["hits"] and len(STATE["hits"]) < MAX:
        STATE["hits"].append(hit)


def crash(why):
    why = _text(why)
    got = STATE.setdefault("crash", [])
    if why not in got and len(got) < MAX:
        got.append(why)


def take():
    got = {"hits": list(STATE["hits"]), "crash": list(STATE.get("crash", []))}
    STATE["hits"], STATE["crash"] = [], []
    return got


def merge(takes):
    out = {"hits": [], "crash": []}
    for got in takes:
        out["hits"] += [h for h in got["hits"] if h not in out["hits"]]
        out["crash"] += [h for h in got.get("crash", []) if h not in out["crash"]]
    return out


def segment(key, check, got=None):
    """[checks] for what came in since the last call (or for `got`); [] when nothing showed a box or crashed."""
    got = take() if got is None else got
    out = []
    if got.get("crash"):
        out.append(check(f"no client crash: {key}", False, "; ".join(got["crash"][:8])))
    hits = got["hits"]
    if hits:
        out.append(check(f"no boxes on screen: {key}", False, "; ".join(hits[:8]) + f" ({len(hits)} texts)"))
    return out
