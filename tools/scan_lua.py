"""Lua reading for tools/scan_addon.py: comments and strings masked, tokens with offsets, a walk that knows each
token's brackets (the call it is an argument of, the table key it is the value of) and its function depth.

LuaFile(text).toks is a list of Tok(kind, val, s, e): kind NAME, STR, NUM or SYM; a STR's val is its raw body.
The arrays they are kept in: tools/scan_toks.py.
Standard library only.
"""
import bisect
import re
from array import array

from scan_toks import (IS_NAME, IS_NUM, IS_STR, IS_SYM, NAME, NUM, STR, SYM, Frames, Pairs, Tok,  # noqa: F401
                       Toks)

KEYWORDS = {"and", "break", "do", "else", "elseif", "end", "false", "for", "function", "goto", "if", "in", "local",
            "nil", "not", "or", "repeat", "return", "then", "true", "until", "while"}
CAPS = re.compile(r"[A-Z][A-Z0-9]*(?:_[A-Z0-9]+)+|[A-Z]{2,}[0-9]*")
TOKRE = re.compile(r"(\s+)|([A-Za-z_]\w*)|(0[xX][0-9A-Fa-f.]+|\d[\d.]*(?:[eE][-+]?\d+)?)|(\"[ \n]*\"|'[ \n]*')"
                   r"|(\[(=*)\[[ \n]*\]\6\])|(==|~=|<=|>=|\.\.\.|\.\.|::|//|<<|>>)|(.)", re.S)
CODES = re.compile(r"\|c[0-9A-Fa-fnN][0-9A-Za-z_:]{0,40}?(?=[^0-9A-Za-z_:]|$)|\|c[0-9A-Fa-f]{8}|\|r|\|n|\|T[^|]*\|t"
                   r"|\|A[^|]*\|a|\|H[^|]*\|h|\|h|%[-+ #0-9.]*[sdifxXgq%]|\\[ntr]")


def _long(text, i):
    j = i + 1
    while j < len(text) and text[j] == "=":
        j += 1
    return j - i - 1 if j < len(text) and text[j] == "[" else -1


OPENS = re.compile(r"--|[\"'\[]")
BLANK = re.compile(r"[^\n]+")


def mask(text):
    """(code, bare): comments blanked in both; string bodies blanked too in bare. Newlines and lengths kept."""
    code, bare = [], []
    i = done = 0
    n = len(text)

    def blank(a, b, both):
        nonlocal done
        gap = BLANK.sub(lambda m: " " * len(m.group()), text[a:b])
        code.extend((text[done:a], gap if both else text[a:b]))
        bare.extend((text[done:a], gap))
        done = max(a, b)
    while i < n:
        m = OPENS.search(text, i)
        if not m:
            break
        i = m.start()
        c = text[i]
        if text.startswith("--", i):
            lvl = _long(text, i + 2) if text.startswith("[", i + 2) else -1
            end = text.find("]" + "=" * lvl + "]", i) if lvl >= 0 else text.find("\n", i)
            end = n if end < 0 else end + (lvl + 2 if lvl >= 0 else 0)
            blank(i, end, True)
            i = end
        elif c in "\"'":
            j = i + 1
            while j < n and text[j] != c and text[j] != "\n":
                j += 2 if text[j] == "\\" else 1
            blank(i + 1, min(j, n), False)
            i = j + 1
        elif c == "[" and _long(text, i) >= 0:
            lvl = _long(text, i)
            end = text.find("]" + "=" * lvl + "]", i)
            end = n if end < 0 else end
            blank(i + lvl + 2, end, False)
            i = end + lvl + 2
        else:
            i += 1
    code.append(text[done:])
    bare.append(text[done:])
    return "".join(code), "".join(bare)


def caps(name):
    return bool(CAPS.fullmatch(name)) and sum(ch.isalpha() for ch in name) >= 2


def letters(s):
    """True when a string body has real words: 2+ letters in a row once colour, link and format codes are out."""
    return re.search(r"[A-Za-z]{2}", CODES.sub(" ", s)) is not None


