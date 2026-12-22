"""Which Details! Damage Meter texts UADD_Details translates, what each template slot holds, the batches, and the check.
Used by tools/make_dt_text.py (through tools/key_text.py) and tools/dt_source.py. Details! Damage Meter is all rights
reserved (its TOC says so).

Nothing here names its English: every row is keyed Code.<hash>, UADD.Hash of the English (escapes decoded); a locale
use is named by its Loc key (STAY_LOC), a literal by its hash (STAY).
Slot letters (key_text.py), one per %s slot: v a value (number, money, clock, date), f the player's own names, n a
game name (the line stays English unless a route gives it), t our text glued in, u a duration in English units.
Plurals are written in Ukrainian as {one|few|many} after a number slot: "%d {квест|квести|квестів}".

The lesson 14 audit (read at each place, 2026-12-08). UADD_Details never writes Loc or any Details table, so a word
Details saves or compares in its own data (custom display names, segment names, the dynamic overall display) stays
English there by itself; only a word whose drawn text is read back, or that the player types, must stay English on
screen too. Read-backs found (GetText on a non-edit frame): breakdown spell bars (window_playerbreakdown_spells.lua
report lines: spell names, so the spell cache names stay), the wallpaper dialog (window_options2_sections.lua), the
report window's whisper box (window_report.lua), the statistics dropdowns (sent in its report; the whole window is
out: dt_source.FILES_OUT), main bars (class_instance.lua report; no bar text is ours). Slash words: typed by the
player, compared with Loc's English (slash.lua).
"""
import re

import key_text as K
from test_banned_words import BANNED

# calls and table fields whose string literal is drawn (dt_source.py all lists every other place with its reason)
SHOWN_CALLS = {
    "SetText", "SetFormattedText", "AddLine", "AddMenu", "AddDoubleLine", "AddTooltipSpellHeaderText",
    "NewLabel", "CreateLabel", "NewButton", "CreateButton", "CreateMenuButton", "SetTitle", "CreateTitleBar",
    "CreateSimplePanel", "Msg", "InstanceAlert", "ShowImportWindow", "CreatePlayerDetailsTab", "CreateSectionScroll",
    "SetTooltip", "SetAcceptButtonText", "AddClassIconToText", "createSegmentFrameList", "format",
}
SHOWN_FIELDS = {"name=", "desc=", "text=", "label=", "tooltip=", "have_tooltip=", "__name=", "title=", "Name=",
                "Desc=", "msg="}

