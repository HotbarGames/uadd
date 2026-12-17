"""Which Syndicator texts UADD_Syndicator translates, what each template slot holds, the batches, and the check.
Used by tools/make_syn_text.py (through tools/key_text.py) and tools/syn_source.py. Syndicator is all rights reserved (its TOC says so).

Nothing here names its English: every row is keyed Code.<hash>, UADD.Hash of one string literal (escapes decoded).
Locale keys (L.KEY) are named, never their English: rows of Locales.lua come from its enUS block by key
(tools/syn_source.py), so its one-word texts ("machine words" elsewhere) are rows there.
Slot letters (key_text.py), one per %s slot: v a value (number, money, clock, date), f the player's own names, n a
game name (the line stays English unless a route gives it), t our text glued in, u a duration in English units.
Plurals are written in Ukrainian as {one|few|many} after a number slot: "%d {квест|квести|квестів}".
"""
import re

import key_text as K
from test_banned_words import BANNED, BANNED_IN

# key -> one letter per %s slot. Every %s of Syndicator's shown texts holds a value: a white-coloured count
# (tooltip lines, the options slider) or the TOC version. Character, guild and realm names (f) are never inside a
# template: the code glues them next to our texts (tooltip left side, /syns lines, /syn replies).
SORTS = {
    "Code.ef2d4cfd": "v",   # L.VERSION_COLON_X: the TOC version
    "Code.6850a96c": "v",   # L.X_CHARACTERS_SHOWN: the slider's number 1-40 (lead: plural-safe «label: number»)
    "Code.66e78abb": "v",   # L.TOTAL_X: colour code + count
    "Code.8801e734": "v",   # L.BAGS_X
    "Code.97c53f93": "v",   # L.BANK_X (also the warband line)
    "Code.b301b29a": "v",   # L.MAIL_X
    "Code.05184af4": "v",   # L.EQUIPPED_X
    "Code.3670bd09": "v",   # L.VOID_X (mainline only)
    "Code.629f1f7d": "v",   # L.AUCTIONS_X
    "Code.d078298c": "v",   # L.GUILD_X
}
# key -> why it stays English. Search words (L.KEYWORD_*) are left out by key in tools/syn_source.py.
STAY = {
    "Code.2619db65": "the addon's name (L.SYNDICATOR, its chat prefix, the options page name)",
    "Code.5849882e": "a price source name (an addon)",
    "Code.93cf5daa": "a price source name (an addon's price string)",
    "Code.9fb938c7": "a price source name (an addon's price string)",
    "Code.19010d6c": "a price source name (an addon's price string)",
    "Code.9326348d": "a price source name (an addon's price string)",
    "Code.a8493740": "a price source name (an addon)",
    "Code.b1735d73": "a price source name (an addon)",
    "Code.84ea45b2": "a price source name (an addon)",
    "Code.0e03e5ba": "a callback event name",
    "Code.9a7396a4": "an atlas name prefix",
}
# Call or field contexts whose strings no player reads: developer errors, debug prints, event names, frame kinds,
# the /syn config value message.
DEV_CTX = {"error", "assert", "print", "TriggerEvent", "GenerateCallbackEvents", "SetElementInitializer",
           "CreateFramePool", "OnAddonLoaded", "GetKeywordMenu", "GetOperatorMenu", "INVALID_OPTION_VALUE="}
WORDS = set()       # one lower-case word texts that are shown (code literals); Locales.lua rows go by key
# where each locale key shows (by key, so no English here)
_TIP = "item/currency tooltip line"
_OPT = "options page (Settings > AddOns > Syndicator)"
_HOVER = "options page: hover tip of a character/guild list button"
_SYNS = "/syns chat result"
_BLD = "search builder (inside Baganator's category editor)"
_MENU = "search builder: a menu row"
LKEY_NOTE = {
    "INVENTORY": _TIP + ": left of the total", "TOTAL_X": _TIP + ": right, count in white",
    "BAGS_X": _TIP + ": a part of the right text joined by ', '", "BANK_X": _TIP + ": a part (also the warband line)",
    "MAIL_X": _TIP + ": a part", "EQUIPPED_X": _TIP + ": a part", "VOID_X": _TIP + ": a part (mainline only)",
    "AUCTIONS_X": _TIP + ": a part", "GUILD_X": _TIP + ": a guild line's right text",
    "WARBAND": _TIP + " (mainline only); also /syns link text in brackets",
    "ALL_CHARACTERS_COLON": "currency tooltip: the total line's left text",
    "VERSION_COLON_X": _OPT + ": under the title", "AUCTION_VALUE_SOURCE": _OPT + ": dropdown label",
    "TOOLTIP_SETTINGS": _OPT + ": header", "X_CHARACTERS_SHOWN": _OPT + ": slider value (plural-safe: «label: number»)",
    "CHARACTERS": _OPT + ": right column header", "GUILDS": _OPT + ": right column header",
    "HIDE_IN_INVENTORY_TOOLTIPS": _HOVER, "SHOW_IN_INVENTORY_TOOLTIPS": _HOVER, "HIDE_IN_GOLD_SUMMARY": _HOVER,
    "SHOW_IN_GOLD_SUMMARY": _HOVER, "DELETE_CHARACTER": _HOVER, "DELETE_GUILD": _HOVER,
    "SEARCHED_EVERYWHERE_COLON": _SYNS + ": header before the typed term",
    "NO_RESULTS_FOUND": _SYNS + " (red)", "CANNOT_SEARCH_BY_ITEM_LINK": _SYNS + " (after the chat prefix)",
    "ANY_UPPER": _BLD + ": operator chip (keep short)", "ALL_UPPER": _BLD + ": operator chip (keep short)",
    "NOT_UPPER": _BLD + ": operator chip (keep short)",
    "ANY_TOOLTIP_TEXT": _BLD + ": operator hover tip", "ALL_TOOLTIP_TEXT": _BLD + ": operator hover tip",
    "NOT_TOOLTIP_TEXT": _BLD + ": operator hover tip",
    "AUCTION_LOWER": _BLD + ": chip label before < > = and a price (keep short)",
    "NO_MATCHING_KEYWORDS": _MENU + " (paste found nothing)", "INSERT": _MENU + " title",
}
for _k in ("SHOW_INVENTORY", "SHOW_EQUIPPED", "SHOW_GUILD_BANKS", "SHOW_CURRENCY", "SAME_CONNECTED_REALMS",
           "SAME_FACTION", "SHOW_RACE_ICONS", "SORT_BY_NAME", "HOLD_SHIFT_TO_DISPLAY", "SHOW_BLANK_LINE_BEFORE_INVENTORY",
           "SHOW_TOTAL_LINE_AFTER_CHARACTERS"):
    LKEY_NOTE[_k] = _OPT + ": checkbox"
