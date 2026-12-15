"""The Lua reader of tools/fcr_source.py (UADD_FitCraft): every string literal of one FitCraft file, every line its code glues
with `..` (read as one template), and the arguments each format template is filled with. Nothing here names its English.

scan(path) -> [(English, line, why left out or '', context, [operand code per slot])]:
  - a `..` chain is one template: a literal is its text, a number operand (fcr_rules.is_number) a %d, any other a %s;
    `(c and "a" or "b")` gives one template per side; the literals inside a chain are no rows of their own;
  - a format literal (("..."):format(a), string.format("...", a)) carries the code of its arguments, and an argument
    `c and 'a' or 'b'` gives one template per side, that slot filled.
FitCraft has no licence file: all rights reserved.
"""
import re
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import key_text as K  # noqa: E402
import lua_literals as LL  # noqa: E402
import luatok  # noqa: E402
import fcr_rules as R  # noqa: E402

S, NM, Y = luatok.STR, luatok.NAME, luatok.SYM
KW = {"and", "or", "not", "then", "do", "end", "else", "elseif", "return", "local", "if", "while", "for", "in",
      "function", "repeat", "until", "break", "nil", "true", "false"}
ARITH = {"+", "-", "*", "/", "%", "^"}
BINARY = ARITH | {"..", "==", "~=", "<", ">", "<=", ">="}
CLOSE = {"(": ")", "[": "]", "{": "}"}
HYPHEN = re.compile(r"[A-Z][a-z]+(?:-[a-z]+)+")         # a shown word with a hyphen, not a key
TERN = re.compile(r"and '([^']{0,12})' or '([^']{0,12})'$")


def toks(path):
    """Lua tokens with the two-letter symbols joined (.. ... == ~= <= >=)."""
    out = []
    for kind, value, line in luatok.tokens(luatok.read(path)):
        if out and kind == Y and out[-1][0] == Y:
            two = out[-1][1] + value
            if two in ("..", "...", "==", "~=", "<=", ">="):
                out[-1] = (Y, two, line)
                continue
        out.append((kind, value, line))
    return out


class Reader:
    """Expressions over one file's tokens: just enough to find what each `..` glues and what each format fills."""

    def __init__(self, t):
        self.t = t

    def at(self, i):
        return self.t[i][:2] if 0 <= i < len(self.t) else (None, None)

    def match(self, i):
        """The index after the bracket opened at i."""
        depth = 0
        for j in range(i, len(self.t)):
            v = self.t[j]
            if v[0] == Y and v[1] in CLOSE:
                depth += 1
            elif v[0] == Y and v[1] in (")", "]", "}"):
                depth -= 1
                if depth == 0:
                    return j + 1
        return len(self.t)

    def src(self, a, b):
        return " ".join(repr(v) if k == S else v for k, v, _ in self.t[a:b])

    def operand(self, i):
        """(end, kind, value) of one operand of `..` at i: kind lit (value: its text), num, tern (value: the two
        literal sides), expr (value: its code); None when no operand starts here."""
        k, v = self.at(i)
        j, unary = i, False
        while (k, v) in ((Y, "#"), (Y, "-"), (NM, "not")):
            j, unary = j + 1, True
            k, v = self.at(j)
        if k == S or (k == Y and v == "0") or (k == NM and v not in KW):
            j += 1
        elif k == Y and v in ("(", "{"):
            j = self.match(j)
        else:
            return None
        first = j
        while True:                                                      # suffixes: .x :x() () [] "s" {}
            k, v = self.at(j)
            if k == Y and v in (".", ":") and self.at(j + 1)[0] == NM:
                j += 2
            elif k == Y and v in ("(", "[", "{"):
                j = self.match(j)
            elif k == S and self.at(i)[0] != S:
                j += 1
            else:
                break
        while self.at(j)[0] == Y and self.at(j)[1] in ARITH and self.operand(j + 1):
            j, unary = self.operand(j + 1)[0], True
        t0 = self.t[i]
        if j == first and t0[0] == S and not unary:
            return j, "lit", t0[1]
        if unary or (j == first and t0[1] == "0"):
            return j, "num", self.src(i, j)
        if t0[1] == "(" and j == first:
            inner = self.t[i + 1:j - 1]
            if len(inner) >= 4 and inner[-2][:2] == (NM, "or") and inner[-1][0] == S and inner[-3][0] == S \
                    and inner[-4][:2] == (NM, "and"):
                return j, "tern", (inner[-3][1], inner[-1][1])
        return j, "expr", self.src(i, j)

    def expr(self, i):
        """(end, code) of one whole expression (operands joined by binary operators) at i."""
        r = self.operand(i)
        if not r:
            return i, ""
        j = r[0]
        while self.at(j)[0] in (Y, NM) and (self.at(j)[1] in BINARY or self.at(j)[1] in ("and", "or")):
            nxt = self.operand(j + 1)
            if not nxt:
                break
            j = nxt[0]
        return j, self.src(i, j)

    def format_args(self, i):
        """The code of each argument a format literal at i is filled with, or None when it is no format's first
        argument: ("..."):format(a, b), string.format("...", a, b), format("...", a)."""
        if self.at(i + 1) == (Y, ")") and self.at(i + 2) == (Y, ":") and self.at(i + 3) == (NM, "format") \
                and self.at(i + 4) == (Y, "("):
            j = i + 5
        elif self.at(i - 1) == (Y, "(") and self.at(i - 2) == (NM, "format") and self.at(i + 1) == (Y, ","):
            j = i + 2
        else:
            return None
        args = []
        while j < len(self.t) and self.at(j) != (Y, ")"):
            e, code = self.expr(j)
            if e == j:
                break
            args.append(code)
            j = e + 1 if self.at(e) == (Y, ",") else e
        return args

    def chains(self):
        """[(first token, [(kind, value)], {literal token indexes})] of every `..` chain."""
        used, out = set(), []
        for i in range(len(self.t)):
            r = self.operand(i)
            if not r or self.at(r[0]) != (Y, "..") or r[0] in used:
                continue
            parts, lits, j = [], set(), i
            while True:
                r = self.operand(j)
                if not r:
                    break
                if r[1] == "lit":
                    lits.add(j)
                parts.append(r[1:])
                if self.at(r[0]) != (Y, ".."):
                    break
                used.add(r[0])
                j = r[0] + 1
            out.append((i, parts, lits))
        return out


