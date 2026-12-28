"""One Lua file of an addon as tools/extract_chat_keys.py reads it: its calls, its reads of the word table, and where the
value of a variable, a field or a parameter comes from. Standard library only; writes nothing."""
import bisect
import re
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import chat_key_sums  # noqa: E402
import extract_questie_chat as eqc  # noqa: E402

# Libraries sit each in a folder of its own (Libs/AceGUI-3.0/); a file straight in Libs/ is the addon's own code
# (RareScanner/Core/Libs/RSLogger.lua prints for all of RareScanner). Word tables print nothing.
SKIP = re.compile(r"(^|/)(([Ll]ibs?|ExternalLibs|embeds)/[^/]+|\w*[Ll]ocales?|[Ll]ocalization)/"
                  r"|(^|/)[Ll]ocal[a-z]*([.-][\w-]+)?\.lua$")
STRING = {"format", "gsub", "sub", "upper", "lower", "trim", "rep"}      # text:format(...)
ALL = -0.5                                                               # every argument of a call (File.at_places)
NUMBERS = {"abs", "floor", "ceil", "max", "min", "tonumber", "strlen", "type"}      # calls that give no text back


def last(name):
    return re.split("[.:]", name)[-1]


class File(eqc.File):
    """A file with its calls: eqc.File, the ways a line takes to the chat here, and an index of its names."""

    def __init__(self, rel, text, words=("L",)):
        super().__init__(rel, text)
        self.words = words
        t = self.toks
        for call, i, j in list(self.calls):                              # pcall(f, x) is a call of f
            k = i + 1
            while call in ("pcall", "securecallfunction") and t[k][0] == "name" and t[k + 1][1] in (".", ":"):
                k += 2
            if call in ("pcall", "securecallfunction") and t[k][0] == "name" and t[k + 1][1] == ",":
                self.calls.append((eqc.chain(t, k), k + 1, j))
        self.calls.sort(key=lambda c: c[1])
        self.at = [c[1] for c in self.calls]
        self.where, self.memo, self.homes, self.funcs = {}, {}, {}, self.bodies()
        for i, tok in enumerate(self.toks):
            if tok[0] == "name":
                self.where.setdefault(tok[1], []).append(i)
        self.fields = set(self.find_fields())
        self.sums = list(chat_key_sums.sums(t))

    def dead(self, a, b):
        """The tokens between two tokens that give no text: a number in a sum, a word compared, a list counted."""
        out = set()
        for _, x, y in self.sums[bisect.bisect_left(self.sums, (a,)):bisect.bisect_left(self.sums, (b,))]:
            out.update(range(max(x, a), min(y, b) + 1))
        for call, i, j in self.inside(a, b):
            if last(call) in NUMBERS:
                out.update(range(i, j + 1))
        return out

    def params(self, a):
        """The parameters, in order, of the function whose list ends at token a."""
        j = a
        while self.toks[j][1] != "(":
            j -= 1
        return [x[1] for x in self.toks[j:a] if x[0] == "name" or x[1] == "..."]

    def passes(self, a, b):
        """Which arguments the function (a, b) gives back (a set of numbers; from "..." on: a half number)."""
        if (a, b) not in self.memo:
            got = {n for p, q in self.returns(a, b) for n in self.comes(p, q, a, b)}
            self.memo[a, b] = {n - 0.5 if p == "..." else n for n, p in enumerate(self.params(a)) if p in got}
        return self.memo[a, b]

    def parts(self, i, j):
        """(first, last) of each argument of the call whose brackets are at i and j."""
        t, k, at = self.toks, i + 1, i + 1
        while k <= j:
            if k == j or t[k][:2] == ("op", ","):
                yield at, k
                at = k + 1
            elif t[k][0] == "op" and t[k][1] in "([{":
                k = eqc.closing(t, k)
            elif t[k][:2] == ("name", "function"):
                k = next((y for x, y, _ in self.funcs if x == k), k)
            k += 1

    def find_fields(self):
        """The names that are a table's keys: { name = value }."""
        t, open_ = self.toks, []
        for i, tok in enumerate(t):
            if tok[0] == "op" and tok[1] in "([{" or tok[:2] == ("name", "function"):
                open_.append(tok[1])
            elif tok[0] == "op" and tok[1] in ")]}" or tok[1] in eqc.CLOSE and tok[0] == "name":
                if open_:
                    open_.pop()
            elif tok[0] == "name" and tok[1] in eqc.OPEN:
                open_.append(tok[1])
            elif tok[0] == "name" and open_ and open_[-1] == "{" and t[i - 1][1] in ("{", ",", ";"):
                yield i

    def at_places(self, call, i, j, places):
        """(first, last) of the arguments of a call at these places; self counts as one (0), a half number is "that and on"."""
        if ALL in places:
            yield i, j
        else:
            for n, (x, y) in enumerate(self.parts(i, j) if places else (), ":" in call):
                if n in places or any(p % 1 and p < n for p in places):
                    yield x, y

    def names(self, a, b, off=None):
        """The variables between two tokens whose value goes on: not a length (#list), not a table's key; text:format(..)
        is still the text."""
        t, off = self.toks, self.dead(a, b) if off is None else off
        return {t[i][1] for i in range(a, b) if t[i][0] == "name" and t[i][1] not in eqc.KEYWORDS and i not in self.fields
                and i not in off and t[i][1] not in self.words
                and t[i - 1][1] not in (".", ":", "#") and (t[i + 1][1] not in ("(", ".", ":") or t[i + 1][1] == ":"
                                                            and t[i + 2][1] in STRING and t[i + 3][1] == "(")}

    def kept(self, a, b, off=()):
        """The fields read between two tokens: x.name, not a call, not on the way to one."""
        t = self.toks
        return {t[i][1] for i in range(a, b) if t[i][0] == "name" and t[i - 1][:2] == ("op", ".") and t[i - 2][1] not in self.words
                and i not in off
                and t[i + 1][1] not in ("(", ".", ":", "[")}

    def puts(self):
        """(field, first, last) of each value a field gets: x.name = v, { name = v }, insert(x.name, v)."""
        t = self.toks
        for i in range(2, len(t) - 2):
            if t[i][0] != "name":
                continue
            if t[i + 1][:2] == ("op", "=") and (t[i - 1][:2] == ("op", ".") or i in self.fields):
                j = i + 2
                if i in self.fields:                                     # up to the table's next comma
                    while j < len(t) and t[j][1] not in (",", ";", "}"):
                        j = eqc.closing(t, j) + 1 if t[j][0] == "op" and t[j][1] in "([{" else j + 1
                    yield t[i][1], i + 2, j
                else:
                    yield t[i][1], j, self.line_end(j)
            elif t[i - 1][:2] == ("op", ".") and t[i + 1][1] == ",":
                k = i
                while k > 2 and t[k - 1][:2] == ("op", "."):
                    k -= 2
                if t[k - 1][1] == "(" and t[k - 2][1] in ("insert", "tinsert"):
                    yield t[i][1], i + 1, eqc.closing(t, k - 1)

    def inside(self, a, b):
        """The calls whose bracket stands between two tokens."""
        return self.calls[bisect.bisect_left(self.at, a):bisect.bisect_right(self.at, b)]

    def reads(self, a, b):
        """(key or None, token) of each read of the word table between two tokens."""
        t, spots = self.toks, sorted(i for w in self.words for i in self.where.get(w, []))
        for i in spots[bisect.bisect_left(spots, a):bisect.bisect_right(spots, b)]:
            if i + 3 < len(t) and t[i + 1][:2] in (("op", "["), ("op", "(")) and not self.defines(i):
                ends_it = (",", ")") if t[i + 1][1] == "(" else ("]",)
                yield (t[i + 2][1] if t[i + 2][0] == "str" and t[i + 3][1] in ends_it else None), i
            elif i + 2 < len(t) and t[i + 1][:2] == ("op", ".") and t[i + 2][0] == "name":
                yield t[i + 2][1], i

    def place(self, i):
        """(function, which one) when token i is a parameter of the function around it, for L[parameter]; else nothing."""
        t = self.toks
        for fn, params, a, b in sorted(self.functions, key=lambda x: x[3] - x[2]):
            if a <= i <= b and t[i][1] in params:
                return fn, self.params(a).index(t[i][1])
        return None

    def given(self, i, all_files):
        """The keys such a parameter gets: the words in quotes its callers give there."""
        fn, at = self.place(i) or (None, 0)
        return {k for f in all_files if fn and (last(fn) != fn or f is self) for call, x, y in f.calls if call == fn
                for k in f.argument(x, y, at)}

    def comes(self, i, j, a, b):
        """The variables between two tokens and those they are made of inside the function (a, b): a local built from a
        parameter (text = format("%s", message)), a loop over it (for line in string.gmatch(message, ...)). "..." is one."""
        def got(x, y):
            return self.names(x, y) | {t[1] for t in self.toks[x:y] if t[:2] == ("op", "...")}
        found, new = set(), got(i, j)
        while new:
            found |= new
            new = {n for name in new for x, y in self.values(name, i) if a <= x <= b for n in got(x, y)} - found
        return found

    def argument(self, a, b, at):
        """The text in quotes that is argument number `at` of a call, or nothing."""
        t, j, n = self.toks, a, 0
        while j <= b:
            if n == at and t[j][0] == "str" and t[j - 1][1] in ("(", ",") and t[j + 1][1] in (",", ")"):
                return [t[j][1]]
            if t[j][:2] == ("op", ","):
                n += 1
            elif j > a and t[j][0] == "op" and t[j][1] in "([{":
                j = eqc.closing(t, j)
            j += 1
        return []

    def bodies(self):
        """(first, last, parameters) of every function, named or not; the whole file last."""
        t, open_, out = self.toks, [], []
        for i, tok in enumerate(t):
            if tok[0] != "name":
                continue
            if tok[1] in eqc.OPEN:
                params = set()
                if tok[1] == "function":
                    j = i + 1
                    while t[j][1] != "(":
                        j += 1
                    params = {x[1] for x in t[j:eqc.closing(t, j)] if x[0] == "name"}
                open_.append((tok[1], i, params))
            elif tok[1] in eqc.CLOSE and open_:
                kind, at, params = open_.pop()
                if kind == "function":
                    out.append((at, i, params))
        return sorted(out, key=lambda b: b[1] - b[0]) + [(0, len(t), set())]

    def scope(self, name, at):
        """The innermost function (first, last) around a token where the variable is a parameter or a local; else the file."""
        if name not in self.homes:
            homes = {(a, b) for a, b, params in self.funcs if name in params}
            homes |= {self.owner(i) for i in self.where.get(name, []) if self.is_local(i)}
            self.homes[name] = sorted(homes, key=lambda h: h[1] - h[0])
        return next(((a, b) for a, b in self.homes[name] if a <= at <= b), (0, len(self.toks)))

    def owner(self, i):
        return next((a, b) for a, b, _ in self.funcs if a <= i <= b)

    def is_local(self, i):
        t = self.toks
        while i > 1 and t[i - 1][1] == "," and t[i - 2][0] == "name":
            i -= 2
        return i > 0 and t[i - 1][:2] in (("name", "local"), ("name", "for"))

    def values(self, name, at):
        """(first, last) token of each value a variable read at a token gets: set, put in as a list, walked, one of many."""
        key = (name, self.scope(name, at))
        if key not in self.memo:
            self.memo[key] = list(self.find_values(name, *key[1]))
        return self.memo[key]

    def find_values(self, name, a, b):
        t = self.toks
        for i in self.where.get(name, []):
            if not a <= i <= b or self.scope(name, i) != (a, b):    # another one of that name
                continue
            if i + 2 >= len(t) or i in self.fields or i and t[i - 1][1] in (".", ":"):
                continue
            j = i + 1
            if t[j][:2] == ("op", "["):                                  # list[#list + 1] = value
                j = eqc.closing(t, j) + 1
                if j + 1 < len(t) and t[j][:2] == ("op", "="):
                    yield j + 1, self.line_end(j + 1)
            elif i > 1 and t[i - 1][1] == "(" and t[i - 2][1] in ("insert", "tinsert"):
                yield i + 1, eqc.closing(t, i - 1)
            else:                                                        # name = v; a, name = f(); for _, name in x do
                while j + 2 < len(t) and t[j][:2] == ("op", ",") and t[j + 1][0] == "name":
                    j += 2
                if t[j][:2] == ("name", "in"):
                    k = j
                    while k < len(t) and t[k][:2] != ("name", "do"):
                        k += 1
                    yield j + 1, k
                elif t[j][:2] == ("op", "="):
                    yield j + 1, self.line_end(j + 1)

    def line_end(self, i):
        """The first token after the statement at i: names() leaves it out."""
        t, j, glue = self.toks, i, ("..", "and", "or", ",")
        while j < len(t):
            if t[j][0] == "op" and t[j][1] in "([{":
                j = eqc.closing(t, j)
            j += 1
            if j < len(t) and t[j][2] > t[j - 1][2] and t[j][1] not in glue and t[j - 1][1] not in glue + ("=",):
                break
        return min(j, len(t) - 1)

    def returns(self, a, b):
        spots = self.where.get("return", [])
        for i in spots[bisect.bisect_left(spots, a):bisect.bisect_right(spots, b)]:
            if i + 1 < b:
                yield i + 1, min(self.line_end(i + 1), b)


def files(root, folders, words=("L",)):
    if isinstance(folders, str):
        folders = sorted(p.name for p in Path(root).glob(folders))
    for folder in folders:
        for path in sorted((Path(root) / folder).rglob("*.lua")):
            rel = path.relative_to(root).as_posix()
            if not SKIP.search(rel):
                yield File(rel, path.read_text(encoding="utf-8", errors="replace"), words)
