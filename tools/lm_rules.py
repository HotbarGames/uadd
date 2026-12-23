"""Which Leatrix Maps texts UADD_LeatrixMaps translates, what each template slot holds, the batches, and the check.
Used by tools/make_lm_text.py (through tools/key_text.py) and tools/lm_source.py. Leatrix Maps has no licence file: all rights reserved.

Nothing here names its English: every row is keyed Code.<hash>, UADD.Hash of one string literal (escapes decoded).
Slot letters (key_text.py), one per %s slot: v a value (number, money, clock, date), f the player's own names, n a
game name (the line stays English unless a route gives it), t our text glued in, u a duration in English units.
Plurals are written in Ukrainian as {one|few|many} after a number slot: "%d {місце|місця|місць}" (U.Plural).

Glued lines (lesson 6: all ours, or the whole line English). The module joins these pieces; each piece is its own row:
  checkbox caption .. "*"                         the caption row, then a star (a reload is needed)
  checkbox tip .. "|n|n* " .. d5292878            the tip row, two breaks, a star, the reload row
  tip .. "|n|n|cff00AAFF" .. 82e06e01 .. " " .. <ElvUI's module name, English: STAY 610be04d> .. " " .. 0e32c72b .. "."
  first run print: 0d1de783 .. " " .. <coloured /ltm> .. " " .. d00a6881
  discovery button tip body: d6c46da8 or 5d24a081, two spaces, 24c9ccc6
  keybinding tip: 4665e4a3 .. "|n|n" .. f291d0b2
  zone levels: 0d75bacd .. ": " .. <number>                (value)
  discovery hover: <area, a game name> .. " |cff999999(" .. d41bae88 .. ")|r"
  map pins (Icons): e64b614e / 1bbb67cf / 56df4a1c / 26a7b8ba .. " " .. <place> [.. ", " .. <zone>]
                    [.. " " .. fff0be98 .. " " .. <place> .. ", " .. <zone>]   places and zones are game names (n)
  POI tooltip footer: 8f241115 (dungeon) or 7c8bb125 (raid) under a dungeon name (n)
"""
import re

import key_text as K
from test_banned_words import BANNED

