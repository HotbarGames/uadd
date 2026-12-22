"""Which Forever UwU texts UADD_ForeverUwU translates, what each template slot holds, the batches, and the check.
Used by tools/make_uwu_text.py (through tools/key_text.py) and tools/uwu_source.py. Forever UwU is GPL-3.0.

Nothing here names its English: every row is keyed Code.<hash>, UADD.Hash of one string literal (escapes decoded),
or of a line the addon glues from literals (SYNTH: the line as it shows, lesson 42).
Slot letters (key_text.py), one per %s slot: v a value (number, money, clock, date), f the player's own names, n a
game name (the line stays English unless a route gives it), t our text glued in, u a duration in English units,
p a plural ending ("" or "s") after the number before it: the Ukrainian drops that slot and writes {one|few|many}.
Plurals are written in Ukrainian as {one|few|many} after a number slot: "%d {квест|квести|квестів}".

Decisions (local/new-addon/ForeverUwU.md): every text drawn in the Mochiy Pop One file (the counter's and the
preview's main line, the milestone popup, the floating captions and samples) stays English, so it has no row:
Captions.lua, Bubble.lua, Emotes.lua, Sounds.lua and CreatorTooltip.lua are out whole, the rest by MOCHIY below.
"""
import re

import key_text as K
from test_banned_words import BANNED

