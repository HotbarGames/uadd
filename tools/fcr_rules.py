"""Which FitCraft texts UADD_FitCraft translates, what each template slot holds, the batches, and the check.
Used by tools/make_fcr_text.py (through tools/key_text.py) and tools/fcr_source.py. FitCraft has no licence file: all rights reserved.

Nothing here names its English: every row is keyed Code.<hash>, UADD.Hash of its text (a literal, a `..` chain read as a
template, or an exercise name composed from its data tables). Places are file:line of the pinned FitCraft 1.5.41.
Slot letters (key_text.py), one per %s slot: v a value (number, clock, date), f the player's own names (a workout or
exercise the player typed, a character, a sender: kept as typed, lesson 13), n a game name (zone, quest, boss, dungeon,
flight stop, item, skill: asked through UADD.UALL routes; one unknown keeps the whole line English), t our text glued
in (an exercise name, a trigger label, a workout type), u a duration in English units (the line stays English).
Plurals are written in Ukrainian as {one|few|many} after a number slot: "%d {віджимання|віджимання|віджимань}";
the runtime picks the form by the last number before the mark (UADD/Plural.lua, U.Plural).
"""
import re

import key_text as K
from test_banned_words import BANNED

# ── Slots ──────────────────────────────────────────────────────────────────────────────────────
# A slot's sort from the code that fills it (a `..` operand or a format argument), first match wins. Code only.
OPERAND = [
    (r"^tostring \( (?:err|e)\b", "u"),                               # a Lua error text: the line stays English
    (r"\bFormatSecs\b|\bShortDuration\b|GoalHoursText", "u"),          # English units glued ("1m 30s", "5h 12m")
    (r"\bdetail\b|\bp \. detail\b|DungeonProgress|zone|Zone|\bboss\b|\bname or 'Boss'", "n"),
    (r"\bw \. name\b|\bwname\b|workout \. name|\bsender\b|\bfrom\b|PlayerFullName|UnitName|\bc \. name\b|"
     r"\bex \. name\b|\bplayer\b|\btarget\b|\bwho\b|\bnewName\b|\bnm\b", "f"),
    (r"TRIGGER_LABELS|COMBO_NAMES|WorkoutLabel|PartName|\blabel\b|\bdesc\b|EXERCISES|SINGULAR|TIMED_NAMES|"
     r"TaskText|RepList|\btitle\b", "t"),
    (r"^#|\bmath \.|\btonumber\b|^MAX_|\bcount\b|\bn\b|\bnum\b|\bsecs\b|\bcap\b|\bpct\b|\blevel\b|\btotal\b|"
     r"\bdid\b|\btarget\b|\bday\b|\bdays\b|\bmins?\b|\bhours?\b|\bevery\b|\bleft\b|\bdone\b|Every\b|\bi\b|\bk\b", "v"),
]
NUMBER = re.compile(r"^#|\bmath \.|\btonumber\b|^MAX_|^(?:\w+ \. )?(?:count|n|num|secs|cap|pct|level|total|did|day|days|"
                    r"mins?|hours?|left|done|i|k|killEvery|skillEvery|MAX_\w+)$")
SORTS = {           # key -> one letter per slot (%d slots are v by themselves), over the one read from its code (AUTO)
    # trigger titles (FitCraft.lua 64-116, Fire): the game name the trigger saw; "%s mobs slain" holds a number
    "Code.50e11d22": "n", "Code.508f977d": "n", "Code.a87e99a0": "n", "Code.51909897": "n", "Code.2856fca0": "n",
    "Code.b3e95f3e": "n", "Code.7ca230ee": "n", "Code.26230c7b": "n", "Code.21b5dc65": "v",
    "Code.38e75e1c": "fv",      # TaskText's timed line: the player's own timed exercise (built-in ones are composed rows)
    "Code.1898a055": "v", "Code.5cb07bb3": "v",   # a level number (combo part, boss tooltip range)
    "Code.7adf7324": "t",       # boss tooltip: this run's progress (our "%d/%d bosses" rows)
    "Code.5cf9c2a6": "tv",      # a title or combo part, then its quest cap
    "Code.506e82c8": "vv", "Code.43363a32": "t", "Code.66624fc1": "v",
    "Code.94b034f0": "f",       # the announcement preview: the message stays English as it goes to others (lead)
    "Code.5f257c32": "v", "Code.524d08fb": "v", "Code.45ca68b7": "v", "Code.ff3eb44a": "v",
    "Code.f7762a2c": "ff",      # share offer popup: the sender, the workout's name
    "Code.46dfa5e9": "v", "Code.4f172161": "v",
    "Code.9e6e7b05": "tn",      # boss progress, then the final bosses' names (joined by ", " or " / ")
    "Code.ca294bf8": "nt",      # chat: a boss's name, then its progress (our text)
    "Code.4fda762c": "f", "Code.79d6b9e8": "f", "Code.3207c4f8": "f", "Code.73004956": "f",   # slash words, as typed
    "Code.c0e6f4d2": "f",       # the player's workout names joined by ", "
    "Code.0dcd5087": "tt",      # the workout type, then the ", or the name of ..." piece (our text) or nothing
    "Code.021e1c20": "f", "Code.e36a118a": "v", "Code.17818383": "v",
    "Code.5f8ec124": "ff",      # a workout's name, then where it went (a channel word or a player's name)
    "Code.03e10c30": "f", "Code.56b33648": "ff", "Code.bc7e46f2": "f",
    "Code.32a9a4db": "v", "Code.87de40ae": "v", "Code.8edfc52f": "v", "Code.6ad86b82": "v",
    "Code.9af988dc": "v", "Code.2f7437bc": "v", "Code.a6049ce7": "v", "Code.2bfe4d04": "vv",
    "Code.0e19867b": "t", "Code.8733f8bc": "t",   # GoalHoursText: our "%s hour(s)" / "%s minute(s)" rows, glued by " "
    "Code.716606da": "f", "Code.b1bc8187": "f",
    "Code.01c5c454": "f", "Code.3a7e4e32": "f",   # /fit status: a trigger's slash word, then on / off
}
AUTO = {}           # key -> letters read from the code by fcr_source (filled at each read)


