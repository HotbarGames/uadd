"""The place index of tools/width_check.py (lesson 5): pixel widths from the client's glyph table, and where an
English text sits in the addon's code (6 lines either side of its use: a tab, a fitted width, a button, no-wrap).
No English is kept here. Tests: python3 -m unittest tools.test_width
"""
import json
import os
import re
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import copy_scan as C  # noqa: E402
from drift_sources import MODULES  # noqa: E402

GLYPHS = HERE / "data" / "client_glyphs.json"
_G = json.loads(GLYPHS.read_text(encoding="utf-8"))
REF = _G["size"]
FONTS = {}
for _name, _f in _G["fonts"].items():
    if "widths" in _f:
        FONTS[_name] = ({int(k): v for k, v in _f["widths"].items()}, set(_f.get("boxes", [])), _f["box"])
EN_FILE, UA_FILE, NARROW = "fonts\\frizqt__.ttf", "fonts\\frizqt___cyr.ttf", "fonts\\arialn.ttf"

CODES = [(r"\|c[0-9a-fA-F]{8}", ""), (r"\|r", ""), (r"\|T.*?\|t", "MM"), (r"\|A.*?\|a", "MM"), (r"\|H[^|]*\|h", ""),
         (r"\|h", ""), (r"\|n", "\n"), (r"%[-+ #0-9.]*[sdif]", "00"), (r"%%", "%"), (r"\{([^|{}]*)\|[^{}]*\}", r"\1")]
WINDOW = 6           # lines either side of the English's use


def clean(t):
    t = t.replace("||", "\1")
    for a, b in CODES:
        t = re.sub(a, b, t)
    return t.replace("\1", "|").replace("\\n", "\n")


def width(text, file, size=12):
    """Pixels the widest line of `text` takes in `file` at `size`."""
    w, _boxes, box = FONTS[file]
    best = 0
    for line in clean(text).split("\n"):
        best = max(best, sum(w.get(ord(ch), box) for ch in line))
    return best * size / REF


# Signals: what the addon's code near a text's use says about its place. Only STRONG ones flag (A2).
SIGNALS = [
    ("tab", re.compile(r"PanelTemplates_TabResize|PanelTemplates_SetNumTabs|TabButtonTemplate|TabSystem|"
                       r"PanelTabButtonTemplate|CreateTab|AddTab|SetTabs|TabGroup|childGroups\s*=\s*\"tab\"|"
                       r"\bTabs?\b\s*[\[=(.]", re.I)),
    ("fit-en", re.compile(r"SetWidth\([^)]*GetStringWidth|SetWidth\([^)]*GetUnboundedStringWidth|SetSize\([^)]*GetStringWidth")),
    ("button", re.compile(r"UIPanelButtonTemplate|GameMenuButtonTemplate|UIMenuButtonStretchTemplate")),
    ("nowrap", re.compile(r"SetWordWrap\(\s*false|SetMaxLines\(\s*1\s*\)|SetNonSpaceWrap\(\s*false")),
]
XML_SIGNALS = [   # only in .xml files (Pawn-style tabs)
    ("tab", re.compile(r"inherits\s*=\s*\"[^\"]*Tab|\bname\s*=\s*\"[^\"]*Tab\d", re.I)),
]
STRONG = {"tab", "fit-en", "button", "nowrap"}
# Signals that say nothing in a module's addon. Wuber's code says "tab" all over (its window's tabs), but its pills,
# segments and rows size to their words (T.Box, T.Segmented byLabel; toasts, tips and paragraphs wrap). Only the four
# tab words have a fixed width, held by tools/wub_rules.py BOXES (the build refuses a longer word).
NOT_SIGNAL = {"UADD_Wuber": {"tab"}}
NARROW_RE = re.compile(r"ARIALN", re.I)
SIZE_RE = [(re.compile(r"GameFont\w*Small|GameFontDisable\w*Small|SystemFont_Small|Tiny"), 10),
           (re.compile(r"GameFont\w*Large|QuestTitleFont"), 16), (re.compile(r"GameFont\w*Huge"), 20)]