PIN = "1.60.47"
SORTS = {}          # key -> one letter per %s slot (no shown template has a %s slot: the three "%d places" are v)
STAY = {            # key -> why it stays English (lesson 14 and lead decision 6)
    "Code.b127e98f": "the addon's own name (TOC Title, minimap button, panel title, help header)",
    "Code.dc0fb6e7": "a map theme named after the game's maker: a brand, kept as it is",
    "Code.50ad86fd": "the gem game's own name (Gemfall): a title kept as it is, like the Gamer theme's screens (lead 6)",
    "Code.1b61271e": "the game's own name (WoW Forever), a brand",
    "Code.610be04d":"ElvUI's module name, glued into a lock reason: ElvUI's own words (lead 6)",
    **{"Code." + h: "a language's own name in the language dropdown (lead 6)" for h in (
        "cb4e554f", "6a578d75", "22921048", "2291fe1b", "3b029f93", "a5fe8016", "2a1b765b")},
}
# Game names (zones, towns, dungeons, raids, an NPC) and lines that hold one (lesson 9, lead 7): the Icons pin
# names, read at load. Never our rows; the module asks UADD.UALL routes for them. Listed one by one so a new
# word in the Icons file comes up as a row to judge (lesson 42).
GAME = {"Code." + h for h in """
    0011a1b1 00ba5d10 03aac015 040b3443 041b2e7d 04b846cc 05d53aa2 07c611fe 08a7f830 08f61b94 0c3efc4f 0f8e5640
    10a35cb7 112350ab 14866f5c 16ea7fd6 1986a71d 19f4197a 2285ace6 240da4e0 24186e55 25a6e5b2 2695b4ac 27d6c508
    29574c9c 2a761ef8 2acdb3dc 2c8c037d 2cdb50e2 2d3c33ce 2f29efbf 301d9cd7 3673c611 3677dcbe 36ad908c 37d3568f
    397a8f07 3a803791 3b3c6c07 3bc6bef5 3d5f7768 3f18d2ed 40413d9b 40add095 42c46774 43007fd4 435e65d6 43cc2dc0
    43d62cb0 4990d51e 4a45ac4d 4ccc051c 50b34e07 53878791 541c96c3 541eeaa0 54459ef9 54f05436 56383ecc 569d1742
    5882626e 5a6d38fe 5a73fe3b 5cf07e3d 618f83e2 63cc08a2 64a363b8 65782c9d 6c2d4b0f 6cdb0732 7252153d 765261ac
    76d73986 7867071d 7911856b 798454b2 7a017f4d 7b9cdf67 7fa24035 803ef67c 809a787e 80c2bceb 82a46a1b 86975b73
    87cba35b 88af45c6 8d0cefe8 8e4067fa 8f11a955 8f711426 9072cf62 928a9fd3 953ae019 956f1fac 960b8d27 9696a410
    977a959f 980372e8 987687cc 98aebc6c 99b0c042 99ba8d27 99d430a1 9aa363a5 9b379952 9d9f080e a0d96501 a2a0e0c8
    a4975402 a4ac8eb3 a5890203 a7c46b1e ab48d0da abd600d0 ac51e0ff af4baea8 b04090e5 b0603ff6 b0b8a102 b17f1882
    b17f3208 b198ad5f b1c2a30f b39281b2 b43a1c2f b632cc54 b655158b b73f0c79 b80b4c45 b9c44a4c bb6e0170 bbb418d9
    bcf9d2d0 bd9178eb c0c7e6be c2f1342e c51fbcb1 c57966aa c75a97dc c775f110 cbe95570 ce428e7e cef9fa1a d32784f7
    d3be5fa0 d437b721 d4b2611b d63150c0 d8d4286b dbda08f6 dce64809 dd7e30b9 de38fd3a e09279fc e2359bb0 e2381bc8
    e243796f e27401ee e44033a4 e772b5ec e8dd6bcd eb775cb4 edbbaaff ee8e749e f3475459 f3bc1f18 f4e8493a f67202bf
    f966348e fa927d1c fd00eb20 ff37411f bc006424 0a9a05bc
""".split()}
# Bare words the code uses as pin kinds, frame-name pieces or setting values; shown only inside L[...] (ctx "L").
TOKENS = {"Code." + h for h in ("0d31e1b0", "0b87db09", "8f241115", "7c8bb125", "0cd7afd0", "8f2a076c", "d1a17020",
                                "7c887790", "c320d7b4", "0b88085f", "0e063143", "0b881080", "c2989091")}
# Call contexts that never show their string: lookups, icons, sounds, saved settings, a lock's option name.
SKIP_CTX = {"IsObjectType", "SetButtonIcon", "pairs", "ipairs", "PlaySoundFile", "SetIcon", "LoadVarChk", "Lock",
            "LibStub", "colorString=", "dnTex=", "rdTex=", "[...]=", "name=", "text="}
