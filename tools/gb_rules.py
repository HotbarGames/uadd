"""Which Glowing Bars texts UADD_GlowingBars translates, what each template slot holds, the batches, and the check.
Used by tools/make_gb_text.py (through tools/key_text.py) and tools/gb_source.py. Glowing Bars is MIT (its notice goes with copies).

Nothing here names its English: every row is keyed Code.<hash>, UADD.Hash of one string literal (escapes decoded).
Slot letters (key_text.py), one per %s slot: v a value (number, money, clock, date), f the player's own names, n a
game name (the line stays English unless a route gives it), t our text glued in, u a duration in English units.
Plurals are written in Ukrainian as {one|few|many} after a number slot: "%d {квест|квести|квестів}".
"""
import re

import key_text as K
from test_banned_words import BANNED

# Glowing Bars 4.12.2 keeps its words in locale tables (`*_constants` modules: KEY = "English"), read through
# LocaleService.getText(KEY). The comments below name those KEYs (code names, not its English).

# Rows although the generic filters (key_text / lua_literals) would leave them out: shown words.
KEEP = {
    "Code.3aa4c3a5": "BTN_OK, the button of a message box (looks like a key: all capitals)",
    "Code.04512adb": "OPT_CUSTOM_SOUNDS, a label ending in a colon", "Code.0e287a64": "MESSAGE_TEXT, a label",
    "Code.ac3e66de": "MESSAGE_COLOR, a label",
    "Code.7c730781": "REPEAT_SECONDS, the Repeat and Glow time buttons: a number and an English unit",
    "Code.618b6ca3": "UPDATE_RATE_VALUE, a slider's value: a number and an English unit",
    "Code.1015a418": "HELP_REPEAT_OFF, the Help line of Repeat's Off: one word and a full stop",
    "Code.d532bcd0": "COND_CHOOSE, the rule editor's choice button with nothing picked yet",
}
# Literals that look like texts but are code values.
NOT_SHOWN = {
    "Code.f5602508": "a pattern that reads a spell link", "Code.88099177": "a pattern that reads an item link",
    "Code.fe6cc818": "a code word in the blocked-action report (BLOCKED_ACTION stays English)",
}
# A letter per slot, %d too (key_text.py): v value, f the player's own name, n game name, t our text.
SORTS = {
    # chat lines: a buff's game name, its ranks
    "Code.fde19ee5": "nvv", "Code.bf950c5e": "nvv", "Code.f3476fe2": "n",        # CHAT_OLDER_RANK_OWN/_OTHER, CHAT_HIDDEN_BUFF
    # profiles: the names the player gave (lesson 13); Q_DELETE_USED_PROFILE's 2nd: character names joined ", "
    "Code.5fc7871d": "f", "Code.0ddf030d": "ff", "Code.9109dd5e": "f", "Code.d4485eed": "f", "Code.d0f5efc1": "f",
    "Code.ff461860": "f", "Code.ac5cd41c": "f", "Code.bd9e8848": "fvv", "Code.8b1382e1": "fvv", "Code.764d0f71": "f",
    "Code.7e5964f5": "f",
    "Code.3794ff04": "f",             # MSG_UNKNOWN_SPELL_NAME: what the player typed
    # added spells, the add row, taken-over notice: spell or item names
    "Code.ab57c122": "n", "Code.afb67fe5": "n", "Code.b71f52f4": "n", "Code.fafd4ab7": "n", "Code.c2d4eb4e": "n",
    "Code.edeed6dd": "n", "Code.a8d471dd": "n", "Code.aafa4a6c": "n", "Code.a130ff0f": "n", "Code.07475e74": "n",
    # proc rules: a condition's words (our COND_* word) and a number; a buff's name (n) in the stacks ones
    "Code.33fa8569": "tv", "Code.48418644": "tv", "Code.661254bf": "tv", "Code.99ec35da": "tv",
    "Code.815f75fd": "nv", "Code.997297ab": "nvv", "Code.12644974": "tv", "Code.a25cb9d9": "tv",
    "Code.108f432e": "t", "Code.15bc7606": "t", "Code.cd6e08cb": "t",            # RULE_SET_NOT, RULE_SET_DISABLED, NOTE_CDM
    "Code.857b62bc": "n", "Code.58df2d72": "n",                                  # EDITOR_TITLE, ROW_BUILT_IN: the row's spell
    "Code.f4b939d8": "nt", "Code.497c43d6": "nt",                                # TOOLTIP_GLOWING_BECAUSE, TOOLTIP_MAY_GLOW
    "Code.83d5a83e": "t", "Code.8346cfeb": "t", "Code.ce22c031": "t",            # LOG_GAME_DECIDES, LOG_UNKNOWN_CDM, LOG_UNKNOWN
    "Code.7b653339": "n",             # NOTE_CHECK_SPELLS: spell names joined ", "
    "Code.44561969": "n",             # SUGGESTED_FOR: the game's class name
    # settings
    "Code.02f36f02": "t",             # MSG_DEFAULTS_QUESTION: a tab's title of ours
    "Code.85a69a79": "t", "Code.a3b2ae0a": "t",                                  # OPT_MANAGER_ICONS(_OTHER): a window name of ours
    # on-screen notices (ROUTED)
    "Code.883787c8": "n", "Code.b2386866": "nf", "Code.38113f88": "nv",          # NOTICE_NOT_ON_BAR, NOTICE_PARTY(_COUNT)
}
# Templates with a game-name slot that UADD_GlowingBars reads itself (lead decision 8): the on-screen notices. The
# name goes through the core Spell route (ClassicUA, then UALL Forever); none: the whole line stays English.
ROUTED = {"Code.883787c8", "Code.b2386866", "Code.38113f88"}
STAY = {
    "Code.02de4784": "TITLE / TABLE_TITLE / PROFILES_TITLE: the product name (lead decision 2)",
    # BUILT_IN_GROUPS: saved and compared in the enabledSpells keys, shown glued to a spell name (lesson 14, decision 4)
    "Code.0b7fdab5": "a built-in group name (saved key)", "Code.eb66abeb": "a built-in group name (saved key)",
    # ROW_LOW_HEALTH has the same English but shows only glued, "<spell> (<it>)" like a group row (createLowHealthRow),
    # never alone: no shown text of ours is hidden from /uadd missed by this STAY (checked 2026-12-21)
    "Code.d7ecdd2d": "a built-in group name (saved key); also ROW_LOW_HEALTH, the same suffix",
    "Code.a00fd414": "a built-in group name (saved key)", "Code.b101b6aa": "a built-in group name (saved key)",
    "Code.3d5da83c": "a built-in group name (saved key)", "Code.40c389e1": "a built-in group name (saved key)",
    # findGlowOnlyGroup: group names made from a format (its "%s below %d%%" is also PERCENT_BELOW, a row of ours, so
    # that one is NOT here; c5c2deb7 is its "%d stacks", a literal used only there)
    "Code.c5c2deb7": "a group name format (saved key)", "Code.e70c3048": "a group name part (saved key)",
    "Code.cf711661": "a group name part (saved key)", "Code.8ff2fbe2": "a group name part (saved key)",
    "Code.48116c32": "an imported profile's name (saved, lesson 14, decision 5)",
    "Code.23f10cf6": "the name of an imported profile with none (saved)",
    "Code.4c3af1cb": "BLOCKED_ACTION: its slot holds the addon's code words for a bug report",
    # its What's New (changelog) window: never translated (owner, lesson 43)
    "Code.afbce3f9": "OPT_SHOW_WHATS_NEW: What's New option (lesson 43)",
    "Code.8fa6e623": "its tooltip: opens the What's New window (lesson 43)",
    "Code.b155627d": "TAB_WHATS_NEW: the What's New tab (lesson 43)",
    # templates with no words of ours: only a name and a brand / an acronym, nothing to translate
    "Code.a3b2ae0a": "OPT_MANAGER_ICONS_OTHER: «<window name> (EllesmereUI)»: a name and a brand, no words of ours",
    "Code.cd6e08cb": "NOTE_CDM: «CDM: <word>»: the acronym stays, the word is ours (UADD_GlowingBars/Glued.lua)",
}
WORDS = {"not", "below"}      # COND_NOT (the rule editor's switch), COMPARE_BELOW (at least / below)
NOTES = {
    # notice type words: shown alone (message choice "Type only") and as the head of "<type>: <name>"
    **{k: "on-screen notice: alone, and as the head of «<type>: <spell or item name>» (the module glues the name); "
          "also the Type column of the table (2 lines of ~14 letters)" for k in (
        "Code.d6c6b822", "Code.b99d3032", "Code.d6cfc5e4", "Code.77d89fd2", "Code.a6dc2dab", "Code.7868aa17",
        "Code.7c8ae179")},
    "Code.c42eebff": "on-screen notice: alone, and as the head of «<type>: <spell name>» (the module glues the name)",
    "Code.112289d0": "on-screen notice: alone, and as the head of «<type>: <spell name>» (the module glues the name)",
    "Code.a847d478": "on-screen notice: alone, and «<this>: <item name> (<count>)» (the module glues the rest)",
    "Code.883787c8": "on-screen notice; the slot: a spell name (routed)",
    "Code.b2386866": "on-screen notice: 1st slot a spell name (routed), 2nd party members' names joined with \", \"",
    "Code.38113f88": "on-screen notice: a spell name (routed), then a number",
    "Code.0ddf030d": "the 2nd slot: character names joined with \", \"",
    "Code.33fa8569": "a rule condition: our condition word, then a percent; the same English is a saved group name "
                     "(«my mana below 30%»): that one stays English by its slot",
    "Code.0a670998": "glued between two conditions of a rule set: keep a space at each end",
    "Code.7c730781": "seconds: keep %d, short unit (the 54 px Repeat button)",
    "Code.618b6ca3": "seconds: keep %.2f, short unit",
    "Code.e3b41372": "FAQ: quotes option names (OPT_MANAGER_ACCESS, OPT_MANAGER_ACCESS_READ, OPT_MANAGER_ACCESS_OFF): "
                     "use the same words as those rows",
    "Code.fbfd7dde": "FAQ: quotes option names (OPT_TOOLTIP_IDS) and the General tab: the same words as those rows",
    "Code.75ad2766": "FAQ: quotes the Cooldown Manager tab, OPT_MANAGER_ICONS_SHOW, «Essential Cooldowns Icons» "
                     "(OPT_BAR_ESSENTIAL + OPT_MANAGER_ICONS) and OPT_MANAGER_REPAIR: the same words as those rows",
}
# Fixed boxes: letters at most (first line). Headers: GameFontNormalSmall in fixed columns (COLUMN, 46-146 px);
# buttons: UIPanelButtonTemplate of a fixed width (GameFontNormal). About 5.5 px a letter small, 6.5 normal.
BOX_LIMITS = {
    # table column headers
    "Code.07e13523": 25, "Code.0e1c1865": 25, "Code.7c8d30e7": 14, "Code.2564d810": 15, "Code.b5fd0c12": 15,
    "Code.0cfa2224": 9, "Code.b55e7c63": 10, "Code.1efea6ca": 11, "Code.7c8cdcea": 7, "Code.0e1bd04e": 22,
    "Code.ce88d846": 10, "Code.7c8e8c57": 19, "Code.6500648d": 13, "Code.a2009e85": 22, "Code.612e12bb": 13,
    "Code.d2e897ad": 12, "Code.0ce28dde": 9, "Code.a930ff18": 9, "Code.0e0cdab0": 9, "Code.cadc5170": 11,
    "Code.7ea655b6": 12,
    # buttons in table cells: Repeat 54, Glow on 64, Talent 68, Glow time 72, When 104, Animation 124, Sound 126 px
    "Code.0b881080": 6, "Code.7c832812": 8, "Code.fd10d05c": 8, "Code.0b87d60d": 8, "Code.3988ef77": 9,
    "Code.a76399d6": 14, "Code.3c2e9e12": 14, "Code.6c596968": 14, "Code.faa82013": 14, "Code.40841fc7": 14,
    "Code.d6e2e09d": 14, "Code.8b6d0c1c": 14, "Code.e33d3e2f": 14, "Code.f734b354": 14, "Code.982441bf": 14,
    **{k: 17 for k in ("Code.f3b4a217", "Code.6ec68804", "Code.327d8aa3", "Code.ccb0eff6", "Code.3091af80",
                       "Code.4745428d", "Code.25950b6c", "Code.22b889df", "Code.955f027c", "Code.45bcf509",
                       "Code.a0c34ce8", "Code.03aefadb", "Code.78eec559", "Code.7c89bbd5")},          # ANIMATION_*
    **{k: 17 for k in ("Code.2b4772ab", "Code.f2c74d5b", "Code.34ad25fe", "Code.5c4b1978", "Code.5f647295",
                       "Code.7997832f", "Code.79978330", "Code.79978331")},                         # sound labels
    # the Type column (82 px, two lines) and the add row's type button (136 px)
    **{k: 26 for k in ("Code.d6c6b822", "Code.b99d3032", "Code.d6cfc5e4", "Code.77d89fd2", "Code.a6dc2dab",
                       "Code.7868aa17", "Code.3d2e73df", "Code.545bf75e", "Code.7c8ae179", "Code.c95cba50",
                       "Code.2bb53dbd", "Code.12f3399b")},
    # fixed buttons: Reset in each row 46 px; 64 px; 80 px; 100 px; Same as glow 120 px
    "Code.0e043268": 7, "Code.5f12f04b": 8, "Code.0e1e39b3": 8, "Code.0d1d4c14": 8, "Code.7c83b400": 8,
    "Code.ce87affd": 8,
    "Code.d0dbcfa5": 10, "Code.0b87d4ae": 10, "Code.4ce5b225": 10, "Code.ce876053": 10, "Code.ba1b5b60": 10,
    "Code.0b882bb2": 10, "Code.b18dc667": 10, "Code.adde7058": 10, "Code.ce86d13c": 10,
    "Code.8aca3ff6": 13, "Code.654182aa": 13, "Code.0ce07947": 13, "Code.a48419db": 13, "Code.9bfb5cea": 13,
    "Code.7c8d8cfb": 13, "Code.90f54a1d": 13, "Code.0cf88a3b": 13, "Code.5de25c30": 13,
    "Code.2f0d5ff8": 16,
    # tabs: sized once from the text, but 8 share one bar (table: 778 px in the Basic view)
    **{k: 12 for k in ("Code.0ceb393b", "Code.69001164", "Code.42f7605d", "Code.0de7110c", "Code.f6004461",
                       "Code.f4f404c3", "Code.d195da81", "Code.7c8646ce")},                         # TAB_TABLE_*
    **{k: 14 for k in ("Code.203dd111", "Code.50bf5a03", "Code.3b6a5c0e", "Code.7c82ec4d",
                       "Code.fed3807d")},                                                           # options tabs
    "Code.6303d7a5": 18,              # HDR_COOLDOWN_MANAGER: a tab and a heading
}
BOX = set(BOX_LIMITS)
LONG = BOX_LIMITS
MAXLEN = 34         # a fixed box: the UA at most this long unless in LONG
MAX_BATCH = 320
# One file: batches by the module a text comes from (gb_source passes it). (pattern, batch); else batch 1.
BATCH_MODULES = (
    (r"\.locale\.(?:table|help)-texts_constants$|\.options\.faq_generated$", 2),
    (r"\.locale\.(?:proc-rules|profile)-texts_constants$", 3),
)
BATCH_FILES = {}    # file -> batch (unused: one file)
BATCHES = [(1, "settings window, table columns and choices, on-screen notices, chat lines, sounds"),
           (2, "table tabs and its Help tab, the Help tab's FAQ"),
           (3, "proc rules (rule sets, conditions, the Procs tab), profiles, added spells")]
