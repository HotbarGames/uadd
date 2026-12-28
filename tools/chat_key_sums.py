"""The tokens of a Lua file that stand beside a sum, a comparison, # or not: a number or a yes, never a text that goes on
to the chat (tools/chat_key_reader.py). Standard library only."""
import extract_questie_chat as eqc

SUMS = {"-", "*", "/", "%", "+", "<", ">", "<=", ">=", "==", "~="}


def sums(t):
    """(mark, first, last) token of each such part."""
    return ((i, *s) for i, tok in enumerate(t) if tok[0] == "op" and (tok[1] in SUMS or tok[1] == "#")
            or tok[:2] == ("name", "not") for s in beside(t, i))


def beside(t, i):
    """(first, last) of what stands right and left of such a mark: a.b, f(x), list[1]; left of # and not: nothing."""
    j = i + 1
    while j + 1 < len(t) and (t[j][0] == "name" or t[j][1] in ("(", "[", ".", ":")):
        if t[j][1] in ("(", "["):
            j = eqc.closing(t, j)
        if t[j + 1][1] not in ("(", "[", ".", ":"):
            break
        j += 1
    yield i + 1, j
    if t[i][1] in ("#", "not"):
        return
    j = i - 1
    while j > 0:
        depth = 0
        while j > 0 and (t[j][0] == "op" and t[j][1] in ")]" or depth):
            depth += (t[j][1] in (")", "]")) - (t[j][1] in ("(", "[")) if t[j][0] == "op" else 0
            j -= 1
            if not depth:
                break
        if t[j][0] == "name" and t[j][1] not in eqc.KEYWORDS and t[j - 1][1] in (".", ":"):
            j -= 2
        elif t[j][0] == "op" and t[j][1] in ")]":
            continue
        else:
            break
    yield j, i - 1
