"""The arrays tools/scan_lua.py keeps a file's tokens, brackets and frames in. Tokens are made on demand: a big addon has
over a million, and at 200 bytes each as objects one addon took 690 MB (lesson 112). Standard library only."""
from array import array
from collections import namedtuple
from functools import partial

Tok = namedtuple("Tok", "kind val s e")
NAME, STR, NUM, SYM = "name", "str", "num", "sym"
KINDS = (NAME, STR, NUM, SYM)
IS_NAME, IS_STR, IS_NUM, IS_SYM = range(4)  # places in KINDS, as Toks.kinds has them
_TOK = partial(tuple.__new__, Tok)


class Toks:
    """The tokens of a file, read like a list of Tok."""
    def __init__(self):
        self.kinds, self.vals, self.ss, self.es = bytearray(), [], array("i"), array("i")

    def __len__(self):
        return len(self.vals)

    def __getitem__(self, i):
        if isinstance(i, slice):
            return [self[k] for k in range(*i.indices(len(self.vals)))]
        return _TOK((KINDS[self.kinds[i]], self.vals[i], self.ss[i], self.es[i]))

    def __iter__(self):
        return map(_TOK, zip(map(KINDS.__getitem__, self.kinds), self.vals, self.ss, self.es))


class Pairs:
    """{token of a bracket: token of its other half}, read like a dict."""
    def __init__(self, n):
        self.to = array("i", [-1]) * n

    def __contains__(self, i):
        return 0 <= i < len(self.to) and self.to[i] >= 0

    def __getitem__(self, i):
        if i not in self:
            raise KeyError(i)
        return self.to[i]

    def get(self, i, other=None):
        return self.to[i] if i in self else other


class Frames:
    """Per token the brackets it is in, innermost last: a tuple of (kind, open index, callee chain, arg no, key, owner).
    Kept as a tree: a state is a bracket, the arg no and key reached in it, and the state of the bracket around it."""
    def __init__(self):
        self.at, self.keys = array("i"), [None]     # per token its state; the table keys seen
        self.outer, self.bracket, self.arg, self.key = (array("i", [-1]) for _ in range(4))  # state 0: no bracket
        self.opened = []                            # per bracket (kind, open index, callee chain, owner)

    def state(self, outer, bracket, arg, key):
        self.outer.append(outer)
        self.bracket.append(bracket)
        self.arg.append(arg)
        self.key.append(key)
        return len(self.outer) - 1

    def __len__(self):
        return len(self.at)

    def __getitem__(self, i):
        out, n = [], self.at[i]
        while n > 0:
            kind, o, callee, owner = self.opened[self.bracket[n]]
            out.append((kind, o, callee, self.arg[n], self.keys[self.key[n]], owner))
            n = self.outer[n]
        return tuple(reversed(out))
