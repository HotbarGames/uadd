"""Which Shortest Path Forever texts UADD_ShortestPathForever translates, what each template slot holds, the batches, and the check.
Used by tools/make_spf_text.py (through tools/key_text.py) and tools/spf_source.py. Shortest Path Forever is GPL-3.0.

Nothing here names its English: every row is keyed Code.<hash>, UADD.Hash of one string literal (escapes decoded).
Slot letters (key_text.py), one per %s slot: v a value (number, money, clock, date), f the player's own names, n a
game name (the line stays English unless a route gives it), t our text glued in, u a duration in English units.
Plurals are written in Ukrainian as {one|few|many} after a number slot: "%d {квест|квести|квестів}".
"""
import re

import key_text as K
from test_banned_words import BANNED

# From the scan (tools/spf_source.py all). One letter per slot, %d/%f included (key_text.sorts_from counts them all).
# n: a zone, dock, NPC, item, spell, quest, faction or stop name (no route reaches them in a line: English).
# f: a modifier key's name ("Shift"), a player SPF follows, or what the player typed (lesson 13).
# t: one of SPF's own words (a compass word, a services group, a menu row). v: a "m:ss" countdown, a number.
# u: the game's SecondsToTime with English units.
SORTS = {
    "Code.5730ae6e": "n", "Code.e73b0a3a": "n", "Code.0e86d0db": "n", "Code.6b89c730": "nn",
    "Code.499782b0": "vv", "Code.920a3afd": "v", "Code.7fb0e899": "v", "Code.23bb0d5b": "t",
    "Code.60dfec66": "n", "Code.521d14f9": "f", "Code.7bc713e6": "n", "Code.fec816c7": "n",
    "Code.868f418f": "n", "Code.0722f1f4": "n", "Code.5e9343d2": "n", "Code.32adec4d": "t",
    "Code.88b76d8e": "t", "Code.0b2b699a": "t", "Code.51729e7f": "t", "Code.60534ee7": "n",
    "Code.e6f69df3": "u", "Code.83e22f38": "v", "Code.ea65ad10": "f", "Code.ceba6bda": "vt",
    "Code.19d8c725": "n", "Code.0093c1d3": "n", "Code.80a22351": "n", "Code.ece2fd2d": "n",
    "Code.d67e73ca": "n", "Code.13e31428": "n", "Code.da9c8f91": "nn", "Code.e3ded06f": "n",
    "Code.2d45910b": "n", "Code.366f41b7": "n", "Code.c294f58f": "n", "Code.08507169": "v",
    "Code.d0c53c8f": "v", "Code.f2ef0794": "v", "Code.d6782aaf": "vn", "Code.e886e403": "t",
    "Code.a6056771": "tn", "Code.9819a857": "n", "Code.38596e40": "nv", "Code.89ad16a4": "nv",
    "Code.c56fc7c6": "nv", "Code.50dae54c": "n", "Code.29b00937": "n", "Code.36891c19": "n",
    "Code.c0c67ef2": "t", "Code.06d0040f": "f", "Code.4af17a52": "f", "Code.52f0e9fb": "n",
    "Code.c5c36c29": "f", "Code.4b5b82bd": "n", "Code.357332b2": "nv", "Code.e42f5bf2": "t",
    "Code.2c6ced11": "nv", "Code.6dd0e5b2": "nv", "Code.da1d4b9f": "nv", "Code.a1868f01": "n",
    "Code.92fb0a43": "nv", "Code.4132859c": "f", "Code.babb8e05": "u", "Code.8d9573e4": "vvn",
    "Code.cb4a7bf1": "n", "Code.f5840ac6": "n", "Code.4fa50801": "nn", "Code.41eccc89": "f",
    "Code.ad350b26": "f", "Code.ee253f2b": "v", "Code.ea3f3c3c": "f",
    "Code.32abbaec": "n", "Code.5730ae6e": "n", "Code.e73b0a3a": "n", "Code.411d066a": "n", "Code.c0174fad": "n",
}
# Kept although they hold an n slot: Words.lua reads the slot through the names core (U.Shapes names, U.NameText:
# ClassicUA first, then UALL Forever; one unknown name and the whole line stays English). Each slot is one place
# (a zone, a town, "<town>, <zone>"), so the UA puts it after a colon, in the sources' own case (lesson 50).
NAMED = {
    "Code.60534ee7",                                                              # UI/Map.lua: the dock pin's zone
    "Code.7bc713e6", "Code.fec816c7", "Code.868f418f", "Code.0722f1f4", "Code.5e9343d2",   # a ride's title
    "Code.50dae54c",                                                              # the journey's heading
    # Journey/JourneySteps.lua, the tracker's step rows: a mode and its place (zone route through the names core)
    "Code.e3ded06f", "Code.2d45910b", "Code.366f41b7", "Code.c294f58f",
    "Code.d67e73ca", "Code.13e31428",       # a teleport step: the item (item route) or the spell (spell route) alone
    "Code.19d8c725",                        # UI/Tracker.lua: the ride's title, a dock's title
    # Transport/Timetable.lua: a departure's calls in order ("<stop>, then <stop>"), a lift's site "<town> lift" (Data):
    # Journey.lua reads each stop or town (our stop word or the zone route), all or nothing
    "Code.6b89c730", "Code.32abbaec",
    "Code.a6056771",                        # a step, then the water-walking spell in brackets (spell route)
    "Code.9819a857", "Code.38596e40", "Code.89ad16a4", "Code.c56fc7c6",   # Journey/Hazards.lua: a zone (and its level)
    # The lines under its arrow (Objectives.lua here): a guide's action on a quest (Core/Objectives.lua: the quest's title,
    # quest route by its id), the cave the walk goes down into (UI/Arrow.lua: zone route)
    "Code.5730ae6e", "Code.e73b0a3a", "Code.ece2fd2d",
    # UI/CastButton.lua, Journey/JourneySteps.lua: a teleport's item (item route) or its spell
    "Code.0093c1d3", "Code.411d066a", "Code.80a22351", "Code.c0174fad",
}
STAY = {}           # key -> why it stays English (lesson 14: a saved or compared word); none found in 1.51.5
# One lower-case word texts that are shown: the timetable states, the transport kinds of the sync line, the
# lone landing words and the compass words of a dock label.
WORDS = {
    "Code.f933a1af", "Code.7c97d3a9", "Code.37f3116b", "Code.7c94b1cb", "Code.7f326fec", "Code.7c9a14b4",
    "Code.7c9e9d59", "Code.7c95cac6", "Code.10710056", "Code.6794ce62", "Code.addc0347", "Code.7c961db2",
    "Code.cdb8e01d", "Code.100459f0", "Code.cdc2cff3", "Code.7ca00d88", "Code.fb1fbb3b", "Code.105ee138",
    "Code.fb15cb65",
}
# Shown although short: the distance units and the stop list's "Up" button. The compass letters (one Latin
# letter each, on the compass art) stay English in v1.
UNITS = {"Code.92e6e7e7", "Code.0ad3f8cb", "Code.7c73077b", "Code.005975aa"}
NOTES = {
    "Code.ceba6bda": "UI/Tracker.lua: the tracker's journey heading; ours joins with « — », never the dot",
    "Code.005975aa": "UI/JourneyStops.lua: a 76-wide button that moves a stop up",
    "Code.23bb0d5b": "UI/Nearby.lua: a map-menu row, a services group that has none here",
}
BOX = {"Code.005975aa"}   # keys in a fixed box
LONG = {"Code.005975aa": 7}  # key -> its own letter limit
MAXLEN = 34         # a fixed box: the UA at most this long unless in LONG
MAX_BATCH = 150
# file -> batch base; every other file: 1 (the owner's shots first: Nearby, the map's filter menu, pins, transport).
SETTINGS = ("UI/Settings.lua", "UI/SettingsMapMarks.lua")
JOURNEY = ("Journey/", "Core/", "Routing/", "UI/Tracker.lua", "UI/JourneyStops.lua", "UI/Farming.lua", "UI/Arrow.lua",
           "UI/Compass.lua", "UI/Alert.lua", "UI/Route.lua", "UI/CastButton.lua", "UI/AdventureSuggestions.lua")
