"""Which Liminal Passage texts UADD_LiminalPassage translates, what each template slot holds, the batches, and the check.
Used by tools/make_lim_text.py (through tools/key_text.py) and tools/lim_source.py. Liminal Passage has no licence file: all rights reserved.

Nothing here names its English: every row is keyed Code.<hash>, UADD.Hash of one string literal (escapes decoded), or
of a line the code glues from pieces (tools/lim_source.py GLUED). Map ids (C1, S01, E1, W02, T1, M3, N2) are those of
local/new-addon/LiminalPassage.md (stage 1 map, Liminal Passage 0.1.17).
Slot letters (key_text.py), one per %s slot: v a value (number, money, clock, date), f the player's own names, n a
game name (the line stays English unless a route gives it), t our text glued in, u a duration in English units.
Plurals are written in Ukrainian as {one|few|many} after a number slot: "%d {квест|квести|квестів}".
"""
import re

import key_text as K
from test_banned_words import BANNED

# A letter per %s slot (%d, %f are v by themselves). f in S14/S16: the /who query as the addon sends it (a search
# command, like "/lp" in a sentence: kept as it is); n: a zone, subzone, NPC or faction (ROUTED).
SORTS = {
    "Code.9e4abda6": "v",       # S10: seconds
    "Code.ee16a4e5": "v",       # W30: seconds
    "Code.c7b86f3b": "f",       # S14: the /who query
    "Code.546bf65c": "vfn",     # S16: count, the /who query, zone
    "Code.1cdca951": "vfn",     # S16 with its "capped" tail
    "Code.8f0feddf": "f",       # S21: a player's full name
    "Code.a741968a": "n",       # S29: the subzone or zone just recorded
    "Code.31ee5e3b": "n",       # S45: zone
    "Code.e7e078d1": "n",       # S53: a stop's name (NPC, city, area, a recorded subzone)
    "Code.848bbdf3": "v",       # W07: a count
    "Code.f68e4e63": "n",       # W08: the faction token, or our "Unknown" (Code.9b3bb635)
    "Code.b43992e3": "v",       # W34: seconds
    "Code.3392b4c5": "vv",      # W34: seconds, seconds
    "Code.72ab04a1": "v",       # W34: seconds
    "Code.0f2c013c": "f",       # W44: a player's full name
    "Code.a17369b3": "t",       # T3: a template language key, drawn as our word (Code.acaee5a0, cb4e554f, 2a1b765b)
}
# Templates with an n slot that UADD_LiminalPassage reads itself, by where the line shows, each name through a
# UADD.UALL route (ClassicUA first); one unknown name keeps the whole line English (lessons 7, 9; spf_rules NAMED).
ROUTED = {"Code.546bf65c", "Code.1cdca951", "Code.a741968a", "Code.31ee5e3b", "Code.e7e078d1", "Code.f68e4e63"}
PIECE = "a piece of a glued line (lim_source.GLUED): read only inside its whole row"
STAY = {
    "Code.ebbe6640": "the default whisper template: sent to another player",
    "Code.564e0df4": "a whisper template draft: sent to another player",
    "Code.026d33dc": "matched with the server's /who message; the addon never draws it",
    "Code.621539bc": "matched with the server's /who message; the addon never draws it",
    "Code.2e0c7599": "the chat prefix: the addon's name and colour",
    "Code.3e9ecf0f": "the addon's name (window title)",
    "Code.ba64088f": "the addon's name (World Map button, tooltips)",
    "Code.82fa346c": "a token the button inserts into the template text",
    "Code.e1645b58": "a continent: a game name, asked of the routes where it is drawn",
    "Code.4c82ddd3": "a continent: a game name, asked of the routes where it is drawn",
    "Code.5c86dbb1": "a game name glued to the Isles word (Code.0d68e565): the module builds it, or English",
    "Code.add8bd17": "the addon's short of a game name (a continent): no source has a word for it",
    "Code.0e5c527a": PIECE, "Code.a6d9b1f9": PIECE, "Code.35185959": PIECE, "Code.296a6eec": PIECE,
    "Code.0ec930d2": PIECE, "Code.680aecda": PIECE, "Code.6009b9e9": PIECE, "Code.e1cde083": PIECE,
    "Code.d098e938": PIECE, "Code.fed50fff": PIECE, "Code.0dfdf9f5": PIECE, "Code.98095c6e": PIECE,
    "Code.bd1db770": PIECE, "Code.829c737b": PIECE, "Code.d7c77deb": PIECE, "Code.252a7931": PIECE,
    "Code.7e6c11bf": PIECE, "Code.194df63c": PIECE, "Code.ed352b04": PIECE, "Code.c6ca09bb": PIECE,
}
WORDS = set()       # one lower-case word texts that are shown: none

