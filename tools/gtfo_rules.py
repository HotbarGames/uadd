"""Which GTFO texts UADD_GTFO translates, what each template slot holds, the batches, and the check.
Used by tools/make_gtfo_text.py (through tools/key_text.py) and tools/gtfo_source.py. GTFO has no licence file: all rights reserved.

Nothing here names its English: every row is keyed Code.<hash>, UADD.Hash of one string literal (escapes decoded).
Slot letters (key_text.py), one per %s slot: v a value (number, money, clock, date), f the player's own names, n a
game name (the line stays English unless a route gives it), t our text glued in, u a duration in English units.
Plurals are written in Ukrainian as {one|few|many} after a number slot: "%d {квест|квести|квестів}".
"""
import re

import key_text as K
from test_banned_words import BANNED

# From the scan (tools/gtfo_source.py all) of what WoW Forever loads (GTFO_Vanilla.toc). Keys only, never its English.
SORTS = {           # key -> one letter per slot (%d slots are v by themselves)
    "Code.faf7249c": "f",       # the command list's first line: its version
    "Code.595fc5ea": "f",       # loaded: its version
    "Code.987d8a4f": "f",       # loaded while suspended: its version
    "Code.c7d54fbb": "f",       # new database: its version
    "Code.83683b2c": "f",       # a newer version seen in the group: that version
    "Code.f50fa786": "f",       # the popup's "later" line: the command it names, kept as typed
    "Code.3caa2a91": "fff",     # Beta mode tooltip: the author's mail address, in three pieces
    "Code.6b5714d5": "v",       # an invalid spell id: the number typed
    "Code.13643ef8": "vn",      # now ignoring spell #id: its name (a game name: the line stays English)
    "Code.74a99b08": "vn",      # no longer ignoring spell #id: its name (the same)
    "Code.3e745437": "t",       # a custom sound set: the alert kind (ours)
    "Code.19b6d3af": "t",       # a custom sound back to default: the alert kind (ours)
}
RETAIL = "Retail only: WoW Forever never shows it"
OTHER = "a part for another addon (PowerAuras, Recount, Skada): left out by the owner's brief"
STAY = {            # key -> why it stays English (lesson 14: a saved or compared word)
    "Code.26225cd4": RETAIL, "Code.0ee1389d": RETAIL, "Code.bd927194": RETAIL, "Code.9868e718": RETAIL,
    "Code.62ce25b2": RETAIL, "Code.fe9e13ee": RETAIL, "Code.ccdf0468": RETAIL, "Code.2f8f0ba7": RETAIL,
    "Code.a24221e9": RETAIL, "Code.0715b7b9": RETAIL,
    "Code.6ff18e4f": OTHER, "Code.5a5c2b42": OTHER, "Code.3cb1d980": OTHER, "Code.645c1587": OTHER,
    "Code.71edeb62": OTHER, "Code.66f6fc48": OTHER, "Code.a75a02b0": OTHER,
}
WORDS = {"seconds"}  # one lower-case word texts that are shown
NOTES = {           # key -> where it shows (a hint for the words)
    "Code.8b0028d4": "after the alert delay number on the settings page (0 to 5 in steps of 0.1: '1.5 seconds'): "
                     "one form that reads right after any such number (a short form is fine)",
    "Code.fe5a4342": "the loudest of the 5 volume steps (a joke name, '5: ...'), on the settings page",
    "Code.94af7db1": "its second settings page: its name in the game's settings list",
    "Code.dd7921a2": "that page's header, after 'GTFO <version> - '",
    "Code.7c865725": "an alert kind, glued into the custom-sound chat lines (UI_CustomSounds_Set / _Removed)",
    "Code.0b8804f7": "an alert kind, glued into the custom-sound chat lines (UI_CustomSounds_Set / _Removed)",
    "Code.7c851ca1": "an alert kind, glued into the custom-sound chat lines (UI_CustomSounds_Set / _Removed)",
    "Code.25f5e988": "an alert kind, glued into the custom-sound chat lines (UI_CustomSounds_Set / _Removed)",
    "Code.fadf130a": "a Special Alerts check box: alert when entering a fatigue area",
    "Code.9033046d": "a Special Alerts check box: alert when out of breath under water",
    "Code.d1de7ff6": "a Special Alerts check box",
    "Code.0b88076b": "the right end of the volume slider",
    "Code.0b880869": "the left end of the volume slider",
    "Code.6de85aad": "the volume slider's title (GTFO's own sound volume)",
    "Code.c33fe509": "chat, under the command list when the addon is suspended",
}
BOX = {"Code.7c8cdc45", "Code.0e043268", "Code.0b88076b", "Code.0b880869"}   # keys in a fixed box
LONG = {"Code.7c8cdc45": 6, "Code.0e043268": 9, "Code.0b88076b": 6, "Code.0b880869": 6}   # key -> its own limit
MAXLEN = 34         # a fixed box: the UA at most this long unless in LONG
MAX_BATCH = 150
BATCH_FILES = {}    # file -> batch; every other file: batch 1
BATCHES = [(1, "its texts")]
PLURAL = re.compile(r"\{([^{}|]*)\|([^{}|]*)\|([^{}|]*)\}")
NUMBER_BEFORE = re.compile(r"(?:%\d*(?:\.\d*)?[df]|%s)\s*$")     # a number slot right before a plural mark


def batch_of(file):
    return BATCH_FILES.get(file, 1)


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
    if re.fullmatch(r"[a-z]+", en) and en not in WORDS:
        return False, "machine word"
    if re.fullmatch(r"/\S+|\S*[:=]", en):
        return False, "command or key"
    if "n" in sorts(key, en):
        return False, "game name in a slot"
    return True, ""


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
    if "n" in sorts(key, en):
        problems.append("a game name slot: the line stays English")
    if en.count("|c") != ua.count("|c") or en.count("|r") != ua.count("|r"):
        problems.append("colour codes (|c...|r) differ in number")
    if re.match(r"\|c[0-9a-fA-F]{8}", en) and not ua.startswith(en[:10]):
        problems.append("the colour code at the start moved")
    if en.count("\n") != ua.count("\n"):
        problems.append("line breaks differ in number")
    for ch, why in (("—", "a long dash"), ("–", "a long dash"), ("·", "a middle dot"), ("•", "a bullet"),
                    ("«", "angle quotes"), ("»", "angle quotes")):
        if ch in ua and ch not in en:
            problems.append(f"no {why} (the Cyrillic font and the owner's rule)")
    for rx, (use, why) in BANNED.items():
        if re.search(rx, ua, re.I):
            problems.append(f"banned word: use {use} ({why})")
    limit = LONG.get(key, MAXLEN) if key in BOX else None
    if limit and len(plain.split("\n")[0]) > limit:
        problems.append(f"too long for its box: {len(plain)} > {limit}")
    return problems
