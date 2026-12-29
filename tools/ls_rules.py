"""Which Leatrix Sounds texts UADD_LeatrixSounds translates, what each template slot holds, the batches, the box limits
and the check. Used by tools/make_ls_text.py (through tools/key_text.py) and tools/ls_source.py. Leatrix Sounds has no
licence file: all rights reserved.

Nothing here names its English: every row is keyed Code.<hash>, UADD.Hash of one locale key (the shown English: the
addon's L is key->key). Line numbers are of Leatrix_Sounds.lua at PIN; tools/test_ls_text.py fails when the pinned
version moves, so the ranges get checked again on each update.
Slot letters (key_text.py), one per %s slot: v a value (number, money, clock, date), f the player's own names, n a
game name (the line stays English unless a route gives it), t our text glued in, u a duration in English units.
Plurals are written in Ukrainian as {one|few|many} after a number slot: "%d {звук|звуки|звуків}".
"""
import re

import key_text as K
from test_banned_words import BANNED

PIN = "1.60.48"
# The three kit titles' %s holds `what`: our "all %d selected sounds" text, or a sound file's ID (digits). Words.lua's
# `t` reader must take both (lead decision 5): a number there is a value, never English.
SORTS = {"Code.4457dc28": "t", "Code.b0745bbb": "t", "Code.bfcc6492": "vvt"}
INNER = "Code.5c3c2ecc"     # the text those slots hold (itself a template with a %d)
STAY = {            # key -> why it stays English
    "Code.a7d037ec": "never drawn whole: its page cuts it at the slot and draws three labels, so both stay in v1",
    "Code.b42282a7": "the middle one of those three labels",
    "Code.a9c78a1a": "the addon's own name (brand, header, help, canvas, Settings category; lead 4)",
    "Code.177c061e": "the version table: a game's title (lead 4, lesson 9)",
    "Code.1b61271e": "the game's title; also the Forever music folder's label (a game name, lead 4)",
    "Code.50b55533": "the version table: a game's title (lead 4, lesson 9)",
    "Code.f3643a95": "the version table: a game's title (lead 4, lesson 9)",
    "Code.b136e02c": "the version table: a game's title (lead 4, lesson 9)",
    "Code.0f68faf9": "the version table: an expansion's name (lead 4, lesson 9)",
    "Code.160be0e8": "the wrong-version print: only on a client the addon does not support",
    "Code.057fbe5e": "an imported sound's name when its line has none: saved in the muted list (lesson 14)",
    "Code.459d1cfa": "glued after a creature, mount or pet name (a game name, no route): the line stays English in v1 "
                     "(lead 5)",
    **{"Code." + h: "a language's own name in the language list (lead 3: only 'Automatic' is ours)" for h in (
        "cb4e554f", "6a578d75", "22921048", "2291fe1b", "3b029f93", "a5fe8016", "2a1b765b")},
}
WORDS = {"results", "result"}   # one lower-case word texts that are shown (the list header's "<N> results")
# The two words the code glues right after a number (the list header): Words.lua's Count runs U.Plural on them, so
# their Ukrainian may be one plural mark {one|few|many} with no number slot of its own.
COUNTED = {"Code.3f2ab7f7", "Code.192fd704"}
# Line ranges of Leatrix_Sounds.lua left out (first, last, why). A key whose every use is in them is left out too.
EXCLUDE = [
    (19, 24, "version table (game and product names) (lead 4)"),
    # Line 25 is read: its help title ("for <product>") ends the help's version line, so with no row the whole help page
    # would stay English on Forever (Words.lua Version). Its game title there stays English by STAY.
    (26, 45, "version table (game and product names) and the wrong-version print (lead 4)"),
    (7284, 7334, "Settings canvas: brand, game title, web address, slash command (lead 3)"),
]
# Ranges whose string values are shown through L[...] even with no locale key (the role table's one keyless label).
SHOWN = [(5117, 5129, "role labels: shown as L[label] (4948); one has no locale key")]
# Windows (first, last, batch, what): a row's window, review file and note come from its first use.
AREAS = [
    (1, 95, 1, "Menu: Music and Effects sub-menu rows (tables built at load, drawn 2358)"),
    (96, 1638, 1, "main panel: list header, listing messages, Stop / Previous / Next"),
    (1639, 2384, 1, "settings page and help column"),
    (2385, 2996, 1, "Menu button, its category menu and the mute list's submenu"),
    (2997, 3238, 1, "Mounts & Pets tab pages"),
    (3239, 3326, 2, "the defaults button's work and the mute functions"),
    (3327, 3978, 2, "the page that copies the mute list in or out (shown in place of the listing)"),
    (3979, 5076, 2, "sound kit view: nav menu, kit titles, kit bar, listing messages, chat kit line"),
    (5077, 5591, 2, "target sounds: voice, group headings, role labels (nav list)"),
    (5592, 6576, 2, "game right-click menus, ContextList pop-up, mount kit labels, chat lines"),
    (6577, 6880, 2, "track right-click menu"),
    (6881, 99999, 2, "loading panel jokes, chat lines"),
]
BATCHES = [(1, "main panel, sub-menus, settings and help, Menu, Mounts & Pets pages (lines 1-3238)"),
           (2, "the page that copies the mute list in or out, sound kit view, target sounds, game menus, track menu, loading jokes, "
               "chat (3239-)")]
