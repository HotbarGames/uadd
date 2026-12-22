"""Which WoW Forever Fitness texts UADD_WoWForeverFitness translates, what each template slot holds, the batches, and
the check. Used by tools/make_wff_text.py (through tools/key_text.py) and tools/wff_source.py. WoW Forever Fitness has
no licence file: all rights reserved.

Nothing here names its English: every row is keyed Code.<hash>, UADD.Hash of one text as drawn (tools/wff_source.py).
Slot letters (key_text.py), one per %s slot: v a value (number, money, clock, date), f the player's own names, n a
game name (the line stays English unless a route gives it), t our text glued in, u a duration in English units.
Plurals are written in Ukrainian as {one|few|many} after a number slot: "%d {квест|квести|квестів}".
"""
import re

import key_text as K
from test_banned_words import BANNED

import wff_sorts as W   # noqa: E402  (tools/wff_sorts.py: sorts and fixed boxes, made by hand from the code)
SORTS = W.SORTS
BOX, LONG = getattr(W, "BOX", set()), getattr(W, "LONG", {})
# rows kept though a slot is a game name (n): the profession lines of the Adventures and Account cards. The module
# must give the name by a route (U.Spell, lesson 17); until it does, a line with an n slot stays whole English.
N_OK = {"Code.88fadc20", "Code.03035dac", "Code.bae994d9"}
STAY = {         # key -> why it stays English (lesson 14: a saved or compared word)
    "Code.f3e76707": "an error line the addon asks the player to report to its author: English, so the author reads it",
    "Code.0f903ada": "the button of its patch notes popup (news, lesson 43)",
    "Code.b5961b6c": "the button of its WoW Forever Keeps notice (news, lesson 43; Chat.lua leaves that popup English)",
    # GuildPrune.lua: these print only when WFF_PruneGuildData is called verbose or without apply; 1.3.0 never does
    "Code.8bd3a91c": "GuildPrune: verbose print only, never called so", "Code.96ca3b0d": "GuildPrune: verbose reason only",
    "Code.81196f83": "GuildPrune: verbose reason only", "Code.927828f0": "GuildPrune: verbose reason only",
    "Code.e0747adc": "GuildPrune: verbose reason only", "Code.8b7343be": "GuildPrune: verbose print only",
    # its one shown print glues the verb and the count into one slot and ends in ':' or '.': whole English (backlog)
    "Code.4efcfe61": "GuildPrune: verb and count in one slot (backlog)", "Code.8de0ce17": "GuildPrune: glued verb (backlog)",
}
WORDS = set()       # one lower-case word texts that are shown
NOTES = {}          # key -> where it shows
MAXLEN = 34         # a fixed box (tab, button, tile label): the UA at most this long unless in LONG
MAX_BATCH = 330     # units, not sentences (map section 4); a bigger group is cut into equal parts
# The map's 13 batches (section 4): vocabulary first, so the sibling fitness modules agree on the words.
BATCHES = [(1, "exercise vocabulary: exercise names, count forms, categories, boss heads, ranks, difficulties,"
               " buckets, flight suggestions"),
           (2, "Exercise Guide tips"),
           (3, "F.A.Q. part 1 (topics 1-13)"),
           (4, "F.A.Q. part 2 (topics 14-26)"),
           (5, "F.A.Q. part 3 (topics 27-38) and the F.A.Q. window"),
           (6, "achievement names, categories, toasts"),
           (7, "achievement descriptions, workout and challenge names, triggers, daily and weekly quests"),
           (8, "main window, first half: frame, settings, Overview, History, Achievements, Guild"),
           (9, "main window, second half: Workouts, Hall of Fame, Survival, PvP, Adventure, Quests, Account, popups"),
           (10, "chat, popups and the rest: Core, DebtTracker, Endurance, Events, Profession, Gold, Pedometer,"
                " MainSystem, Account, minimap"),
           (11, "Tracker, theme, PvP, Heat Map, flight popup, Forge Your Path link, Live Feed"),
           (12, "gambling: Gambling, GamblingUI, QuickBets, QuickExtras"),
           (13, "Quick Bets window")]
FILE_BATCH = {"Tracker.lua": 11, "Theme.lua": 11, "PvP.lua": 11, "HeatMap.lua": 11, "HeatMapUI.lua": 11,
              "FlightPath.lua": 11, "ForgePathLink.lua": 11, "LiveFeed.lua": 11, "Gambling.lua": 12,
              "GamblingUI.lua": 12, "QuickBets.lua": 12, "QuickExtras.lua": 12, "QuickBetsUI.lua": 13}