WORDS = {"explored", "module"}   # one lower-case word texts that are shown (glued lines above)
NOTES = {           # key -> where it shows (the glue is in the docstring)
    "Code.d5292878": "after a checkbox tip that needs a reload: tip, two line breaks, '* ', this",
    "Code.82e06e01": "blue lock reason under a tip; then ElvUI's module name (English), then Code.0e32c72b and a full stop",
    "Code.0e32c72b": "the last word of the ElvUI lock reason, before a full stop",
    "Code.0d75bacd": "zone levels on a continent map: this, ': ', a number",
    "Code.d41bae88": "discovery hover label: <area> (this), in grey brackets",
    "Code.0d1de783": "first-run chat line: this, the /ltm command, Code.d00a6881",
    "Code.d00a6881": "first-run chat line, after '<Code.0d1de783> /ltm'",
    "Code.24c9ccc6": "discovery button tip: after Code.d6c46da8 or Code.5d24a081 and two spaces",
    "Code.f291d0b2": "keybinding row tip: after Code.4665e4a3 and two line breaks",
    "Code.e64b614e": "map pin: this, a place, a zone (game names); also compared with pin data: change drawn lines only",
    "Code.1bbb67cf": "map pin: this, a place, a zone (game names); also compared with pin data: change drawn lines only",
    "Code.56df4a1c": "map pin: this, a place (game names); also compared with pin data: change drawn lines only",
    "Code.f58c3b3e": "map theme dropdown: a faction name, the sources' word (ClassicUA, then UALL Forever)",
    "Code.0d54b4b7": "map theme dropdown: a faction name, the sources' word (ClassicUA, then UALL Forever)",
    "Code.26a7b8ba": "map pin: this, a city (game names)",
    "Code.fff0be98": "map pin: '<to> <place>, <zone> this <place>, <zone>'",
    "Code.8f241115": "map pin and POI tooltip footer under a dungeon name",
    "Code.7c8bb125": "map pin and POI tooltip footer under a raid name",
    "Code.0d3ad9d1": "map theme dropdown: the opt-in games theme (its own screens stay English, lead 6)",
}
CAP = {}            # key -> (width cap in px or None, what holds it): filled by tools/lm_source.py through cap_of
CAPS = {            # fixed caps by key (lesson 5, lead decision 8)
    "Code.0e9a5cf4": (200, "zone menu button in the map title bar"),
    "Code.73a63428": (200, "zone menu entry, also shown on its 200 px button"),
    "Code.174880f7": (130, "keybinding row label"),
    "Code.61bf4bdc": (120, "keybinding key button"),
    "Code.7c89bbd5": (120, "keybinding key button"),
    "Code.07c01de3": (140, "colour swatch label"),
    "Code.82d891f3": (140, "colour swatch label"),
    "Code.204fdb34": (140, "colour swatch label"),
}
PX = 6.5            # px per letter of UADD's Cyrillic font at the panels' size (a guess on the safe side; measure in game)
MAX_BATCH = 150
ICONS = "Leatrix_Maps_Icons.lua"
EXCLUDE = [         # (first, last, why) line ranges of Leatrix_Maps.lua (1.60.45) left out (lead decision 6)
    (22, 33, "wrong-version check: its chat line stays English"),
    (482, 3340, "the opt-in gem game (Gemfall): its board, hint, scores and help; hand-set fonts, fixed sizes"),
    (4738, 5145, "the opt-in Handheld map theme: the console's power and boot screens and its gem board; hand-set fonts"),
    (6505, 6552, "dungeon map level names: game names (lesson 9)"),
    (6555, 7199, "dungeon pins: entrance, level and boss names: game names"),
    (8110, 8339, "/ltm dun preview list, /ltm duncheck prints, dungeon names compared with pin data (lesson 14), "
                 "/ltm dun preview prints: developer commands"),
    (12592, 12737, "news: the once-per-version map notice about new defaults, hidden for good by its checkbox (lesson 43)"),
    (14671, 14718, "memory usage readout: dead code (its only call is commented out)"),
    (14719, 14770, "the game Settings canvas: brand, author, web address"),
    (16399, 17110, "/ltm developer and admin commands (zonemasks to admin), with the arrow tool"),
]
AREAS = [           # (first, last, batch, what) line ranges of Leatrix_Maps.lua; the Icons file goes to batch 2
    (1, 11103, 1, "world map features and their panels"),
    (11104, 99999, 2, "discovery, main panel, chat, map pins"),
]
BATCHES = [         # batch number -> what it covers (split() cuts an area over MAX_BATCH into equal parts)
    (1, "world map features and their settings panels (Leatrix_Maps.lua 1-11103)"),
    (2, "discovery, main panel, chat lines (11104-) and the map pin words"),
]
PLURAL = re.compile(r"\{([^{}|]*)\|([^{}|]*)\|([^{}|]*)\}")
NUMBER_BEFORE = re.compile(r"(?:%\d*(?:\.\d*)?[df]|%s)\s*$")     # a number slot right before a plural mark


