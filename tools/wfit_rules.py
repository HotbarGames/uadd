"""Which WoW Fitness texts UADD_WoWFitness translates, what each template slot holds, the batches, and the check.
Used by tools/make_wfit_text.py (through tools/key_text.py) and tools/wfit_source.py. WoW Fitness has no licence file: all rights reserved.

Nothing here names its English: every row is keyed Code.<hash>, UADD.Hash of one English text (a key of the addon's
Russian table, a code literal, or a line the code glues from pieces: tools/wfit_source.py GLUED). Places and widths:
local/new-addon/WoWFitness.md (stage 1 map, WoW Fitness 0.8.0).
Slot letters (key_text.py), one per %s slot: v a value (number, money, clock, date), f the player's own names, n a
game name (the line stays English unless a route gives it), t our text glued in, u a duration in English units.
Plurals are written in Ukrainian as {one|few|many} after a number slot: "%d {квест|квести|квестів}".
"""
import re

import key_text as K
from test_banned_words import BANNED

# A letter per %s slot (%d, %f are v by themselves).
# f: a name the player typed (a preset, a custom exercise) or a player's name (whisper), kept as it is.
# t: our text: an exercise or family name (a custom exercise's name, kept as typed, may stand there instead: the runtime
#    knows it by source, C.EXERCISES[key].custom), or a play time the runtime has made ours first (Code.a4d6890e/0b875d9b).
SORTS = {
    "Code.668e82e8": "vt", "Code.668b38a2": "vt", "Code.0adc27b5": "vt",     # one exercise part: amount, name
    "Code.0b875f90": "v", "Code.0b875f8a": "v",                               # a total and its unit letter
    "Code.666268b8": "v", "Code.7c73474a": "v", "Code.32aef577": "v",         # amount and unit
    "Code.efc2042a": "vv",                                                    # done of all
    "Code.074cfd09": "v", "Code.4dacf3cc": "v",                               # up to N
    "Code.ec8f5ef0": "f", "Code.982efd38": "f",                               # the preset's name
    "Code.305bf9e9": "f",                                                     # a custom exercise just added
    "Code.77f41d25": "v", "Code.7677c238": "v", "Code.b00de7e5": "v", "Code.b1cae4f8": "v",
    "Code.102c73e1": "v", "Code.889c65b4": "v", "Code.f6605677": "v", "Code.66624fc1": "v",
    "Code.66e78abb": "t", "Code.199d901d": "t",                               # a play time
    "Code.835a0ba9": "t", "Code.66612a7b": "t",                               # an exercise or family name
    "Code.6fe136bf": "f",                                                     # Share menu: whisper the target
    "Code.19e41cf1": "f",                                                     # delete a custom exercise
    "Code.c60baa37": "f",                                                     # delete a preset
}
STAY = {
    "Code.26d0c19e": "the addon's name (window title, tooltips)",
    "Code.74ea8bb7": "the chat prefix: the addon's name and colour",
    "Code.c497e3fc": "the Ko-fi link",
    "Code.f8735555": "a supporter's name (Hall of Fame)",
    "Code.041e2716": "a supporter's name (Hall of Fame)",
    "Code.c5d0fb1d": "a supporter's name (Hall of Fame)",
    "Code.9b3bb635": "the character key when the name is unknown: saved into its data (lesson 14)",
}
WORDS = {"played"}  # one lower-case word texts that are shown (the KPI card under the play time, StatsTab.lua 72)
UNIT_HELP = ("a piece glued after a number in code; the whole line is row %s (write the count's plural there); this "
             "piece alone is a fallback")