# Drawn in the Mochiy Pop One file (Counter.lua, Preview.lua, ForeverUwU.lua's milestone): never a row. A test
# (tools/test_uwu_text.py) fails when one of them is a row or has a UA.
MOCHIY = {
    "Code.0a7a4cb7": "the counter's main line, one crit (Mochiy)",
    "Code.59c3e40a": "the counter's main line, crits (Mochiy)",
    "Code.454628cb": "the milestone popup (Mochiy)",
    "Code.7c9f41a4": "a preview sample (Mochiy)",
    "Code.0fd3412c": "a preview sample (Mochiy)",
    "Code.81ecea35": "a preview sample (Mochiy)",
    "Code.7c8e1edb": "a preview sample (Mochiy)",
    "Code.0cbbfb71": "a preview sample (Mochiy)",
    "Code.10aa647f": "a preview sample of the Chiikawa pack (Mochiy)",
    "Code.0189a4b0": "a preview sample of the Chiikawa pack (Mochiy)",
    "Code.2cd2990b": "a placing spot's sample text (Placer.lua, drawn in Mochiy)",
    "Code.1fb7bf0a": "a placing spot's sample text (Placer.lua, drawn in Mochiy)",
}
# Lines it glues from pieces, as they show (lesson 6): a part is a literal's key or a bare format piece. Each
# row's key is the hash of the joined English; its pieces stay out (STAY, "a piece of a glued line").
SYNTH = [
    ("Counter.lua", ["%s", "Code.5af60bc9"], "v", "the crit counter's second line (also the options preview)"),
    ("Counter.lua", ["%s", "Code.5af60bc9", "Code.908dde9f", "%s"], "vv",
     "the crit counter's second line with the best fight (also the options preview)"),
    ("Options.lua", ["Code.954357a1", "Code.eb800797"], "vvv", "General tab: the crit count line with the best fight"),
    ("ForeverUwU.lua", ["Code.38554a16", "%s", "Code.71f99035"], "f",
     "a chat print; the slot is the command word the player typed (crit, hurt, small), kept as it is"),
    ("ForeverUwU.lua", ["Code.4301c25a", "%s", "Code.eb9206bd"], "f",
     "a chat print; the slot is the emote command word the player typed (spit, roar ...), kept as it is"),
    ("Options.lua", ["%s", "Code.e520751c"], "f", "Sounds and Emotes tabs: a clip's name (kept), then the green tag"),
    ("Options.lua", ["|cffff6060", "Code.8bc000e4", "Code.67258b7c"], "", "Emotes tab: a group's clip count, all off"),
]
ALONE = {"Code.954357a1", "Code.8bc000e4"}      # pieces of a glued line that also show alone: rows of their own
SORTS = {
    "Code.954357a1": "vv",        # crits this session, total
    "Code.000f2155": "f",         # the emote's chat commands, as typed ("/roar, /rawr")
    "Code.8fe7b682": "vp",        # new sounds: the count, then its English plural ending
    "Code.3d8c28cd": "vp",        # new emote sounds: the same
}
STAY = {
    "Code.a7ce8b7f": "the addon's name (its title, the Settings page name)",
    "Code.aa5a4961": "a frame type, never shown",
    "Code.4e85d3c1": "a clip group named by its sounds (decision 5)",
    "Code.52ba4c07": "a clip group named after the VTubers (decision 5)",
    "Code.c98abf53": "a clip group named after the singer (decision 5)",
    "Code.a023a2cd": "a clip group named by its sound, the clips' own words",
    "Code.5af60bc9": "a piece of a glued line (SYNTH)",
    "Code.908dde9f": "a piece of a glued line (SYNTH)",
    "Code.eb800797": "a piece of a glued line (SYNTH)",
    "Code.38554a16": "a piece of a glued line (SYNTH)",
    "Code.71f99035": "a piece of a glued line (SYNTH)",
    "Code.4301c25a": "a piece of a glued line (SYNTH)",
    "Code.eb9206bd": "a piece of a glued line (SYNTH)",
    "Code.e520751c": "a piece of a glued line (SYNTH)",
    "Code.67258b7c": "a piece of a glued line (SYNTH)",
    "Code.c2989091": "a sound channel name for PlaySoundFile (Streak.lua), never shown",
    **{k: "drawn in Mochiy Pop One: stays English (decision 1)" for k in MOCHIY},
}
# ForeverUwU.lua: only its translated prints are rows (decision 4); the rest are clip names, debug lines and the
# one-time notices.
ONLY = {
    "ForeverUwU.lua": {"Code.7c2f4089", "Code.57227b52", "Code.8fe7b682", "Code.3d8c28cd",
                       "Code.38554a16", "Code.71f99035", "Code.4301c25a", "Code.eb9206bd"},
}
WORDS = {"off"}     # one lower-case word texts that are shown: a group's count, the preview's tag
NOTES = {
    "Code.0b880873": "the sound pack list: all packs at once",
    "Code.7c832812": "Sounds tab, Tanking clips: a 64 px button, plays on both a dodge and a parry",
    "Code.0d0c1788": "Sounds tab, Tanking clips: a 64 px button, plays on a dodge only",
    "Code.0dddcd53": "Sounds tab, Tanking clips: a 64 px button, plays on a parry only",
    "Code.bf385949": "Sounds tab: a clip group's count, clips on of all",
    "Code.8bc000e4": "Sounds and Emotes tabs: clips on of all",
    "Code.000f2155": "Emotes tab tooltip; the slot is the emote's chat commands, kept as they are",
    "Code.8fe7b682": "a chat print at login; write the count's plural {one|few|many}, no slot for the ending",
    "Code.3d8c28cd": "a chat print at login; write the count's plural {one|few|many}, no slot for the ending",
    "Code.7c2f4089": "a chat print: keep the coloured prefix as it is",
    "Code.57227b52": "a chat print: keep the coloured prefix as it is",
    "Code.ff1809cf": "a clip group named by its sounds: keep the sound words, say what they are",
}
BOX = {"Code.b4bcf95c", "Code.4c58d02a", "Code.f86dccd1", "Code.92ebf699", "Code.a75c7bdb", "Code.7c832812",
       "Code.0d0c1788", "Code.0dddcd53", "Code.476f7591", "Code.50bf5a03", "Code.d195da81", "Code.b0c64012",
       "Code.d89083dd", "Code.fa83ab45", "Code.af3fade9", "Code.018958f3", "Code.9bd61368", "Code.f37a6c7d",
       "Code.55b82fcd", "Code.7a543ef8", "Code.26e59d77", "Code.86f43c34", "Code.2628c050", "Code.7c84400b"}