def batch_of(file, line=0):
    if file == ICONS:
        return 2
    for a, b, n, _ in AREAS:
        if a <= line <= b:
            return n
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
    while n > len(BATCHES):     # an update with more texts: extra batches get a plain label (answers are kept by key)
        BATCHES.append((len(BATCHES) + 1, "more texts (an update split an area into more batches; see the file headings)"))
    return out


def cap_of(key, ctx, en):
    """(px or None, what holds it) for a text in a fixed width (lesson 5), or None where it wraps."""
    if key in CAPS:
        return CAPS[key]
    if "|n" in en or "\n" in en or en.rstrip().endswith((".", "!", "?", ":")):
        return None
    if ctx == "MakeCB":
        return 172, "checkbox caption"
    if ctx == "CreateButton":
        return None, "button: its width is the label + 20 px"
    return None


def letters(key, en):
    """Most letters the Ukrainian may take, or None (no cap)."""
    if key not in CAP:
        return None
    px, _ = CAP[key]
    if px is None:
        return len(en) + max(2, len(en) // 5)                # a button: about its English width
    return max(int(px / PX), len(en))                       # never forced shorter than the English


def note(key, file, line, ctx):
    cap = ""
    if key in CAP:
        px, what = CAP[key]
        cap = f"; width: at most {px} px ({what})" if px else f"; width: {what}, keep it near the English length"
    return (NOTES.get(key) or f"{file}:{line}" + (f" ({ctx})" if ctx else "")) + cap


def keep(key, en, ctx="", file=""):
    """(kept, reason left out)."""
    if key in STAY:
        return False, "stays English"
    if key in GAME:
        return False, "game name"
    if ctx in SKIP_CTX:
        return False, "machine use"
    if key in TOKENS and ctx != "L":
        return False, "machine word"
    if re.search(r"https?://|www\.|\.(?:com|gg|org|io)\b", en):
        return False, "web address"
    if re.fullmatch(r"[A-Z]+-|[A-Z]?[a-z_]+\d[\w.]*|[a-z]+[A-Z]\w*|[A-Z][a-z]+[A-Z]\w*[-.\d]*|\w+\.blp", en):
        return False, "machine word"
    if re.fullmatch(r"\s*\|cff[0-9a-fA-F]{0,6}", en):
        return False, "format piece"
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
    if key in GAME:
        problems.append("a game name: never written by us (lesson 9)")
    if en.count("|c") != ua.count("|c") or en.count("|r") != ua.count("|r"):
        problems.append("colour codes (|c...|r) differ in number")
    if re.match(r"\|c[0-9a-fA-F]{8}", en) and not ua.startswith(en[:10]):
        problems.append("the colour code at the start moved")
    if en.count("\n") != ua.count("\n") or en.count("|n") != ua.count("|n"):
        problems.append("line breaks differ in number")
    for ch, why in (("—", "a long dash"), ("–", "a long dash"), ("·", "a middle dot"), ("•", "a bullet"),
                    ("«", "angle quotes"), ("»", "angle quotes")):
        if ch in ua and ch not in en:
            problems.append(f"no {why} (the Cyrillic font and the owner's rule)")
    for rx, (use, why) in BANNED.items():
        if re.search(rx, ua, re.I):
            problems.append(f"banned word: use {use} ({why})")
    limit = letters(key, en)
    if limit and len(plain.split("\n")[0]) > limit:
        problems.append(f"too wide (lesson 5): {len(plain)} letters > {limit} ({CAP[key][1]})")
    return problems
