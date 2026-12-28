#!/usr/bin/env python3
"""What our module's data holds, for tools/coverage_list.py: Ours (hashes, keys given a Ukrainian, texts our lookups
route) and the STAY keys of its tools rules. Split from coverage_list.py by topic (file size budget)."""
import re
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))

import hashtext  # noqa: E402
import luatok  # noqa: E402

HEX = re.compile(r"(?<![0-9a-f])[0-9a-f]{8}(?![0-9a-f])")
CYR = re.compile("[Ѐ-ӿ]")
HEX_KEY = re.compile(r"\d+:[0-9a-f]{8}")                    # a hash key of our data (tools/hashtext.key)
CAPS = re.compile(r"[A-Z][A-Z0-9_]+")
DOTTED = re.compile(r"[A-Za-z_]\w*\.\w+")                  # L.SOME_KEY, L.417d3876, Day.1


def stay_keys(text):
    keys = set()
    for m in re.finditer(r"\b\w*STAY\w*\s*=\s*(?:frozenset\(|set\()?\{", text):
        depth, i = 1, m.end()
        while i < len(text) and depth:
            depth += {"{": 1, "}": -1}.get(text[i], 0)
            i += 1
        keys |= set(re.findall(r'"((?:[^"\\]|\\.)*)"\s*[:,}]', text[m.end():i]))
    return keys


def _routed(toks, i):
    """String token i is looked up in our words: L["x"] / L.x's twin, or the first argument of a U.* / UADD.* call."""
    p = toks[i - 1][1] if i else ""
    if p == "[" and i > 1 and toks[i - 2][0] == luatok.NAME and toks[i - 2][1] in ("L", "Lc", "W", "UA") and \
            i + 1 < len(toks) and toks[i + 1][1] == "]":
        return True
    if p != "(" or i < 2 or toks[i - 2][0] != luatok.NAME:
        return False
    j = i - 2                                       # walk the callee back: U.UALL.Text( / UADD.L(
    while j >= 2 and toks[j - 1][1] in (".", ":") and toks[j - 2][0] == luatok.NAME:
        j -= 2
    return j < i - 2 and toks[j][1] in ("U", "UADD")


def _split_key(toks, i):
    """The data key that opens at token i as `["a" .. "b"] = "..."` (a long key written in pieces), whole, or None."""
    text, j = toks[i + 1][1], i + 2
    while j + 2 < len(toks) and toks[j][1] == "." and toks[j + 1][1] == "." and toks[j + 2][0] == luatok.STR:
        text, j = text + toks[j + 2][1], j + 3
    if j == i + 2 or j + 2 >= len(toks) or toks[j][1] != "]" or toks[j + 1][1] != "=":
        return None
    return text if toks[j + 2][0] == luatok.STR and toks[j + 2][1] else None


class Ours:
    """What our module's data holds: hashes, data-table keys given a Ukrainian, texts in a table with our Ukrainian,
    texts our L[...] / U.* calls look up, STAY keys, empty entries. A text that is only some other literal of our
    code (a debug print, a comparison) is not ours."""

    def __init__(self, files, rules):
        files = {r: t for r, t in files.items() if not r.endswith("/ChatKeys.lua")}     # which words it prints: no Ukrainian
        blob = "\n".join(files.values())
        self.hexes = set(HEX.findall(blob))
        self.lits, self.words = set(), set(re.findall(r"\b[A-Z][A-Z0-9_]{1,}\b", blob))
        full, empty, rows, routed = set(), set(), set(), set()
        for rel, t in files.items():
            if not rel.endswith(".lua"):
                continue
            try:
                toks = list(luatok.tokens(t))
            except Exception:  # noqa: BLE001 - a file the tokenizer cannot read: its keys given a Ukrainian
                full |= {k for k, v in re.findall(r'\[\s*"((?:[^"\\\n]|\\.)*)"\s*\]\s*=\s*"((?:[^"\\\n]|\\.)*)"', t)
                         if v}
                continue
            stack = []                              # per open table: [its strings, holds our Ukrainian or a hash]
            for i, (k, v, _) in enumerate(toks):
                if (k, v) == (luatok.SYM, "{"):
                    stack.append([set(), False])
                elif (k, v) == (luatok.SYM, "[") and i + 1 < len(toks) and toks[i + 1][0] == luatok.STR:
                    full |= {_split_key(toks, i)} - {None}
                elif (k, v) == (luatok.SYM, "}") and stack:
                    lits, ours = stack.pop()
                    rows |= lits if ours else set()
                if k == luatok.STR:
                    self.lits.add(v)
                    if stack:
                        stack[-1][0].add(v)
                        stack[-1][1] |= bool(CYR.search(v) or HEX.fullmatch(v) or HEX_KEY.fullmatch(v))
                    if _routed(toks, i):
                        routed.add(v)
                j = i + 2 if k == luatok.STR and i and toks[i - 1][1] == "[" and i + 1 < len(toks) and \
                    toks[i + 1][1] == "]" else i + 1 if k == luatok.NAME else None   # ["key"] = / key =
                if j and j + 1 < len(toks) and toks[j][:2] == (luatok.SYM, "=") and toks[j + 1][0] == luatok.STR:
                    (full if toks[j + 1][1] else empty).add(v)
        # a global's own word: a key given a Ukrainian (KEYRING = "..."), or a name in one table with our Ukrainian
        # or a hash of it (DialogueUI's hashes.lua: { e = "<hash>", u = "<hash>", g = "ABILITIES" })
        self.empty, self.own = empty - full, full | {w for w in rows if CAPS.fullmatch(w)}
        self.data = (full | rows | routed) - self.empty     # texts and keys our data gives a Ukrainian
        self.empty_hex = {h for e in self.empty for h in HEX.findall(e)} - {h for e in full for h in HEX.findall(e)}
        self.suffix = {x.split(".", 1)[1] for x in self.data if DOTTED.fullmatch(x)}
        self.popups = bool(re.search(r"U\.(Sushi)?Popups|UADD\.(Sushi)?Popups", blob))
        self.stay = stay_keys(rules)
        self.stay_hex = {h for s in self.stay for h in HEX.findall(s)}
        self.classinfo = "GetItemClassInfo" in blob

    def judge_text(self, en, key=None):
        h = hashtext.djb2(en) if en else None
        if (h and h in self.stay_hex) or en in self.stay or (key and (key in self.stay or "L." + key in self.stay)):
            return "STAY", ""
        if (h and h in self.empty_hex) or (key and key in self.empty) or (en and en in self.empty):
            return "GAP", "empty uk"
        if h and h in self.hexes:
            return "OURS", "hash"
        if en and en.strip() != en and hashtext.djb2(en.strip()) in self.hexes:
            return "OURS", "hash-stripped"
        if en and en in self.data:
            return "OURS", "english"
        if key and (key in self.data or key in self.suffix or hashtext.djb2(key) in self.hexes):
            return "OURS", "key"
        return "GAP", ""
