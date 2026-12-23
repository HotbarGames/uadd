"""Which OneForAll texts UADD_OneForAll translates, what each template slot holds, the batches, and the check.
Used by tools/make_ofa_text.py (through tools/key_text.py) and tools/ofa_source.py.

OneForAll is GPL-3.0-or-later, so its English may stand here (the tables below are keyed by it). Every row of the
data is keyed Code.<hash>, UADD.Hash of the English text as OneForAll draws it (the key of its L table, a data
sentence with its numbers as %s, or one string literal of its code).

Slot letters (key_text.py), one per slot: v a value (number, money, clock, date), f a name kept as it is (a
profile or player name), n a game name (links, digits and items through UALL Forever or ClassicUA; anything else
leaves the line English), t our text glued in. %d, %f and |cff%s slots are v by themselves. A %s whose letter is
not known yet shows "?" in the review files and is refused by the build until SORTS (tools/ofa_sorts.py) has it.
Plurals are written in Ukrainian as {one|few|many} after a number slot: "%d {рецепт|рецепти|рецептів}".
"""
import re

import key_text as K
from test_banned_words import BANNED

MAX_BATCH = 150          # rows of one batch
PROSE_BATCH = 60         # rows of one prose batch (long sentences), or PROSE_BYTES of English
PROSE_BYTES = 6000
MAXLEN = 34              # a fixed box: the UA's first line at most this long unless in LONG

# Texts OneForAll shows that stay English, with the reason (lesson 14: saved; one-letter marks; names).
STAY = {
    "R (raid quest)": "its one-letter quest mark: MapQuests keeps the letter while the text holds 'quest'",
    "D (dungeon quest)": "its one-letter quest mark: MapQuests keeps the letter while the text holds 'quest'",
    "Imported": "the default name of an imported profile: saved in the player's data (lesson 13, 14)",
    "OneForAll": "the addon's own name",
    "iLvl ": "the item level abbreviation, kept as the game writes it",
    "Discord": "a product's name (its pins' and help texts' link to the Discord server)",
    "Set %d": "the default name of a new gear set: saved in the player's data (lesson 13, 14)",
}
# A text OneForAll writes into its saved data or matches by name (never change, OneForAll.md): by English.
STAY_PREFIX = ()
# Slot letters by Code key (or by English), one letter per slot, %d too. A %s missing here is "?" in review.
# The table lives in tools/ofa_sorts.py (by itself, it was most of this file); every user of ofa_rules sees it here.
from ofa_sorts import SORTS  # noqa: E402
# Fixed-width boxes (OneForAll-design.md): English -> letters. Filled as the review finds them.
# 6.2.16: the dungeon tracker's columns (x 10, 96, 164), its settings popup (196 px wide, its check texts from x 32)
# and the auction house scan button.
BOX = {
    "Time": 6, "Mobs XP": 8, "Gold": 8, "Best %s": 8, "Wing": 8,
    "Hide time": 22, "Hide XP": 22, "Hide gold": 22, "Hide bosses": 22, "Lock tracker": 22,
    "Show dungeon picture": 22, "Bosses per row": 20,
    "Loading items (%d)": 18, "Waiting for server...": 22, "Reading %d%%": 18,
    # 6.2.17: the settings popup is 2 columns of 250 px now; a check's label is 222 px, no wrap (GameFontHighlightSmall);
    # a slider's label shares its row with the value on the right; "New run" is a 140 px button.
    "Always show the current loot roll": 34, "Hide loot-roll button": 34, "Hide green items in loot rolls": 34,
    "Add loot value to gold": 34, "Use auction prices (Auctionator)": 34, "Visible bosses": 30,
    "Auto-hide loot rolls after": 30, "%d sec": 8, "New run": 20,
    # 6.7.1: the auction house tab's column heads (UI/AHTab.lua COLS, BCOLS: 96, 74, 118, 110 px, GameFontHighlightSmall),
    # its 80 px Refresh button, the Characters page's 90 px Forget button.
    "Slot": 15, "Upgrade": 12, "Price": 18, "Item Level": 18, "Refresh": 12, "Forget": 14,
}
LONG = {}
# Data pools and their fixed widths (HunterPets columns, TrainerSpells, LowRank): a note per pool.
POOL_NOTE = {
    "pets": "Hunter pets: a sentence of its data, numbers as %s (FLT.LNum)",
    "teach": "Hunter pets: a sentence of its data that ends in what the beast teaches: each ability (a game spell, "
             "the Spell route) and its rank a slot (UADD_OneForAll/Rares.lua Teach)",
    "boss": "a boss's description in the Dungeons tab",
    "summary": "a key or attunement summary",
    "enchant": "where an enchant comes from (Enchants tab)",
    "book": "where a Library Book lies (its map pin's tooltip); a note with a game name stays English (no UA)",
    "code": "a literal of its code (not through L)",
    "upper": "a tile label it shows in capitals (SkillUpUI): write it in capitals too",
    "colon": "the text with its colon cut and a full stop (SkillUpUI)",
}
PLURAL = re.compile(r"\{([^{}|]*)\|([^{}|]*)\|([^{}|]*)\}")
NUMBER_BEFORE = re.compile(r"(?:%\d*(?:\.\d*)?[df]|%s)\s*$")     # a number slot right before a plural mark
AREAS = {}               # batch number -> what it holds (filled by split)


