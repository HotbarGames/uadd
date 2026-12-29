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
PIN = "1.60.50"
SORTS = {
    "Code.cf492171": "f", "Code.c5b81b9d": "f",     # info card: "... over <a player> ... talents / item level"
    "Code.b8a68d87": "n", "Code.c3a75def": "n",     # model viewer: the unit may be an NPC (a game name, lesson 9)
    "Code.5852cf40": "v",                           # XP bar tip: the slot holds a number (BreakUpLargeNumbers)
    "Code.7019a7b9": "t",                           # quest tip: the quest kind, our text (the game's tag keeps it EN)
    **{"Code." + h: "n" for h in (                  # battleground, zone, escort quest and item names (lesson 9)
        "fc565782", "8b36df75", "129ce750", "6a4f6903", "49471fd9", "bf8cafe8", "0ef8ae10")},
    "Code.42730469": "v", "Code.44bd8852": "v",     # quest ID numbers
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
    # 1.60.47 (2026-12-22)
    **{"Code." + h: "sample player name in the test summon" for h in (
        "dabb8a45", "a9eca552", "12e2de0f", "816d6eee", "b0b4344f", "03cc1827", "4648183b", "9449f18c", "ba875365",
        "bc95e6b7", "7ab480c7", "c1aa44e8", "3641ca01", "0dc6c9b3", "0dd5060f", "3f8c82cc")},
    **{"Code." + h: "a game name (item, holiday transform) as a label (lesson 9)" for h in (
        "0e17edae", "c13efcb1", "b23a8fa5", "b0a18e8d", "c8148b76", "c5fc88ea")},
    **{"Code." + h: "chat line glued with a spell name (lesson 6)" for h in ("8f6d5169", "17191c7f", "fa3cacd2")},
    # CreateSentence draws these sentences in pieces that are no key, so neither they nor their choices can be ours
    # until a hook rebuilds the sentence (a choice alone would give a half-Ukrainian line).
    **{"Code." + h: "sentence with a choice, drawn in pieces: needs a hook" for h in (
        "0f0d9556", "ca856dd3", "1a737412", "f221542e", "5a7cfddd", "b4f01619", "33349f44", "3a4ccb5a", "0e44f938",
        "bfa9809b", "82c16a39", "0196b51e", "39121a36", "3ae59258", "b42a9540")},
    **{"Code." + h: "a language's own name in the Language list" for h in (
        "cb4e554f", "6a578d75", "22921048", "2291fe1b", "3b029f93", "a5fe8016", "2a1b765b")},
    **{"Code." + h: "translation report for other game languages, sent to the author" for h in (
        "1f1ac2d0", "0fac64d4", "7259f36b", "995a50c7")},
    "Code.3e97879b": "key name",
    "Code.abc14530": "piece of a frame name",
    "Code.2bd85afb": "machine string (a unit link)",
    "Code.0edc9243": "piece of a game global's name",
    "Code.0a6e32e6": "import format word, read by the importer",
    "Code.68779df7": "import format word, read by the importer",
    "Code.dc0fb6e7": "a brand (the Blizzard theme)",
    "Code.83c5493e": "the addon's own name (a chain style)",
    "Code.3298b84c": "heading glued with the game's quality word",
    "Code.fc5ba446": "tooltip tag in the tooltip body that ClassicUA translates",
    "Code.443d8fad": "fallback for the game's own Requires line",
    "Code.72771daf": "glued after the game's Requires line (lesson 6)",
    "Code.b0d4d7f6": "glued with a puzzle pattern's name",
}
# Bare words the code uses as frame-name pieces, table fields or kinds; shown only when inside L[...] (ctx "L").
TOKENS = {"Code." + h for h in ("7c8a9822", "0b8814ae", "7c8e906e", "7c8bb125", "8f241115", "8f2a076c", "7c833fc8",
                                "add936d1", "0cfa484e", "7c86cb0e", "7c898026", "0b88251c", "0b881080",
                               "0e647082", "0b882632")}    # the last two: frame-name pieces of the XP bar and its tip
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
WIDE = {"Code.b72d048e": 9}     # a tab whose glossary word is one letter over the guess; tools/test_width.py measures it
MAX_BATCH = 150
BATCH_FILES = {}    # file -> batch; every other file: batch 1
EXCLUDE = [         # (first, last, why) line ranges of Leatrix_Plus.lua left out (moved to 1.60.50 by section, 2026-12-29)
    (987, 995, "talent tree names: game names, a table built once"),
    (2006, 2063, "scene place names: game names (lesson 9)"),
    (7556, 7556, "a note only for the author (after /ltp admin)"),
    (10089, 10259, "built-in quest rules: NPC names, quest titles, what each NPC is for (game names, lesson 9)"),
    (10688, 10688, "battleground names: game names"),
    (16114, 16220, "admin-only test sound notes"),
    (22486, 22486, "report-to-author data"), (22489, 22489, "report-to-author data"),
    (22494, 22494, "report-to-author data"), (22496, 22497, "report-to-author data"),
    (22500, 22501, "report-to-author data"),
    (22944, 22964, "dead debug code"),
    (23463, 23473, "a filter's name lists: other players' names"),
    (26789, 26798, "tooltip tag words of other game languages: never shown on an English client"),
    # The tooltip body also holds the item level and talent spec lines: the spec is a talent tree name (game name,
    # lesson 52) and the addon compares the drawn heading (lesson 14), so they stay English with it.
    (26800, 27012, "the Enhance tooltip body: ClassicUA translates it"),
    (27014, 27742, "the Enhance tooltip body: ClassicUA translates it"),
    (28608, 28608, "zone names in eight languages, compared with the zone"),
    (28764, 29453, "music player page 9: game names and the words it compares (lead 6)"),
    (29520, 29567, "Settings canvas: addon names and its web address"),
    (29680, 30050, "LoadVarChk: setting names"),
    (34506, 34506, "sent to the General channel: other players read it"),
    # /ltp: only the commands its help lists are the player's (reset, wipe, realm, rest, quest, hk, grid, zygor,
    # movie, enigma, rsnd, ra, con, help); the rest are the author's (lead 4: /ltp debug prints stay English)
    (34836, 34888, "/ltp developer commands"), (34921, 34953, "/ltp developer commands"),
    (35020, 35046, "/ltp developer commands"), (35055, 35112, "/ltp developer commands"),
    (35119, 35205, "/ltp developer commands"), (35210, 35301, "/ltp developer commands"),
    (35307, 35323, "/ltp developer commands"), (35346, 35401, "/ltp developer commands"),
    (35529, 35651, "/ltp developer commands"), (35672, 35684, "/ltp developer commands"),
    (35746, 35756, "/ltp developer commands"),
    (35760, 37151, "/ltp developer and admin commands"),
]
AREAS = [           # (first, last, batch, what) line ranges of Leatrix_Plus.lua
    (1, 4807, 1, "automation, social, info card options"),
    (4808, 11840, 2, "keybinds, social, mute, Wowhead, dressing room, loot, quests"),
    (11841, 18862, 3, "sell junk, repair, durability, chat, sound finder"),
    (18863, 24751, 4, "chat history, minimap, flight, transforms, Train All, filters, release"),
    (24752, 34808, 5, "recent chat, tooltip, borders, panel helpers, events"),
    (34809, 37184, 6, "/ltp help and the player's /ltp messages"),
    (37185, 99999, 7, "options panel pages (checkbox labels and tips)"),
]
BATCHES = [         # batch number -> what it covers (split() cuts an area over MAX_BATCH into equal parts)
    (1, "info card, model viewer, automation options (lines 1-4719)"),
    (2, "keybinds, social, mute, Wowhead, dressing room, loot, quests (4720-11641)"),
    (3, "sell junk, repair, durability, chat, sound finder (11642-18681)"),
    (4, "chat history, minimap button and its menu, flight times (18682-)"),
    (5, "transforms, Train All, filters, release, weather, widgets"),
    (6, "recent chat, tooltip options, borders, panel helpers, events (24533-34113)"),
    (7, "/ltp help and the player's /ltp messages (34114-36483)"),
    (8, "options panel pages, first half (36484-)"),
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


BUTTONS = {"CreateButton", "SetText", "MakePanelTabs", "SetButton", "MakeSortHeading", "MakePage"}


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
    limit = WIDE.get(key, LONG.get(key, MAXLEN)) if key in BOX else None
    if limit and len(plain.split("\n")[0]) > limit:
        problems.append(f"too long for its box: {len(plain)} > {limit}")
    return problems