PLURAL = re.compile(r"\{([^{}|]*)\|([^{}|]*)\|([^{}|]*)\}")
NUMBER_BEFORE = re.compile(r"(?:%\d*(?:\.\d*)?[df]|%s)\s*$")     # a number slot right before a plural mark


def batch_of(file, module=""):
    for rx, n in BATCH_MODULES:
        if module and re.search(rx, module):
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


def note(key, file, ctx):
    """Its locale key (the field it is written in) or call, what NOTES says, and its box limit."""
    parts = [ctx.rstrip("=") or file] + ([NOTES[key]] if key in NOTES else [])
    if key in BOX:
        parts.append(f"box: at most {LONG.get(key, MAXLEN)} letters")
    return "; ".join(parts)


def keep(key, en, ctx=""):
    """(kept, reason left out)."""
    if key in STAY:
        return False, "stays English"
    if key in NOT_SHOWN:
        return False, "not shown"
    if key in KEEP:
        return True, ""
    if re.match(r"https?://", en):
        return False, "a link"
    if re.fullmatch(r"[A-Za-z][\w-]*(?:\.[\w%-]*)+|[a-z]+:[\w%]+", en):
        return False, "an id"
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
    plain, problems = PLURAL.sub("", ua), []
    for m in PLURAL.finditer(ua):
        if not NUMBER_BEFORE.search(ua[:m.start()]):
            problems.append("a plural {a|b|c} only after a number slot (%d)")
    if ("{" in plain or "}" in plain) and "{" not in en:
        problems.append("a stray brace (a plural has three forms: one|few|many)")
    problems += K.base_check(en, plain, sorts(key, en))
    if key in STAY:
        problems.append("not a shown text (STAY)")
    if "n" in sorts(key, en) and key not in ROUTED:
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