# Box limits (lesson 5): (first, last, letters, plus, what) over the uses' lines. A row's limit is the smallest of its
# uses: `letters`, or its English length + `plus` when letters is 0. Widths the addon sets from the English when it
# makes the box: Ukrainian longer than that is cut or runs over.
BOXES = [
    (71, 78, 15, 0, "Music sub-menu row: width from the widest English at creation"),
    (80, 91, 13, 0, "Effects sub-menu row: width from the widest English at creation"),
    (927, 927, 0, 0, "Stop button: width from the English at creation"),
    (1063, 1063, 8, 0, "Previous button: 86 px with its icon"),
    (1066, 1066, 0, 0, "Next button: width from the English at creation"),
    (1685, 1685, 6, 0, "Back button: 70 px, one line"),
    (1853, 1853, 37, 0, "settings checkbox label: one line"),
    (1876, 1876, 37, 0, "settings checkbox label: one line"),
    (1906, 1906, 37, 0, "settings checkbox label: one line"),
    (1936, 1936, 37, 0, "settings checkbox label: one line"),
    (2047, 2047, 20, 0, "key button: 196 px"),
    (2089, 2093, 20, 0, "key button: 196 px"),
    (2177, 2177, 0, 0, "Set defaults button: English width + 20 px"),
    (2190, 2193, 0, 0, "Yes / No button: English width + 20 px"),
    (2389, 2389, 0, 0, "Menu button: width from the English at creation"),
    (2415, 2419, 13, 0, "category menu row: width from the widest English at creation"),
    (2749, 2749, 0, 0, "mute list's submenu row: width from the widest English at creation"),
    (2795, 2795, 13, 0, "category menu row: width from the widest English at creation"),
    (2837, 2837, 13, 0, "category menu row: width from the widest English at creation"),
    (3157, 3160, 0, 1, "tab: English width + 16 px"),
    (3756, 3756, 0, 0, "the page's button beside Back: width from the English at creation"),
    (4359, 4359, 6, 0, "Back button: menu button width"),
    (4463, 4464, 22, 0, "nav menu row: 164 px, no wrap"),
    (4500, 4500, 14, 0, "nav menu title (with the kit number): 156 px"),
    (4891, 4891, 22, 0, "track menu row: 164 px, no wrap"),
    (4930, 4930, 22, 0, "track menu row: 164 px, no wrap"),
    (4946, 4946, 22, 0, "track menu row: 164 px, no wrap"),
    (5096, 5096, 0, 3, "voice label in the nav list: width from the English labels, at most 220 px"),
    (5099, 5099, 26, 0, "nav list heading: width from the English headings, at most 220 px"),
    (5117, 5129, 0, 3, "role label in the nav list (joined with ', '): width from the English, at most 220 px"),
    (6199, 6199, 30, 0, "mount kit label in the nav list: at most 220 px"),
    (6338, 6338, 0, 0, "ContextList pop-up: English width + 30 px"),
    (6481, 6481, 0, 0, "ContextList pop-up: English width + 30 px"),
    (6581, 6586, 22, 0, "track menu row: 164 px, no wrap"),
    (6633, 6633, 21, 0, "track menu title: 156 px"),
    (6647, 6655, 22, 0, "track menu row: 164 px, no wrap"),
]
LINE_NOTES = [      # (first, last, note) for uses in these lines
    (558, 558, "list heading: the addon compares its data row, never the drawn one: swap only where drawn"),
    (793, 793, "the header's '<N> results': a number before it"),
    (1204, 1204, "the header's '<N> result': a number before it"),
    (1730, 1730, "language list's first row; the language names stay as they are"),
    (3552, 3553, "message line: the list's count and the copy hint glued with a space; each piece whole"),
    (3617, 3618, "message line: the two counts of the result (new, already in) glued with a space; each piece whole"),
    (4465, 4465, "chat line '<kit word> <kit number> (<N> sounds)'"),
    (4500, 4500, "a kit number follows it"),
    (4613, 4619, "kit title pieces joined with ', ' (labels, kit word + number, 'N of N', this)"),
    (4630, 4637, "kit title: the slot holds our 'all N selected sounds' text or a sound file's number"),
    (5564, 5564, "stands for a name when the unit has none (panel header)"),
    (5907, 5907, "a button on the game's right-click menu"),
    (6342, 6342, "a button on the game's mount journal menu and the pop-up"),
    (6485, 6485, "a button on the game's pet journal menu and the pop-up"),
    (6280, 6280, "stands for a name when the mount has none (panel header)"),
    (6442, 6442, "stands for a name when the pet has none (panel header)"),
    (7214, 7252, "chat line (gold, no prefix)"),
    (5969, 5969, "chat line (gold, no prefix)"),
    (6260, 6260, "chat line (gold, no prefix)"),
    (6452, 6452, "chat line (gold, no prefix)"),
    (2117, 2117, "chat line (gold, no prefix)"),
    (2265, 2313, "help column: one string glued from heading + body pieces; each piece whole"),
    (2290, 2290, "the search examples stay English: they match English sound file names"),
    (7023, 7032, "loading joke: a creature, item or person word inside takes ClassicUA's word, then UALL Forever's "
                 "(lesson 9)"),
    (7028, 7029, "game name inside (a place): ClassicUA's word, then UALL Forever's; none: say it without the place"),
]
NOTES = {}          # key -> where it shows (filled by tools/ls_source.py)
BOX = set()         # keys in a fixed box (filled by tools/ls_source.py from BOXES)
LONG = {}           # key -> its letter limit (the same)
MAXLEN = 34         # a fixed box with no own limit
MAX_BATCH = 150
PLURAL = re.compile(r"\{([^{}|]*)\|([^{}|]*)\|([^{}|]*)\}")
NUMBER_BEFORE = re.compile(r"(?:%\d*(?:\.\d*)?[df]|%s)\s*$")     # a number slot right before a plural mark