# Loc keys that stay English (lesson 14), by key; the hash of each value stays English everywhere
STAY_LOC = {
    # typed by the player after /details and compared with these words (functions/slash.lua)
    **{k: "a slash word the player types (slash.lua compares it)" for k in (
        "STRING_SLASH_CHANGES", "STRING_SLASH_CHANGES_ALIAS1", "STRING_SLASH_CHANGES_ALIAS2", "STRING_SLASH_DISABLE",
        "STRING_SLASH_ENABLE", "STRING_SLASH_HIDE", "STRING_SLASH_HIDE_ALIAS1", "STRING_SLASH_HISTORY",
        "STRING_SLASH_NEW", "STRING_SLASH_OPTIONS", "STRING_SLASH_RESET", "STRING_SLASH_RESET_ALIAS1",
        "STRING_SLASH_SHOW", "STRING_SLASH_SHOW_ALIAS1", "STRING_SLASH_TOGGLE", "STRING_SLASH_WIPE",
        "STRING_SLASH_WIPECONFIG", "STRING_SLASH_WORLDBOSS")},
    # spell names of the spell cache (functions/spellcache.lua): drawn on breakdown bars, which the report reads back
    # and sends (window_playerbreakdown_spells.lua); game names besides (lesson 9)
    **{k: "a spell name in the spell cache (breakdown bars are read back for reports)" for k in (
        "STRING_MELEE", "STRING_AUTOSHOT", "STRING_ENVIRONMENTAL_FALLING", "STRING_ENVIRONMENTAL_DROWNING",
        "STRING_ENVIRONMENTAL_FATIGUE", "STRING_ENVIRONMENTAL_FIRE", "STRING_ENVIRONMENTAL_LAVA",
        "STRING_ENVIRONMENTAL_SLIME", "STRING_SPIRIT_LINK_TOTEM", "STRING_UNKNOWSPELL", "STRING_DOT")},
    "STRING_OPTIONS_WALLPAPER_LOAD_EXCLAMATION": "read back with GetText and compared (window_options2_sections.lua)",
    "STRING_REPORTFRAME_INSERTNAME": "the whisper box's text, read back and compared (window_report.lua)",
    # news (lesson 43): the What's New text and its popup line
    "STRING_VERSION_LOG": "news (lesson 43)", "STRING_VERSION_UPDATE": "news (lesson 43)",
}
# literals kept wherever they are (an out file, a library, a place the rules above do not see as shown), by hash ->
# where each shows (read at each place, 2026-12-09)
PICKED = {
    **{k: "an options section name (window_options2.lua's section table)" for k in (
        "Code.e11cc360", "Code.86a70943", "Code.8938a84d", "Code.c0c41d9d")},
    **{k: "a section head of the Plater page (window_plater.lua: a label's text function)" for k in (
        "Code.9b62a71d", "Code.f355b150", "Code.1ed9d28d")},
    **{k: "a side in the Plater page's anchor menu (window_plater.lua)" for k in (
        "Code.697dba23", "Code.7c887790", "Code.454e36c5", "Code.a9edb65a", "Code.ef83d718", "Code.0e063143",
        "Code.99a3c636", "Code.0b8826f8", "Code.ab8a9e66", "Code.5987d0cc", "Code.8af0b1ff", "Code.b52348b4",
        "Code.c4284e96")},
    "Code.8ff0b78e": "a tool's name in the tools window's sidebar (its page is a developer one)",
    "Code.d0b1b447": "the tools window's scale bar (Libs/DF/panel.lua)",
    "Code.8a0b74a2": "a close hint (Libs/DF/panel.lua, tabcontainer.lua)",
    "Code.fe658b66": "the code editor's button (Libs/DF/editor.lua)", "Code.57ba2659": "the code editor's button",
    "Code.1b7b12db": "a search box's hint (Libs/DF/textentry.lua)",
    "Code.37899585": "a resize hint's head (window_main.lua), joined to a resize text",
    "Code.3dda2070": "a resize hint's head with a key (window_main.lua), joined to a resize text",
    "Code.4d9bb447": "the tools window's status bar label before its link box (Libs/DF/panel.lua author info)",
    "Code.0dc190d3": "the Spell List's npc page column head (window_forge.lua), a literal",
}
# literal -> (the whole line its code glues around it: "{}" the literal, %s a slot; its slot letters). The literal
# alone is never drawn; the glued line is a row of its own, keyed by its hash (dt_source.glued).
GLUED = {
    "Code.1ef996d5": ("{}|cFFFFFFFF%s|r", "f"),   # the tools window's author line: the slot holds the author's name
}
STAY = {           # key (Code.<hash>) -> why a literal stays English
    "Code.7c8571ae": "a Spell List column head: a game id word, the same in Ukrainian",
    "Code.005973f2": "a Spell List column head: a game id word, the same in Ukrainian",
    "Code.acae5381": "the Curse site's name (a brand) on the feedback window",
    "Code.63999917": "the other addon's name, Plater Nameplates",
}
WORDS = set()       # one lower-case word literals that are shown
NOTES = {}          # key -> where it shows
BOX = set()         # keys in a fixed box (filled by box_of from the place)
LONG = {            # key -> its own letter limit
    "Code.7c8aaae1": 12,   # a Spell List button 140 wide (an icon in it) and a breakdown text; 56 px of it measured
}
MAXLEN = 34         # a fixed box: the UA at most this long unless in LONG
# calls whose text sits in a fixed box (a tab, a button, a column head): the UA no longer than the English (lesson 5)
BOX_CALLS = {"NewButton", "CreateButton", "CreateMenuButton", "CreatePlayerDetailsTab", "CreateSectionScroll"}
BOX_FILES = {"frames/window2/header_data.lua", "frames/window_headers.lua"}   # column heads (their text= fields)
BOX_LOC = {"STRING_SPELLS", "STRING_OPTIONS_TESTBARS"}   # the breakdown's first tab; the options' test bars button
# the Spell List (window_forge.lua): its column heads (40 to 230 wide) and its list buttons (140 wide, an icon in)
BOX_LOC_HEADS = ("STRING_FORGE_HEADER_", "STRING_FORGE_BUTTON_")
BOX_FILE_CTX = {("frames/window_forge.lua", "name=")}    # its column heads and list buttons written as literals

