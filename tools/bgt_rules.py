"""Which Baganator texts UADD_Baganator translates, what each template slot holds, the batches, and the check.
Used by tools/make_bgt_text.py (through tools/key_text.py) and tools/bgt_source.py. Baganator is all rights reserved (its LICENSE says so).

Nothing here names its English: every row is keyed Code.<hash>, UADD.Hash of one string literal (escapes decoded);
the comments name Baganator's locale keys only. The rows are the enUS block of its Locales.lua (tools/bgt_source.py).
Slot letters (key_text.py), one per %s slot: v a value (number, money, clock, date), f the player's own names, n a
game name (the line stays English unless a route gives it), t our text glued in, u a duration in English units.
Plurals are written in Ukrainian as {one|few|many} after a number slot: "%d {квест|квести|квестів}".
Map: local/new-addon/Baganator-map-A.md (section 1a slots, section 7 stays English); hand-off "Stage 1 decisions".
"""
import re

import key_text as K
from test_banned_words import BANNED, BANNED_IN, EXEMPT_IN

# key -> one letter per %s slot (map A 1a)
SORTS = {
    "Code.ef2d4cfd": "v",    # VERSION_COLON_X: the addon's version
    "Code.719b1f03": "f",    # XS_BANK_AND_BAGS: a character's name (unused by its code)
    "Code.b274ee14": "f",    # XS_BAGS: a character's name (window title)
    "Code.b274eef3": "f",    # XS_BANK: a character's name
    "Code.38c2a288": "f",    # XS_GUILD_BANK: a guild's name
    "Code.98d4daa8": "f",    # BANK_DATA_MISSING_HINT: a character's name
    "Code.7ee57d43": "f",    # USING_X: an outside sort's label, only addon names (ItemViewCommon/Utilities.lua, API/Sorting.lua)
    "Code.b65af21e": "f",    # SEARCH_TRY_X: a sample search term the player can type (stays English, lesson 14)
    "Code.2dfb85a4": "v",    # REALM_WIDE_GOLD_X: empty (money in the other cell)
    "Code.12a13597": "v",    # FACTION_REALM_WIDE_GOLD_X: empty (money in the other cell)
    "Code.d378792a": "v",    # ACCOUNT_GOLD_X: empty (money in the other cell)
    "Code.8d701756": "tt",   # GUILD_WITHDRAW_DEPOSIT_X_X: coloured: a count, ours (unlimited, several tabs) or the
                             # game's yes/no (UALL Forever); Words.lua Ours reads each (SingleViews/GuildView.lua)
    "Code.ec8b4c34": "v",    # GUILD_MONEY_WITHDRAW_X: money
    "Code.728e4a2e": "v",    # GUILD_MONEY_X: money
    "Code.329a4872": "f",    # X_LOGS: a guild bank tab's name (the guild's)
    "Code.4db3ab83": "f",    # X_INFORMATION: a guild bank tab's name (the guild's)
    "Code.c6030eb0": "v",    # COST_X: money
    "Code.4d197488": "vv",   # ADD_FROM_ATT_POPUP_COMPLETE: two counts
    "Code.63f1d2bb": "t",    # ATTACHED_DIRECTLY_TO_X: a category's label in "**", coloured (ours or a game name via
                             # UALL Forever: Words.lua Ours; the player's own: the line stays English)
    "Code.102842c1": "fn",   # CATEGORIES_FAILED_WARNING: search text, item list (an error popup: stays English)
    "Code.be770e57": "t",    # KEYWORDS_IN_TOOLTIPS_X: its word for enabled or disabled
    "Code.3593cec2": "t",    # CATEGORIES_IN_TOOLTIPS_X: its word for enabled or disabled
    "Code.4682c1d2": "f",    # CONFIRM_DELETE_PROFILE_X: a profile's name
    "Code.3320f2fa": "f",    # SLASH_UNKNOWN_COMMAND: the word the player typed
}
# key -> why it stays English (lesson 14: a saved or compared word; names; abbreviations in a corner)
STAY = {
    "Code.6213e134": "the addon's name (BAGANATOR)",
    "Code.dc0fb6e7": "a theme and sort mode name, saved as a key (BLIZZARD)",
    "Code.17d95044": "a theme name (BLIZZARD_BLACK)",
    "Code.7c840507": "a theme name (DARK)",
    "Code.b3bf9b93": "a UI addon's name (GW2_UI)", "Code.0d1cd50a": "a UI addon's name (ELVUI)",
    "Code.7c8905d5": "a UI addon's name (NDUI)",
    "Code.87d0b42a": "an addon's name (SORTBAGS)", "Code.7c8a9a3b": "an addon's name (PAWN)",
    "Code.b6499080": "an addon's name (CAN_I_MOG_IT)", "Code.04d5e265": "an addon's name (PEDDLER)",
    "Code.777f55cd": "an addon's name (SELLJUNK)", "Code.0e152d5e": "an addon's name (SCRAP)",
    "Code.0b87d28e": "an addon's short name (ATT_ADDON)",
    "Code.f95f452a": "an addon's category name (CATEGORY_TRADESKILLMASTER_AUTO)",
    "Code.84b9e54d": "the author's credit (BY_PLUSMOUSE)",
    "Code.3c5d8258": "a slash command with its argument (SLASH_SEARCH_EXTENDED)",
    "Code.3a7e2f4a": "lowered into the category's search (CATEGORY_HEARTHSTONE); its drawn label is the item's name "
                     "from the name route at runtime (UADD_Baganator/Shown.lua), never a word of ours",
    "Code.0e7853c2": "a line it adds only to the game's error frame (ITEM_IS_LOCKED, Compatibility/ItemLocking.lua): "
                     "UIErrorsFrame lines stay English",
    "Code.0b87da3b": "an item corner abbreviation (BOE)", "Code.0b87da37": "an item corner abbreviation (BOA)",
    "Code.0b87da4b": "an item corner abbreviation (BOU)", "Code.0b883456": "an item corner abbreviation (WUE)",
}
WORDS = {"enabled", "disabled"}     # one lower-case word texts that are shown (ENABLED, DISABLED: t slots in chat)
UNSHOWN = "unshown on Forever 16001 (mainline only): translate, checked by stand-ins only"
PROFESSION = "a bag type header: UALL Forever's exact profession or bag word (lesson 17), else English"
OWNER = "players read it on the General tab or first run: the owner reviews it"
UNUSED = "unused by its code (a hash entry is harmless)"
# locale key -> where it shows (the review files; locale keys are no English of theirs)
NOTES = {
    "LOCK_WINDOWS": "options checkbox; its code finds it by the English text (Main.lua 1076): the module swaps it late",
    "THANKS_FOR_USING_BAGANATOR_DONATE": "chat, a link glued after it; " + OWNER,
    "DEVELOPMENT_IS_DONE_BY_A_HUMAN": "credit line, keep the colour code; " + OWNER,
    "DONATE": OWNER, "JOIN_THE_DISCORD": "a button; " + OWNER, "DISCORD_DESCRIPTION": OWNER,
    "TIPS_SEARCH": "keep the operators & | ! as they are; " + OWNER, "TIPS_PLUGINS": "addon names stay; " + OWNER,
    "TIPS_TRANSFER": OWNER, "TIPS_THEMES": "ElvUI, GW2 stay; " + OWNER,
    "WELCOME_TO_BAGANATOR": "the first-run window title; " + OWNER, "WELCOME_DESCRIPTION": OWNER,
    "SINGLE_BAG_DESCRIPTION_2": OWNER, "CATEGORY_GROUPS_DESCRIPTION": OWNER,
    "HELP_SEARCH_OPERATORS_LINE_1_V2": "search help: keep the symbols, translate the words in brackets",
    "HELP_SEARCH_OPERATORS_LINE_2_V2": "search help: keep the symbols",
    "HELP_SEARCH_OPERATORS_LINE_3": "search help: keep the example as it is",
    "HELP_SEARCH_ITEM_LEVEL_LINE_1": "search help: keep the numbers and symbols",
    "HELP_SEARCH_ITEM_LEVEL_LINE_2": "search help: keep the example as it is (an English search)",
    "HELP_SEARCH_KEYWORDS_LINE_2": "search help: keep the example as it is (an English search)",
    "HELP_SEARCH_KEYWORDS_LINE_1": "search help; the keywords stay English (Syndicator compares them)",
    "SEARCH_TRY_X": "search box hint; the slot is an English search term (stays)",
    "USE_EXPRESSWAY_FONT_ON_ITEMS": "ElvUI theme only; the font's name stays",
    "SYNDICATOR_ENABLE_MESSAGE": "chat and a dialog; keep Syndicator and its colour",
    "SYNDICATOR_INSTALL_MESSAGE": "chat and a dialog; keep Syndicator and its colour",
    "TO_OPEN_OPTIONS_X": "Settings page (built before us); keep /bgr", "SLASH_HELP": "/bgr help line",
    "ENABLED": "chat: the slot of KEYWORDS_IN_TOOLTIPS_X, CATEGORIES_IN_TOOLTIPS_X (lower case)",
    "DISABLED": "chat: the slot of KEYWORDS_IN_TOOLTIPS_X, CATEGORIES_IN_TOOLTIPS_X (lower case)",
    "CATEGORY_SPELL_REAGENT": "a default category header (Forever)",
    "SECTION_KEYRING": "a section header: the game's keyring word (UALL Forever), else English",
    "ENGRAVED_RUNE": "Era runes only: " + UNSHOWN,
    **{k: PROFESSION for k in ("REAGENTS", "KEYS", "SOUL", "HERBALISM", "ENCHANTING", "ENGINEERING", "GEMS", "MINING",
                               "LEATHERWORKING", "INSCRIPTION", "FISHING", "COOKING", "JEWELCRAFTING")},
    **{k: UNSHOWN for k in ("WARBAND", "WARBAND_BANK", "WARBAND_BANK_COLUMNS", "WARBAND_BANK_DATA_MISSING_HINT",
                            "WARBAND_BANK_NOT_PURCHASED_HINT", "WARBAND_BANK_TEMPORARILY_DISABLED_HINT",
                            "BUY_WARBAND_BANK_TAB", "BINDING_TOGGLE_WARBAND_BANK", "DEPOSIT_WARBOUND", "WARBOUND_ONLY",
                            "WARBOUND_UNTIL_EQUIPPED", "ACCOUNT_GOLD_X", "KEYSTONE_LEVEL", "CATEGORY_KEYSTONE",
                            "BATTLE_PET_LEVEL", "BATTLE_PET_BREEDID", "SECTION_HOUSING", "CATALYST", "UPGRADE_TRACK",
                            "FORGE_OF_BONDS", "SCRAPPING_MACHINE", "TRANSFER_MAIN_VIEW_SCRAPPER_TOOLTIP_TEXT",
                            "THAT_ITEM_IS_IN_VOID_STORAGE")},
    **{k: UNUSED for k in ("XS_BANK_AND_BAGS", "SHOW_BUTTONS", "SEARCH_HELP", "BUY_REAGENT_BANK",
                           "GUILD_BANK_SORT_METHOD", "TRADE", "TRANSFER_BANK_VIEW_TOOLTIP_TEXT",
                           "TRANSFER_GUILD_VIEW_TOOLTIP_TEXT", "CATEGORY_TOY", "CATEGORY_AUTO_EQUIPMENT_SETS",
                           "USE_DEFAULT", "REVERT_CHANGES", "SORT_METHOD_RESET_FOR_CATEGORIES",
                           "THAT_STYLE_NAME_ALREADY_EXISTS")},
}
# keys in a fixed box: the options window's tabs (PanelTopTabButtonTemplate, at least 70 wide, the window widens
# with them) and the buttons it sizes once to their English (DynamicResizeButton_Resize, before our swap)
TABS = {"Code.50bf5a03", "Code.c0469f03", "Code.0e29cdf8", "Code.0d602d41", "Code.668bf7f0", "Code.041e406b",
        "Code.cc83626b",  # GENERAL LAYOUT THEME ICONS AUTO_OPEN SORTING CATEGORIES
        "Code.ac3eea8e", "Code.d12bf159", "Code.f5a375f4",    # COMMON SIZING BUTTONS (Layout's sub-tabs)
        "Code.a53d4372", "Code.1754f9c4"}    # CHARACTER WARBAND (the bank window's tabs, sized to their English)
