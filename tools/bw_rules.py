"""Which BigWigs texts UADD_BigWigs translates, what each template slot holds, the batches, and the check.
Used by tools/make_bw_text.py (through tools/key_text.py) and tools/bw_source.py. BigWigs is all rights reserved
(its TOC says so).

Nothing here names its English: a locale text is named by its path (L.key: locale "BigWigs", CL.key: "BigWigs:
Common", L.table.entry), a literal by its hash Code.<hash>.
Slot letters (key_text.py), one per slot of the drawn form: v a value (number, time, count), f a free name (a
player, a profile, an addon: kept as it is), n a game name (spell, boss/NPC, zone: U.Spell/U.Npc/U.Zone; no route:
the whole line stays English), t another text of ours glued in, u a duration in English units (line stays English).
Plurals are written in Ukrainian as {one|few|many} after a number slot: "%d {квест|квести|квестів}".

Stay English (hand-off decisions): texts BigWigs sends (SAY/YELL, whispers, addon sync), news, update and version
lines (lesson 43), words it compares or saves (bar labels it finds bars by are drawn: runtime keeps them answering
English), developer lines, sound and font names. UADD_BigWigs never writes BigWigs's locale tables.
"""
import re

import key_text as K
import lua_literals as LL
from test_banned_words import BANNED
from bw_sorts import SORTS_BY_PATH, SORTS  # noqa: F401

# ── Where texts show ────────────────────────────────────────────────────────────────────────────

SKIP_CALLS = LL.SKIP_CALLS | {"SendChatMessage", "SendAddonMessage", "BNSendWhisper", "RegisterMessage",
                              "SendMessage", "GetLocale", "NewLocale", "RegisterChatCommand", "GetPlugin",
                              "NewPlugin", "NewBoss", "Register", "Fetch", "IsAddOnLoaded", "LoadAddOn"}
# calls and fields whose string literal is drawn (bw_source.py all lists every other place with its reason)
SHOWN_CALLS = {"SetText", "AddLine", "AddDoubleLine", "SetFormattedText", "Print", "sysprint", "print", "Popup",
               "SetTitle", "SetLabel", "SetTextToFit", "SetStatusText", "SetTabs", "Message"}
SHOWN_FIELDS = {"text=", "title=", "name=", "desc=", "tooltip=", "header=", "label=", "confirmText="}

# locale paths (regex, whole path) that stay English, and why (bw_source.py all shows each place)
STAY_PATHS = {
    r"L\.(sourceCheckout|alphaRelease|officialRelease|guildRelease|littlewigs\w*Release|littlewigsSourceCheckout"
    r"|oldVersionsInGroup|outOfDate\w*|removeAddOn|warnSeveralReleases|warnOldBase|warnTwoReleases"
    r"|getNewRelease|tempRenameFeat|newFeatures)": "version and update line (lesson 43)",
    r"L\.aurasHelpTip": "a one-time new-feature notice, news (lesson 43)",
    r"L\.(theOtherTankDesc|auraSoundTankDesc)": "its slot holds a player's name or its own English none word: a half "
                                                "line either way one sort is read (lesson 7)",
    r"L\.(upToDate|dbmUsers|noBossMod|offline)": "version check list (lesson 43)",
    r"L\.addOnLoadFailedWithReason": "developer line",
    r"L\.spell_under_you": "a sound name it registers and compares (lesson 14)",
    r"L\.subzone_\w+": "compared with the game's subzone text (lesson 14)",
    r"CL\.(garrick|meredy|shuja|crenna|austin|breka|henry)(_short)?": "NPC name: a game name, never ours (lesson 9)",
    r"L\.(FlagTaken|Beware|Destruction|RunAway)": "a sound name it registers in the shared media list and saves by "
                                                 "name (lesson 14)",
    r"L\.forever": "the server's name, the boss tabs' list header (a game name; UALL Forever's word is an adverb: "
                   "Gui.lua NO_WORD, lesson 106)",
}
STAY = {            # Code.<hash> -> why a literal stays English
    "Code.737e9d6d": "a brand name (the chat service)",
    "Code.0eeb575b": "its one slot is a game spell's name (lesson 9)",
    "Code.80570bac": "its one slot is a game spell's name (lesson 9)",
}
LIT_OUT = {}        # (file, call or field) -> why its literals are left out
# developer lines (bug reports, invalid calls, internal errors): no player reads them as UI
DEV = re.compile(r"An invalid |Extra info|is being called|report this|debug", re.I)
# locale keys read through a name built at run time (regex, whole path) -> the file that reads them
DYNAMIC = {
    r"L\.(TOPLEFT|TOPRIGHT|BOTTOMLEFT|BOTTOMRIGHT|TOP|BOTTOM|LEFT|RIGHT|CENTER)": "BigWigs/API.lua",
    r"L\.(Long|Info|Alert|Alarm|Warning|underyou)": "BigWigs_Plugins/Sound.lua",
    r"L\.(green|red|orange|yellow|cyan|blue|purple)": "BigWigs_Plugins/Messages.lua",
    r"L\.(TANK_HEALER|TANK|HEALER|DISPEL|EMPHASIZE|ME_ONLY|ME_ONLY_EMPHASIZE|COUNTDOWN|CASTBAR_COUNTDOWN|FLASH"
    r"|ICON|SAY|SAY_COUNTDOWN|PROXIMITY|INFOBOX|ALTPOWER|NAMEPLATE|PRIVATE)(_desc)?": "BigWigs_Options/Options.lua",
    r"L\.(story|timewalk|LFR|LFR_timerun|world|normal|normal_timerun|heroic|heroic_timerun|mythic|mythic_timerun"
    r"|mythic_flex|N10|N20|N25|H10|H25|SOD|level1|level2|level3|hardcore|solotier8|solotier11)":
        "BigWigs_Options/Options.lua",
    r"CL\.(underyou|aboveyou)": "BigWigs_Core/BossPrototype.lua",
}

