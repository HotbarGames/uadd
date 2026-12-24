"""Reads Wuber's texts for UADD_Wuber. Wuber is GPL-3.0-only: its English may stand in tracked files.

Wuber has a real language table: W.L[key], a key is the English text. The rows are the keys of Locales/ruRU.lua (live
rows and rows commented out; only the keys are read, never its Russian) joined with every use in the code:
  W.L["x"]                    key x (also through a file's own `local L = W.L`)
  W.LC("ctx", "text")         key "ctx: text"
  W.Lf("x", ...)              key x, the rest fills its slots
  W.Plural(n, "one", "many", ...)   keys one, many and "plural few: many"; n is slot 1
A key that stands in the code only as a plain string (a name table drawn with W.L[name]) is "by variable"; a key found
nowhere stays a row, marked "not seen in code". What each row knows (places, context, slots, plural trio, box) goes
into tools/wub_rules.py's INFO, by row key.

`python3 tools/wub_source.py`            the counts; `... rows`: the rows; `... left`: each key left out, with why;
`... odd`: keys used in code but not in the locale file, keys not seen in code, slots nobody could sort.
"""
import bisect
import re
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import hashtext as H  # noqa: E402
import lua_literals as LL  # noqa: E402
import wub_rules as R  # noqa: E402

FOLDER, TOC, KEYS_FILE = "Wuber", "Wuber.toc", "Locales/ruRU.lua"
FEW = "plural few: "
TOKEN = re.compile(r"""(?P<com>--\[(?P<cl>=*)\[.*?\](?P=cl)\]|--[^\n]*)|(?P<long>\[(?P<ll>=*)\[.*?\](?P=ll)\])
    |(?P<str>"(?:[^"\\\n]|\\.)*"|'(?:[^'\\\n]|\\.)*')|(?P<name>[A-Za-z_]\w*)|(?P<num>\d[\w.]*)
    |(?P<sym>\.\.\.|\.\.|==|~=|<=|>=|[^\s\w])""", re.X | re.S)
ESC = re.compile(r"\\(\d{1,3}|.)", re.S)
LETTER = {"n": "\n", "t": "\t", "r": "\r", "a": "\a", "b": "\b", "f": "\f", "v": "\v"}
KEYWORDS = {"local", "return", "then", "do", "end", "if", "else", "elseif", "function", "while", "for", "repeat", "until",
            "in", "break"}
OPEN, CLOSE = {"(", "[", "{"}, {")", "]", "}"}
# [W.L["a settings row"]] = W.L["words its search matches"]: the words are never drawn, the names must differ
ROWS_FILE = "UI/Settings/Rows.lua"
SEARCH_ROW = re.compile(r'\[W\.L\[("(?:[^"\\]|\\.)*")\]\] = W\.L\[("(?:[^"\\]|\\.)*")\]')


def addon_dir(arg=None):
    return LL.addon_dir(arg, FOLDER)


def version(addon):
    return LL.toc_version(addon, TOC)


def files(addon):
    return [f for f in LL.toc_files(addon, TOC) if not f.startswith("Locales/")]


def decode(raw):
    """The text of a Lua string literal, its \\ddd bytes read as UTF-8 ("\\194\\183" is a middle dot)."""
    if raw[0] == "[":
        n = raw.index("[", 1) + 1
        body = raw[n:-n]
        return body[1:] if body.startswith("\n") else body
    out, pos, body = b"", 0, raw[1:-1]
    for m in ESC.finditer(body):
        out += body[pos:m.start()].encode("utf-8")
        e, pos = m.group(1), m.end()
        out += bytes([int(e) & 255]) if e.isdigit() else LETTER.get(e, e).encode("utf-8")
    return (out + body[pos:].encode("utf-8")).decode("utf-8", "replace")


