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
    "Code.2a230ef7": "t", "Code.05c5fc82": "t", "Code.24c353e0": "t",
    "Code.952b4f4c": "t",
    # its window (0.32.0); From/To %s: the Warband bank (our text) or the first name of an own character, as it is
    "Code.09d42e8f": "t", "Code.0f459063": "t", "Code.127e3566": "t", "Code.17d58029": "t", "Code.29af9d68": "t",
    "Code.37b7b4ef": "t", "Code.4003c24c": "t", "Code.45960bd3": "t", "Code.5c4a1504": "t", "Code.bb93adff": "t",
    "Code.d1146800": "t", "Code.e2646503": "t", "Code.e500aeb1": "t", "Code.fbac9504": "t", "Code.3eb8b9f9": "tvt",
    "Code.1b8aae22": "v", "Code.1be818bb": "v", "Code.222d4471": "v", "Code.474e2dd1": "v", "Code.58313780": "v",
    "Code.833a6531": "v", "Code.8733f8bc": "v", "Code.87f2d25f": "v", "Code.885f711f": "v", "Code.8c8d5442": "v",
    "Code.8fb0ab69": "v", "Code.92392f82": "v", "Code.b289743d": "v", "Code.d7e59459": "v", "Code.e19c984f": "v",
    "Code.e32c7c1e": "v", "Code.ed7aac4d": "v", "Code.a79175f4": "vv", "Code.7220cbbd": "vvt", "Code.a8a33079": "vvt",
}
JOINED_SORTS = {    # the same for the lines of ph_joined.py, by the note and the number of slots
    ("/ph state", 3): "tvt", ("/ph state", 2): "tv",
    ("/ph why", 2): "vv", ("/ph why, the app data slot", 3): "vtv", ("/ph why, the app data slot", 2): "tv",
    ("/ph why, the scan slot", 1): "t", ("Trades, a transfer: to an own character or the Warband bank", 1): "t",
}
WHY_DATA = "a0956fba"                       # the /ph why line with two of our texts in it