class LuaFile:
    def __init__(self, text):
        self.text = text
        self.code, self.bare = mask(text)
        self.nl = array("i", (m.start() for m in re.finditer("\n", text)))
        self.toks = Toks()
        same, code = {}, self.code  # one string object per word, however often it comes
        kind, val, start, end = (x.append for x in (self.toks.kinds, self.toks.vals, self.toks.ss, self.toks.es))
        for m in TOKRE.finditer(self.bare):
            g = m.lastindex
            if g == 1:
                continue
            s, e = m.span()
            if g == 2:
                k, v = IS_NAME, m.group()
            elif g == 3:
                k, v = IS_NUM, m.group()
            elif g == 4:
                k, v = IS_STR, code[s + 1:e - 1]
            elif g == 5:
                lv = len(m.group(6)) + 2
                k, v = IS_STR, code[s + lv:e - lv]
            else:
                k, v = IS_SYM, m.group()
            kind(k)
            val(same.setdefault(v, v))
            start(s)
            end(e)
        self._walk()

    def line(self, i):
        """1-based line of token i."""
        return bisect.bisect_right(self.nl, self.toks.ss[i]) + 1

    def v(self, i):
        return self.toks.vals[i] if 0 <= i < len(self.toks.vals) else None

    def is_sym(self, i, s):
        t = self.toks
        return 0 <= i < len(t.vals) and t.kinds[i] == IS_SYM and t.vals[i] == s

    def src(self, a, b, width=40):
        """Code of tokens a..b-1 with string bodies blanked (no addon English), whitespace folded, cut to width."""
        if a >= b:
            return ""
        t = " ".join(self.bare[self.toks.ss[a]:self.toks.es[b - 1]].split())
        t = re.sub(r"\"\s*\"|'\s*'|\[=*\[\s*\]=*\]", '""', t)
        return t if len(t) <= width else t[:width - 3] + "..."

    def chain_start(self, i):
        """Start index of the name chain that ends just before token i (a.b:c, x[1], f(...).y)."""
        kinds, vals, j = self.toks.kinds, self.toks.vals, i - 1
        while j >= 0:
            k, v = kinds[j], vals[j]
            if k == IS_NAME and v not in KEYWORDS:
                if j > 0 and vals[j - 1] in (".", ":") and kinds[j - 1] == IS_SYM:
                    j -= 2
                    continue
                return j
            if k == IS_SYM and v in (")", "]") and j in self.open_of:
                j = self.open_of[j] - 1
                continue
            return j + 1
        return 0

    def _walk(self):
        """Per token: frames (innermost last: [kind, open index, callee chain, arg no, key, owner]) and depth
        (how many function bodies it is in: 0 runs at load)."""
        kinds, vals, n = self.toks.kinds, self.toks.vals, len(self.toks)
        self.close, self.open_of, self.depth, self.frames = Pairs(n), Pairs(n), array("i"), Frames()
        opens, blocks, bodies, fr = [], [], 0, self.frames
        for i, (k, v) in enumerate(zip(kinds, vals)):
            if k != IS_SYM:
                continue
            if v in ("(", "[", "{"):
                opens.append(i)
            elif v in (")", "]", "}") and opens:
                o = opens.pop()
                self.close.to[o], self.open_of.to[i] = i, o
        now = 0  # the state of the innermost open bracket
        for i, (k, v) in enumerate(zip(kinds, vals)):
            if k == IS_NAME:
                if v in ("function", "if", "do", "repeat"):
                    blocks.append(v)
                    bodies += v == "function"
                elif v in ("end", "until") and blocks:
                    bodies -= blocks.pop() == "function"
                elif now and vals[i + 1:i + 2] == ["="] and fr.opened[fr.bracket[now]][0] == "{" \
                        and self.is_sym(i + 1, "=") and self.v(i - 1) in ("{", ",", ";"):
                    now = self._key(now, v)
            elif k == IS_STR:
                if (now and fr.opened[fr.bracket[now]][0] == "{" and self.is_sym(i - 1, "[") and self.is_sym(i + 1, "]")
                        and self.is_sym(i + 2, "=")):
                    now = self._key(now, v)
            elif k == IS_SYM:
                if v in ("(", "{", "["):
                    callee = owner = None
                    pk, pv = (kinds[i - 1], vals[i - 1]) if i else (None, None)
                    if v != "[" and (pk == IS_NAME and pv not in KEYWORDS or pk == IS_SYM and pv in (")", "]")):
                        a = self.chain_start(i)
                        if a == 0 or vals[a - 1] != "function":
                            callee = self.src(a, i, 80)
                    if v == "{" and pk == IS_SYM and pv == "=":
                        owner = self.src(self.chain_start(i - 1), i - 1, 80)
                    fr.opened.append((v, i, callee, owner))
                    now = fr.state(now, len(fr.opened) - 1, 0, 0)
                elif now and v in (")", "}", "]"):
                    now = fr.outer[now]
                elif now and v in (",", ";"):
                    now = fr.state(fr.outer[now], fr.bracket[now], fr.arg[now] + 1, 0)
            self.depth.append(bodies)
            fr.at.append(now)

    def _key(self, now, key):
        fr = self.frames
        fr.keys.append(key)
        return fr.state(fr.outer[now], fr.bracket[now], fr.arg[now], len(fr.keys) - 1)

    def args(self, o):
        """Token ranges [(a, b)] of the top-level parts of the bracket opened at o, split at , and ;."""
        c = self.close.get(o, len(self.toks))
        out, a, i = [], o + 1, o + 1
        while i < c:
            if i in self.close:
                i = self.close[i] + 1
                continue
            if self.toks[i].kind == SYM and self.toks[i].val in (",", ";"):
                out.append((a, i))
                a = i + 1
            i += 1
        if a < c:
            out.append((a, c))
        return out

    def fields(self, o):
        """{key: (a, b)} of a table constructor opened at o: name = value and ["key"] = value parts."""
        out = {}
        for a, b in self.args(o):
            if b - a >= 3 and self.toks[a].kind == NAME and self.is_sym(a + 1, "="):
                out[self.toks[a].val] = (a + 2, b)
            elif b - a >= 5 and self.is_sym(a, "[") and self.toks[a + 1].kind == STR and self.is_sym(a + 3, "="):
                out[self.toks[a + 1].val] = (a + 4, b)
        return out

    def rhs_end(self, i):
        """End (exclusive) of the expression that starts at i on a statement: to the line end, over brackets."""
        line = self.line(i)
        j = i
        while j < len(self.toks):
            if j in self.close:
                j = self.close[j] + 1
                continue
            t = self.toks[j]
            if (self.line(j) > line or (t.kind == SYM and t.val in (",", ";", ")", "}", "]"))
                    or (t.kind == NAME and t.val in ("then", "do", "end", "else", "elseif", "local", "return"))):
                break
            j += 1
        return max(j, i + 1)

    def calls(self):
        """(open index, callee chain, last name of the chain) of every call with ( or a table argument."""
        for kind, o, callee, _owner in self.frames.opened:
            if callee and kind != "[":
                yield o, callee, re.findall(r"[A-Za-z_]\w*", callee)[-1]