# templates: key -> one letter per %s slot (filled by hand from each call site; dt_source.py sorts lists the rest)
SORTS = {
    "Code.17545ce8": "v", "Code.ba1ed67a": "v", "Code.0f92bc36": "v",   # key binding names: a window or bookmark number (boot.lua)
    "Code.1ceaea13": "v",                                               # a bookmark number (window_switch.lua)
    "Code.2885de18": "t",       # the display's name: our word, or a custom display's English (class_instance.lua)
    "Code.547526b4": "v", "Code.0508339a": "v", "Code.97f85e36": "v",   # never formatted: drawn with its %s as is (options)
    "Code.2e11f51a": "v",                                               # a text column's number (designer)
    "Code.ad02f824": "vvvv", "Code.0eb8a52e": "v",   # score numbers, a date, an item level (storage.lua)
    "Code.5c2a316f": "v",                                               # 1, 2 or 3 (row text editor buttons)
}
NOTES.update({k: "drawn with its %s as is: keep the %s" for k in ("Code.547526b4", "Code.0508339a", "Code.97f85e36")})

# base groups by file (in the order the player meets them); each group is cut into review batches of MAX_BATCH
GROUPS = [
    (1, "main window, its menus and tips, breakdown, report", (
        "frames/window_main.lua", "frames/window_switch.lua", "frames/window_bookmark.lua", "frames/window_report.lua",
        "frames/segments/", "frames/window2/", "frames/window_headers.lua", "frames/window_breakdown",
        "frames/window_playerbreakdown", "classes/", "core/windows.lua", "core/control.lua",
        "core/plugins_statusbar.lua", "functions/attributes.lua", "functions/deathmenu.lua", "boot.lua",
        "core/parser", "Libs/DF/cooltip.lua")),
    (2, "options window", (
        "frames/window_options2", "frames/window_designer/", "frames/fw_mods.lua", "functions/skins.lua",
        "functions/profiles.lua", "functions/rowanimation.lua", "Libs/DF/slider.lua")),
]
OTHER = (3, "other windows, chat lines, slash help")
MAX_BATCH = 300
MAX_WORDS = 2500
BATCHES = []        # [(number, area)], filled by split() in place
# developer lines (debug prints, function names, error dumps): no player reads them
DEV = re.compile(r"debug|\w\(\)|^D! |\w\|\w|0x[0-9a-fA-F]{3,}|->|\[Ro[SC]-|\bnil\b|\bAPI\b", re.I)
DEV_MSG = re.compile(r"error|\bbug\b|deprecated|cache|orphan|\bactor\b|backtrace|ilvl|parser|collector|bRunOkay|"
                     r"NumSystem|Dumping|instance id|line index|Storage queue|comm prefix", re.I)
# (file, place) -> why its literals are left out
LIT_OUT = {
    ("classes/class_instance_detached.lua", "name="): "made-up names on test bars",
    ("core/parser_nocleu1.lua", "name="): "names of made-up actors",
    ("functions/spells.lua", "name="): "a spell name (game name, lesson 9)",
    ("frames/window_forge.lua", "text="): "an aura's text handed to its aura maker (never drawn in its windows)",
}
PLURAL = re.compile(r"\{([^{}|]*)\|([^{}|]*)\|([^{}|]*)\}")
NUMBER_BEFORE = re.compile(r"(?:%\d*(?:\.\d*)?[df]|%s)\s*$")     # a number slot right before a plural mark


def batch_of(file):
    """The base group of a file."""
    return next((n for n, _, pre in GROUPS if file.startswith(pre)), OTHER[0])


def area(n):
    return next((a for g, a, _ in GROUPS if g == n), OTHER[1])