LOG = "a line of its own debug log (Dbg): raw data for a bug report, never translated"
ERROR = "its error report for a bug report: raw data and an English error glued on"
PIECE = "a piece: the whole glued line is a row of its own (tools/ph_joined.py)"
PART = "a name in its code (a widget, a font file, a colour, a saved key), never shown"
ITEM = "a game item's English name in the settings' example, used only while the game has not given the item"
GAME = "only while the game's own loot line is missing, which it never is"
SAMPLE = "the settings page's sample of a game line: it reads like the real one, in the words the game itself has now"
STAY_GLOBALS = {     # game global -> why
    "LOOT_ITEM_SELF": SAMPLE, "LOOT_ITEM_SELF_MULTIPLE": SAMPLE, "SELL_PRICE": SAMPLE, "ITEM_BIND_ON_EQUIP": SAMPLE,
    "INVTYPE_WAIST": SAMPLE,
}
STAY = {            # key -> why it stays English
    "Code.06813841": ERROR, "Code.7484fee3": ERROR, "Code.387f7099": ERROR,
    "Code.fdaa9e69": LOG, "Code.5afb76e4": LOG, "Code.5a317db1": LOG, "Code.0a799931": LOG, "Code.95712d8a": LOG,
    "Code.37770e9a": LOG, "Code.0a7a5aae": LOG, "Code.9210972b": LOG, "Code.0fea6c88": LOG, "Code.a960312a": LOG,
    "Code.769a8426": LOG, "Code.87253d6b": LOG, "Code.b4ee3e70": LOG, "Code.40a4d852": LOG, "Code.24641fd1": LOG,
    "Code.f0316805": LOG, "Code.cfdef3e9": LOG, "Code.332555bb": LOG, "Code.45164227": LOG, "Code.e74bcc3e": LOG,
    "Code.3ef19ac2": LOG, "Code.4062d29e": LOG, "Code.7bf5cad6": LOG, "Code.6b5d1a69": LOG, "Code.b6de54f5": LOG,
    "Code.f39d188c": LOG, "Code.7cc7532d": LOG,
    # pieces of ph_joined.py that are no row alone, and the name with its colour code
    "Code.676ca9fb": PIECE, "Code.500b1b73": PIECE, "Code.82f6e63a": PIECE, "Code.9e98a1d9": PIECE,
    "Code.f4ca841d": PIECE, "Code.a5fa0597": PIECE, "Code.482b96da": PIECE, "Code.e238cc9a": PIECE,
    "Code.fb477bbd": PIECE, "Code.4817e02b": PIECE, "Code.7a176081": PIECE,
    "Code.28fac5b4": PIECE, "Code.7ac9920f": PIECE, "Code.eeeed7b0": PIECE,
    "Code.b0ada1ba": PIECE, "Code.0fac64d4": PIECE, "Code.9144eebf": PIECE, "Code.6b5405a3": PIECE,
    "Code.ecbd35c1": PIECE, "Code.a0956fba": PIECE, "Code.63213878": PIECE, "Code.496aedd5": PIECE,
    "Code.d110b986": PIECE, "Code.abf077fd": PIECE, "Code.5a317de7": PIECE, "Code.37188d64": PIECE,
    "Code.10c5e662": PIECE, "Code.4f212718": PIECE, "Code.a4d5b218": PIECE,
    "Code.c3e5e843": PIECE, "Code.7c707949": PIECE, "Code.2fb84438": PIECE, "Code.1c9f84e7": PIECE,
    "Code.5c67146c": PIECE, "Code.fbb77525": PIECE, "Code.901880a0": PIECE, "Code.93ad7d59": PIECE,
    # 0.32.0
    "Code.7efef379": LOG, "Code.c4891689": LOG, "Code.222d2196": LOG, "Code.68b2d427": LOG,
    "Code.5b154607": LOG,
    "Code.47b98c0d": ERROR,
    "Code.0b885ca4": PART,
    "Code.f7a4dae7": PART, "Code.f98dd380": PART, "Code.f8434f72": PART, "Code.fabfc8fe": PART,
    "Code.f17dc476": PART, "Code.cbfb2876": PART, "Code.2e3386c9": PART, "Code.73d90c58": PART,
    "Code.c006a16c": PART, "Code.1c362f5f": PART, "Code.43965422": PART, "Code.7ca2c130": PART,
    "Code.0b882171": PART, "Code.b73174be": PART, "Code.7c853f0c": PART, "Code.7c88898d": PART,
    "Code.da79ea3d": PART, "Code.b2d1388d": PART, "Code.0e2dcb79": PART, "Code.b33f92be": PART,
    "Code.0e60a085": PART, "Code.c0d1274e": PART, "Code.0cf88a3b": PART, "Code.b2d13890": PART,
    "Code.7c85f157": PART, "Code.0b880baa": PART, "Code.7c83789f": PART, "Code.34ada145": PART,
    "Code.0b88237a": PART, "Code.7c8bee90": PART, "Code.abc14530": PART, "Code.7c8cc90f": PART,
    "Code.aa5a4961": PART, "Code.d2202357": PART, "Code.b2d1388e": PART, "Code.7c88128f": PART,
    "Code.0cf62c23": PART, "Code.0d2d20bf": PART, "Code.0d99bb60": PART, "Code.7c8ceb30": PART,
    "Code.d0d5febb": PART, "Code.7c853f46": PART, "Code.d09429e7": PART, "Code.0d31e1b0": PART,
    "Code.0e25ea6d": PART, "Code.a8ef8ae1": PART, "Code.7c84413d": PART, "Code.7c82ec4d": PART,
    "Code.0b87d89a": PART, "Code.0ce66fb0": PART, "Code.81891d67": PART,
    "Code.5bf6c5e7": ITEM, "Code.240958f3": ITEM, "Code.50f5be40": ITEM, "Code.29a87bf5": ITEM,
    "Code.5a737235": GAME, "Code.683545b6": GAME,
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
BATCHES = [(1, "its texts"), (2, "more"), (3, "its window (0.32)"), (4, "more of it")]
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