# (file, first line, last line) -> batch; checked before FILE_BATCH. Lines of WoW Forever Fitness 1.3.0.
RANGES = [("Workouts.lua", 435, 445, 1),         # categories and their example lists
          ("Workouts.lua", 988, 1127, 2),        # the Exercise Guide (its group names: batch 1, by field)
          ("FAQ.lua", 1, 273, 3), ("FAQ.lua", 274, 547, 4), ("FAQ.lua", 548, 99999, 5),
          ("FlightPath.lua", 265, 292, 1),       # the flight popup's suggestions
          ("Core.lua", 1050, 1080, 1),           # difficulties
          ("Core.lua", 1250, 1335, 1),           # ranks
          ("UI.lua", 150, 180, 1),               # workout buckets
          ("UI.lua", 4840, 4910, 7),             # daily and weekly quests
          ("Database.lua", 700, 1300, 7),        # workout and challenge names, triggers
          ("Achievements.lua", 1, 99999, 6),
          ("UI.lua", 1, 2700, 8), ("UI.lua", 2701, 99999, 9)]
FIELD_BATCH = {("Achievements.lua", "Description="): 7, ("Achievements.lua", "Verb="): 7,
               ("Workouts.lua", "Group="): 1, ("Workouts.lua", "Name="): 1, ("Workouts.lua", "Examples="): 1}
FILE_NOTE = {"FAQ.lua": "F.A.Q. window", "Workouts.lua": "workouts", "Achievements.lua": "achievements",
             "UI.lua": "main window", "Core.lua": "chat, popups", "Tracker.lua": "tracker", "LiveFeed.lua": "Live Feed",
             "QuickBetsUI.lua": "Quick Bets window", "GamblingUI.lua": "gambling window", "PvP.lua": "PvP, KOS toast",
             "HeatMapUI.lua": "heat map", "FlightPath.lua": "flight popup", "MainSystem.lua": "role popups"}
KIND_NOTE = {"name": "an exercise name or boss head of a workout text (the text is saved English: drawn only)",
             "qty": "OUR count form of a workout line, slots: count, count, the exercise name (t)",
             "upper": "the addon upper-cases this name (string.upper): write the UA in CAPITALS",
             "chain": "glued in code: one line"}
PLURAL = re.compile(r"\{([^{}|]*)\|([^{}|]*)\|([^{}|]*)\}")
NUMBER_BEFORE = re.compile(r"(?:%\d*(?:\.\d*)?[df]|%s)\s*$")     # a number slot right before a plural mark
PREFIX = re.compile(r"\[WFF\]")                                  # the chat tag: no word of its own


def batch_of(file, line=0, ctx="", kind="lit", en=""):
    if kind in ("name", "qty"):
        return 1
    if (file, ctx) in FIELD_BATCH:
        return FIELD_BATCH[(file, ctx)]
    for f, a, b, n in RANGES:
        if f == file and a <= line <= b:
            return n
    return FILE_BATCH.get(file, 10)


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


def note(key, file, ctx, kind="lit"):
    base = NOTES.get(key) or FILE_NOTE.get(file, file)
    if not NOTES.get(key):
        base += (f" ({ctx})" if ctx else "") + (f"; {KIND_NOTE[kind]}" if kind in KIND_NOTE else "")
    if key in BOX:
        base += f"; box: at most {LONG.get(key, MAXLEN)} letters"
    return base


def keep(key, en, ctx=""):
    """(kept, reason left out)."""
    if key in STAY:
        return False, "stays English"
    if not en.strip():
        return False, "empty"
    if "\\" in en:
        return False, "path"
    plain = PREFIX.sub("", K.SPECIAL.sub("", en))
    if not K.LATIN_WORD.search(plain):
        return False, "no words"
    if en.startswith("|cff%") or re.fullmatch(r"[A-Za-z]{1,2}", plain.strip()):
        return False, "format piece"
    if re.fullmatch(r"[a-z]+", en) and en not in WORDS:
        return False, "machine word"
    if re.fullmatch(r"/\S+|\S*[:=]", en):
        return False, "command or key"
    if "n" in sorts(key, en) and key not in N_OK:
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
    if ("{" in plain or "}" in plain) and "{" not in en:
        problems.append("a stray brace (a plural has three forms: one|few|many)")
    problems += K.base_check(en, plain, sorts(key, en))
    if key in STAY:
        problems.append("not a shown text (STAY)")
    if "n" in sorts(key, en) and key not in N_OK:
        problems.append("a game name slot: the line stays English")
    words, uwords = K.SPECIAL.sub("", en), K.SPECIAL.sub("", plain)
    if re.search(r"[A-Z]{3}", words) and words == words.upper() and uwords != uwords.upper():
        problems.append("the English is in capitals (or the addon upper-cases it): write the UA in capitals")
    if en.count("|c") != ua.count("|c") or en.count("|r") != ua.count("|r"):
        problems.append("colour codes (|c...|r) differ in number")
    if re.match(r"\|c[0-9a-fA-F]{8}", en) and not ua.startswith(en[:10]):
        problems.append("the colour code at the start moved")
    if en.count("\n") != ua.count("\n"):
        problems.append("line breaks differ in number")
    if "•" in ua:
        problems.append("no bullet in our Ukrainian (lesson 6; the addon's own bullet stays in its English pieces)")
    for ch, why in (("—", "a long dash"), ("–", "a long dash"), ("·", "a middle dot"),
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
