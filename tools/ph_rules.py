"""Which PriceHead texts UADD_PriceHead translates, what each template slot holds, the batches, and the check.
Used by tools/make_ph_text.py (through tools/key_text.py) and tools/ph_source.py. PriceHead is MIT (its notice goes with copies).

Every row is keyed Code.<hash>, UADD.Hash of one string literal (escapes decoded) or of a line its code glues from
literals (tools/ph_joined.py).
Slot letters (key_text.py), one per %s slot: v a value (number, money, region code, a raw link), n item names (each
one from ClassicUA or UALL Forever at runtime, or the line stays English), t our own text glued in (an age, a switch's
state, a faction, a list of our lines).
Plurals are written in Ukrainian as {one|few|many} after a number slot: "%d {квест|квести|квестів}".
"""
import re

import key_text as K
import ph_joined as J
from test_banned_words import BANNED

SORTS = {           # key -> one letter per slot (a %d is always v)
    "Code.45a86573": "vv",                  # money (or a rate, Words.lua Rate), then how many are listed
    "Code.33513f75": "v", "Code.9d83a823": "v",
    "Code.7514f91d": "n",
    "Code.34c7314b": "tvvt", "Code.4811081f": "tvt", "Code.4dcd78b8": "tvt", "Code.4c04e989": "tv",
    "Code.461da68f": "t", "Code.e40df505": "t",
    "Code.fcbde3e0": "t", "Code.2a230ef7": "t", "Code.05c5fc82": "t", "Code.24c353e0": "t",
    "Code.952b4f4c": "t", "Code.cfeac684": "t",
}
JOINED_SORTS = {    # the same for the lines of ph_joined.py, by the note and the number of slots
    ("/ph state", 3): "tvt", ("/ph state", 2): "tv",
    ("/ph why", 2): "vv", ("/ph why, the app data slot", 3): "vtv", ("/ph why, the app data slot", 2): "tv",
    ("/ph why, the scan slot", 1): "t",
}
WHY_DATA = "a0956fba"                       # the /ph why line with two of our texts in it

LOG = "a line of its own debug log (Dbg): raw data for a bug report, never translated"
ERROR = "its error report for a bug report: raw data and an English error glued on"
PIECE = "a piece: the whole glued line is a row of its own (tools/ph_joined.py)"
STAY = {            # key -> why it stays English
    "Code.06813841": ERROR, "Code.7484fee3": ERROR, "Code.387f7099": ERROR,
    "Code.97a50066": "compared: the name of a spell, never shown",
    "Code.fdaa9e69": LOG, "Code.5afb76e4": LOG, "Code.5a317db1": LOG, "Code.0a799931": LOG, "Code.95712d8a": LOG,
    "Code.37770e9a": LOG, "Code.0a7a5aae": LOG, "Code.9210972b": LOG, "Code.0fea6c88": LOG, "Code.a960312a": LOG,
    "Code.769a8426": LOG, "Code.87253d6b": LOG, "Code.b4ee3e70": LOG, "Code.40a4d852": LOG, "Code.24641fd1": LOG,
    "Code.f0316805": LOG, "Code.cfdef3e9": LOG, "Code.332555bb": LOG, "Code.45164227": LOG, "Code.e74bcc3e": LOG,
    "Code.3ef19ac2": LOG, "Code.4062d29e": LOG, "Code.7bf5cad6": LOG, "Code.6b5d1a69": LOG, "Code.b6de54f5": LOG,
    "Code.f39d188c": LOG, "Code.7cc7532d": LOG,
    # pieces of ph_joined.py that are no row alone, and the name with its colour code
    "Code.676ca9fb": PIECE, "Code.500b1b73": PIECE, "Code.82f6e63a": PIECE, "Code.9e98a1d9": PIECE,
    "Code.f4ca841d": PIECE, "Code.a5fa0597": PIECE, "Code.482b96da": PIECE, "Code.e238cc9a": PIECE,
    "Code.fb477bbd": PIECE, "Code.6a9f874a": PIECE, "Code.4817e02b": PIECE, "Code.7a176081": PIECE,
    "Code.28fac5b4": PIECE, "Code.7ac9920f": PIECE, "Code.cc1c0426": PIECE, "Code.eeeed7b0": PIECE,
    "Code.b0ada1ba": PIECE, "Code.0fac64d4": PIECE, "Code.9144eebf": PIECE, "Code.6b5405a3": PIECE,
    "Code.ecbd35c1": PIECE, "Code.a0956fba": PIECE, "Code.63213878": PIECE, "Code.496aedd5": PIECE,
    "Code.d110b986": PIECE, "Code.abf077fd": PIECE, "Code.5a317de7": PIECE, "Code.37188d64": PIECE,
    "Code.10c5e662": PIECE, "Code.4f212718": PIECE, "Code.a4d5b218": PIECE, "Code.7c490288": PIECE,
    "Code.c3e5e843": PIECE, "Code.7c707949": PIECE, "Code.2fb84438": PIECE, "Code.1c9f84e7": PIECE,
    "Code.5c67146c": PIECE,
}
NOTES = {           # key -> where it shows
    "Code.45a86573": "tooltip, right side: a price or a rate, then the units on the auction house",
    "Code.75f9587d": "button, 150 px", "Code.0d95721d": "button, 80 px",
    "Code.857ed857": "button, 176 px", "Code.b308b867": "button, 176 px",
    "Code.6c1de880": "the goblin auction house, where a faction would stand",
}
BOX = {"Code.75f9587d", "Code.0d95721d", "Code.857ed857", "Code.b308b867"}      # keys in a fixed box
LONG = {"Code.75f9587d": 18, "Code.0d95721d": 9, "Code.857ed857": 22, "Code.b308b867": 22}   # its letter limit
MAXLEN = 34         # a fixed box with no limit in LONG
MAX_BATCH = 150
BATCHES = [(1, "its texts"), (2, "more")]
PLURAL = re.compile(r"\{([^{}|]*)\|([^{}|]*)\|([^{}|]*)\}")
NUMBER_BEFORE = re.compile(r"(?:%\d*(?:\.\d*)?[df]|%s)\s*$")     # a number slot right before a plural mark