# ── Groups and batches ──────────────────────────────────────────────────────────────────────────

AREAS = {1: "A1 messages and bars: common words (CL)", 2: "A2 loader, API, prints, popups, tooltip",
         3: "A3 plugins in play: pull, break, statistics, bars, messages", 4: "A4 tools: combat timer, auto invite",
         5: "B1 plugin options", 6: "B2 options window", 7: "B3 sharing windows", 8: "B4 boss option words (core)"}
PATH_GROUPS = ((r"CL\..*", 1),)
FILE_GROUPS = (
    (4, ("BigWigs/Tools/",)),
    (2, ("BigWigs/",)),
    (8, ("BigWigs_Core/", "BigWigs_Forever/", "LittleWigs_Forever/")),
    (3, ("BigWigs_Plugins/",)),
    (7, ("BigWigs_Options/Sharing.lua", "BigWigs_Options/InstanceSharing.lua")),
    (6, ("BigWigs_Options/",)),
)
OTHER = 2
MAX_BATCH = 150
BATCHES = []        # [(number, area)], filled by split() in place

# ── Slots ───────────────────────────────────────────────────────────────────────────────────────

PATHS = {}          # Code.<hash> -> its locale path (filled by bw_source.source)
NOTES = {}          # key -> where it shows
BOX = set()         # keys in a fixed box
LONG = {}           # key -> its own letter limit
MAXLEN = 34
PLURAL = re.compile(r"\{([^{}|]*)\|([^{}|]*)\|([^{}|]*)\}")
NUMBER_BEFORE = re.compile(r"(?:%\d*(?:\.\d*)?[df]|%s)\s*$")     # a number slot right before a plural mark


def shown(path, en):
    """The text as BigWigs draws it. Its templates are formatted once (no two-level ones), so the value itself."""
    return en


def stay_why(path):
    return next((why for rx, why in STAY_PATHS.items() if why and re.fullmatch(rx, path)), "")


def group_of(file, path=""):
    for rx, g in PATH_GROUPS:
        if path and re.fullmatch(rx, path):
            return g
    return next((g for g, pre in FILE_GROUPS if file.startswith(pre)), OTHER)


def split(rows):
    """Rows (group in r[2], group order) with numbered batches: each group cut into equal parts of at most
    MAX_BATCH keys. Fills BATCHES in place."""
    out, n, groups = [], 0, {}
    BATCHES.clear()
    for r in rows:
        groups.setdefault(r[2], []).append(r)
    for g in sorted(groups):
        rs = groups[g]
        size = -(-len(rs) // -(-len(rs) // MAX_BATCH))
        for i in range(0, len(rs), size):
            n += 1
            BATCHES.append((n, AREAS.get(g, AREAS[OTHER])))
            out += [[*r[:2], n, *r[3:]] for r in rs[i:i + size]]
    return out


def note(key, file, ctx, path=""):
    where = NOTES.get(key) or (path + " " if path else "") + file + (f" ({ctx})" if ctx and not path else "")
    return where + (f"; box {LONG.get(key, MAXLEN)}" if key in BOX else "")


def keep(key, en, ctx="", kind="lit", file=""):
    """(kept, reason left out). kind "loc": a locale value (ctx its path); "lit": a literal (ctx its call)."""
    if kind == "loc" and stay_why(ctx):
        return False, "stays English: " + stay_why(ctx)
    if key in STAY:
        return False, "stays English: " + STAY[key]
    if kind == "lit" and ctx not in SHOWN_CALLS and ctx not in SHOWN_FIELDS:
        return False, f"not a shown place ({ctx or 'bare'})"
    if not en.strip():
        return False, "empty"
    if not K.LATIN_WORD.search(K.SPECIAL.sub("", en)):
        return False, "no words"
    if kind == "lit":
        if en.startswith("|cff%") or re.fullmatch(r"[A-Za-z]{1,2}", K.SPECIAL.sub("", en).strip()):
            return False, "format piece"
        if re.fullmatch(r"[a-z_]+", en):
            return False, "machine word"
        if re.fullmatch(r"/\S+|\S*[:=]|\S+\.\S+|Interface\\.*|\w+_\w+", en) and not re.fullmatch(r"[A-Z][a-z]+:", en):
            return False, "command, path or key"
        if (file, ctx) in LIT_OUT:
            return False, LIT_OUT[file, ctx]
    if DEV.search(en):
        return False, "developer output"
    return True, ""


def sorts(key, en):
    """[letter or None] per slot: %d/%f and a |cff%s slot are v; a %s takes its path's or hash's letter."""
    path = PATHS.get(key, "")
    over = next((v for rx, v in SORTS_BY_PATH.items() if path and re.fullmatch(rx, path)), None)
    return K.sorts_from({key: over if over is not None else SORTS.get(key, "")}, key, en)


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
    if en.count("|c") != ua.count("|c") or en.count("|r") != ua.count("|r"):
        problems.append("colour codes (|c...|r) differ in number")
    if re.match(r"\|c[0-9a-fA-F]{8}", en) and not ua.startswith(en[:10]):
        problems.append("the colour code at the start moved")
    if en.count("\n") != ua.count("\n"):
        problems.append("line breaks differ in number")
    if "|4" in ua:
        problems.append("no |4 plural: the client reads it by the English rule (write a form with no plural)")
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