# Map id -> its keys (Code.<hash> without "Code."). A row's note is its id and the place the id's letter names.
IDS = """
C1 fd2d5dad C2 c713207f C3 985975de C5 fc3ed04b C6 562d729b C7 93868802
S01 09830cc6 S02 c7bc6383 S03 89e4ac16 S04 bdc64907 S05 5cbdac60 S06 102851c1 S07 54ddb73d S08 7d230b1d
S09 42b168b2 S10 9e4abda6 S11 31115419 S12 3de14f0d S13 b523db32 S14 c7b86f3b S15 4050815e S16 546bf65c 1cdca951
S17 4826efe8 S18 0647d6a7 S19 ad1f319c S20 74205df1 S21 8f0feddf S22 08c115b4 S23 216b81a9 S24 37614b4d
S25 3a8727ae S26 79f0e900 S27 4dbd6cb9 S28 5917ff7a S29 a741968a S30 6b2cfd7e S31 d5007d93 S32 a1a6e296
S33 dddd5c26 S34 f951a3e8 S35 6c37c009 S36 3335684c S37 8521d74a S38 19dcd4f8 S39 08473c1e S40 1120dd55
S41 62bfa48f S42 44e5513d S43 0e2bca24 S44 27a3aa6c S45 31ee5e3b S46 92e1c6d4 S47 3e6a25c3 S48 1d45eaf9
S49 c48bd303 S50 743c4a2c S51 4fcc477f S52 e54780ba S53 e7e078d1 S54 d4c937aa S55 20b15f07
E1 72d21b34 E2 816a5262 E3 8615c659 E4 98a17597 E5 f4b4f116 E6 c2761d1a E7 735a01b1
W02 ce1be74a W03 0cf88a3b W04 05465351 c03dda88 W05 e6532fdb b0b92a99 0783e87b W06 9fe285e1 da464032 3c2e9e12
W07 848bbdf3 c8fca1b0 W08 f68e4e63 9b3bb635 W09 e126bc71 W10 872d7414 W11 09adcc0c W12 7dfe1ae6 W14 30143264
W15 0b87d5be 0d68e565 W16 8bf12f34 W17 87d50abf W18 0167724f W19 02bce3a9 ec1e3e8c W20 52a4199a 34eb4b7b
W21 732c811c 3c12ba31 b29827e1 259d10ea fb459e89 38ca2a07 W22 8b15e6ca 28a453aa 577f497e 661d67e4 594a024c
W23 f2bbcfad 19796de9 ce793581 c2c4f7f7 4be90cef W24 c3265efd W25 81cc82ed W27 79cba57d 7b2783e3 2f72128c cc9f0259
W28 be380790 W30 d2d84998 dc945543 ee16a4e5 W31 d2fdffa3 W32 d93b6daf W33 ab41f40b
W34 b43992e3 3392b4c5 72ab04a1 70471fbf W35 9ed6bf6b W36 137eb712 936850c9 00726947 W37 67457ae1 317a6418 60c6e676
W38 0a2ce23a d79361b2 309da223 d3bb640d 9b08f300 W39 50d8310e 2c48cca8 W40 42b3dc27 W41 e2da89fc
W43 270fcac7 61d7b883 7afff187 W44 cccffd62 0f2c013c W45 bbfaedc2 W46 fe5b2077
T1 5a57df8c T2 eed50933 T3 a17369b3 acaee5a0 cb4e554f 2a1b765b T4 cb41dc22 23b7f956 T5 7c8c3f34 T6 3e54cc2e T7 64b8e241
M3 03d28cb1 M6 95095ca9 N2 9a2d768d N3 89a3fb91 N4 388f6989 N5 e15ef928
"""
PLACE = {"C": "chat, after the addon's prefix", "S": "status: the footer line, its tooltip",
         "E": "evidence: status, place-row tooltip, evidence box, map pin tooltip", "W": "main window",
         "T": "template window", "M": "World Map tooltip", "N": "minimap button tooltip"}
