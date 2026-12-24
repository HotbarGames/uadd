"""tools/drift.py's extraction for UADD_Wuber (Wuber, GPL-3.0-only: our data is keyed by its English, so the English
may be tracked), and a report of its own.

  python3 tools/drift_wub.py [DIR]          Wuber in DIR (else the installed one) against the texts our review files
                                            and data know: new, gone, changed keys
  python3 tools/drift_wub.py [DIR] OLD_DIR  the same against another copy of Wuber (a newer pin against the old one)

extract(path) gives drift.py its rows, ours() the English keys our data holds. The word tables of tools/wub_rules.py
decide what is a row; a new key they leave out is printed too, so a wrong guess is seen. Standard library only.
"""
import difflib
import re
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
REPO = HERE.parent
sys.path.insert(0, str(HERE))
import key_text as K  # noqa: E402
import luatok  # noqa: E402
import wub_rules as R  # noqa: E402
import wub_source as S  # noqa: E402

DATA = REPO / "UADD_Wuber" / "data"
LOCAL = REPO / "local" / "wub"
SAME = 0.85           # how alike an old and a new key must be to be one changed text


def extract(path):
    """Every row of Wuber as drift.py's (tag, key, English, where)."""
    rows, _ = S.source(Path(path))
    return [("L", None, en, live[0][0] if live else "") for _, en, _, live, _ in rows]


def data_table(text):
    """{English: Ukrainian} of the T["..."] = "..." lines of one data file, pieces joined."""
    toks, out, i = list(luatok.tokens(text)), {}, 0

    def joined(i):
        text = toks[i][1]
        while i + 3 < len(toks) and [t[1] for t in toks[i + 1:i + 3]] == [".", "."] and toks[i + 3][0] == luatok.STR:
            i, text = i + 3, text + toks[i + 3][1]
        return text, i + 1
    while i < len(toks) - 5:
        if toks[i][:2] == (luatok.NAME, "T") and toks[i + 1][:2] == (luatok.SYM, "[") and toks[i + 2][0] == luatok.STR:
            en, i = joined(i + 2)
            i += 2                                             # past the ] and the =
            out[en], i = joined(i)
        else:
            i += 1
    return out


def ours(folder=None):
    """The English keys our data holds."""
    return [en for f in sorted(Path(folder or DATA).glob("text*.lua"))
            for en in data_table(f.read_text(encoding="utf-8"))]


def compare(old, new):
    """(new, gone, changed [(old, new)]) of two lists of keys; the nearest pairs are one changed text."""
    fresh, gone, changed = [k for k in new if k not in set(old)], [k for k in old if k not in set(new)], []
    pairs = []
    for a in gone:
        m = difflib.SequenceMatcher(None, "", a, autojunk=False)
        for b in fresh:
            m.set_seq1(b)
            if m.real_quick_ratio() >= SAME and m.quick_ratio() >= SAME and m.ratio() >= SAME:
                pairs.append((-m.ratio(), a, b))
    for _, a, b in sorted(pairs):
        if a in gone and b in fresh:
            gone.remove(a)
            fresh.remove(b)
            changed.append((a, b))
    return fresh, gone, changed


def report(what, rows, why):
    """What `python3 tools/wub_source.py` prints: rows, left or odd, and always the counts."""
    info = R.INFO
    if what == "rows":
        for r in rows:
            print(r[2], r[0], repr(r[1])[:90], r[4][:300])
    if what == "left":
        for en, reason in sorted(R.LEFT.items(), key=lambda x: (x[1], x[0])):
            print(f"{reason}: {en!r}")
    if what == "odd":
        for r in rows:
            i = info[r[0]]
            for flag, name in ((not i["listed"], "not in the locale file"), (not i["seen"], "not seen in code"),
                               (i["seen"] == "name", "by variable"), (None in i["letters"], "slot not sorted")):
                if flag:
                    print(f"{name}: {r[1]!r} {r[3][:2]} {i['slots']}")

    def count(f):
        return sum(1 for i in info.values() if f(i))
    print(f"{len(rows)} rows; left out {sum(why.values())}: {why}")
    print(f"not in the locale file {count(lambda i: not i['listed'])}; by variable {count(lambda i: i['seen'] == 'name')}; "
          f"not seen in code {count(lambda i: not i['seen'])}; rows with an unsorted slot "
          f"{count(lambda i: None in i['letters'])} ({sum(i['letters'].count(None) for i in info.values())} slots)")


def main(argv):
    addon = S.addon_dir(argv[1] if len(argv) > 1 else None)
    rows = {en: live for _, en, _, live, _ in S.source(addon)[0]}
    left = dict(R.LEFT)
    if not rows:
        print(f"Wuber not found in {addon}")
        return 1
    if len(argv) > 2:
        old = [r[1] for r in S.source(Path(argv[2]))[0]]
        known = set(old) | set(R.LEFT)
        for en in sorted(set(left) - known):
            print(f"new, left out ({left[en]}): {en!r}")
    else:
        old = list(dict.fromkeys([en for en, _ in K.read_all(LOCAL).values()] + ours()))
    fresh, gone, changed = compare(old, list(rows))
    for a, b in changed:
        print(f"changed: {a!r}\n     to: {b!r} {rows[b][:1]}")
    for en in fresh:
        print(f"new: {en!r} {rows[en][:1]}")
    for en in gone:
        print(f"gone: {en!r}" + (f" (now left out: {left[en]})" if en in left else ""))
    print(f"Wuber {S.version(addon)}: {len(rows)} rows, {len(fresh)} new, {len(gone)} gone, {len(changed)} changed")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
