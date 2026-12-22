"""Which SpellActivationOverlay 3.1.5 texts UADD_SpellActivationOverlay translates, what each template slot holds, the batches, and the check.
Used by tools/make_sao_text.py (through tools/key_text.py) and tools/sao_source.py. SpellActivationOverlay 3.1.5 is MIT (its notice goes with copies).

Nothing here names its English: every row is keyed Code.<hash>, UADD.Hash of one string literal (escapes decoded).
Slot letters (key_text.py), one per %s slot: v a value (number, money, clock, date), f the player's own names, n a
game name (the line stays English unless a route gives it), t our text glued in, u a duration in English units.
Plurals are written in Ukrainian as {one|few|many} after a number slot: "%d {квест|квести|квестів}".
"""
import re

import key_text as K
from test_banned_words import BANNED

# The tables below come from the scan (tools/sao_source.py all): key -> slot letters, reasons, limits
SORTS = {           # key -> one letter per %s slot
    "Code.d71f9859": "vv",      # migrated options from pre-X to X: the version, twice
    "Code.2eb6b858": "f",       # disabled class %s: shutdown.lua strips " %s" and " :)" with gsub; the class is never shown
    "Code.4a1e542a": "f",       # because of %s: an addon name (proper name)
    "Code.d19aad4f": "f",       # Open %s: an addon name
    "Code.788ecd3f": "f",       # Disable when %s is installed: an addon name
    "Code.a452b079": "v",       # Optimized for %s: a game build name built from game globals (kept as the game makes it)
    "Code.9e5e95d1": "vv",      # installed build, expected build: coloured build names
    "Code.5dc33a04": "f",       # %s spell alerts ...: the addon name
    "Code.79f64a1b": "f",       # under %s: the option path made of game globals (already the game's words)
}
_DEV = "a developer report line (MoP+ only): the details are free English, so it stays English"
STAY = {
    "Code.3ee168dd": "a colour code string (ffff0000), not a shown text",
    "Code.0549d59a": _DEV, "Code.ff28d8ec": _DEV,
    "Code.b101b6aa": "Heating Up is a mage spell name (a game name): runtime route U.UALL.Spell, never written by us (lesson 9)",
}
WORDS = {"Up"}      # one lower-case word texts that are shown, and words too short to pass as one
NOTES = {
    "Code.b101b6aa": "mage option subtext: the spell name of Heating Up (a game name)",
    "Code.add936d1": "option subtext (mage freeze effects)",
    "Code.51e0cf98": "option subtext (warrior)",
    "Code.d71f9859": "chat: options moved to the new version (Info line, Forever)",
    "Code.4131de4a": "checkbox in the panel",
    "Code.0988df04": "shutdown overlay reason",
    "Code.2eb6b858": "shutdown overlay reason: only the stripped form shows (gsub of ' %s' and ' :)'): keep both marks",
    "Code.4a1e542a": "shutdown overlay reason (another SAO addon installed)",
    "Code.d19aad4f": "shutdown overlay button",
    "Code.788ecd3f": "shutdown overlay checkbox",
    "Code.a452b079": "panel header, second line",
    "Code.6fe0e36e": "panel header (gradient text, per character colour codes), universal build",
    "Code.9e5e95d1": "chat: wrong build installed (Info)",
    "Code.b7379e84": "checkbox: debug to chat",
    "Code.78677e16": "checkbox (MoP+ only)",
    "Code.5dc33a04": "popup SAO_DISABLE_GAME_ALERT text (MoP+ only)",
    "Code.77050af9": "popup text piece 1 of 2 (the code glues with ..) (MoP+ only)",
    "Code.ef2f4aff": "popup text piece 2 of 2 (MoP+ only)",
    "Code.0f5ff5d9": "chat line 1 of 2 after the popup (MoP+ only)",
    "Code.ab6076f8": "chat line 1 of 2 after the popup (MoP+ only)",
    "Code.d73a7cbf": "chat line 2 of 2, piece 1 (the code glues with ..) (MoP+ only)",
    "Code.79f64a1b": "chat line 2 of 2, piece 2 (MoP+ only)",
    "Code.26097eff": "checkbox (MoP+ only)",
    "Code.81da3a0d": "tooltip of the info icon (MoP+ only)",
    "Code.797e6df6": "chat: /sao in combat (Midnight only)",
    "Code.c218e0f5": "chat: reset begins",
    "Code.b0c0faa5": "chat: reset done",
    "Code.f6820c8c": "slider title", "Code.c796372c": "slider title", "Code.295e67da": "slider title",
    "Code.0b880c2f": "the orange word in brackets after two slider titles (Words.lua glues the line)",
    "Code.826ba4fb": "slider title", "Code.c295d247": "button", "Code.d42319cb": "checkbox", "Code.374caad0": "XML label",
}
BOX = {"Code.f6820c8c", "Code.c796372c", "Code.295e67da", "Code.f547a91e", "Code.e1897dff", "Code.0b880c2f",
       "Code.c295d247", "Code.d42319cb", "Code.374caad0", "Code.51e0cf98", "Code.add936d1"}   # fixed boxes: titles, buttons, shared rows
LONG = {            # key -> its own letter limit (lesson 5: not longer than the English)
    "Code.f6820c8c": 12, "Code.c796372c": 6, "Code.295e67da": 16, "Code.f547a91e": 8, "Code.0b880c2f": 3 + 3,
    "Code.e1897dff": 8, "Code.c295d247": 11, "Code.d42319cb": 15, "Code.374caad0": 12, "Code.51e0cf98": 14,
    "Code.add936d1": 6 + 2,
}
MAXLEN = 34         # a fixed box: the UA at most this long unless in LONG
MAX_BATCH = 150
BATCH_FILES = {}    # file -> batch; every other file: batch 1
BATCHES = [(1, "its texts"), (2, "more"), (3, "more"), (4, "more"), (5, "more"), (6, "more")]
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
    if en.startswith("|cff%") or (en not in WORDS and re.fullmatch(r"[A-Za-z]{1,2}", plain.strip())):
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
