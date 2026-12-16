"""Which Flight Path Fitness texts UADD_FlightPathFitness translates, what each template slot holds, the batches, and the check.
Used by tools/make_fpf_text.py (through tools/key_text.py) and tools/fpf_source.py. Flight Path Fitness is all rights reserved (its TOC says so).

Nothing here names its English: every row is keyed Code.<hash>, UADD.Hash of one string literal (escapes decoded).
Slot letters (key_text.py), one per %s slot: v a value (number, money, clock, date), f the player's own names, n a
game name (the line stays English unless a route gives it), t our text glued in, u a duration in English units.
Plurals are written in Ukrainian as {one|few|many} after a number slot: "%d {квест|квести|квестів}".
"""
import re

import hashtext as H
import key_text as K
from test_banned_words import BANNED

# Slots: the addon glues its lines with .. (no %s), so no template has a slot to sort; the glued pieces are
# separate rows (lesson 6) and the module joins them. SORTS stays empty on purpose.
SORTS = {}          # key -> one letter per %s slot
STAY = {            # key -> why it stays English (lesson 14 / the brand, lead decision 2)
    "Code.cceb9f4c": "the addon name as the game shows it",
    "Code.4de0498c": "the addon name, upper case",
    "Code.0d1ec31b": "the FPF chat prefix",
}
# Rows the build leaves English (no Ukrainian in the review file), each with why (lesson 97): an empty row with no entry
# here fails test_fpf_text, so nothing ships English by oversight (the custom form labels did, owner check 2026-12-16).
_TYPED = "names the keys the player types (a slash command's or the old typed form's values), which stay English"
ENGLISH = {"Code." + h: _TYPED for h in ("84bfc480", "563615f7", "449cf056", "1fa105e9", "74d19fc8", "767a2816")}
# Raw keys the addon shows as they are (difficulty, category, position, unit, equipment, workout length): display only,
# the data stays English. Underscored ones are shown with the _ as a space too (the module builds that from the key).
WORDS = {
    "beginner", "intermediate", "advanced",
    "upper_body", "lower_body", "core", "cardio", "mobility", "balance", "general",
    "standing", "seated", "floor",
    "reps", "seconds", "reps_each_side", "seconds_each_side", "reps_each_direction", "steps_each_direction",
    "seconds_each_direction", "reps_each_direction_side",
    "none", "dumbbells", "band", "all",
    "short", "medium", "long", "extraLong",
}
SHOWN_FIELDS = {"name=", "description=", "instructions="}      # exercise fields: shown even when key-like (a hyphenated name)
# Shown words the code builds (string.upper of a saved status): extra short labels, not literals of the addon.
EXTRA = ("COMPLETED", "SKIPPED", "REROLLED", "UNKNOWN", "band")
# Literals the reader takes for a call's argument (a label set inside a SetScript handler) that are shown: kept anyway.
# By hash, never English (all rights reserved): the two labels glued after the estimate line (T4).
CALLED = {"5b211092": "glued after the estimate line (T4); keep the leading space",
          "757b643e": "glued after the estimate line (T4); keep the leading space"}
