"""The `..` chains of one Lua file, for tools/wff_source.py: each chain folded into one template, its string literals
and the file's colour constants (`local GOLD = "|cff..."`) as they are, every other part a %s slot. Nothing here
names an addon's English. Standard library only (tools/luatok.py)."""
import re

import luatok

CONCAT = "\x00.."
STOP_WORDS = {"and", "or", "not", "then", "do", "end", "else", "elseif", "return", "local", "if", "while", "for",
              "function", "until", "repeat", "in"}


def tokens(path):
    """Tokens with `..` as one token and each token's bracket depth: [(kind, value, line, depth)]."""
    raw, out, depth = list(luatok.tokens(luatok.read(path))), [], 0
    i = 0
    while i < len(raw):
        k, v, ln = raw[i]
        if k == luatok.SYM and v == "." and i + 1 < len(raw) and raw[i + 1][:2] == (luatok.SYM, "."):
            if i + 2 < len(raw) and raw[i + 2][:2] == (luatok.SYM, "."):
                out.append((luatok.SYM, "...", ln, depth))
                i += 3
                continue
            out.append((luatok.SYM, CONCAT, ln, depth))
            i += 2
            continue
        if k == luatok.SYM and v in ")]}":
            depth -= 1
        out.append((k, v, ln, depth))
        if k == luatok.SYM and v in "([{":
            depth += 1
        i += 1
    return out


def constants(t):
    """{NAME: literal} of `local NAME = "..."` lines whose literal holds no letters but a colour code ("|cff..", "|r")."""
    out = {}
    for i in range(len(t) - 3):
        if t[i][:2] == (luatok.NAME, "local") and t[i + 1][0] == luatok.NAME and t[i + 2][:2] == (luatok.SYM, "=") \
                and t[i + 3][0] == luatok.STR and (i + 4 >= len(t) or t[i + 4][1] != CONCAT) \
                and re.fullmatch(r"(?:\|c[0-9a-fA-F]{8}|\|r)+", t[i + 3][1]):
            out[t[i + 1][1]] = t[i + 3][1]
    return out


def stop(t, i, d):
    """Does token i end an operand at depth d (a lower depth, a separator, a keyword)?"""
    x = t[i]
    return x[3] < d or (x[3] == d and ((x[0] == luatok.SYM and x[1] in (",", ";", "=", "<", ">", "~", CONCAT))
                                       or (x[0] == luatok.NAME and x[1] in STOP_WORDS)))


def chains(t):
    """[(token indexes of the chain's direct string pieces, parts, its `..` token indexes)] of every `..` chain;
    parts: str (a literal or a constant's value) or None (a slot)."""
    consts = constants(t)
    out, open_ = [], {}
    for op in (i for i, x in enumerate(t) if x[0] == luatok.SYM and x[1] == CONCAT):
        d, cur = t[op][3], open_.get(t[op][3])
        if cur and any(stop(t, j, d) and t[j][1] != CONCAT for j in range(cur[-1] + 1, op)):
            out.append(cur)
            cur = None
        if cur:
            cur.append(op)
        else:
            open_[d] = [op]
    out += list(open_.values())
    res = []
    for ops in out:
        parts, pieces = [], []

        def operand(lo, hi):          # tokens lo..hi-1
            seg = t[lo:hi]
            if len(seg) == 1 and seg[0][0] == luatok.STR:
                pieces.append(lo)
                return seg[0][1]
            if len(seg) == 1 and seg[0][0] == luatok.NAME and seg[0][1] in consts:
                return consts[seg[0][1]]
            return None
        first = ops[0]
        prev = t[first - 2] if first >= 2 else (luatok.SYM, "(", 0, 0)
        if t[first - 1][0] == luatok.STR and prev[0] != luatok.STR and (prev[1] in ("=", "(", ",", "{", "[")
                                                                         or prev[1] in STOP_WORDS):
            parts.append(operand(first - 1, first))
        elif t[first - 1][0] == luatok.NAME and t[first - 1][1] in consts and prev[1] not in (".", ":"):
            parts.append(operand(first - 1, first))
        else:
            parts.append(None)
        for a, b in zip(ops, ops[1:]):
            parts.append(operand(a + 1, b))
        last = ops[-1]
        nxt = t[last + 2] if last + 2 < len(t) else (luatok.SYM, ")", 0, 0)
        if last + 1 < len(t) and t[last + 1][0] in (luatok.STR, luatok.NAME) and nxt[1] not in (".", ":", "(", "[") \
                and nxt[0] != luatok.STR:
            parts.append(operand(last + 1, last + 2))
        else:
            parts.append(None)
        res.append((pieces, parts, ops))
    return res


def template(parts):
    """The chain's English with %s for each slot; None when a literal holds a % (the slots would not line up)."""
    if any(p is not None and "%" in p for p in parts) and None in parts:
        return None
    out = []
    for p in parts:
        if p is None:
            if out and out[-1] == "%s":
                continue                 # two slots side by side: one slot (the module cannot tell them apart)
            out.append("%s")
        else:
            out.append(p)
    return "".join(out)


def slot_code(t, ops):
    """The code of each slot of a chain (for a look when sorting slots, never into a tracked file)."""
    d, out = t[ops[0]][3], []
    j = ops[0] - 1
    while j >= 0 and not stop(t, j, d):
        j -= 1
    bounds = [(j + 1, ops[0])] + [(a + 1, b) for a, b in zip(ops, ops[1:])]
    j = ops[-1] + 1
    while j < len(t) and not stop(t, j, d):
        j += 1
    bounds.append((ops[-1] + 1, j))
    for lo, hi in bounds:
        seg = t[lo:hi]
        if not (len(seg) == 1 and seg[0][0] == luatok.STR):
            out.append(" ".join(x[1] if x[0] != luatok.STR else repr(x[1]) for x in seg))
    return out


def enclosing(t, i):
    """(bracket, the name before it) of the innermost bracket around token i."""
    d = t[i][3]
    for j in range(i - 1, -1, -1):
        if t[j][3] < d and t[j][0] == luatok.SYM and t[j][1] in "([{":
            return t[j][1], (t[j - 1][1] if j and t[j - 1][0] == luatok.NAME else "")
    return "", ""