BUTTONS = {"Code.c9136983", "Code.969aa030", "Code.9719b5be", "Code.7c888993", "Code.b18dc667", "Code.ba1b5b60",
           "Code.dd5ccb37", "Code.7fb1478e", "Code.abc160c6", "Code.c7ad0d56", "Code.e0fdd84e"}
# OPEN_OPTIONS RESET_POSITIONS JOIN_THE_DISCORD LINK EXPORT IMPORT OPEN_SYNDICATOR ADD_IDS CHOOSE
# DEPOSIT_REAGENTS MANAGE_CHARACTERS (XML buttons, sized to their English when made)
BOX = TABS | BUTTONS
LONG = {**{k: 13 for k in TABS}, **{k: 20 for k in BUTTONS}}     # key -> its own letter limit
MAXLEN = 34         # a fixed box: the UA at most this long unless in LONG
MAX_BATCH = 150
BATCH_FILES = {}    # file -> batch; every other file (Locales.lua): batch 1, cut in file order by split()
BATCHES = [(1, "Locales enUS, part 1: texts, bank and views, options (general, layout, icons)"),
           (2, "Locales enUS, part 2: sorting, auto open, transfers, guild bank, categories"),
           (3, "Locales enUS, part 3: category editor, search help, welcome, themes, profiles, /bgr")]
PLURAL = re.compile(r"\{([^{}|]*)\|([^{}|]*)\|([^{}|]*)\}")
NUMBER_BEFORE = re.compile(r"(?:%\d*(?:\.\d*)?[df]|%s)\s*$")     # a number slot right before a plural mark


def batch_of(file, line=0):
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


def note(key, file, ctx, lk=None):
    """`<locale key>: where it shows` for a Locales row; else its file and context."""
    if lk:
        box = f"a fixed box: at most {LONG.get(key, MAXLEN)} letters" if key in BOX else ""
        return f"{lk}: " + ("; ".join(x for x in (NOTES.get(lk), box) if x) or "Locales.lua")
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
    own = {**{k: v for k, v in BANNED.items() if k not in EXEMPT_IN.get("UADD_Baganator", ())},
           **BANNED_IN.get("UADD_Baganator", {})}
    for rx, (use, why) in own.items():
        if re.search(rx, ua, re.I):
            problems.append(f"banned word: use {use} ({why})")
    limit = LONG.get(key, MAXLEN) if key in BOX else None
    if limit and len(plain.split("\n")[0]) > limit:
        problems.append(f"too long for its box: {len(plain)} > {limit}")
    return problems