def area_of(line):
    return next((a for a in AREAS if a[0] <= line <= a[1]), None)


def batch_of(line):
    a = area_of(line)
    return a[2] if a else BATCHES[-1][0]


def excluded(line):
    return any(a <= line <= b for a, b, _ in EXCLUDE)


def shown_table(line):
    return any(a <= line <= b for a, b, _ in SHOWN)


def box_of(en, lines):
    """(letters, what) of the narrowest box among `lines`, or None."""
    best = None
    for line in lines:
        for a, b, letters, plus, what in BOXES:
            if a <= line <= b:
                n = letters or len(en) + plus
                if best is None or n < best[0]:
                    best = (n, what)
    return best


def note(key, en, file, lines):
    """file:lines (window); box: at most N letters (why); line notes."""
    a = area_of(lines[0]) if lines else None
    out = f"{file}:" + ",".join(str(x) for x in lines[:4]) + ("..." if len(lines) > 4 else "")
    out += f" ({a[3]})" if a else " (not found in its code)"
    box = box_of(en, lines)
    if box:
        BOX.add(key)
        LONG[key] = box[0]
        out += f"; box: at most {box[0]} letters ({box[1]})"
    for a2, b2, text in LINE_NOTES:
        if any(a2 <= x <= b2 for x in lines):
            out += "; " + text
    NOTES[key] = out
    return out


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


def keep(key, en, ctx=""):
    """(kept, reason left out)."""
    if key in STAY:
        return False, "stays English"
    if not en.strip():
        return False, "empty"
    plain = K.SPECIAL.sub("", en)
    if not K.LATIN_WORD.search(plain):
        return False, "no words"
    if "n" in sorts(key, en):
        return False, "game name in a slot"
    if ctx == "L":                  # a locale key, or a label shown through L[...]: shown as it is
        return True, ""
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
    # A plural mark stands for its many-form here, so line ends and box letters are measured as drawn.
    plain, problems = PLURAL.sub(lambda m: m.group(3), ua), []
    for m in PLURAL.finditer(ua):
        if not NUMBER_BEFORE.search(ua[:m.start()]) and not (key in COUNTED and m.start() == 0):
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
    if limit:
        first = re.sub(r"%[-+#0]*\d*(?:\.\d*)?[sdifx]", "", plain.split("\n")[0])
        if len(first) > limit:
            problems.append(f"too long for its box: {len(first)} > {limit}")
    return problems
