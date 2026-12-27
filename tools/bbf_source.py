"""Reads BetterBlizzFrames's texts for UADD_BetterBlizzFrames. BetterBlizzFrames is all rights reserved (its TOC says so).

Nothing here names its English. The rows are:
- the values of its locale table (LOCALE) whose key a file of the Forever TOC reads: L["Key"], L.Key, a key built from
  pieces (L["Prefix_" .. x], matched as a pattern), or, in a file that reads L by a variable, a key that stands there
  as a string of its own in a table;
- the drawn literals of tools/bbf_rules.py's PICKED (by hash), and GLUED (the line its code builds around a name).
Left out: reads inside the "what changed" blocks (NEWS, lesson 43), STAY_KEYS, keys no loaded file reads.
`python3 tools/bbf_source.py` prints the rows; `loose` the drawn-place literals with no verdict in the rules;
`unused` the keys no loaded file reads (for a look, never into a tracked file).
"""
import re
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import hashtext as H  # noqa: E402
import key_text as K  # noqa: E402
import lua_literals as LL  # noqa: E402
import luatok  # noqa: E402
import news_texts as N  # noqa: E402
import bbf_rules as R  # noqa: E402
from bbf_reader import Reader  # noqa: E402

FOLDER, TOC = "BetterBlizzFrames", "BetterBlizzFrames_Camelot.toc"
LOCALE = "locales/enUS.lua"
FILES_OUT = ("libs/", "Libs/", "locales/", "Locales/")
STR = luatok.STR
DRAWN = {"SetText", "AddLine", "AddDoubleLine", "Print", "AddMessage", "SetTitle", "SetFormattedText"}
DRAWN_FIELDS = {"text=", "label=", "tooltip=", "title=", "desc=", "tooltipTitle="}


def addon_dir(arg=None):
    return LL.addon_dir(arg, FOLDER)


def version(addon):
    return LL.toc_version(addon, TOC)


def files(addon):
    return [f for f in LL.toc_files(addon, TOC) if f.endswith(".lua") and not f.startswith(FILES_OUT)]


def key_of(en):
    return "Code." + H.djb2(en)


def locale(addon):
    """{L key: English} of the locale file; the last line of a key wins, as in Lua."""
    t, out = list(luatok.tokens(luatok.read(Path(addon) / LOCALE))), {}
    for i in range(len(t) - 5):
        if [x[1] for x in t[i:i + 2]] == ["L", "["] and t[i + 2][0] == STR and [x[1] for x in t[i + 3:i + 5]] == ["]", "="] \
                and t[i + 5][0] == STR:
            text, j = t[i + 5][1], i + 6
            while j + 2 < len(t) and t[j][1] == "." and t[j + 1][1] == "." and t[j + 2][0] == STR:
                text, j = text + t[j + 2][1], j + 3
            out[t[i + 2][1]] = text
    return out


def lines_of(addon, f):
    return (Path(addon) / f).read_text(encoding="utf-8-sig", errors="replace").split("\n")


def block(lines, start):
    """(first, last) line of the block whose first line's code starts with `start`, to the `end` at its indent."""
    for i, line in enumerate(lines):
        if line.strip().startswith(start):
            stop = line[:len(line) - len(line.lstrip())] + "end"
            for j in range(i + 1, len(lines)):
                if lines[j].rstrip() == stop:
                    return i + 1, j + 1
            return None
    return None


def functions(lines):
    """[(first line, last line, name)] of a file's top-level functions."""
    out = []
    for i, line in enumerate(lines, 1):
        m = re.match(r"(?:local )?function (?:[\w.]+[.:])?(\w+)\s*\(", line)
        if m:
            end = next((j for j in range(i, len(lines)) if lines[j].rstrip() == "end"), len(lines) - 1)
            out.append((i, end + 1, m.group(1)))
    return out


def places(addon, en):
    """({L key: [(group, file, line, page, role, letters or None, glued)]}, [(file, code) news blocks not found])."""
    out, lost = {}, []
    for f in files(addon):
        lines, rd = lines_of(addon, f), Reader(Path(addon) / f)
        funcs = functions(lines) if f == R.GUI else []
        news = []
        for nf, start in R.NEWS:
            if nf == f:
                b = block(lines, start)
                news.append(b) if b else lost.append((nf, start))
        in_news = lambda n: any(a <= n <= b for a, b in news)  # noqa: E731,B023
        by_var = any(k is None and p is None for k, p, *_ in rd.reads)

        def add(key, line, role, letters=None, glued=False):
            func = next((name for a, b, name in funcs if a <= line <= b), None)  # noqa: B023
            g = R.group_of(f, func)  # noqa: B023
            page = R.area(g) if g <= len(R.PAGES) or f == R.GUI else f  # noqa: B023
            out.setdefault(key, []).append((g, f, line, page, role, letters, glued))  # noqa: B023
        for key, pattern, line, role, recv, glued in rd.reads:
            if in_news(line):
                continue
            if key is not None:
                if key in en:
                    add(key, line, role, rd.button(recv, line) if recv and role == "text" else None, glued)
            elif pattern is not None:
                for k in en:
                    if pattern.fullmatch(k):
                        add(k, line, role, None, glued)
        if by_var:
            read_at = {(k, line) for k, _, line, *_ in rd.reads}
            for v, line in rd.strings:
                if v in en and (v, line) not in read_at and not in_news(line):
                    add(v, line, "text of a list or table")
    return out, lost


def boxes(key, en, names, spots):
    for _g, _f, _line, page, role, letters, _glued in spots:
        if letters:
            R.box(key, en, letters)
        elif role == "checkbox" and page in R.CHECKBOX:
            R.box(key, en, R.CHECKBOX[page])
        elif role.startswith("slider") and page in R.SLIDER:
            R.box(key, en, R.SLIDER[page])
    if any(R.GRID.fullmatch(n) for n in names):
        R.box(key, en, R.GRID_LETTERS)
    if R.ALIGN & set(names):
        R.box(key, en, R.ALIGN_LETTERS)