def template(parts):
    """[(English template, [operand code per slot])] of one chain: a tern operand gives one template per side."""
    outs = [("", [])]
    for kind, value in parts:
        if kind == "lit":
            outs = [(en + value.replace("%", "%%"), codes) for en, codes in outs]
        elif kind == "tern":
            outs = [(en + side.replace("%", "%%"), codes) for en, codes in outs for side in value]
        else:
            slot = "%d" if kind == "num" or R.is_number(value) else "%s"
            outs = [(en + slot, codes + [value]) for en, codes in outs]
    return outs


def call_at(t, i):
    """The name of the call whose argument list holds token i, or None."""
    depth = 0
    for j in range(i - 1, -1, -1):
        k, v = t[j][:2]
        if k == Y and v in (")", "]", "}"):
            depth += 1
        elif k == Y and v in ("(", "[", "{"):
            if depth == 0:
                return t[j - 1][1] if v == "(" and j and t[j - 1][0] == NM else None
            depth -= 1
    return None


def sides(en, args):
    """[(template, codes)]: a format's %s filled by `c and 'a' or 'b'` gives one template per side, that slot gone."""
    outs = [(en, args)]
    slots = [m for m in K.SLOT.finditer(en) if m.group(0) != "%%"]
    for i in range(min(len(slots), len(args)) - 1, -1, -1):
        m = TERN.search(args[i])
        if not m or not slots[i].group(0).endswith("s"):
            continue
        a, b = slots[i].span()
        outs = [(t[:a] + side.replace("%", "%%") + t[b:], c[:i] + c[i + 1:]) for t, c in outs for side in m.groups()]
    return outs


def scan(path):
    """[(English, line, why left out or '', context, [operand code per slot])] of one file."""
    t = toks(path)
    rd = Reader(t)
    out, inchain = [], set()
    for first, parts, lits in rd.chains():
        inchain |= lits
        call = call_at(t, first)
        why = "call " + call if call in LL.SKIP_CALLS else ""
        for en, codes in template(parts):
            out.append((en, t[first][2], why, (call or "") + " ..", codes))
    strs = [x for x, v in enumerate(t) if v[0] == S]
    for x, (en, line, why, ctx) in zip(strs, LL.literals(path)):
        if why == "key-like" and HYPHEN.fullmatch(en):
            why = ""
        if x in inchain:
            why = why or "chain piece"
        for en2, codes in sides(en, rd.format_args(x) or []):
            out.append((en2, line, why, ctx, codes))
    return out
