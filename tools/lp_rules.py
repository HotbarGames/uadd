"""Which Leatrix Plus texts UADD_LeatrixPlus translates, what each template slot holds, the batches, and the check.
Used by tools/make_lp_text.py (through tools/key_text.py) and tools/lp_source.py. Leatrix Plus has no licence file: all rights reserved.

Nothing here names its English: every row is keyed Code.<hash>, UADD.Hash of one string literal (escapes decoded).
Slot letters (key_text.py), one per %s slot: v a value (number, money, clock, date), f the player's own names, n a
game name (the line stays English unless a route gives it), t our text glued in, u a duration in English units.
Plurals are written in Ukrainian as {one|few|many} after a number slot: "%d {квест|квести|квестів}".
"""
import re

import key_text as K
from test_banned_words import BANNED

# The tables below come from the scan of the pin (tools/lp_source.py all). Line numbers are of Leatrix_Plus.lua at
# PIN; tools/test_lp_text.py fails when the pinned version moves, so the ranges get checked again on each update.
PIN = "1.60.39"
SORTS = {
    "Code.cf492171": "f", "Code.c5b81b9d": "f",     # info card: "... over <a player> ... talents / item level"
    "Code.b8a68d87": "n", "Code.c3a75def": "n",     # model viewer: the unit may be an NPC (a game name, lesson 9)
}
STAY = {            # key -> why it stays English (lesson 14: a saved or compared word; lead decision 6)
    "Code.9c369d6d": "chat history: restored lines are compared and saved (lead 6, lesson 14)",
    "Code.bf511c9f": "chat history: restored lines are compared and saved (lead 6, lesson 14)",
    "Code.36e2ba92": "chat history: restored lines are compared and saved (lead 6, lesson 14)",
    "Code.b129be22": "the addon's own name (TOC Title, Settings category)",
    "Code.6f2aee37": "another addon's name",
    "Code.1b61271e": "the game's title, compared with the build",
    "Code.34a6db7b": "the game's title",
    "Code.b7911d9d": "an expansion name: a game name (lesson 9)",
    "Code.0e2f3843": "Train All tooltip: glued with skill and trainer names (lead 6)",
    "Code.1b23b0de": "Train All tooltip: glued with skill and trainer names (lead 6)",
    "Code.9bccfa6b": "Train All tooltip: glued with skill and trainer names (lead 6)",
    "Code.110d639c": "spoken by the game's English text-to-speech voice",
    **{"Code." + h: "flight countdown spoken by the game's English text-to-speech voice" for h in (
        "9f35e0b1", "f32f5054", "462217bb", "e2eb6cab", "b6dfd9fe", "8be8ee54", "925c59c6", "9751c042",
        "5c708604", "5d9677f9", "264516b8", "f3965abf", "62f4393b")},
}
# Bare words the code uses as frame-name pieces, table fields or kinds; shown only when inside L[...] (ctx "L").
TOKENS = {"Code." + h for h in ("7c8a9822", "0b8814ae", "7c8e906e", "7c8bb125", "8f241115", "8f2a076c", "7c833fc8",
                                "add936d1", "0cfa484e", "7c86cb0e", "7c898026", "0b88251c", "0b881080")}
# Call contexts that never show their string: lookups, file and unit checks, saved fields, other addons' data.
SKIP_CTX = {"isNpcBlocked", "GetModule", "IsObjectType", "FileExists", "UnitExists", "LibStub", "PlaySoundFile",
            "strfind", "strmatch", "ipairs", "pairs", "tinsert", "Lock", "LoadVarChk", "ExpansionName", "ConsoleExec",
            "RunScript", "ImportLoadout", "MakeImportDataStream", "SendChatMessage", "print",
            "edgeFile=", "customLabel=", "realm=", "url=", "WowheadLock=", "BlizzardLock=", "wowheadLoc=",
            "dungeonURL=", "keep=", "sell=", "nosale=", "incompat=", "invalid=", "gameTitle=", "savedText=",
            "reportLink=", "rKey=", "dupKey=", "LevelLocale=", "auraType=", "[...]=", "name=", "text=",
            "genChannel=", "dnTex=", "dnType=", "buttonText=", "item=", "target="}
