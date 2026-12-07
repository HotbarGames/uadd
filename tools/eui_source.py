"""Reads EllesmereUI's texts for UADD_EllesmereUI. EllesmereUI is all rights reserved (its licence file says so):
nothing here names its English.

The suite is many folders (tools/eui_reach.py: which run on Forever, which files and blocks show). A row is a string
literal that is a key of the addon's own catalog (EllesmereUILocales/ruRU.lua, read from the pin), or one passed
straight into its L(...) / Lf(...) and missing from the catalog. Never every literal. Key = "Code." + the hash of
the literal as the addon passes it to L. Left out: its What's New page, the Release10 popup and the video guides
(lesson 43), and tools/eui_rules.py's STAY. Each row's note carries the catalog's Russian as a meaning hint for the
git-ignored review files (never for a tracked file).

`python3 tools/eui_source.py` prints the rows, `all` prints every file's literals with the reason left out.
"""
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import eui_reach as RE  # noqa: E402
import eui_rules as R  # noqa: E402
import hashtext as H  # noqa: E402
import key_text as K  # noqa: E402
import lua_literals as LL  # noqa: E402
import luatok  # noqa: E402
import news_texts as N  # noqa: E402

FOLDER, TOC = "EllesmereUI", "EllesmereUI.toc"


def addon_dir(arg=None):
    return LL.addon_dir(arg, FOLDER)


def version(addon):
    return LL.toc_version(addon, TOC)


def _glued(toks, i):
    return i + 2 < len(toks) and toks[i + 1][1] == "." and toks[i + 2][1] == "."


def join_chains(toks):
    """The tokens with each literal-only .. chain ("A" .. "B", no name or call in it) made one string token: Lua
    joins it before L sees it, so the joined text is the row and its key (lesson 42 again). A chain with anything
    else glued on (x .. "A" .. "B") is left as pieces."""
    out, i, n = [], 0, len(toks)
    while i < n:
        kind, val, line = toks[i]
        if kind != luatok.STR or not _glued(toks, i) or (i >= 2 and toks[i - 1][1] == "." and toks[i - 2][1] == "."):
            out.append(toks[i])
            i += 1
            continue
        j, parts = i, [val]
        while _glued(toks, j) and j + 3 < n and toks[j + 3][0] == luatok.STR:
            j += 3
            parts.append(toks[j][1])
        if _glued(toks, j):          # glued on to more than literals: not literal-only
            out.extend(toks[i:j + 1])
        else:
            out.append((luatok.STR, "".join(parts), line))
        i = j + 1
    return out


def scan(addon, ru=None):
    """([(key, English, group, [(file, line)], note)] in meeting order, {reason: count left out})."""
    base = Path(addon).parent
    if not (Path(addon) / TOC).is_file():
        return [], {}
    cat = RE.catalog(base)
    found, why = {}, {}
    files = sorted(RE.shown_files(base), key=lambda x: RE.ORDER[x[2]])      # stable: TOC order inside a group
    for folder, rel, group, hidden in files:
        toks = join_chains(list(luatok.tokens(luatok.read(base / folder / rel))))
        direct = RE.calls(toks)
        for i, (kind, en, line) in enumerate(toks):
            if kind != luatok.STR or (en not in cat and i not in direct):
                continue
            key = "Code." + H.djb2(en)
            reason = "forever-hidden block" if line in hidden else ""
            kept, reason = (False, reason) if reason else R.keep(key, en)
            if not kept:
                why[reason] = why.get(reason, 0) + 1
                continue
            place = (f"{folder}/{rel}", line)
            if key in found:
                found[key][3].append(place)
            else:
                found[key] = [key, en, group, [place], R.note(key, en, rel, cat.get(en))]
    rows = N.drop(list(found.values()))
    if len(rows) < len(found):
        why["news"] = len(found) - len(rows)
    return rows, why


def source(addon):
    """(rows, why). rows: (key, English, batch, [(file, line)], note) in batch order; why: {reason: count}."""
    rows, why = scan(addon)
    return R.split(rows), why


if __name__ == "__main__":
    a = addon_dir(sys.argv[2] if len(sys.argv) > 2 else None)
    rs, w = scan(a) if len(sys.argv) > 1 and sys.argv[1] == "all" else source(a)
    for r in rs:
        print(r[2], r[0], len(K.slots(r[1])), r[3][0], len(r[3]))
    print(len(rs), w)
