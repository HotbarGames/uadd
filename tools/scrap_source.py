"""Reads Scrap2 (the folder Scrap; its window and settings folders load files from it) for
tools/make_scrap_text.py: the English of its three locale tables, the keys its code asks for that en.lua lacks
(AceLocale then shows the key's own name), and its libraries' few English texts. Which keys are kept and how:
tools/scrap_rules.py. Nothing here names Scrap's English (its TOCs say All Rights Reserved)."""
import re
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import addons_path as AP  # noqa: E402
import hashtext as H  # noqa: E402
import luatok  # noqa: E402
import scrap_rules as R  # noqa: E402

PARTS = {"M": "main", "W": "window", "C": "config"}     # row prefix -> the folder of its table and its code
LOCALE = Path("localization") / "en.lua"
FAQ = "FAQs"
# (library file, pattern of its English): the group is the text.
LIBS = (("libs/CustomTutorials-2.1/CustomTutorials-2.1.lua", r"PageNumber:SetFormattedText\('([^']+)'"),
        ("libs/Sushi-3.3/classes/groups/Popup.lua", r"else\s+Go2Browser = '([^']+)'"))
S, N, Y = luatok.STR, luatok.NAME, luatok.SYM


def addon_dir(arg=None):
    return Path(arg) if arg else Path(AP.addons_dir()) / "Scrap"


def version(addon):
    toc = Path(addon) / "Scrap.toc"
    m = re.search(r"^## Version:\s*(\S+)", toc.read_text(encoding="utf-8-sig", errors="replace"), re.M) \
        if toc.is_file() else None
    return m.group(1) if m else "?"


def _toks(path):
    return list(luatok.tokens(luatok.read(path)))


def _faq(t, i):
    """[(row key, English, line)] of the list that opens at t[i] ("{"); a part in ( .. and 'x' or '') is the
    part the code adds only sometimes: it gives a second row, FAQ.<n>_more."""
    out, n, depth, base, more, line = [], 0, 0, "", "", 0
    for j in range(i + 1, len(t)):
        k, v, ln = t[j][:3]
        if (k, v) == (Y, "("):
            depth += 1
        elif (k, v) == (Y, ")"):
            depth -= 1
        elif k == S:
            line = line or ln
            more += v
            base += "" if depth else v
        elif (k, v) in ((Y, ","), (Y, "}")) and not depth:
            if base:
                n += 1
                out.append((f"FAQ.{n}", base, line))
                if more != base:
                    out.append((f"FAQ.{n}_more", more, line))
            base, more, line = "", "", 0
            if v == "}":
                return out
    return out


def read_locale(path, prefix):
    """[(row key, English, line)] of `L.Key = '...'` and of each line of its questions list."""
    t, out = _toks(path), []
    for i in range(len(t) - 4):
        if t[i][:2] != (N, "L") or t[i + 1][:2] != (Y, ".") or t[i + 2][0] != N or t[i + 3][:2] != (Y, "="):
            continue
        key, v = t[i + 2][1], t[i + 4]
        if v[0] == S:
            out.append((f"{prefix}.{key}", v[1], t[i][2]))
        elif v[:2] == (Y, "{") and key == FAQ:
            out += _faq(t, i + 4)
    return out


def code_uses(addon, prefix):
    """{locale key: [(file, line)]} of every `L.Key` in that part's code."""
    uses = {}
    for p in sorted((Path(addon) / PARTS[prefix]).rglob("*.lua")):
        if "localization" in p.parts:
            continue
        t = _toks(p)
        for i in range(len(t) - 2):
            if t[i][:2] == (N, "L") and t[i + 1][:2] == (Y, ".") and t[i + 2][0] == N:
                uses.setdefault(t[i + 2][1], []).append((p.name, t[i][2]))
    return uses


def lib_texts(addon):
    """[(English, file, line)] of its libraries' own English."""
    out = []
    for name, pat in LIBS:
        p = Path(addon) / name
        text = p.read_text(encoding="utf-8", errors="replace") if p.is_file() else ""
        m = re.search(pat, text)
        if m:
            out.append((m.group(1), p.name, text.count("\n", 0, m.start(1)) + 1))
    return out


def source(addon):
    """(rows, why). rows: (key, English, batch, [(file, line)], note) in batch order; why: {reason: count} of
    the keys left out."""
    addon, rows, why = Path(addon), [], {}

    def add(key, en, live, note):
        kept, reason = R.keep(key, en)
        if not kept:
            why[reason] = why.get(reason, 0) + 1
            return
        rows.append((key, en, R.batch_of(key), live, note))

    for prefix, folder in PARTS.items():
        loc = addon / folder / LOCALE
        if not loc.is_file():
            return [], {}
        uses, names = code_uses(addon, prefix), set()
        for key, en, line in read_locale(loc, prefix):
            name = FAQ if key.startswith("FAQ.") else key[2:]
            names.add(name)
            add(key, en, uses.get(name) or [("en.lua", line)], R.NOTES.get(key, ""))
        for name in sorted(set(uses) - names):
            key = f"{prefix}.{name}"
            add(key, name, uses[name], R.NOTES.get(key) or R.MISSING_NOTE)
    for en, name, line in lib_texts(addon):
        rows.append(("Code." + H.djb2(en), en, R.batch_of("Code."), [(name, line)], R.CODE_NOTE))
    rows.sort(key=lambda r: r[2])
    return rows, why