def is_number(code):
    """Is this `..` operand a number (its slot then is %d)?"""
    return bool(NUMBER.search(code))


def sort_of(code):
    for rx, letter in OPERAND:
        if re.search(rx, code):
            return letter
    return None


def auto_sorts(key, en, codes):
    """Note the sorts the code gives each %s slot of `en` (its operands or format arguments, in order)."""
    slots = [m.group(0) for m in K.SLOT.finditer(en) if m.group(0) != "%%"]
    if not codes or len(codes) < len(slots) or key in AUTO:
        return
    AUTO[key] = "".join(sort_of(c) or "?" if s.endswith("s") else "v" for s, c in zip(slots, codes))


def sorts(key, en):
    table = {key: SORTS.get(key) or AUTO.get(key, "").replace("?", " ")}
    return [x if x != " " else None for x in K.sorts_from(table, key, en)]


# ── What is shown ──────────────────────────────────────────────────────────────────────────────
# Ranges (first, last line) of a file that show the player nothing of ours, with why.
OUT = {
    "Announce.lua": [(130, 430, "chat sent to other players and its builders (lead, 2026-12-15): stays English")],
    "Sharing.lua": [(300, 330, "the hidden addon message and its codes")],
    "Options.lua": [(26, 50, "TestEntry's sample game names: the runtime asks them through U.UALL routes")],
    "Triggers.lua": [(590, 620, "a debug print of spell casts"),
                     (185, 200, "final boss names, compared with the game's English (never shown by FitCraft)"),
                     (480, 520, "capital cities and professions, compared with the game's English")],
}
NOTES = {           # key -> what the words agent must know (over the file:line note)
    "Code.3a7e2f4a": "a trigger label that is a game item's name: UALL Forever's exact word for the item (lesson 9)",
}
INTERNAL = "an internal key or code, never shown"
STAY = {            # key -> why it stays English (lesson 14: a saved or compared word)
    "Code.192d2dbe": INTERNAL, "Code.29f8532e": INTERNAL, "Code.0176ea78": INTERNAL, "Code.1c396ef8": INTERNAL,
    "Code.1427dde1": INTERNAL, "Code.d91d578e": INTERNAL,
    "Code.ac58ef0c": "a gear title's fallback when no link: an item id, not a name",
    "Code.0ed89d49": "the game's own combat message, matched as a pattern, never shown by FitCraft",
    "Code.b5a75cc6": "the game's own skill-up message, matched as a pattern, never shown by FitCraft",
    "Code.2209ea08": "a brand and its link: nothing to translate",
    "Code.378c02ef": "the chat prefix: the addon's name in colour (the runtime keeps it and reads the rest)",
    "Code.17fc190a": INTERNAL, "Code.c33fa02c": "a link",
    "Code.382a4ce6": "a new workout's default name: saved in the player's data as its name (lesson 14)",
    "Code.380a60ab": "the milestone example: the chat line other players read (lead: stays English)",
}
FALLBACK = "a fallback put in a game-name slot: such a title stays English"
STAY.update({k: FALLBACK for k in ("Code.8f241115", "Code.7c8327fc", "Code.536d11d5", "Code.f1fd4a99")})
WORDS = set()       # one lower-case word texts that are shown
SHOWN = {"Code.05acf9ec"}   # shown though they look like a format piece: the tour's step counter (Tutorial.lua 219)


def wanted(f, line):
    return not any(a <= line <= b for a, b, _ in OUT.get(f, []))