LIT = re.compile(r'"((?:[^"\\\n]|\\.)*)"|\'((?:[^\'\\\n]|\\.)*)\'')
USE = re.compile(r'\[\s*"(\w+)"\s*\]|\.(\w{3,})\b')
ASSIGN = re.compile(r'\s*(?:\w+\.)*\w*\s*\[\s*"([^"]+)"\s*\]\s*=|\s*\w+\.(\w+)\s*=')


def addon_files(folder):
    """The .lua and .xml files under `folder` (all of them, libraries too), sorted."""
    out, level = [], [str(folder)]
    while level:
        nxt = []
        for top in level:
            try:
                with os.scandir(top) as it:
                    for e in it:
                        if e.is_dir():
                            if not e.is_symlink():
                                nxt.append(e.path)
                        elif e.name.lower().endswith((".lua", ".xml")):
                            out.append(e.path)
            except OSError:
                pass
        level = nxt
    return sorted(out)


def addon_folders(mod):
    base = Path(C.addons_dir())
    names = [MODULES[mod][0]] + list(MODULES[mod][3] or ())
    names += [d.name for d in base.glob(MODULES[mod][0] + "_*") if d.is_dir()]   # BigWigs_Options and kin
    return base, [n for n in dict.fromkeys(names) if (base / n).is_dir()]


class Addon:
    """An addon's code: every literal and key use with its line. `files` {name: [lines]} builds one from memory."""

    def __init__(self, mod=None, files=None):
        if files is None:
            base, names = addon_folders(mod)
            files = {}
            for n in names:
                for p in addon_files(base / n):
                    try:
                        with open(p, encoding="utf-8", errors="replace") as f:
                            files[Path(p).relative_to(base).as_posix()] = f.read().split("\n")
                    except OSError:
                        pass
        self.files, self.skip = files, NOT_SIGNAL.get(mod, set())
        self.lits, self.uses = {}, {}
        for f, lines in files.items():
            for i, line in enumerate(lines):
                for m in LIT.finditer(line):
                    s = m.group(1) if m.group(1) is not None else m.group(2)
                    self.lits.setdefault(s.replace("&#10;", "\\n"), []).append((f, i))
                for m in USE.finditer(line):
                    self.uses.setdefault(m.group(1) or m.group(2), []).append((f, i))

    def sites(self, en):
        """(file, line) where the English is used: its literal, or for a locale assignment its key's other uses."""
        lit = en.replace("\\", "\\\\").replace('"', '\\"').replace("\n", "\\n")
        out, keys = [], set()
        for f, i in self.lits.get(lit, ()):
            m = ASSIGN.match(self.files[f][i])
            if m and ("ocale" in f or "/L" in f or f.lower().endswith(("enus.lua", "locales.lua", "locale.lua"))):
                keys.add(m.group(1) or m.group(2))
            else:
                out.append((f, i))
        for k in sorted(keys):   # a set's order differs per run: the 60-site cut must not
            if k and len(k) >= 3:
                out += [(f, i) for f, i in self.uses.get(k, ())
                        if not re.match(r'\s*(?:\w+\.)*\w*\s*\[\s*"' + re.escape(k) + r'"\s*\]\s*=', self.files[f][i])]
        return out[:60]

    def place(self, en):
        """(strong signals, narrow font, size, number of use sites)."""
        sig, narrow, size = set(), False, 12
        sites = self.sites(en)
        for f, i in sites:
            lines = self.files[f]
            win = "\n".join(lines[max(0, i - WINDOW): i + WINDOW + 1])
            rules = SIGNALS + (XML_SIGNALS if f.lower().endswith(".xml") else [])
            for name, rx in rules:
                if rx.search(win):
                    sig.add(name)
            if NARROW_RE.search(win):
                narrow = True
            for rx, s in SIZE_RE:
                if rx.search(lines[i]):
                    size = s
        return sig & STRONG - self.skip, narrow, size, len(sites)


def measure(en, uk, addon):
    sig, narrow, size, _n = addon.place(en) if addon else (set(), False, 12, 0)
    ef, uf = (NARROW, NARROW) if narrow else (EN_FILE, UA_FILE)
    return {"sig": sorted(sig), "narrow": narrow, "size": size, "ew": width(en, ef, size), "uw": width(uk, uf, size)}
