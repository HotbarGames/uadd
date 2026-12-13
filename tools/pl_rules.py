"""Which Plater texts UADD_Plater translates, what each template slot holds, the batches, and the check.
Used by tools/make_pl_text.py (through tools/key_text.py) and tools/pl_source.py. Plater has no licence file: all rights reserved.

Nothing here names its English: every row is keyed Code.<hash>, UADD.Hash of the English as drawn (escapes decoded);
a locale use is named by its phrase key (STAY_LOC), a literal by its hash (STAY).
Slot letters (key_text.py), one per %s slot: v a value (number, money, clock, date), f the player's own names, n a
game name (the line stays English unless a route gives it), t our text glued in, u a duration in English units.
Plurals are written in Ukrainian as {one|few|many} after a number slot: "%d {квест|квести|квестів}".
Same author and framework as Details (tools/dt_rules.py): the same shapes, its own tables.

The lesson 14 audit (local/new-addon/Plater-map-A.md 3, -map-B.md 10). UADD_Plater never writes Plater's language
table, PlaterLanguage or any Plater table, so a word Plater saves or compares in its own data stays English there
by itself. Out on screen too: the script library (names, descriptions, options: saved into the profile and matched
by name), names Plater saves when it makes a script, a mod, an option or a profile, hook names (compared), profile
names, slash words (compared), the plate texts (the module never touches a plate), the copy-settings prompt (its
slots are ids).
"""
import re

import key_text as K
from dt_rules import NUMBER_BEFORE, PLURAL
from test_banned_words import BANNED

# calls and table fields whose string literal is drawn (pl_source.py all lists every other place with its reason)
SHOWN_CALLS = {
    "SetText", "SetFormattedText", "AddLine", "AddMenu", "AddDoubleLine", "NewLabel", "CreateLabel", "NewButton",
    "CreateButton", "SetTitle", "CreateTitleBar", "CreateSimplePanel", "Msg", "SetTooltip", "ShowPromptPanel",
    "ShowTextPromptPanel", "ShowErrorMessage", "CreateGoToTabFrame", "interruptToggle", "interruptColor",
    "interruptRange", "format",
}
SHOWN_FIELDS = {"name=", "desc=", "text=", "label=", "tooltip=", "have_tooltip=", "title=", "get=", "msg=", "list=",
                "button1=", "button2=", "errortext=", "buttonText=", "importTooltipText="}