for _k in ("BAGS_LOWER", "BANK_LOWER", "MAIL_LOWER", "EQUIPPED_LOWER", "VOID_LOWER", "AUCTIONS_LOWER", "GUILD_LOWER",
           "WARBAND_LOWER"):
    LKEY_NOTE[_k] = _SYNS + ": where an item is, before its count (lower case)"
for _k in ("WRAP_WITH", "UNWRAP", "COPY", "CUT", "PASTE", "CUSTOM_SEARCH", "ITEM_LEVEL", "ITEM_LEVEL_LESS",
           "ITEM_LEVEL_MORE", "ITEM_LEVEL_RANGE", "ITEM_LEVEL_EQUALS", "AUCTION_VALUE"):
    LKEY_NOTE[_k] = _MENU
GROUP_NOTE = _MENU + ": a keyword group's submenu heading only (the keywords under it and the group key stay English)"
NOTES = {
    "Code.20f77f1c": "/syn remove reply (chat, after the addon's name prefix)",
    "Code.9470b7e4": "/syn removeguild reply (chat, after the addon's name prefix)",
    "Code.d7d779d8": "/syn hide reply (chat, after the addon's name prefix)",
    "Code.4a68b4a0": "/syn hideguild reply (chat, after the addon's name prefix)",
    "Code.e99bec39": "/syn remove|hide reply: before the character name the player typed",
    "Code.75bafc01": "/syn removeguild|hideguild reply: before the guild name the player typed",
    "Code.fd403bac": "/syn remove reply: after the name",
    "Code.e0c83112": "/syn hide reply: after the name, before true/false (the module says так/ні there)",
    "Code.6fed547b": "/syn reply: before the unknown command word the player typed",
    "Code.9ae2c0d8": _BLD + ": item level chip label (keep short)",
    "Code.9ae2c11a": _BLD + ": item level chip label (keep short)",
    "Code.04b1944f": _BLD + ": item level range chip label (keep short)",
    "Code.9ae2c0f9": _BLD + ": item level chip label (keep short)",
}
# fixed or narrow boxes: the builder's operator chips and chip labels sit in one row of the category editor
BOX = {"Code.0b87d1cd", "Code.0b87d17e", "Code.0b880936",                     # L.ANY_UPPER, ALL_UPPER, NOT_UPPER
       "Code.46bd1758",                                                         # L.AUCTION_LOWER
       "Code.9ae2c0d8", "Code.9ae2c11a", "Code.04b1944f", "Code.9ae2c0f9"}      # item level chip labels
LONG = {"Code.0b87d1cd": 5, "Code.0b87d17e": 5, "Code.0b880936": 5, "Code.46bd1758": 9,
        "Code.9ae2c0d8": 9, "Code.9ae2c11a": 9, "Code.04b1944f": 9, "Code.9ae2c0f9": 9}
MAXLEN = 34         # a fixed box: the UA at most this long unless in LONG
MAX_BATCH = 150
BATCH_FILES = {}    # file -> batch; every other file: batch 1
BATCHES = [(1, "tooltip lines, options page, /syns, /syn replies, the search builder")]   # add one when it outgrows 150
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
    box = f"; box: at most {LONG.get(key, MAXLEN)} letters" if key in BOX else ""
    if key in NOTES:
        return NOTES[key] + box
    if ctx.startswith("L."):
        lkey = ctx[2:]
        if lkey.startswith("GROUP_"):
            return f"{ctx}: {GROUP_NOTE}"
        return f"{ctx}: {LKEY_NOTE.get(lkey, file)}{box}"
    return file + (f" ({ctx})" if ctx else "") + box


def keep_locale(key, lkey):
    """(kept, reason left out) for a text of Locales.lua's enUS block, by its locale key."""
    if lkey.startswith("KEYWORD_"):
        return False, "search word (stays English, lesson 14)"
    if key in STAY:
        return False, "stays English"
    return True, ""


def keep(key, en, ctx=""):
    """(kept, reason left out)."""
    if key in STAY:
        return False, "stays English"
    if ctx in DEV_CTX:
        return False, "developer text or event name"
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
    for rx, (use, why) in {**BANNED, **BANNED_IN.get("UADD_Syndicator", {})}.items():
        if re.search(rx, ua, re.I):
            problems.append(f"banned word: use {use} ({why})")
    limit = LONG.get(key, MAXLEN) if key in BOX else None
    if limit and len(plain.split("\n")[0]) > limit:
        problems.append(f"too long for its box: {len(plain)} > {limit}")
    return problems