_NOTES = {
    "beginner": "difficulty key shown raw (Library details, Custom list, Overview, chat)",
    "intermediate": "difficulty key shown raw", "advanced": "difficulty key shown raw",
    "upper_body": "category key shown raw; also with _ as a space in 'Enabled <category> exercises.'",
    "lower_body": "category key shown raw; also with _ as a space", "core": "category key", "cardio": "category key",
    "mobility": "category key", "balance": "category key", "general": "category fallback",
    "standing": "position key shown raw", "seated": "position key shown raw", "floor": "position key shown raw",
    "reps": "unit word after the amount in the popup: 8 reps", "seconds": "unit word after the amount: 30 seconds",
    "reps_each_side": "unit words, shown with _ as a space after the amount",
    "seconds_each_side": "unit words after the amount", "reps_each_direction": "unit words after the amount",
    "steps_each_direction": "unit words after the amount", "seconds_each_direction": "unit words after the amount",
    "reps_each_direction_side": "unit words after the amount",
    "none": "equipment key shown raw (chat)", "dumbbells": "equipment key shown raw (chat)",
    "band": "equipment key shown raw (chat)", "all": "equipment key shown raw (chat)",
    "short": "flight length key, also in the chat line after a workout setting changes", "medium": "flight length key",
    "long": "flight length key", "extraLong": "flight length key",
    "COMPLETED": "History status, capitals", "SKIPPED": "History status, capitals",
    "REROLLED": "History status, capitals", "UNKNOWN": "History status, capitals (no status saved)",
}
NOTES = {"Code." + H.djb2(k): v for k, v in _NOTES.items()}      # key -> where it shows
NOTES.update({"Code." + h: v for h, v in CALLED.items()})
_BOX = {      # hash of the English -> letter limit: a fixed box (width in the map, section K)
    "0e1e39b3": 7, "b7d8537e": 10, "7c8c681c": 7, "ce8a1cf5": 9,                     # popup buttons 68/84/64/76 px
    "59dff485": 12, "5426a012": 12, "0cd68e2b": 8, "6ffd9b85": 14, "b0d05f8c": 9, "737d4c99": 9,
    "b93dfc06": 14, "d612fae0": 12, "7c849d0b": 7, "adde7058": 9, "390c956d": 14,
    "637a932f": 20, "d913fa7f": 20, "de91e737": 20, "b39bb741": 24, "69fd4e36": 20, "fc967b5e": 28,
    "d3466e3c": 18, "cf40cb87": 18, "9d67d8ac": 18, "8aca3ff6": 18, "0fde3a52": 18, "3bdbe4ab": 18,   # nav, 148 px
    "9b65035c": 18, "f8e2c2e2": 18,
    "fe365264": 16, "4b8f64bf": 14, "2880abbc": 14, "7c83b42e": 14, "ab442a57": 14, "d8434aee": 14, "c661146b": 14,
    "40dcb4b9": 18, "91dad929": 18, "bb53bcef": 18, "54832380": 18, "a48419db": 18,
    "6c51b9d7": 26, "491abf3d": 24, "8f8ce2ff": 24, "1998204b": 24,
    "78ceda6f": 25, "164239f0": 25, "f4b3a32c": 25, "e66c9f14": 25,                    # stat card titles, 190 px
}
BOX = {"Code." + h for h in _BOX}
LONG = {"Code." + h: n for h, n in _BOX.items()}
MAXLEN = 34         # a fixed box: the UA at most this long unless in LONG
MAX_BATCH = 250
BATCH_FILES = {"FlightPathFitness_Exercises.lua": 2}    # file -> batch; every other file: batch 1
EXERCISE_BATCH = 210                                   # rows of one exercise batch (cut before a name row)
BATCHES = [(1, "UI, chat, key words"), (2, "exercise library 1"), (3, "exercise library 2")]
PLURAL = re.compile(r"\{([^{}|]*)\|([^{}|]*)\|([^{}|]*)\}")
NUMBER_BEFORE = re.compile(r"(?:%\d*(?:\.\d*)?[df]|%s)\s*$")     # a number slot right before a plural mark


def batch_of(file):
    return BATCH_FILES.get(file, 1)


def split(rows):
    """Rows in batch order; a group of one base batch is cut into batches of about MAX_BATCH (the exercise library:
    EXERCISE_BATCH), numbered in turn. A cut falls only before an exercise's name row, so its name, description and
    instructions stay together."""
    groups, out, n = {}, [], 0
    for r in rows:
        groups.setdefault(r[2], []).append(r)
    for base in sorted(groups):
        g = groups[base]
        top = EXERCISE_BATCH if base == 2 else MAX_BATCH
        size = -(-len(g) // -(-len(g) // top))               # equal parts
        part, parts = [], []
        for r in g:
            if len(part) >= size and r[4].endswith("(name=)"):
                parts.append(part)
                part = []
            part.append(r)
        parts.append(part)
        for part in parts:
            n += 1
            out += [[*r[:2], n, *r[3:]] for r in part]
    if n > len(BATCHES):
        raise SystemExit(f"{n} batches, but BATCHES has {len(BATCHES)}: add some")
    return out


def note(key, file, ctx):
    text = NOTES.get(key) or file + (f" ({ctx})" if ctx else "")
    return text + (f"; box: at most {LONG.get(key, MAXLEN)} letters" if key in BOX else "")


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
    if en.startswith(("http://", "https://")):
        return False, "a link"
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