def split(rows):
    """Rows (base group in r[2], group order) with numbered batches: each group cut into equal parts of at most
    MAX_BATCH keys and MAX_WORDS English words. Fills BATCHES in place."""
    out, n, groups = [], 0, {}
    BATCHES.clear()
    for r in rows:
        groups.setdefault(r[2], []).append(r)
    for g in sorted(groups):
        rs = groups[g]
        words = sum(len(r[1].split()) for r in rs)
        parts = max(-(-len(rs) // MAX_BATCH), -(-words // MAX_WORDS))
        size = -(-len(rs) // parts)
        for i in range(0, len(rs), size):
            n += 1
            BATCHES.append((n, area(g)))
            out += [[*r[:2], n, *r[3:]] for r in rs[i:i + size]]
    return out


def box_limit(key, en):
    """Letters a boxed text may take: its own LONG, else the English and 4 more (lesson 5: measure, shorten words)."""
    return LONG.get(key) or (len(en) + 4 if len(en) <= MAXLEN else len(en))


def note(key, file, ctx, en=""):
    where = NOTES.get(key) or file + (f" ({ctx})" if ctx else "")
    return where + (f"; box {box_limit(key, en)}" if key in BOX else "")


def box_of(key, ctx, file=""):
    """Mark a key whose place is a fixed box."""
    loc = ctx[4:] if (ctx or "").startswith("Loc:") else ""
    if (ctx in BOX_CALLS or loc in BOX_LOC or loc.startswith(BOX_LOC_HEADS) and not loc.endswith("_DESC")
            or file in BOX_FILES and ctx == "text=" or (file, ctx) in BOX_FILE_CTX):
        BOX.add(key)


def keep(key, en, ctx="", kind="lit", file=""):
    """(kept, reason left out). kind "loc": a Loc value read by a reachable file (ctx "Loc:KEY"); "lit": a literal."""
    if kind == "loc" and ctx[4:] in STAY_LOC:
        return False, "stays English: " + STAY_LOC[ctx[4:]]
    if key in STAY:
        return False, "stays English: " + STAY[key]
    if key in PICKED and en.strip() or ctx == "glued":
        NOTES.setdefault(key, PICKED.get(key, "a line its code glues around a literal (GLUED)"))
        box_of(key, ctx, file)
        return True, ""
    if kind == "lit" and ctx not in SHOWN_CALLS and ctx not in SHOWN_FIELDS:
        return False, f"not a shown place ({ctx or 'bare'})"
    if not en.strip():
        return False, "empty"
    plain = K.SPECIAL.sub("", en)
    if not K.LATIN_WORD.search(plain):
        return False, "no words"
    if kind == "lit":
        if en.startswith("|cff%") or re.fullmatch(r"[A-Za-z]{1,2}", plain.strip()):
            return False, "format piece"
        if re.fullmatch(r"[a-z_]+", en) and en not in WORDS:
            return False, "machine word"
        if (re.fullmatch(r"/\S+|\S*[:=]|\S+\.\S+|Interface\\.*|\w+_\w+", en)
                and not re.fullmatch(r"[A-Z][a-z]+:", en)):        # a label: one capitalised word and a colon
            return False, "command, path or key"
        if DEV.search(en) or ctx == "Msg" and DEV_MSG.search(en):
            return False, "developer output"
        if ctx == "Msg" and (en != en.strip() or en.rstrip().endswith(":")):
            return False, "a piece of a chat line glued to values (never drawn alone)"
        if (file, ctx) in LIT_OUT:
            return False, LIT_OUT[file, ctx]
    if "n" in sorts(key, en):
        return False, "game name in a slot"
    box_of(key, ctx, file)
    return True, ""


def stay_keys(places):
    """Hashes that stay English wherever they show: STAY, and the values of STAY_LOC keys."""
    return set(STAY) | {key for _f, _l, _en, key, _w, ctx, kind in places if kind == "loc" and ctx[4:] in STAY_LOC}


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
    limit = box_limit(key, en) if key in BOX else None
    if limit and len(plain.split("\n")[0]) > limit:
        problems.append(f"too long for its box: {len(plain.split(chr(10))[0])} > {limit}")
    return problems