EXERCISE = "an exercise or family name: also in the alert line, history and challenge rows, dropdowns"
NOTE_HELP = "a note after an exercise part, in brackets; also after a unit word and a comma (the note box)"
TWIN = "the addon's line for a count of 1: write the same plural-mark line as row %s"
NOTES = {
    "Code.693dbc6a": ("the first preset's name: the addon SAVES it in English (lesson 14). The runtime shows our "
                      "word only where the saved name is drawn, never writes it back; the rename box stays English"),
    "Code.668e82e8": ("one exercise part of the alert line (Core.lua 286; also history, challenge and quick rows): "
                      "amount, the letter s = seconds, then the exercise name (ours, or a player's own exercise as "
                      "typed). Keep the slots in this order; pick a form where the count never bends the noun"),
    "Code.668b38a2": "the same part for metres (the letter m = metres): amount, then the exercise name",
    "Code.0adc27b5": ("the same part for repetitions: amount, then the exercise name (no unit in the English; a "
                      "Ukrainian joiner such as × may help)"),
    "Code.0b875f90": "an exercise's total in the Summary (s = seconds), glued with no space",
    "Code.0b875f8a": "an exercise's total in the Summary (m = metres), glued with no space",
    "Code.a4d6890e": "play time: h = hours, m = minutes (footer, Summary, Statistics, quick panel)",
    "Code.0b875d9b": "play time under an hour: m = minutes",
    "Code.7c709240": UNIT_HELP % "Code.666268b8", "Code.00596ed2": UNIT_HELP % "Code.7c73474a",
    "Code.0a824fff": UNIT_HELP % "Code.32aef577", "Code.0a7acceb": UNIT_HELP % "Code.efc2042a",
    "Code.920839ad": UNIT_HELP % "Code.77f41d25", "Code.d30f6fc0": UNIT_HELP % "Code.7677c238",
    "Code.75221f6d": UNIT_HELP % "Code.b00de7e5", "Code.19660d80": UNIT_HELP % "Code.b1cae4f8",
    "Code.77c79c69": UNIT_HELP % "Code.102c73e1", "Code.e39c9f3c": UNIT_HELP % "Code.889c65b4",
    "Code.7c707949": UNIT_HELP % "Code.66624fc1",
    "Code.77f41d25": TWIN % "Code.7677c238", "Code.b00de7e5": TWIN % "Code.b1cae4f8",
    "Code.102c73e1": TWIN % "Code.889c65b4",
    "Code.b5b962e0": "the head of two glued lines (rows Code.074cfd09 and Code.4dacf3cc)",
    "Code.8ba83f12": "the head of a glued line (row Code.ec8f5ef0); the name is the player's",
    "Code.5010f800": "the quick panel's preset button (100 px, the name after it): very short",
    "Code.982efd38": "the quick panel's preset button (100 px): very short; the name is the player's",
    "Code.f6605677": "a button that does not grow after it is made: as short as the English",
    "Code.cb77e043": "the Language setting's first choice (follow the game's language)",
    "Code.68bd6947": "a quote in the quick panel; keep the quote marks",
    "Code.5449732f": "a chat line; the event codes follow it as they are",
}
DAYS = {"Code.0b88092f", "Code.0b8827b3", "Code.0b883265", "Code.0b882616", "Code.0b87ebc6", "Code.0b8820ed",
        "Code.0b88237b"}