ID = {}
for _id, *_keys in re.findall(r"([CSEWTMN]\d+)((?: [0-9a-f]{8})+)", IDS.replace("\n", " ")):
    for _k in _keys[0].split():
        ID["Code." + _k] = _id
# What a words agent must know beyond the place (lessons 5, 9, 14, 55).
EXTRA = {
    "Code.c713207f": "keep /lp and the addon's name as they are",
    "Code.e15ef928": "keep the command /lp minimap at the start",
    "Code.816a5262": "names a guard faction and a city inside, no slot: say it without them (lesson 9)",
    "Code.31ee5e3b": "also a chat line; the World Map is the game's window",
    "Code.9b3bb635": "also the W08 faction slot and the place tooltip's faction line",
    "Code.acaee5a0": "T3 only, after Template: ; never the saved key (lesson 14)",
    "Code.cb4e554f": "T3 only, after Template: ; never the saved key (lesson 14)",
    "Code.2a1b765b": "T3 only, after Template: ; never the saved key (lesson 14)",
    "Code.848bbdf3": "the count's noun takes a plural mark after %s: {one|few|many}",
    "Code.2c48cca8": "glued after a /who row's area in the player row's detail; that line stays English for now (no reader)",
    "Code.50d8310e": "the /who row's area when none, glued in the player row's detail; stays English for now (no reader)",
    "Code.f2bbcfad": "a line of the evidence box, after a line break",
    "Code.19796de9": "a line of the evidence box, after a line break",
    "Code.ce793581": "a line of the evidence box, after a line break",
    "Code.eed50933": "the four {tokens} stay as written; scroll: the item, not UI scrolling (lesson 55)",
    "Code.64b8e241": "the {scroll} token stays as written",
    "Code.bbfaedc2": "two lines at most; scroll: the item",
    "Code.6c37c009": "Template whisper: the button's word (W43)",
    "Code.be380790": "a label beside the search head (W27), same row",
    "Code.da464032": "also the compact window's warning beside the host title (W13)",
    "Code.3c2e9e12": "also the Search /who button (W30)",
}
BOX_NOTE = "box: at most {} letters"
# Fixed boxes (lesson 5): the UA's first line at most this many letters (the map's widths, about 5.5 px a letter).
LONG = {
    "Code.0cf88a3b": 11, "Code.05465351": 20, "Code.c03dda88": 20,
    "Code.e6532fdb": 24, "Code.b0b92a99": 24, "Code.0783e87b": 24,
    "Code.9fe285e1": 22, "Code.da464032": 22, "Code.3c2e9e12": 16, "Code.848bbdf3": 22, "Code.c8fca1b0": 22,
    "Code.f68e4e63": 30, "Code.9b3bb635": 16, "Code.e126bc71": 40, "Code.872d7414": 28, "Code.09adcc0c": 40,
    "Code.7dfe1ae6": 50, "Code.30143264": 22, "Code.0b87d5be": 11, "Code.0d68e565": 11, "Code.87d50abf": 38,
    "Code.0167724f": 25, "Code.02bce3a9": 24, "Code.ec1e3e8c": 24,
    "Code.732c811c": 40, "Code.3c12ba31": 40, "Code.b29827e1": 40, "Code.259d10ea": 40,
    "Code.8b15e6ca": 34, "Code.28a453aa": 34, "Code.577f497e": 38, "Code.661d67e4": 20, "Code.594a024c": 21,
    "Code.c3265efd": 50, "Code.81cc82ed": 48, "Code.ce1be74a": 45,
    "Code.79cba57d": 45, "Code.7b2783e3": 45, "Code.2f72128c": 45, "Code.cc9f0259": 45, "Code.be380790": 14,
    "Code.d2d84998": 16, "Code.dc945543": 16, "Code.ee16a4e5": 16, "Code.d2fdffa3": 15, "Code.d93b6daf": 16,
    "Code.ab41f40b": 12, "Code.9ed6bf6b": 33, "Code.137eb712": 18, "Code.936850c9": 18, "Code.00726947": 18,
    "Code.67457ae1": 19, "Code.317a6418": 19, "Code.60c6e676": 19, "Code.42b3dc27": 28, "Code.e2da89fc": 25,
    "Code.270fcac7": 16, "Code.61d7b883": 27, "Code.7afff187": 21, "Code.50d8310e": 30, "Code.2c48cca8": 16,
    "Code.a17369b3": 40, "Code.acaee5a0": 28, "Code.cb4e554f": 28, "Code.2a1b765b": 28,
    "Code.cb41dc22": 55, "Code.23b7f956": 55, "Code.7c8c3f34": 20, "Code.3e54cc2e": 24, "Code.64b8e241": 22,
}
BOX = set(LONG)
MAXLEN = 34
# Lines in one-line or few-line places (the footer status, the evidence box, the tip, the template help): the UA at
# most GROW times its English's letters (lesson 5: keep them about as long as the English).
GROW = 1.2
GROWS = {k for k, i in ID.items() if i[0] in "SE"} | {"Code.bbfaedc2", "Code.eed50933", "Code.c2c4f7f7",
                                                       "Code.4be90cef", "Code.f2bbcfad", "Code.19796de9",
                                                       "Code.ce793581"}