# phrase keys whose text stays English (lesson 14), by key; the hash of each value stays English everywhere
STAY_LOC = {}
# literals kept wherever they are (an out file, a library, a place the rules above do not see as shown): hash -> where
PICKED = {
    "Code.9a0c834c": "a slider's tooltip (libs/DF/slider.lua)", "Code.90d897b3": "a panel's close button (libs/DF/panel.lua)",
    "Code.a6b5d595": "the icon picker's button (libs/DF/panel.lua)",
    "Code.0b883af6": "the DF prompt's button (libs/DF/panel.lua, shared with Details)",
    "Code.7c8a3599": "the DF text prompt's button (shared with Details)", "Code.ab41f40b": "the DF text prompt's button",
    "Code.8a0b74a2": "a tab page's close hint (libs/DF/tabcontainer.lua, panel.lua)",
    "Code.4d9bb447": "the options window's status bar label before its link box (libs/DF/panel.lua author info)",
    "Code.1b7b12db": "a search box's hint (libs/DF/textentry.lua)",
    "Code.451be144": "a dropdown with nothing picked (libs/DF/dropdown.lua)", "Code.6a988a2e": "an empty dropdown",
    "Code.b26060a1": "the colour dropdown's first line (libs/DF/dropdown.lua)",
    "Code.4454d316": "the animation editor's add button tooltip (a function's return)", "Code.0c31dd0d": "the same",
}
# literal -> (the whole line its code glues around it: "{}" the literal, %s a slot; its slot letters)
GLUED = {
    "Code.03dd195e": ("{}|cFFFFFFFF%s|r", "f"),   # the options window's author line: the slot holds the authors' names
}
# (file, first line's code, the code of the line after the last, occurrence, letters): one text the code joins from
# the literals of those lines (`x = x .. "..."`, a `..` with no literal after it is a %s slot); a row of its own
JOINS = [
    ("Plater_SlashCMD.lua", "local usage = ", "Plater:Msg(usage)", 1, "f"),          # the slash help; the version
    ("Plater_ScriptingPanels.lua", "local helpText = ", "local wagoTabInfoLabel", 1, ""),  # the Wago tab's help
    ("Plater_ScriptingPanels.lua", "local frontpageText_Welcome", "scripting_help_label.text =", 1, ""),  # hooks help
    ("Plater_ScriptingPanels.lua", "local frontpageText_Welcome", "scripting_help_label.text =", 2, ""),  # scripts help
]
# (file, the code of a list's first line): its literals up to the line with "}" are shown (dropdown labels, type
# names, the aura panel's texts)
LISTS = [
    ("Plater_OptionsPanel.lua", "local outline_modes_names = {"), ("Plater_OptionsPanel.lua", "local grow_direction_names = {"),
    ("Plater_OptionsPanel.lua", "local debuff_panel_texts = {"), ("options/Plater_O_BossMod.lua", "local glow_types = {"),
    ("Plater_ScriptingOptions.lua", "local listOfAvailableOptions = {"),
    ("Plater_ScriptingPanels.lua", "scriptingFrame.TriggerTypes = {"), ("Plater_ScriptingPanels.lua", "scriptingFrame.TriggerTypesDesc = {"),
    ("Plater_CastColorPanels.lua", "local layerNames = {"),
]
_SAVED = "a default name saved into the player's scripts, also drawn in its list as the player's text (lessons 13, 14)"
_PLATE = "a nameplate text (plates stay English, decision)"
_PIECE = "a piece the code glues to a name (never drawn alone)"
STAY = {             # key (Code.<hash>) -> why a literal stays English
    "Code.a0bc3044": _SAVED, "Code.6c136e0f": _SAVED, "Code.63999917": "the addon's own name",
    "Code.2888be0f": _PLATE, "Code.2e7106c9": _PLATE, "Code.e7ce702e": _PLATE, "Code.937d198d": _PLATE,
    "Code.29be62a5": _PLATE, "Code.0a221ff9": _PIECE, "Code.27bfbc05": _PIECE,
    "Code.005974c2": "collides with the DF switch's ON (a true hash clash); the prompt's button is handled in "
                     "UADD_Plater/Prompt.lua by exact text",
}
WORDS = set()       # one lower-case word literals that are shown
NOTES = {}          # key -> where it shows
BOX = {}            # key -> (letters a line, lines): a fixed box (filled by box_of from the place)
MAXLEN = 34
# a tab button: 101 px of text, two lines at most; about 13 Cyrillic letters a line at size 10 (map A 4)
TAB = (13, 2)
BOX_CALLS = {"CreateButton", "NewButton"}       # width from the call (pl_source), else the English and 4 more
PX_PER_LETTER = 6.6                              # Cyrillic at the DF button size (map A 4: 101 px, 14-15 letters)

# base groups (most seen first); a file in several groups is cut by anchors (pl_source.AREAS); each group is cut
# into review batches of MAX_BATCH
GROUPS = [
    (1, "A1 options: window, profiles, front page, general, threat, strata, widgets", (
        "Plater_ColorFrame.lua", "libs/DF/")),
    (2, "A2 options: buff settings, buff tracking, buff special, personal bar, target", ()),
    (3, "A3 options: four plate pages, cast bar, advanced", ("options/Plater_O_CastBar.lua", "options/Plater_O_Advanced.lua")),
    (4, "A4 options: automation, boss mods, colours, spell list, resources, ghost auras, plugins, spell feedback", (
        "options/", "Plater_CastColorPanels.lua", "Plater_NpcColorPanels.lua", "Plater_SpellList.lua",
        "Plater_Resources_Options.lua", "Plater_GhostAurasFrames.lua", "Plater_Plugins.lua", "Plater_AnimationEditor.lua")),
    (5, "A5 options: Designer", ("Plater_Designer", "libs/DF/editor.lua")),
    (7, "B2 scripting windows", ("Plater_ScriptingPanels.lua",)),
    (8, "B3 scripting options", ("Plater_ScriptingOptions.lua",)),
]
OTHER = (6, "B1 chat, slash, popups, minimap, import/export, comms")
MAX_BATCH = 300
MAX_WORDS = 3000
BATCHES = []        # [(number, area)], filled by split() in place
# developer lines (debug prints, function names, error dumps): no player reads them
DEV = re.compile(r"debug|\w\(\)|\w\|\w|0x[0-9a-fA-F]{3,}|->|\bnil\b|\bAPI\b|envTable|GetScriptObject", re.I)
DEV_MSG = re.compile(r"error|\bbug\b|deprecated|failed\sto\scompile|fail to load|invalid cvar|no registered|"
                     r"unknown hook|encode|deserialize|LimitTextSize|\bid\b", re.I)