EXERCISES = set("""
f57ce7bb dedfbe2b d1192241 0de38c9b 45200700 f4861d25 c4d74b26 b0e1e777 5229a395 edac5840 925976ea d1b9d646 c1aa5cd3
070e2282 1ea526e6 baea96dc f4b2d1c6 994b1e02 4a9eeb73 9370edb9 f61cc21a b3acd2d9 b249805b d7de86c3 641a8bba 17a2b9c9
7dbb5b11 a53bcf32 d76de89d 7b8537b7 3bc7649f eb1ff395 6fdd59ab ef03d3f8 2ade1ebe 95a3a01b 859426a8 72585977 89ad1950
bbd8997f 84d44da4 7e5f3f25 edec0d8d 493ae8c3 f2e21c4f 286ee3df 725a522f 576bb75f 7c8bee90 b0bf3eb8 706feb04 b1473940
""".split())
EXERCISES = {"Code." + k for k in EXERCISES}
NOTE_KEYS = {"Code.96625814", "Code.43aa67f1", "Code.8ba8ed92", "Code.42c4cae7"}
BOX_NOTE = "box: at most {} letters"
# Fixed boxes (lesson 5): the UA's first line at most this many letters (the map's widths, about 6 px a letter).
LONG = {
    # sidebar tabs (158 px, an icon beside)
    "Code.11bec193": 20, "Code.98d1f21b": 20, "Code.b12365f0": 20, "Code.573edd74": 20, "Code.8aca3ff6": 20,
    # scope toggle (125 px), period buttons (90 px), equipment filter
    "Code.7c8c750a": 18, "Code.7e98a21e": 18, "Code.0e2d9ee6": 13, "Code.7c8e7f91": 13, "Code.0daf204b": 13,
    "Code.0b87d5be": 13,
    # Summary stat cards (166 px), Statistics KPI cards (210 px)
    "Code.17d60d18": 24, "Code.42306c63": 24, "Code.8744874b": 24, "Code.29e6196b": 24,
    "Code.d1ee892f": 30, "Code.ee3dffe1": 30, "Code.4c0f308d": 30, "Code.14fa6284": 30,
    # buttons set after they are made (they never grow): the quick panel's pause, view-all and preset buttons, the
    # workout button with its count
    "Code.0dddda23": 10, "Code.ce8ac2f6": 10, "Code.6fc2d0cf": 26, "Code.f6605677": 20, "Code.5010f800": 9,
    "Code.982efd38": 11,
    # the note box (120 px: "unit, note") and its unit words
    "Code.96625814": 14, "Code.43aa67f1": 12, "Code.8ba8ed92": 14, "Code.42c4cae7": 14,
    "Code.8b0028d4": 9, "Code.0d8654f5": 9, "Code.7c9d4f3f": 9,
    # dropdown choices (110-140 px)
    "Code.bb94a766": 18, "Code.874f4fac": 18, "Code.d1243314": 18, "Code.7c849197": 18, "Code.c5ea658e": 18,
    "Code.7c863684": 18, "Code.906de365": 18, "Code.7c832613": 18, "Code.8f8ce2ff": 18, "Code.0ce0636d": 18,
    "Code.7c8bc31f": 18, "Code.ebb890b4": 18,
}
LONG.update({k: 24 for k in EXERCISES})        # Summary's exercise name column (130 px) and the dropdowns
LONG.update({k: 3 for k in DAYS})              # the 7-day chart's day labels
BOX = set(LONG)
MAXLEN = 34         # a fixed box: the UA at most this long unless in LONG
KEPT_AS_IS = ("WoW Fitness", "Ko-fi", "Ctrl+C", "Ctrl+V", "PLAYER_DEAD", "done||todo")
TOKEN = re.compile(r"/wf(?: (?:quick|share|test|map|debug|reset))?(?![a-z])")
USAGE_NOTE = ("a /wf command with choices is cut to /wf here: the runtime puts the whole command back in place of "
              "the /wf (keep exactly one /wf)")
MAX_BATCH = 400     # one batch (about 320 rows): one texts agent
BATCH_FILES = {}    # every file: batch 1
BATCHES = [(1, "all its texts: main window, quick panel, alerts, settings, chat, tooltips, popups, menus")]
PLURAL = re.compile(r"\{([^{}|]*)\|([^{}|]*)\|([^{}|]*)\}")
NUMBER_BEFORE = re.compile(r"(?:%\d*(?:\.\d*)?[df]|%s)\s*$")     # a number slot right before a plural mark


def usage(en):
    """A usage line's row: its `/wf ...` command with choices ("||" in it; from "/wf " up to " - " or the end) cut to
    "/wf", or None. The command is the addon's, shown as it prints it, and long enough to be a copy of its text (the
    copy rule, CLAUDE.md "Other addons' texts"): our data holds none of it. UADD_WoWFitness/Words.lua Usage finds the
    same span the same way and puts it back in place of our "/wf"."""
    a = en.find("/wf ")
    if a < 0:
        return None
    b = en.find(" - ", a)
    b = len(en) if b < 0 else b
    cmd = en[a:b]
    if "||" not in cmd or "\n" in cmd or len(cmd) > 120:
        return None
    return en[:a] + "/wf" + en[b:]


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
    """The row's head note: where it shows, what to mind, its box limit."""
    parts = [file + (f" ({ctx})" if ctx else "")]
    if key in NOTES:
        parts.append(NOTES[key])
    elif key in EXERCISES:
        parts.append(EXERCISE)
    elif key in NOTE_KEYS:
        parts.append(NOTE_HELP)
    elif key in DAYS:
        parts.append("a day's short name under the 7-day chart")
    if key in BOX:
        parts.append(BOX_NOTE.format(LONG.get(key, MAXLEN)))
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
    if "n" in sorts(key, en):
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
    if en.count("||") != ua.count("||"):
        problems.append("|| (a bar in chat) differs in number")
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
        problems.append(f"too long for its box: {len(plain.split(chr(10))[0])} > {limit}")
    return problems
