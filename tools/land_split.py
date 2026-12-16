"""Split a shared file's changes by module, so a landing takes only its own lines (tools/land.py, lesson 65).

Several sessions work in one checkout. A shared file (install.bat, README.md, tools/word_allow.py ...) holds this
landing's lines and other sessions' lines. The others are the UADD_*/ folders HEAD lacks that the landing does not name.
For a named file whose changes name another session's module, land.py commits HEAD + this landing's hunks only:
split() walks the diff of HEAD and the file and gives each changed hunk to a module by the module's names (folder
UADD_X, X, TOC Title, the flow's short key, the addon folders; new_module_mod.Mod). Another's hunk, or its item in a
list or a sentence, is left out. The working tree is never touched: the others' lines stay there.
A change that names no module is kept as this landing's, and FLAGS the file: land.py refuses until the session reads
the diff and confirms (--ok PATH) or gives the file as it should land (--as PATH=FILE).
Measured on two waves (16 landings): exact bytes for 78/92 and 145/186 shared files; unflagged files were right
70/75 and 130/133. land.py's part (the temporary index, --ok, --as): tools/land_index.py.
Tests: tools/test_land_split.py.
"""
import difflib
import re
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from new_module_mod import Mod  # noqa: E402


class Names:
    """One module's names as one regex (whole words only)."""

    def __init__(self, folder, ids):
        self.folder = folder
        alts = "|".join(re.escape(x) for x in sorted({i for i in ids if i}, key=len, reverse=True))
        self.rx = re.compile(rf"(?<![A-Za-z0-9])(?:{alts})(?![A-Za-z0-9])")

    def __repr__(self):
        return self.folder


def names(root, folder):
    """Names of the module in folder, read from its working files (TOC Title, OptionalDeps, the flow's short key)."""
    ids = {folder, folder[5:]}
    try:
        m = Mod(root, folder)
        ids |= {re.sub(r" [\d.]+$", "", m.title), m.short, *m.targets}
    except (OSError, ValueError, AttributeError):
        pass
    return Names(folder, ids)


def owners(text, mods):
    return {m for m in mods if m.rx.search(text)}


# ---------- an item inside a line (a list entry, a tuple, a dict entry, a prose item) ----------
DECOR = ["**", "`", '"', "'"]


def item_span(line, s, e):
    """Grow the name match [s,e) to its list item: decoration, a tuple (...), a dict entry "k": v, a prose item's
    own "(licence)" or version."""
    for d in DECOR:
        if line[max(0, s - len(d)):s] == d and line[e:e + len(d)] == d:
            s, e = s - len(d), e + len(d)
            break
    lo, hi = line.rfind("(", 0, s), line.find(")", e)
    if lo >= 0 and hi >= 0 and ")" not in line[lo + 1:s] and "(" not in line[e:hi] and "\n" not in line[lo:hi] and \
            re.search(r"(,\s*|[\[{]\s*|^\s*)$", line[:lo]):
        return lo, hi + 1
    if line[s:s + 1] == '"':
        m = re.match(r":\s*(\[[^\]]*\]|\{[^}]*\}|\([^)]*\)|[^,}\]\n]+)", line[e:])
        if m:
            return s, e + m.end()
    m = re.match(r"( [\d.]+)?( \([^()\n]*\))?", line[e:])
    if m and m.end() and re.match(r"(,| and )", line[e + m.end():]):
        e += m.end()
    return s, e


def drop_item(line, s, e):
    pre, post = line[:s], line[e:]
    m = re.search(r",[ \t]*(\r?\n[ \t]*(rem )?)?$", pre)
    if m:
        return pre[:m.start()] + post
    m = re.search(r" and[ \t]*(\r?\n[ \t]*)?$", pre)
    if m:
        head = pre[:m.start()]
        k = head.rfind(",")
        if k >= 0 and not re.search(r"[().;:]", head[k:]):
            head = head[:k] + " and" + head[k + 1:]
        return head + post
    if post.startswith(", "):
        return pre + post[2:]
    if pre.endswith(" "):
        return pre[:-1] + post
    return pre + post


def strip_text(text, others):
    """Remove each other module's item from a changed region (lists may span lines)."""
    for _ in range(200):
        hits = [x for x in (m.rx.search(text) for m in others) if x]
        if not hits:
            return text
        hit = min(hits, key=lambda x: x.start())
        text = drop_item(text, *item_span(text, hit.start(), hit.end()))
    return text


# ---------- whole lines ----------
def label_run(lines, own, others, allm, md=False):
    """Owner label per inserted line: own / other / mixed / None (names no module). An unlabelled line takes its
    block's label (non-blank lines in a row) when the block has one owner, else the line's above; in Markdown a
    heading's label covers its section; blank lines go with the block below, or above when the run ends in blanks."""
    labs = []
    for ln in lines:
        o = owners(ln, allm)
        labs.append(None if not o else "own" if o <= own else "mixed" if o & own else
                    "other" if o & set(others) else None)
    out, blocks, cur = list(labs), [], []
    for i, ln in enumerate(lines):
        if ln.strip():
            cur.append(i)
        elif cur:
            blocks.append(cur)
            cur = []
    if cur:
        blocks.append(cur)
    section = None
    for blk in blocks:
        if md and lines[blk[0]].startswith("#"):
            section = labs[blk[0]]
        kinds = {labs[i] for i in blk} - {None}
        for i in blk:
            if out[i] is None:
                if len(kinds) == 1:
                    out[i] = next(iter(kinds))
                elif not kinds and section:
                    out[i] = section
                else:
                    out[i] = next((labs[j] for j in range(i - 1, blk[0] - 1, -1) if labs[j]), section)
    trailing = bool(lines) and not lines[-1].strip() and lines[0].strip()
    for i, ln in enumerate(lines):
        if not ln.strip():
            near = range(i - 1, -1, -1) if trailing else range(i + 1, len(lines))
            out[i] = next((out[j] for j in near if lines[j].strip()), None)
    return out