LONG = {
    "Code.86f43c34": 14,                                            # 110 px button (Move texts)
    "Code.2628c050": 17,                                            # 130 px button (Reset positions)
    "Code.7c84400b": 10,                                            # 80 px button on the placing bar
    "Code.7c832812": 7, "Code.0d0c1788": 7, "Code.0dddcd53": 7,     # 64 px buttons
    "Code.92ebf699": 10, "Code.a75c7bdb": 10,                       # 80 px buttons
    "Code.b4bcf95c": 12, "Code.4c58d02a": 12,                       # 96 px buttons
    "Code.f86dccd1": 14,                                            # 110 px button
    "Code.476f7591": 20,                                            # 160 px button
    "Code.50bf5a03": 14, "Code.d195da81": 14, "Code.b0c64012": 14,  # tabs (resized, but a row of three)
    "Code.d89083dd": 30, "Code.fa83ab45": 30, "Code.af3fade9": 30, "Code.018958f3": 30, "Code.9bd61368": 30,
    "Code.f37a6c7d": 30, "Code.55b82fcd": 30,                       # slider captions, 216 px
    "Code.7a543ef8": 90,    # Emotes tab hint: one unwrapped line from the left edge of a 680 px window
    "Code.26e59d77": 66,    # Sounds tab hint: one unwrapped line from the right edge, grows left toward a check label
}
MAXLEN = 34         # a fixed box: the UA at most this long unless in LONG
MAX_BATCH = 150
BATCH_FILES = {"Groups.lua": 2, "ForeverUwU.lua": 2, "Counter.lua": 2, "Preview.lua": 2}
BATCHES = [(1, "the options window and its Settings page"), (2, "clip groups, prints, the counter, the preview"),
           (3, "more"), (4, "more"), (5, "more"), (6, "more")]
PLURAL = re.compile(r"\{([^{}|]*)\|([^{}|]*)\|([^{}|]*)\}")
NUMBER_BEFORE = re.compile(r"(?:%\d*(?:\.\d*)?[df]|%s)\s*$")     # a number slot right before a plural mark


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
    return NOTES.get(key) or file + (f" ({ctx})" if ctx else "")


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
    if re.fullmatch(r"/\S+|\S*[:=]", en) or re.fullmatch(r"/\w+(?:, /\w+)*", en):
        return False, "command or key"
    if "n" in sorts(key, en):
        return False, "game name in a slot"
    return True, ""


def sorts(key, en):
    return K.sorts_from(SORTS, key, en)


def without_ending(key, en):
    """The English with its plural-ending slot (letter p) taken out: the shape the Ukrainian must have."""
    letters, out, i = sorts(key, en), [], 0
    for m in K.SLOT.finditer(en):
        if m.group(0) == "%%":
            continue
        if i < len(letters) and letters[i] == "p":
            out.append((m.start(), m.end()))
        i += 1
    for a, b in reversed(out):
        en = en[:a] + en[b:]
    return en, [x for x in letters if x != "p"]


def check(key, en, ua):
    """What makes `ua` unfit as the Ukrainian of `en`."""
    plain, problems = PLURAL.sub("", ua), []
    ending = "p" in sorts(key, en)
    for m in PLURAL.finditer(ua):
        if not NUMBER_BEFORE.search(ua[:m.start()]):
            problems.append("a plural {a|b|c} only after a number slot (%d)")
    if ("{" in plain or "}" in plain) and "{" not in en:
        problems.append("a stray brace (a plural has three forms: one|few|many)")
    if ending:
        shape, letters = without_ending(key, en)
        problems += K.base_check(shape, plain, letters)
        if not PLURAL.search(ua):
            problems.append("the English has a plural ending slot: write {one|few|many} after the number")
    else:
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