class Code:
    """One Lua file as tokens (kind, text, start, end), with the bracket pairs, the line numbers and the comments."""

    def __init__(self, text):
        self.text, self.t, self.comment = text, [], {}
        self.breaks = [m.start() for m in re.finditer("\n", text)]
        for m in TOKEN.finditer(text):
            if m.group("com"):
                self.comment[self.line(m.start())] = m.group("com").lstrip("-").strip()
                continue
            kind = next(k for k in ("long", "str", "name", "num", "sym") if m.group(k) is not None)
            self.t.append(("str" if kind == "long" else kind, m.group(0), m.start(), m.end()))
        self.pair, self.back, self.up, stack = {}, {}, [], []
        for i, (kind, v, *_) in enumerate(self.t):
            if kind == "sym" and v in CLOSE and stack:
                o = stack.pop()
                self.pair[o], self.back[i] = i, o
            self.up.append(stack[-1] if stack else None)       # the bracket this token stands in
            if kind == "sym" and v in OPEN:
                stack.append(i)

    def line(self, pos):
        return bisect.bisect_left(self.breaks, pos) + 1

    def at(self, i):
        return self.t[i][1] if 0 <= i < len(self.t) else None

    def slice(self, a, b):
        return re.sub(r"\s+", " ", self.text[self.t[a][2]:self.t[b - 1][3]]) if b > a else ""

    def args(self, i):
        """[(first token, one past the last)] of the arguments in the bracket at i."""
        end, out, a = self.pair.get(i, i + 1), [], i + 1
        for j in range(i + 1, end):
            if self.t[j][1] == "," and self.up[j] == i:
                out.append((a, j))
                a = j + 1
        return out + [(a, end)] if end > i + 1 else []

    def values(self, a, b):
        """The texts an argument may give: its literals (both sides of `c and "x" or "y"`, "a" .. "b" joined), not
        those it compares or passes to a call."""
        out, j, home = [], a, self.up[a] if a < b else None
        while j < b:
            if self.t[j][0] != "str":
                j += 1
                continue
            text, k, up, plain = decode(self.t[j][1]), j + 1, self.up[j], True
            while self.at(k) == ".." and k + 1 < b and self.t[k + 1][0] == "str":
                text += decode(self.t[k + 1][1])
                k += 2
            while up is not None and up != home:                # inside plain brackets only
                before = self.t[up - 1]
                plain = plain and self.at(up) == "(" and (before[0] == "sym" and before[1] not in CLOSE
                                                          or before[1] in ("and", "or", "not"))
                up = self.up[up]
            if plain and self.at(j - 1) not in ("==", "~=", "..") and self.at(k) not in ("==", "~=", ".."):
                out.append(text)
            j = k
        return out

    def chain(self, i):
        """The name chain that ends at token i: `f.head:SetText`; "" when no name stands there."""
        if i < 0 or self.t[i][0] != "name" or self.at(i) in KEYWORDS | {"and", "or", "not"}:
            return ""
        j = i
        while j >= 2 and self.at(j - 1) in (".", ":") and self.t[j - 2][0] == "name":
            j -= 2
        return self.slice(j, i + 1)

    def context(self, i):
        """Where the text at token i goes: "label= in T.Segmented", "f.head:SetText", "plan.title="; "" if not plain."""
        out, j, up = [], i - 1, self.up[i]
        for _ in range(6):
            while j >= 0 and j != up:                          # back along this level to what takes the value
                v = self.at(j)
                if self.t[j][0] == "sym" and v in CLOSE:
                    j = self.back.get(j, j)
                elif self.t[j][0] != "str" and (v == "," or v in KEYWORDS):
                    break
                elif v == "=":
                    name = self.chain(j - 1)
                    if name:
                        out.append(name + "=")
                    break
                j -= 1
            if up is None:
                break
            if self.at(up) == "(" and self.chain(up - 1):
                out.append(self.chain(up - 1))
                break
            j, up = up - 1, self.up[up]
        return " in ".join(dict.fromkeys(out[:1] + out[-1:]))


def uses(text):
    """[use] of the keys one Lua file asks for. A use: key, role (one, many, few or ""), line, ctx, args (the slots'
    expressions, None when the text is not formatted here), trio (one, many), meaning (W.LC's), comment."""
    c, out = Code(text), []
    alias = set(re.findall(r"\blocal (\w+) = W\.L\b(?!\s*[\[(.])", text))

    def add(i, key, role="", args=None, trio=None, meaning=None):
        line = c.line(c.t[i][2])
        out.append({"key": key, "role": role, "line": line, "ctx": c.context(i), "args": args, "trio": trio,
                    "meaning": meaning, "comment": c.comment.get(line, "")})

    def filled(i, end):
        """The slot values of the text at tokens i..end: `X:format(a)`, or `W.Format(X, a)`; else None."""
        if c.at(end) == ":" and c.at(end + 1) == "format":
            return [c.slice(*x) for x in c.args(end + 2)]
        up = c.up[i]
        if up is not None and c.at(up) == "(" and up == i - 1 and c.at(up - 1) in ("Format", "format"):
            return [c.slice(*x) for x in c.args(up)[1:]]
        return None

    for i, (kind, v, *_) in enumerate(c.t):
        if kind != "name" or c.at(i - 1) in (".", ":", "function"):
            continue
        j, name = i, v
        if v == "W" and c.at(i + 1) == ".":
            j, name = i + 2, "W." + (c.at(i + 2) or "")
        opened = j + 1
        a = c.args(opened) if opened in c.pair else None
        if not a:
            continue
        end = c.pair[opened] + 1
        if c.at(opened) == "[":
            for key in c.values(*a[0]) if name == "W.L" or name in alias else ():
                add(i, key, args=filled(i, end))
        elif name == "W.LC" and len(a) > 1:
            for ctx in c.values(*a[0]):
                for key in c.values(*a[1]):
                    add(i, f"{ctx}: {key}", args=filled(i, end), meaning=ctx)
        elif name == "W.Lf":
            for key in c.values(*a[0]):
                add(i, key, args=[c.slice(*x) for x in a[1:]])
        elif name == "W.Plural" and len(a) > 2:
            rest = [c.slice(*a[0])] + [c.slice(*x) for x in a[3:]]
            for trio in zip(c.values(*a[1]), c.values(*a[2])):
                for key, role in ((trio[0], "one"), (FEW + trio[1], "few"), (trio[1], "many")):
                    add(i, key, role, rest, trio)
    return out