def slide(ops, m, allm):
    """Move each pure insertion up or down where the diff allows, so it starts with the line that names a module
    (or the blank line before it), never with a closing line of the block above."""
    ops = [list(o) for o in ops]
    for k, o in enumerate(ops):
        if o[0] != "insert" or k == 0 or k == len(ops) - 1 or ops[k - 1][0] != "equal" or ops[k + 1][0] != "equal":
            continue
        j1, j2 = o[3], o[4]
        pe, ne = ops[k - 1], ops[k + 1]
        up = down = 0
        while j1 - up - 1 >= pe[3] and m[j1 - up - 1] == m[j2 - up - 1]:
            up += 1
        while j2 + down < ne[4] and m[j1 + down] == m[j2 + down]:
            down += 1
        best = None
        for sh in range(-up, down + 1):
            run = m[j1 + sh:j2 + sh]
            nb = next((x for x in run if x.strip()), "")
            sc = 3 if run[0].strip() and owners(run[0], allm) else 2 if not run[0].strip() and owners(nb, allm) else 0
            if re.match(r"\s*([)}\]],?|end|\)\s*else.*)\s*$", run[0]):
                sc -= 2
            if best is None or (sc, -abs(sh)) > best[0]:
                best = ((sc, -abs(sh)), sh)
        sh = best[1]
        if sh:
            o[1] += sh; o[2] += sh; o[3] += sh; o[4] += sh      # noqa: E702
            pe[2] += sh; pe[4] += sh                            # noqa: E702
            ne[1] += sh; ne[3] += sh                            # noqa: E702
    return [tuple(o) for o in ops if o[0] != "equal" or o[2] > o[1]]


def split(base, mixed, own, others, unsure, path=""):
    """base + only own's changes in mixed: others' hunks and items left out. A change that names no module is kept
    (a deletion: applied) and goes into unsure as (what was done, the line)."""
    own, allm = set(own), [*own, *others]
    b, m = base.splitlines(keepends=True), mixed.splitlines(keepends=True)
    out = []
    for tag, i1, i2, j1, j2 in slide(difflib.SequenceMatcher(None, b, m, autojunk=False).get_opcodes(), m, allm):
        if tag == "equal":
            out += b[i1:i2]
            continue
        bb, mm = b[i1:i2], m[j1:j2]
        pairs, ins, dels = [], [], []
        if tag == "replace":                     # pair lines that look alike, in order
            k = 0
            for jj, ml in enumerate(mm):
                best, sml = None, strip_text(ml, others)
                for ii in range(k, len(bb)):
                    r = difflib.SequenceMatcher(None, bb[ii], sml, autojunk=False).ratio()
                    if r > 0.6 and (best is None or r > best[1]):
                        best = (ii, r)
                if best:
                    dels += range(k, best[0])
                    pairs.append((best[0], jj))
                    k = best[0] + 1
                else:
                    ins.append(jj)
            dels += range(k, len(bb))
        elif tag == "delete":
            dels = list(range(len(bb)))
        labs = label_run(mm, own, others, allm, path.endswith(".md"))
        btoks = set(re.findall(r"[A-Za-z_]\w{2,}", "".join(bb)))
        pair_of = {jj: ii for ii, jj in pairs}
        unbal, jj = set(), 0            # a run of others' unpaired lines with an unbalanced bracket: stripped, kept
        while jj < len(mm):
            if jj not in pair_of and labs[jj] == "other":
                k2 = jj
                while k2 < len(mm) and k2 not in pair_of and labs[k2] == "other":
                    k2 += 1
                chunk = "".join(mm[jj:k2])
                if any(chunk.count(a) != chunk.count(z) for a, z in ("()", "[]", "{}")):
                    unbal.update(range(jj, k2))
                jj = k2
            else:
                jj += 1
        emitted, delset, bi = [], set(dels), 0

        def deleted(upto):
            nonlocal bi
            while bi < upto:
                if bi in delset:
                    o = owners(bb[bi], allm)
                    if o and not (o & own):
                        emitted.append(bb[bi])            # another module removed it: keep
                    elif not o:
                        unsure.append(("removed (names no module)", bb[bi]))
                bi += 1
        for jj, ml in enumerate(mm):
            if jj in pair_of:
                ii = pair_of[jj]
                deleted(ii)
                bi = ii + 1
                bl = bb[ii]
                sb = difflib.SequenceMatcher(None, bl, ml, autojunk=False)
                diff_txt = "".join(ml[c:d] for t, a, bq, c, d in sb.get_opcodes() if t != "equal")
                o = owners(ml, allm) - owners(bl, allm) or owners(diff_txt, allm) or owners(ml, allm)
                if not o:
                    unsure.append(("kept (a changed line names no module)", ml))
                emitted.append(bl if o and not (o & own) and o & set(others) else ml)
            elif labs[jj] in ("own", "mixed"):
                emitted.append(ml)
            elif labs[jj] == "other":
                sig = set(re.findall(r"[A-Za-z_]\w{2,}", strip_text(ml, others)))
                if (sig and sig <= btoks) or jj in unbal:   # base text moved with others' items, or a bracket
                    emitted.append(ml)
                    unsure.append(("kept (another's line, kept as moved text)", ml))
            else:
                unsure.append(("kept (a new line names no module)", ml))
                emitted.append(ml)
        deleted(len(bb))
        out.append(strip_text("".join(emitted), others))
    return "".join(out)