KEPT_AS_IS = ("Liminal Passage", "WoW: Forever", "1.60.x")      # names and versions inside a sentence
MAX_BATCH = 150
BATCH_FILES = {"UI.lua": 2, "Map.lua": 2, "Minimap.lua": 2}     # Logic.lua, Core.lua: batch 1
BATCHES = [(1, "chat, status and evidence lines (Logic.lua, Core.lua)"),
           (2, "the main window, the template window, the World Map and minimap tooltips (UI.lua, Map.lua, Minimap.lua)")]
PLURAL = re.compile(r"\{([^{}|]*)\|([^{}|]*)\|([^{}|]*)\}")
NUMBER_BEFORE = re.compile(r"(?:%\d*(?:\.\d*)?[df]|%s)\s*$")     # a number slot right before a plural mark
TOKEN = re.compile(r"\{[a-z]+\}|/[a-z]+(?: minimap)?")             # {destination} and the like; /lp, /who, /lp minimap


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
    """The row's head note: its map id and place, what to mind, its box limit."""
    i = ID.get(key)
    parts = [f"{i} {PLACE[i[0]]}" if i else file + (f" ({ctx})" if ctx else "")]
    if key in EXTRA:
        parts.append(EXTRA[key])
    if key in BOX:
        parts.append(BOX_NOTE.format(LONG.get(key, MAXLEN)))
    elif key in GROWS:
        parts.append(f"about as long as the English (at most {GROW}x)")
    if key in ROUTED:
        parts.append("n: the module asks the route; one unknown name keeps the line English")
    return "; ".join(parts)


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
    if "n" in sorts(key, en) and key not in ROUTED:
        return False, "game name in a slot"
    return True, ""


def sorts(key, en):
    return K.sorts_from(SORTS, key, en)


def check(key, en, ua):
    """What makes `ua` unfit as the Ukrainian of `en`."""
    # each plural mark checked as its "many" form: a line that is only "%d {a|b|c}" still has its letters
    plain, problems = PLURAL.sub(lambda m: m.group(3), ua), []
    for m in PLURAL.finditer(ua):
        if not NUMBER_BEFORE.search(ua[:m.start()]):
            problems.append("a plural {a|b|c} only after a number slot (%d)")
    bare = PLURAL.sub("", ua)
    if ("{" in bare or "}" in bare) and "{" not in en:
        problems.append("a stray brace (a plural has three forms: one|few|many)")
    for t in TOKEN.findall(en):
        if t not in ua:
            problems.append(f"keep {t} as it is")
    for name in KEPT_AS_IS:
        if name in en and name not in ua:
            problems.append(f"keep {name} as it is")
    problems += K.base_check(en, plain, sorts(key, en))
    if key in STAY:
        problems.append("not a shown text (STAY)")
    if "n" in sorts(key, en) and key not in ROUTED:
        problems.append("a game name slot: the line stays English")
    if en.count("|c") != ua.count("|c") or en.count("|r") != ua.count("|r"):
        problems.append("colour codes (|c...|r) differ in number")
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
        problems.append(f"too long for its box: {len(plain.split(chr(10))[0])} > {limit}")
    if key in GROWS and len(plain) > len(en) * GROW:
        problems.append(f"too long for its line: {len(plain)} > {GROW} x {len(en)} (the English)")
    return problems