# (file, place) -> why its literals are left out
LIT_OUT = {
    **{("Plater_ScriptingPanels.lua", c): "API docs (developer reference, the Add API list)" for c in (
        "Name=", "Signature=", "Desc=", "AddCall=")},
}


def batch_of(file, group=None):
    """The base group of a file (or the group its anchors gave)."""
    return group or next((n for n, _, pre in GROUPS if file.startswith(pre)), OTHER[0])


def area(n):
    return next((a for g, a, _ in GROUPS if g == n), OTHER[1])


def split(rows):
    """Rows (base group in r[2]) with numbered batches: each group cut into equal parts of at most MAX_BATCH keys
    and MAX_WORDS English words. Fills BATCHES in place."""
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
    """(letters a line, lines) a boxed text may take."""
    return BOX.get(key) or (len(en) + 4 if len(en) <= MAXLEN else len(en), 1)


def note(key, file, ctx, en=""):
    where = NOTES.get(key) or file + (f" ({ctx})" if ctx else "")
    if key not in BOX:
        return where
    n, lines = box_limit(key, en)
    return where + (f"; box {n}" if lines == 1 else f"; box {n} a line, {lines} lines")


def box_of(key, en, ctx, width=None, tab=False):
    """Mark a key whose place is a fixed box: a tab (TAB), a button of a known width, else its English and 4 more."""
    if tab:
        BOX[key] = TAB
    elif ctx in BOX_CALLS and key not in BOX:
        n = len(en) + 4
        if width:
            n = max(min(n, int(width / PX_PER_LETTER)), len(en))
        BOX[key] = (n, 1)


def fits(ua, n, lines):
    """Does `ua` wrap (at spaces, as a word-wrapped label does) into `lines` lines of at most `n` letters?"""
    used, cur = 1, 0
    for w in K.SPECIAL.sub("", ua).replace("\n", " ").split():
        if len(w) > n:
            return False
        cur = len(w) if not cur else cur + 1 + len(w)
        if cur > n:
            used, cur = used + 1, len(w)
    return used <= lines


def keep(key, en, ctx="", kind="lit", file=""):
    """(kept, reason left out). kind "loc": a phrase value a loaded file reads (ctx "Loc:KEY"); "lit": a literal."""
    if kind == "loc" and ctx[4:] in STAY_LOC:
        return False, "stays English: " + STAY_LOC[ctx[4:]]
    if key in STAY:
        return False, "stays English: " + STAY[key]
    if (key in PICKED or ctx == "list=" and not re.fullmatch(r"[a-z_]+|[A-Z_, ]+", en)) and en.strip() \
            or ctx in ("glued", "joined"):
        NOTES.setdefault(key, PICKED.get(key, f"a line its code {ctx or 'glues'} from literals"))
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
        if (re.fullmatch(r"/\S+|\S*[:=]|\S+\.\S+|Interface\\.*|\w+_\w+|%\S*", en)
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
    return True, ""


def stay_keys(places):
    """Hashes that stay English wherever they show: STAY, and the values of STAY_LOC keys."""
    return set(STAY) | {p[3] for p in places if p[6] == "loc" and p[5][4:] in STAY_LOC}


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
    if key in BOX:
        n, lines = box_limit(key, en)
        first = plain.split("\n")[0]
        if not (fits(first, n, lines) if lines > 1 else len(first) <= n):
            problems.append(f"too long for its box: {len(first)} letters, the box takes {n}"
                            + (f" a line in {lines} lines" if lines > 1 else ""))
    return problems


# templates: key -> one letter per %s slot (filled by hand from each call site; test_pl_text fails on a new one)
SORTS = {
    "Code.743bf20a": "v",     # OptionsPanel, the range check menu name: the spec's icon path
    "Code.280425ab": "ff",    # CastColorPanels, the audio column tooltip: two sound names (LibSharedMedia, as they are)
    "Code.b26bfacd": "f",     # OptionsPanel / ScriptingPanels import prompt: the profile name the player typed
}