def key_of(en):
    import hashtext as H
    return "Code." + H.djb2(en)


def sorts(key, en):
    """[letter or None] per slot. A slot inside a LNum sentence (made from numbers) is v."""
    mark = SORTS.get(key, SORTS.get(en))
    if mark is not None:
        return K.sorts_from({key: mark}, key, en)
    if en in TEACH:
        return list(TEACH[en])
    letters = K.sorts_from({}, key, en)
    if en in NUMBERED:
        return ["v" for _ in letters]
    return letters


NUMBERED = set()         # LNum sentences: each %s was a number (filled by ofa_source)
TEACH = {}               # "<head>; teaches %s %s[ and %s %s]." -> "nv..": each ability n (the Spell route), its rank v


def keep(en, pool="L"):
    """(kept, reason left out)."""
    if en in STAY or any(en.startswith(p) for p in STAY_PREFIX):
        return False, "stays English"
    if not en.strip():
        return False, "empty"
    plain = K.SPECIAL.sub("", en)
    if not K.LATIN_WORD.search(plain):
        return False, "no words"
    if re.fullmatch(r"\s*[A-Za-z]\s*", plain):
        return False, "one letter"
    if pool == "code":
        if re.fullmatch(r"[a-z_]+[a-z0-9_]*", en):
            return False, "machine word"
        if re.fullmatch(r"/\S+|[A-Z0-9_]+", en):
            return False, "command or key"
        if en.startswith("|T") or en.startswith("|A") or en.startswith("|H"):
            return False, "icon or link piece"
    return True, ""


def split(groups):
    """groups: [(area, pool, rows)] in order. Returns rows numbered by batch: an L group is cut into equal parts of
    at most MAX_BATCH (small neighbours are joined), a prose group into parts of PROSE_BATCH rows / PROSE_BYTES."""
    out, n, AREAS_ = [], 0, {}
    cur, cur_areas = [], []

    def flush():
        nonlocal n, cur, cur_areas
        if cur:
            n += 1
            out.extend([r[0], r[1], n, r[3], r[4]] for r in cur)
            AREAS_[n] = ", ".join(dict.fromkeys(cur_areas))[:150]
        cur, cur_areas = [], []

    for area, pool, rows in groups:
        if not rows:
            continue
        if pool in ("L", "code", "upper", "colon"):
            if len(rows) > MAX_BATCH:
                flush()
                parts = -(-len(rows) // MAX_BATCH)
                size = -(-len(rows) // parts)
                for i in range(0, len(rows), size):
                    cur, cur_areas = list(rows[i:i + size]), [area]
                    flush()
                continue
            if len(cur) + len(rows) > MAX_BATCH:
                flush()
            cur += rows
            cur_areas.append(area)
            continue
        flush()                              # prose: its own batches
        size = 0
        for r in rows:
            b = len(r[1].encode("utf-8"))
            if cur and (len(cur) >= PROSE_BATCH or size + b > PROSE_BYTES):
                flush()
                size = 0
            cur.append(r)
            cur_areas.append(area)
            size += b
        flush()
    flush()
    AREAS.clear()
    AREAS.update(AREAS_)
    return out


def batches():
    """[(number, area)] for key_text.review."""
    return [(b, a) for b, a in sorted(AREAS.items())] or [(1, "nothing")]


def check(key, en, ua):
    """What makes `ua` unfit as the Ukrainian of `en`."""
    plain, problems = PLURAL.sub(lambda m: m.group(3), ua), []     # a plural read as its "many" form
    for m in PLURAL.finditer(ua):
        if not NUMBER_BEFORE.search(ua[:m.start()]):
            problems.append("a plural {a|b|c} only after a number slot (%d)")
    if ("{" in plain or "}" in plain) and "{" not in en:
        problems.append("a stray brace (a plural has three forms: one|few|many)")
    letters = sorts(key, en)
    problems += K.base_check(en, plain, letters)
    if en in STAY:
        problems.append("stays English (STAY)")
    if len(K.SPECIAL.sub("", en).strip()) < 2:
        problems.append("a text under two letters is never ours")
    if en.count("|c") != ua.count("|c") or en.count("|r") != ua.count("|r"):
        problems.append("colour codes (|c...|r) differ in number")
    if re.match(r"\|c[0-9a-fA-F]{8}", en) and not ua.startswith(en[:10]):
        problems.append("the colour code at the start moved")
    if en.count("\n") != ua.count("\n"):
        problems.append("line breaks differ in number")
    if en.isupper() and ua != ua.upper():
        problems.append("OneForAll shows this one in capitals: write it in capitals")
    for ch, why in (("—", "a long dash"), ("–", "a long dash"), ("·", "a middle dot"), ("•", "a bullet"),
                    ("«", "angle quotes"), ("»", "angle quotes")):
        if ch in ua and ch not in en:
            problems.append(f"no {why} (the Cyrillic font and the owner's rule)")
    for rx, (use, why) in BANNED.items():
        if re.search(rx, ua, re.I):
            problems.append(f"banned word: use {use} ({why})")
    limit = LONG.get(en, BOX.get(en))
    if limit and len(plain.split("\n")[0]) > limit:
        problems.append(f"too long for its box: {len(plain.split(chr(10))[0])} > {limit}")
    return problems