# The words of a dock's title in Data/Transports.lua (spf_source.dock_words): a lift's stops ("Top", "Level 3") and
# the lift words after a site's comma ("south lift"), "<town> lift" as a template. Its other pieces are places (towns,
# the tram's stations): the zone route's, never ours (lesson 9).
DOCK_WORDS = {
    "Code.0b8826f8", "Code.a9edb65a", "Code.d2332bb0", "Code.d2332baf",
    "Code.f36dd7d7", "Code.7ffa253f", "Code.11a69241", "Code.58f47987", "Code.d4c71b79", "Code.cbd12d23",
    "Code.32abbaec",
}
BATCH_FILES = {"Data/Transports.lua": 4}
BATCHES = [(1, "Nearby, the map's filter menu, pins, transport"), (2, "settings"), (3, "settings"),
           (4, "journey, tracker, arrow, farming"), (5, "journey, tracker, arrow, farming"), (6, "more"),
           (7, "the lifts' stops and sites (Data/Transports.lua)")]
PLURAL = re.compile(r"\{([^{}|]*)\|([^{}|]*)\|([^{}|]*)\}")
NUMBER_BEFORE = re.compile(r"(?:%\d*(?:\.\d*)?[df]|%s)\s*$")     # a number slot right before a plural mark


def batch_of(file):
    if file in BATCH_FILES:
        return BATCH_FILES[file]
    if file.startswith(SETTINGS):
        return 2
    return 3 if file.startswith(JOURNEY) else 1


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
    return NOTES.get(key) or file + (f" ({ctx})" if ctx else "")


def keep(key, en, ctx=""):
    """(kept, reason left out)."""
    if key in STAY:
        return False, "stays English"
    if not en.strip():
        return False, "empty"
    if key in UNITS:
        return True, ""
    plain = K.SPECIAL.sub("", en)
    if not K.LATIN_WORD.search(plain):
        return False, "no words"
    if en.startswith("|cff%") or re.fullmatch(r"[A-Za-z]{1,2}", plain.strip()):
        return False, "format piece"
    if re.fullmatch(r"[a-z]+", en) and key not in WORDS:
        return False, "machine word"
    if re.fullmatch(r"/\S+|\S*[:=]", en):
        return False, "command or key"
    if "n" in sorts(key, en) and key not in NAMED:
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
    if "n" in sorts(key, en) and key not in NAMED:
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