def note(key, names, spots):
    """The row's context: L keys, up to three places, what its slots hold, its letter limit."""
    seen = []
    for _g, f, line, page, role, letters, glued in spots:
        what = f"{page}: " + ("button" if letters else role) + (", glued to other text" if glued else "")
        if role != "compared" and what not in [s[0] for s in seen]:
            seen.append((what, f"{f.split('/')[-1]}:{line}"))
    parts = ["L " + ", ".join(names[:4]) + (f" +{len(names) - 4}" if len(names) > 4 else "")] if names else []
    parts += [f"{w} ({at})" for w, at in seen[:3]] + ([f"+{len(seen) - 3} more"] if len(seen) > 3 else [])
    held = next((R.SORTS_KEY[n][1] for n in names if n in R.SORTS_KEY), "")
    parts += [R.GLUES[n] for n in names if n in R.GLUES]
    return "; ".join(parts + (["slots: " + held] if held else []) + ([f"box {R.BOX[key]}"] if key in R.BOX else []))


def literals(addon):
    """[(key, English, file, line, where)] of the PICKED and GLUED literals found in their files."""
    out = []
    want = {(f, k): where for k, (f, where) in R.PICKED.items()}
    glued = {(f, k): (line, letters, where) for k, (f, line, letters, where) in R.GLUED.items()}
    for f in {x[0] for x in (*want, *glued)}:
        if not (Path(addon) / f).is_file():
            continue
        for kind, v, line in luatok.tokens(luatok.read(Path(addon) / f)):
            if kind != STR:
                continue
            k = key_of(v)
            if (f, k) in want:
                out.append((k, v, f, line, want[f, k]))
            if (f, k) in glued:
                form, letters, where = glued[f, k]
                whole = form.replace("{}", v.replace("%", "%%"))
                R.SORTS[key_of(whole)] = letters
                out.append((key_of(whole), whole, f, line, where))
    return out


def source(addon):
    """(rows, why). rows: (key, English, batch, [(file, line)], note) in batch order; why: {reason: count}."""
    addon = Path(addon)
    if not (addon / TOC).is_file():
        return [], {}
    en, why, found = locale(addon), {}, {}
    R.SORTS.clear()
    R.BOX.clear()
    used, _lost = places(addon, en)

    def out(reason):
        why[reason] = why.get(reason, 0) + 1
    for k, text in en.items():
        kept, reason = R.keep(text)
        if k not in used:
            out("key no loaded file reads (or only its news)")
        elif k in R.STAY_KEYS:
            out("stays English: " + R.STAY_KEYS[k])
        elif not kept:
            out(reason)
        else:
            names, spots = found.setdefault(key_of(text), (text, [], []))[1:]
            names.append(k)
            spots += used[k]
            letters = R.SORTS_KEY.get(k, ("",))[0]
            if letters and R.SORTS.setdefault(key_of(text), letters) != letters:
                raise SystemExit(f"L {k}: its text is another key's too, with other slot letters")
    for k, text, f, line, where in literals(addon):
        g = R.group_of(f, next((n for a, b, n in functions(lines_of(addon, f)) if a <= line <= b), None))
        found.setdefault(k, (text, [], []))[2].append((g, f, line, R.area(g) if f == R.GUI else f, where, None, False))
    order, rows = {f: i for i, f in enumerate(files(addon))}, []
    for key, (text, names, spots) in found.items():
        spots.sort(key=lambda s: (s[0], order[s[1]], s[2]))
        boxes(key, text, names, spots)
        rows.append([key, text, spots[0][0], list(dict.fromkeys((s[1], s[2]) for s in spots)), note(key, names, spots)])
    kept_rows = N.drop(rows)
    if len(kept_rows) < len(rows):
        why["news"] = len(rows) - len(kept_rows)
    return R.split(sorted(kept_rows, key=lambda r: (r[2], order[r[3][0][0]], r[3][0][1]))), why


def loose(addon):
    """[(key, English, file, line, place)]: literals of a drawn place with words in them and no verdict in the rules."""
    texts, out = locale(addon), []
    en = {texts[k] for k in places(addon, texts)[0]} | set(texts)
    known = set(R.PICKED) | set(R.GLUED) | set(R.STAY_LIT)
    for f in files(addon):
        news = [b for b in (block(lines_of(addon, f), s) for nf, s in R.NEWS if nf == f) if b]
        for v, line, left, ctx in LL.literals(Path(addon) / f):
            words = K.LATIN_WORD.search(K.SPECIAL.sub("", v))
            if (ctx in DRAWN or ctx in DRAWN_FIELDS or f == R.GUI and ctx in R.ROLES) and not left and words and key_of(v) not in known and v not in en \
                    and not any(a <= line <= b for a, b in news):
                out.append((key_of(v), v, f, line, ctx))
    return out


if __name__ == "__main__":
    mode = sys.argv[1] if len(sys.argv) > 1 else "rows"
    a = addon_dir(sys.argv[2] if len(sys.argv) > 2 else None)
    if mode == "loose":
        for r in loose(a):
            print(r[2], r[3], r[0], r[4], repr(r[1])[:110])
    elif mode == "unused":
        texts = locale(a)
        print(" ".join(k for k in texts if k not in places(a, texts)[0]))
    elif mode == "rows":
        rs, w = source(a)
        for r in rs:
            print(r[2], r[0], repr(r[1])[:80], r[4])
        print(R.BATCHES, w)
    else:
        sys.exit("rows, loose or unused, then the addon's folder")