def batch_of(_file):
    return 1


def split(rows):
    """Rows in batch order; a group of one base batch is cut into batches of at most MAX_BATCH, numbered in turn."""
    groups, out, n = {}, [], 0
    for r in rows:
        groups.setdefault(r[2], []).append(r)
    for base in sorted(groups):
        g = groups[base]
        size = -(-len(g) // -(-len(g) // MAX_BATCH))         # equal parts, none over MAX_BATCH
        for i in range(0, len(g), size):
            n += 1
            out += [[*r[:2], n, *r[3:]] for r in g[i:i + size]]
    if n > len(BATCHES):
        raise SystemExit(f"{n} batches, but BATCHES has {len(BATCHES)}: add some")
    return out


def note(key, file, ctx):
    return NOTES.get(key) or file + (f" ({ctx})" if ctx else "")


def keep(key, en, ctx=""):
    """(kept, reason left out)."""
    if key in STAY:
        return False, "stays English"
    if not en.strip():
        return False, "empty"
    plain = K.SPECIAL.sub("", en)
    if not K.LATIN_WORD.search(plain):
        return False, "no words"
    if en.startswith("|cff%") or re.fullmatch(r"[A-Za-z]{1,2}", plain.strip()):
        return False, "format piece"
    if re.fullmatch(r"[a-z]+", en):
        return False, "machine word"
    if re.fullmatch(r"/\S+|\S*[:=]", en):
        return False, "command or key"
    return True, ""


def sort_joined(key, en, where, pieces):
    """Give a line of ph_joined.py its slot letters."""
    n = len(K.slots(en))
    if n and key not in SORTS:
        both = any(p == "#" + WHY_DATA for p in pieces)
        SORTS[key] = "tt" if both else JOINED_SORTS.get((where, n), "v" * n)


def sorts(key, en):
    return K.sorts_from(SORTS, key, en)


def check(key, en, ua):
    """What makes `ua` unfit as the Ukrainian of `en`."""
    plain, problems = PLURAL.sub("", ua), []
    for m in PLURAL.finditer(ua):
        if not NUMBER_BEFORE.search(ua[:m.start()]):
            problems.append("a plural {a|b|c} only after a number slot (%d)")
    if ("{" in plain or "}" in plain) and "{" not in en:
        problems.append("a stray brace (a plural has three forms: one|few|many)")
    problems += K.base_check(en, plain, sorts(key, en))
    if key in STAY:
        problems.append("not a shown text (STAY)")
    if en.count("|c") != ua.count("|c") or en.count("|r") != ua.count("|r"):
        problems.append("colour codes (|c...|r) differ in number")
    if re.match(r"\|c[0-9a-fA-F]{8}", en) and not ua.startswith(en[:10]):
        problems.append("the colour code at the start moved")
    if en.count("\n") != ua.count("\n"):
        problems.append("line breaks differ in number")
    for ch, why in (("—", "a long dash"), ("–", "a long dash"), ("·", "a middle dot"), ("•", "a bullet"),
                    ("«", "angle quotes"), ("»", "angle quotes")):
        if ch in ua:
            problems.append(f"no {why} (the Cyrillic font and the owner's rule)")
    for rx, (use, why) in BANNED.items():
        if re.search(rx, ua, re.I):
            problems.append(f"banned word: use {use} ({why})")
    limit = LONG.get(key, MAXLEN) if key in BOX else None
    if limit and len(plain.split("\n")[0]) > limit:
        problems.append(f"too long for its box: {len(plain)} > {limit}")
    return problems


for _h in J.hashes():                       # a piece that is neither a row nor in STAY would be a silent gap
    assert "Code." + _h in STAY or _h in ("4dcd78b8", "4c04e989", "52241782"), _h