# Exercise names in each form the addon draws them, from its data tables (fcr_source.composed):
# (form, table, pattern ({} the name), keys (empty: all), file, note).
REPS = ("pushups", "situps", "squats", "jacks", "burpees", "climbers")
COMPOSE = [
    ("plain", "EXERCISES", "%d {}", (), "FitCraft.lua", "a count, more than one (TaskText; also 1 for water/eyes)"),
    ("plain", "SINGULAR", "%d {}", (), "FitCraft.lua", "a count of one (TaskText: '1 ...')"),
    ("plain", "EXERCISES", "{}", (), "FitCraft.lua", "the name alone, small letters (chat totals, minimap tooltip)"),
    ("capital", "EXERCISES", "{}", (), "FitCraft.lua", "the name alone, capital first (goal rows, totals, tooltips)"),
    ("plain", "TIMED_NAMES", "{} for %d seconds", (), "FitCraft.lua", "a timed exercise (TaskText)"),
    ("plain", "EXERCISES", "  {}: %s", (), "Commands.lua", "a chat totals line (/fit stats): name, total"),
]

# ── Batches and boxes ──────────────────────────────────────────────────────────────────────────
# Batch 1: data tables, prompt popup, snooze chip, pop-outs, options window. Batch 2: goal bar and tab, share/import/
# skipped/log windows, StaticPopups, tutorial, chat lines.
BATCH_FILES = {"FitCraft.lua": 1, "Prompts.lua": 1, "Popup.lua": 1, "Snooze.lua": 1, "Popouts.lua": 1,
               "Options.lua": 1, "Widgets.lua": 1, "Goal.lua": 2, "Windows.lua": 2, "Sharing.lua": 2,
               "Tutorial.lua": 2, "Commands.lua": 2, "Triggers.lua": 2, "Announce.lua": 2}
BATCH_LINES = {"Options.lua": [(285, 300, 2), (1285, 1300, 2), (1560, 1625, 2), (1766, 1780, 2)],
               "Commands.lua": [(28, 38, 1)]}
MAX_BATCH = 400
BATCHES = [(1, "data tables, prompt popup, snooze chip, pop-outs, options window"),
           (2, "goal bar and tab, share/import/skipped/log windows, popups, tutorial, chat lines")]

# Fixed boxes (lesson 5): (file, first line, last line) -> letters the UA may have (about the box's width / 7 px).
# Buttons made by its MakeButton(parent, text, width) get (width - 12) // 6 letters (fcr_source reads them: MADE).
BOXES = {
    ("Options.lua", 52, 52): 8,          # the six tabs (TAB_WIDTHS 56-108 px): no longer than its English
    ("Options.lua", 1354, 1354): 9,      # Preview (COL_PREVIEW_W, 66 px)
    ("Snooze.lua", 207, 207): 9,         # Do Now (70 px)
    ("Tutorial.lua", 221, 221): 9,       # Finish (on the Next button, 70 px)
    ("Tutorial.lua", 476, 476): 12,      # Choose (a welcome card's button)
}
MADE = {}           # (file, line) -> letters, from each MakeButton with a number width (fcr_source)
LIMITS = {}         # key -> its letter limit (filled by fcr_source from BOXES)
BOX_NOTE = "a fixed box: at most {} letters, no longer than the English"


def limit(key, f, line):
    if (f, line) in MADE:
        LIMITS[key] = min(MADE[f, line], LIMITS.get(key, 99))
    for (bf, a, b), n in BOXES.items():
        if bf == f and a <= line <= b:
            LIMITS[key] = min(n, LIMITS.get(key, n))


def batch_of(file, line=0):
    for a, b, n in BATCH_LINES.get(file, []):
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
    if n > len(BATCHES):
        raise SystemExit(f"{n} batches, but BATCHES has {len(BATCHES)}: add some")
    return out


def note(key, where):
    extra = BOX_NOTE.format(LIMITS[key]) if key in LIMITS else ""
    return "; ".join(x for x in (NOTES.get(key) or where, extra) if x)


def keep(key, en, ctx=""):
    """(kept, reason left out)."""
    if key in STAY:
        return False, "stays English"
    if key in SHOWN:
        return True, ""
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
    if "u" in sorts(key, en):
        return False, "English units or an error text in a slot"
    return True, ""


PLURAL = re.compile(r"\{([^{}|]*)\|([^{}|]*)\|([^{}|]*)\}")
NUMBER_BEFORE = re.compile(r"(?:%\d*(?:\.\d*)?[df]|%s|\d)\s*\S*\s*$")   # a number (slot) before a plural mark


def check(key, en, ua):
    """What makes `ua` unfit as the Ukrainian of `en`."""
    plain, problems = PLURAL.sub(lambda m: m.group(3), ua), []         # each plural read as its "many" form
    for m in PLURAL.finditer(ua):
        if not NUMBER_BEFORE.search(ua[:m.start()]):
            problems.append("a plural {a|b|c} only right after a number or number slot (%d)")
    if ("{" in plain or "}" in plain) and "{" not in en:
        problems.append("a stray brace (a plural has three forms: one|few|many)")
    problems += K.base_check(en, plain, sorts(key, en))
    if key in STAY:
        problems.append("not a shown text (STAY)")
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
    if key in LIMITS and len(plain.split("\n")[0]) > max(LIMITS[key], len(en.split("\n")[0])):
        problems.append(f"too long for its box: {len(plain)} > {max(LIMITS[key], len(en))}")
    return problems