WORDS = {"durability"}  # one lower-case word texts that are shown (the repair chat line glues it)
NOTES = {}          # key -> where it shows
BOX = set()         # keys in a fixed box: filled by tools/lp_source.py from each text's call (box_limit)
LONG = {}           # key -> its own letter limit (the same)
MAXLEN = 34         # a fixed box: the UA at most this long unless in LONG
MAX_BATCH = 150
BATCH_FILES = {}    # file -> batch; every other file: batch 1
EXCLUDE = [         # (first, last, why) line ranges of Leatrix_Plus.lua left out (moved to 1.60.39 by content, 2026-12-02)
    (1678, 1735, "scene place names: game names (lesson 9)"),
    (2790, 2798, "talent tree names: game names, a table built once"),
    (8693, 8704, "item names: game names"),
    (12732, 12838, "admin-only test sound notes"),
    (17006, 17006, "report-to-author data"), (17009, 17009, "report-to-author data"),
    (17013, 17013, "report-to-author data"), (17015, 17015, "report-to-author data"),
    (17019, 17020, "report-to-author data"),
    (17355, 17375, "dead debug code"),
    (17662, 17672, "a filter's name lists: other players' names"),
    (20774, 21076, "the Enhance tooltip body: ClassicUA translates it"),
    (21218, 21221, "zone names in five languages, compared with the zone"),
    (21322, 22011, "music player page 9: game names and the words it compares (lead 6)"),
    (22078, 22126, "Settings canvas: addon names and its web address"),
    (22194, 22452, "LoadVarChk: setting names"),
    (24098, 24098, "sent to the General channel: other players read it"),
    # /ltp: only the commands its help lists are the player's (reset, wipe, realm, rest, quest, hk, grid, zygor,
    # movie, enigma, rsnd, ra, con, help); the rest are the author's (lead 4: /ltp debug prints stay English)
    (24157, 24209, "/ltp developer commands"), (24242, 24274, "/ltp developer commands"),
    (24341, 24367, "/ltp developer commands"), (24376, 24433, "/ltp developer commands"),
    (24440, 24526, "/ltp developer commands"), (24531, 24622, "/ltp developer commands"),
    (24628, 24644, "/ltp developer commands"), (24667, 24722, "/ltp developer commands"),
    (24850, 24972, "/ltp developer commands"), (24993, 25005, "/ltp developer commands"),
    (25067, 25077, "/ltp developer commands"),
    (25081, 26429, "/ltp developer and admin commands"),
]
AREAS = [           # (first, last, batch, what) line ranges of Leatrix_Plus.lua
    (1, 4660, 1, "automation, social, info card options"),
    (4661, 8475, 2, "keybinds, social, mute, Wowhead, dressing room, loot, quests"),
    (8476, 13322, 3, "sell junk, repair, durability, chat, sound finder"),
    (13323, 18988, 4, "chat history, minimap, flight, transforms, Train All, filters, release"),
    (18989, 24130, 5, "recent chat, tooltip, borders, panel helpers, events"),
    (24131, 26453, 6, "/ltp help and the player's /ltp messages"),
    (26454, 99999, 7, "options panel pages (checkbox labels and tips)"),
]
BATCHES = [         # batch number -> what it covers (split() cuts an area over MAX_BATCH into equal parts)
    (1, "info card, model viewer, automation options (lines 1-4660)"),
    (2, "keybinds, social, mute, Wowhead, dressing room, loot, quests (4661-8475)"),
    (3, "sell junk, repair, durability, chat, sound finder (8476-13322)"),
    (4, "chat history, minimap button and its menu, flight times (13323-)"),
    (5, "transforms, Train All, filters, release, weather, widgets"),
    (6, "recent chat, tooltip options, borders, panel helpers, events (18989-24130)"),
    (7, "/ltp help and the player's /ltp messages (24131-26453)"),
    (8, "options panel pages, first half (26454-)"),
    (9, "options panel pages, second half"),
]
PLURAL = re.compile(r"\{([^{}|]*)\|([^{}|]*)\|([^{}|]*)\}")
NUMBER_BEFORE = re.compile(r"(?:%\d*(?:\.\d*)?[df]|%s)\s*$")     # a number slot right before a plural mark


def batch_of(file, line=0):
    for a, b, n, _ in AREAS:
        if a <= line <= b:
            return n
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
    while n > len(BATCHES):     # an update with more texts: extra batches get a plain label (answers are kept by key)
        BATCHES.append((len(BATCHES) + 1, "more texts (an update split an area into more batches; see the file headings)"))
    return out


BUTTONS = {"CreateButton", "SetText", "MakePanelTabs", "MakeBarButton", "SetButton", "MakeSortHeading", "MakePage"}


def box_limit(ctx, en):
    """Letters a text may take in its box (lesson 5), or None where it wraps (tips, sentences)."""
    if "\n" in en or en.rstrip().endswith((".", "!", "?", ":")) or len(en) > 40:
        return None
    if ctx == "MakeCB":
        return max(30, len(en))                       # a label in a 194 px checkbox column
    if ctx in BUTTONS:
        return len(en) + max(2, len(en) // 5)         # a button or tab: about its English width
    return None


def note(key, file, line, ctx):
    box = f"; box: at most {LONG[key]} letters" if key in BOX else ""
    return (NOTES.get(key) or f"{file}:{line}" + (f" ({ctx})" if ctx else "")) + box


def keep(key, en, ctx=""):
    """(kept, reason left out)."""
    if key in STAY:
        return False, "stays English"
    if ctx in SKIP_CTX:
        return False, "machine use"
    if key in TOKENS and ctx != "L":
        return False, "machine word"
    if re.search(r"https?://|www\.|\.(?:com|gg|org|io)\b", en):
        return False, "web address"
    if re.fullmatch(r"[A-Z]+-|[A-Z]?[a-z_]+\d[\w.]*|[a-z]+[A-Z]\w*|[A-Z][a-z]+[A-Z]\w*[-.\d]*", en):
        return False, "machine word"
    if re.fullmatch(r"\s*\|cff[0-9a-fA-F]{0,6}", en):
        return False, "format piece"
    if en.startswith("/ltp"):
        return False, "command or key"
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
