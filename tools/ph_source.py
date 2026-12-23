"""Reads PriceHead's texts for UADD_PriceHead: a thin config over tools/lua_literals.py. PriceHead is MIT (its notice goes with copies).

A row is one string literal, or a line its code glues from several (tools/ph_joined.py). Left out: FILES_OUT,
tools/ph_rules.py's keep and STAY, and news (lesson 43, tools/news_texts.py). `python3 tools/ph_source.py all` prints
every literal of its files and why it is left out (for a look, never into a tracked file); with no argument it prints
the rows.
"""
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import hashtext as H  # noqa: E402
import lua_literals as LL  # noqa: E402
import news_texts as N  # noqa: E402
import ph_joined as J  # noqa: E402
import ph_rules as R  # noqa: E402

FOLDER, TOC = "PriceHead", "PriceHead.toc"
FILES_OUT = ()                 # every file its TOC lists is its own code


def addon_dir(arg=None):
    return LL.addon_dir(arg, FOLDER)


def version(addon):
    return LL.toc_version(addon, TOC)


def files(addon):
    return [f for f in LL.toc_files(addon, TOC) if not f.startswith(FILES_OUT)]


def literals(addon):
    """[(file, English, line, why left out by the reader, context)] of every literal."""
    return [(f, en, line, left, ctx) for f in files(addon) for en, line, left, ctx in LL.literals(Path(addon) / f)]


def joined(lits):
    """([(file, line, note, pieces, template)], [pieces of rows whose literal is gone])."""
    by, at = {}, {}
    for f, en, line, *_ in lits:
        by.setdefault(H.djb2(en), en)
        at.setdefault(H.djb2(en), (f, line))
    out, gone = [], []
    for file, note, pieces in J.JOINED:
        text = J.text(pieces, by)
        if text is None:
            gone.append(pieces)
            continue
        first = next((p[0] if isinstance(p, tuple) else p for p in pieces if p[0].startswith("#")), "")
        out.append((*at.get(first[1:], (file, 0)), note, pieces, text))
    return out, gone


def source(addon):
    """(rows, why). rows: (key, English, batch, [(file, line)], note) in batch order; why: {reason: count}."""
    addon = Path(addon)
    if not (addon / TOC).is_file():
        return [], {}
    found, why, lits = {}, {}, literals(addon)
    for f, en, line, left, ctx in lits:
        key = "Code." + H.djb2(en)
        kept, reason = (False, left.split(" ")[0]) if left else R.keep(key, en, ctx)
        if not kept:
            why[reason] = why.get(reason, 0) + 1
        elif key in found:
            found[key][3].append((f, line))
        else:
            found[key] = [key, en, R.batch_of(f), [(f, line)], R.note(key, f, ctx)]
    if any(H.djb2(x[1]) in J.hashes() for x in lits):     # a made-up addon (the tests) glues none of them
        lines, gone = joined(lits)
        if gone:
            why["glued line gone"] = len(gone)
        for f, line, note, pieces, en in lines:
            key = "Code." + H.djb2(en)
            R.sort_joined(key, en, note, pieces)
            found.setdefault(key, [key, en, R.batch_of(f), [(f, line)], note])
    rows = N.drop(list(found.values()))
    if len(rows) < len(found):
        why["news"] = len(found) - len(rows)
    return R.split(sorted(rows, key=lambda r: r[2])), why


if __name__ == "__main__":
    a = addon_dir(sys.argv[2] if len(sys.argv) > 2 else None)
    if len(sys.argv) > 1 and sys.argv[1] == "all":
        for name, en_, ln, left_, ctx_ in literals(a):
            k, r = (False, left_) if left_ else R.keep("Code." + H.djb2(en_), en_, ctx_)
            print(name, ln, H.djb2(en_), "KEEP" if k else r, ctx_, repr(en_)[:90])
    else:
        rs, w = source(a)
        for r in rs:
            print(r[2], r[0], repr(r[1])[:80], r[3][:2], r[4][:40])
        print(w)
