"""Which EllesmereUI texts UADD_EllesmereUI translates, what each template slot holds, the batches, and the check.
Used by tools/make_eui_text.py (through tools/key_text.py) and tools/eui_source.py. EllesmereUI is all rights reserved
(its licence file says so). Nothing here names its English: every row is keyed Code.<hash>.

Slot letters (key_text.py), one per %s slot: v a value (number, money, clock, date), f the player's own names,
n a game name (the line stays English unless a route gives it), t our text glued in, u a duration in English units.
A %d / %f slot and a colour code slot are always v. Slots written %1$s (the addon's Lf formats them with the game's
positional format) are sorted by their number: letter i is for %i$s, and the Ukrainian may reorder them.
An unmarked %s slot is refused by the check ("not sorted"), so the line stays English: that is the safe default
for the halves rule (no half lines). `python3 tools/eui_rules.py` lists the templates left unmarked per group.
Plurals are written in Ukrainian as {one|few|many} after a number slot: "%d {квест|квести|квестів}".
"""
import re
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import key_text as K  # noqa: E402
from eui_reach import FIRST_LANDING, GROUPS  # noqa: E402
from eui_sorts import SORTS  # noqa: E402,F401
from test_banned_words import BANNED  # noqa: E402

# key -> why it stays English (lesson 14: a saved or compared word; EnKey compares are M's runtime). These two are
# sent to other players' chat (SendChatMessage) and found there by a token: translating would break the request.
STAY = {"Code.b8ace777": "chat request text, found by its token", "Code.1475d5f9": "chat request text sent to a channel"}
NOTES = {}          # key -> where it shows
BOX = set()         # keys in a fixed box (none named by map A)
LONG = {}           # key -> its own letter limit
MAXLEN = 34         # a fixed box: the UA at most this long unless in LONG
MAX_BATCH = 300     # keys in one review file (most keys are 1-3 word labels)
MAX_WORDS = 1500    # a batch is closed once it passes this many English words
BATCHES = []        # [(number, area)], filled by split() in meeting order
PLURAL = re.compile(r"\{([^{}|]*)\|([^{}|]*)\|([^{}|]*)\}")
NUMBER_BEFORE = re.compile(r"(?:%\d*(?:\.\d*)?[df]|%s)\s*$")     # a number slot right before a plural mark
POS = re.compile(r"%(\d+)\$([-+#0]*\d*(?:\.\d*)?)([sdifx])")
RU_HINT = 300


def split(rows):
    """Rows (group in r[2], meeting order) with numbered batches: cut at MAX_BATCH keys or MAX_WORDS words, and
    never one batch across the end of the first landing. Fills BATCHES (in place) with the groups of each."""
    out, n, keys, words, groups, was_late = [], 0, 0, 0, [], None
    BATCHES.clear()
    for r in rows:
        late = r[2] not in FIRST_LANDING
        if not n or keys >= MAX_BATCH or words >= MAX_WORDS or late != was_late:
            n, keys, words, groups, was_late = n + 1, 0, 0, [], late
            BATCHES.append((n, ""))
        if r[2] not in groups:
            groups.append(r[2])
        BATCHES[-1] = (n, "groups " + ", ".join(groups) + (" (later)" if late else " (first landing)"))
        keys, words = keys + 1, words + len(r[1].split())
        out.append([*r[:2], n, *r[3:]])
    return out


def note(key, en, rel, ru):
    """Where it shows, the slots of a positional template, and the catalog's Russian as a meaning hint."""
    if key in NOTES:
        return NOTES[key]
    out = rel.split("/")[-1]
    if POS.search(en):
        out += " | positional: " + " ".join(f"%{n}${c}" for n, c in sorted({(int(m[0]), m[2]) for m in POS.findall(en)}))
    if ru:
        out += " | ru: " + K.esc(ru)[:RU_HINT]
    return out


def keep(key, en):
    """(kept, reason left out). The source already picked only catalog keys and L(...) literals."""
    if key in STAY:
        return False, "stays English"
    if not en.strip():
        return False, "empty"
    plain = K.SPECIAL.sub("", POS.sub("", en))
    if not K.LATIN_WORD.search(plain) and not (K.slots(en) and re.search("[A-Za-z]", plain)) and "e.g." not in plain:
        return False, "no words"
    if en.startswith("|cff%"):
        return False, "format piece"
    if re.fullmatch(r"[A-Z]", plain.strip()) and not K.slots(en):
        return False, "one letter"
    if "n" in sorts(key, en):
        return False, "game name in a slot"
    return True, ""


def sorts(key, en):
    """One letter (or None) per slot. Positional slots: by their number."""
    if not POS.search(en):
        return K.sorts_from(SORTS, key, en)
    over, out = SORTS.get(key, ""), []
    for n in sorted({int(m[0]) for m in POS.findall(en)}):
        conv = next(m[2] for m in POS.findall(en) if int(m[0]) == n)
        out.append("v" if conv != "s" else (over[n - 1] if n <= len(over) else None))
    return out


def _flat(text):
    """`text` with each positional slot as a marker the shared checks ignore, and the slots as a sorted list."""
    return POS.sub(lambda m: f"\x01{m.group(1)}{m.group(3)}\x01", text), sorted(m.group(0) for m in POS.finditer(text))


def check(key, en, ua):
    """What makes `ua` unfit as the Ukrainian of `en`."""
    (flat_en, pos_en), (flat_ua, pos_ua) = _flat(en), _flat(ua)
    plain, problems = PLURAL.sub("", flat_ua), []
    for m in PLURAL.finditer(flat_ua):
        if not NUMBER_BEFORE.search(flat_ua[:m.start()]):
            problems.append("a plural {a|b|c} only after a number slot (%d)")
    if ("{" in plain or "}" in plain) and "{" not in en:
        problems.append("a stray brace (a plural has three forms: one|few|many)")
    problems += K.base_check(flat_en, plain, sorts(key, en))
    if pos_en != pos_ua:
        problems.append(f"positional slots differ (any order): the English has {pos_en}, the UA {pos_ua}")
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


if __name__ == "__main__":
    import eui_source as S
    rows, _ = S.scan(S.addon_dir(sys.argv[1] if len(sys.argv) > 1 else None))
    left = {}
    for k, en, g, *_ in rows:
        if None in sorts(k, en):
            left.setdefault(g, []).append(k)
    first = [g for g in GROUPS if g in left and g in FIRST_LANDING]
    print("templates with an unmarked %s slot: first landing", sum(len(left[g]) for g in first),
          "later", sum(len(v) for g, v in left.items() if g not in FIRST_LANDING))
    for g in GROUPS:
        if g in left:
            print(g, len(left[g]))