def literals(text):
    """{text: first line} of every string literal of one file (a key a variable may hold)."""
    out, c = {}, Code(text)
    for kind, v, start, _ in c.t:
        if kind == "str":
            out.setdefault(decode(v), c.line(start))
    return out


def locale_keys(text):
    """{key: the file its group names} of Locales/ruRU.lua, live rows and commented ones, in its order."""
    out, group = {}, ""
    for line in text.split("\n"):
        m = re.match(r"-- ([A-Z]\w*(?:/\w+)+\.lua)", line)
        group = m.group(1) if m else group
        m = re.match(r'\s*(?:--\s*)?L\[("(?:[^"\\]|\\.)*"|\'(?:[^\'\\]|\\.)*\')\]\s*=', line)
        if m:
            out.setdefault(decode(m.group(1)), group)
    return out


def read(addon):
    """({key: info}, locale keys). info: places [(file, line)], uses (each with its file), listed (in the locale file),
    seen ("use", "name": only as a plain string, or "")."""
    addon = Path(addon)
    listed = locale_keys((addon / KEYS_FILE).read_text(encoding="utf-8"))
    if not listed:
        raise SystemExit(f"{addon / KEYS_FILE} gives no key: its shape changed")
    found, words = {}, {}
    for f in files(addon):
        text = (addon / f).read_text(encoding="utf-8")
        for u in uses(text):
            info = found.setdefault(u["key"], {"places": [], "uses": [], "seen": "use"})
            info["places"].append((f, u["line"]))
            info["uses"].append({**u, "file": f})
        for en, line in literals(text).items():
            words.setdefault(en, []).append((f, line))
    for key, group in listed.items():
        if key not in found:
            where = words.get(key, [])
            found[key] = {"places": where or ([(group, 0)] if group else []), "uses": [], "seen": "name" if where else ""}
    meanings = {k[len(u["meaning"]) + 2:] for k, i in found.items() for u in i["uses"] if u["meaning"]}
    for key, info in found.items():
        info["listed"] = key in listed
        info["twin"] = key in meanings
    path = addon / ROWS_FILE
    for a, b in SEARCH_ROW.findall(path.read_text(encoding="utf-8")) if path.is_file() else ():
        found[decode(a)]["label"] = True
        found[decode(b)]["search"] = all(u["file"] == ROWS_FILE for u in found[decode(b)]["uses"])
    return found, listed


def source(addon):
    """(rows, why). rows: (key, English, batch, [(file, line)], note) in batch order; why: {reason: count}."""
    addon = Path(addon)
    if not (addon / TOC).is_file() or not (addon / KEYS_FILE).is_file():
        return [], {}
    found, _ = read(addon)
    kept, why, names = {}, {}, {}
    R.LEFT.clear()
    for en, info in found.items():
        reason = R.left_out(en, info)
        if reason:
            why[reason] = why.get(reason, 0) + 1
            R.LEFT[en] = reason
            continue
        kept[en] = info
        key = "Code." + H.djb2(en)
        if names.setdefault(key, en) != en:
            raise SystemExit(f"{key} names two keys of Wuber: {names[key]!r} and {en!r} (UADD/HashTwins.lua, lesson 92)")
    R.learn({key: (en, kept[en]) for key, en in names.items()})
    return R.batches(names), why


def main(argv):
    what = argv[1] if len(argv) > 1 else "counts"
    if what not in ("counts", "rows", "left", "odd") or len(argv) > 2:
        print(__doc__)
        return 2
    rows, why = source(addon_dir())
    import drift_wub
    drift_wub.report(what, rows, why)
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
