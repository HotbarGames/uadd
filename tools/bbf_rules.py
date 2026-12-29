"""Which BetterBlizzFrames texts UADD_BetterBlizzFrames translates, what each template slot holds, the batches, and the check.
Used by tools/make_bbf_text.py (through tools/key_text.py) and tools/bbf_source.py. BetterBlizzFrames is all rights reserved (its TOC says so).

Nothing here names its English: every row is keyed Code.<hash>, UADD.Hash of the English as Lua holds it (escapes
decoded). A locale value is named by its L key, a literal by its hash.
Slot letters (key_text.py), one per slot, numbers too: v a value (number, money, clock, date), f a name kept as it is
(a profile, a streamer, what the player typed), n a game name (U.UALL's routes give it, else the line stays English),
t our text glued in, u a duration in English units (Ukrainian only when the module turns the units too).
Plurals are written in Ukrainian as {one|few|many} after a number slot: "%d {квест|квести|квестів}".

Lesson 14: UADD never writes BBF.L nor a saved value, so words the addon saves or compares are safe by themselves.
"""
import re

import key_text as K
from test_banned_words import BANNED

_CAST = "a cast bar's or loss of control's test word (HUD game words stay English, decision 5)"
_ERROR = "its slot holds a Lua error in English: the line would be half ours"
_EDITION = "a game edition's name over the streamers' profiles (names stay)"
STAY_KEYS = {        # L key -> why its text stays English; a text another key also draws is still a row
    "Label_Frostbolt": _CAST, "Label_Seduction": _CAST, "Label_Stunned": _CAST,
    "Print_Masque_Skin_Failed": _ERROR, "Print_Error_In_Custom_Code": _ERROR,
    "Profile_Forever": _EDITION, "Profile_Retail": _EDITION,
}
# L key -> (one letter per slot, what the slots hold)
SORTS_KEY = {
    "Print_Error_Importing": ("t", "the import box's title"),
    "Print_Imported_Successfully": ("t", "the import box's title"),
    "Tooltip_Delete_Data_Title": ("t", "the import box's title"),
    "Tooltip_Delete_Data_Desc": ("t", "the import box's title"),
    "Tooltip_Setting_Located_In_Section": ("t", "a page's name"),
    "Tooltip_Setting_Located_In_Popup": ("tt", "a page's name, the setting that opens the window"),
    "Tooltip_Show_Spec_Name_Desc": ("t", "on or off"),
    "FontTexture_Level_Text_Note": ("t", "another setting's label"),
    "Welcome_Description": ("t", "icon and the green name of the starter profile"),
    "Tooltip_Default_Aura_Positions_Locked": ("t", "another setting's label"),
    "Tooltip_Dispel_Cross": ("t", "another setting's label"),
    "Popup_Classic_Frames_Turn": ("t", "coloured on or off"),
    "Tooltip_Class_Colors_Restricted_Note": ("t", "another setting's label"),
    "Class_Color_Title": ("t", "a class name of ours"),
    "Power_Color_Title": ("t", "a power's name of ours"),
    "Popup_Classic_Original_Textures": ("t", "another setting's label"), "Popup_System_Messages_Spam": ("t", "another setting's label"),
    "Popup_Absorb_Indicator_Fixed": ("t", "another setting's label"), "Tooltip_Use_Slug_Fonts_Desc": ("t", "another setting's label"),
    "Search_Sub_Setting_Popup": ("t", "another setting's label"), "Search_Sub_Setting_Popup_Feature": ("t", "another setting's label"),
    "Profile_Confirmation_Text": ("tt", "icon and coloured profile line, a grey note or nothing"),
    "Profile_Confirmation_Text_Intro": ("tt", "icon and coloured profile line, a grey note or nothing"),
    "Tooltip_Icon_Tweaks_Move": ("tt", "two labels of the window"),
    "Tooltip_Smaller_Level_Circle_Classic_Note": ("tt", "two settings' labels"),
    "Profile_Label": ("f", "a profile's or streamer's name"),
    "Profile_Streamer_Desc": ("f", "a streamer's name"),
    "Print_Invalid_Spell_ID": ("f", "what the player typed"),
    "Print_No_Spell_Found_Name": ("f", "what the player typed"),
    "Quest_XP_Amount": ("vv", "a number, a percent"),
    "Quest_XP_Percent": ("v", "a coloured percent"),
    "Search_Results_Capped": ("vv", "two numbers"),
    "Print_No_Spell_Found": ("v", "a spell ID"),
    "Print_Removed_ID_Not_Found": ("v", "a spell ID"),
    "Tooltip_Show_Elite_Texture_Desc": ("v", "a picture"),
    "Spell_ID_And_Others": ("vv", "a spell ID, how many more"),
    "Spell_ID_And_One_Other": ("v", "a spell ID"),
    "Level_Time": ("u", "a duration from the game"),
    "Queue_Popped_After": ("u", "a duration from the game"),
    "Dungeon_Queue_Popped_After": ("u", "a duration from the game"),
    "Ignore_Class": ("n", "a class name from the game"),
    "Tooltip_Move_Resource_Desc": ("n", "a class token in capitals"),
    "Tooltip_Free_Move_Resource_Desc": ("n", "a class token in capitals"),
    "Print_Combo_Points_Reset": ("n", "a class token in capitals"),
    "Print_Added_To_List": ("n", "icon, spell name, ID"),
    "Print_Removed_From_List": ("n", "icon, spell name, ID"),
    "Print_Removed_Dispellable_Aura": ("nv", "a spell name, its ID"),
}
SORTS = {}           # Code.<hash> -> letters: filled from SORTS_KEY and GLUED by bbf_source.source

# drawn literals that are not in the locale table: hash -> (file, where it shows). A hash its file lost stops nothing;
# tools/test_bbf_text.py names it
_OUTLINE = "font outline dropdown option (drawn as its own setting word)"
_IMPORT = "chat: the reason after the import error line"
PICKED = {
    "Code.7c892f75": ("forever/gui.lua", _OUTLINE + ", the no outline one"),
    "Code.9159d265": ("forever/gui.lua", _OUTLINE), "Code.5308eb38": ("forever/gui.lua", _OUTLINE),
    "Code.82d4b421": ("forever/gui.lua", "red mark after the one-colour power setting"),
    "Code.770d370e": ("shared/ImportExport.lua", _IMPORT), "Code.12df8502": ("shared/ImportExport.lua", _IMPORT),
    "Code.e87b8517": ("shared/ImportExport.lua", _IMPORT),
    "Code.79da942e": ("shared/functions.lua", "popup text: another addon's setting was turned off"),
    "Code.ce86d13c": ("shared/functions.lua", "that popup's button"),
    "Code.079fc2bb": ("forever/modules/interruptIcon.lua", "big text in the middle of the screen after your interrupt"),
    "Code.cd5831a4": ("forever/modules/interruptIcon.lua", "the same, the joking variant"),
    "Code.cf4a66ea": ("forever/BetterBlizzFrames.lua", "slider label in the game's Edit Mode window"),
}
# a literal glued around a name -> (file, "{}" the literal, letters, where): the row is the whole line as a template
GLUED = {
    "Code.fb981a3b": ("forever/modules/interruptIcon.lua", "{}%s", "n", "big text after your interrupt; slot: the spell's name"),
    "Code.842b2f1f": ("forever/modules/interruptIcon.lua", "{}%s]", "n", "the same, the joking variant; slot: the spell's name"),
}
# drawn-place literals looked at and left English: hash -> why
_NAME, _SAMPLE, _PART = "an addon's, site's or sound's name", "a line of code to copy", "no text: a key, an axis or a frame name"
STAY_LIT = {
    "Code.22e44c24": _NAME, "Code.031b04c7": _NAME, "Code.a840762c": _NAME, "Code.1e38d76c": _NAME, "Code.fcaa58be": _NAME,
    "Code.c99b432c": _NAME, "Code.96285710": _NAME, "Code.8d55e870": _SAMPLE, "Code.08a347c4": _SAMPLE,
    "Code.c796372c": _PART, "Code.7c8eb3ef": _PART, "Code.7c8f4050": _PART, "Code.abe01122": _PART, "Code.35b4f3cd": _PART,
    "Code.da79ea3d": _PART, "Code.7c86400c": "a value's mark before a number",
    "Code.a9e4c062": _NAME, "Code.f489d482": _NAME,
    "Code.8b0028d4": "loss of control's timer (HUD game words stay English, decision 3)",
    "Code.83ce823d": "internal: a profile the addon itself names is missing",
    "Code.b7a2716d": "dead code (its function returns at once)", "Code.5d8db212": "dead code (its function returns at once)",
}
# L key -> how its code glues it (the reader has to know the form)
GLUES = {
    "Print_Added_To_Blacklist_With_Icon": "drawn right after icon, spell name and (ID)",
    "Print_Added_To_Whitelist_With_Icon": "drawn right after icon, spell name and (ID)",
    "Print_Added_To_Blacklist_With_Tag": "drawn right after icon, spell name and (ID)",
    "Chat_QueueTimer_Prefix": "the chat line follows it with no other space",
    "Error_Decompressing": "a value follows; stands after the import error line",
    "Filtered_Buffs_Direction_Set": "a space and a direction word of the code follow",
    "Profile_Description": "with 20 or more streamers its first space is drawn as a line break",
}

# what the addon changed (lesson 43, decision 5): (file, the code its block starts with); the block ends at the first
# line that is "end" at the same indent
NEWS = [
    ("shared/functions.lua", "local function UpdatePopupText()"),
    ("shared/functions.lua", 'BBF.popupBuilders["BBF_UPDATE_220"] = function()'),
    ("shared/functions.lua", "function BBF.Update226Text()"), ("shared/functions.lua", "function BBF.Update226Body(lines)"),
    ("shared/races.lua", 'BBF.popupBuilders["BBF_RACIAL_INDICATOR_RACES"] = function()'),
    ("forever/BetterBlizzFrames.lua", 'BBF.popupBuilders["BBF_FOREVER_COMBO_REWORK"] = function()'),
    ("forever/BetterBlizzFrames.lua", "local function NewsUpdateMessage()"),
]

# call -> {argument: what the text is}
ROLES = {
    "CreateCheckbox": {1: "checkbox"},
    "CreateSlider": {1: "slider, drawn as `label: value`"},
    "Slider": {0: "slider, drawn as `label: value`", 5: "tooltip body"},
    "CreatePopupSlider": {1: "menu slider, drawn as `label: value`"},
    "Checkboxes": {0: "checkbox or its tooltip"},
    "Add": {1: "checkbox", 2: "tooltip", 3: "tooltip small text"},
    "AddGlow": {1: "checkbox", 2: "tooltip", 4: "tooltip small text", 5: "tooltip small text"},
    "AddCategoryFilter": {1: "checkbox", 2: "tooltip"},
    "FriendlyFoeBox": {3: "tooltip title", 4: "tooltip body"},
    "CreateHeader": {0: "section heading"},
    "CreateLine": {0: "label before a dropdown"},
    "CreateTargetTextColumn": {1: "column heading"},
    "OverrideText": {0: "dropdown with nothing picked"},
    "GameTooltip_SetTitle": {1: "tooltip title"},
    "GameTooltip_AddHighlightLine": {1: "tooltip line"},
    "ShowProfileConfirmation": {0: "a profile's name in the confirm window"},
    "CreateClassButton": {2: "profile button"},
    "CreateMenuSlider": {1: "menu slider, drawn as `label: value`", 7: "tooltip title", 8: "tooltip body"},
    "CreateTooltip": {1: "tooltip"},
    "CreateTooltipTwo": {1: "tooltip title", 2: "tooltip body", 3: "tooltip small text", 6: "tooltip: page name"},
    "CreateFontDropdown": {2: "dropdown with nothing picked", 9: "dropdown's default row"},
    "CreateTextureDropdown": {2: "dropdown label"},
    "CreateSimpleDropdown": {2: "dropdown label", 4: "dropdown option"},
    "CreateAnchorDropdown": {2: "dropdown with nothing picked"},
    "CreateColorBox": {2: "colour box label"},
    "CreateMultiSelectDropdown": {0: "dropdown label"},
    "CreateBlockedOverlay": {1: "tooltip title", 2: "tooltip body"},
    "CreateSettingsPopup": {1: "window title"},
    "CreateSectionHeader": {0: "section heading"},
    "Header": {0: "section heading"},
    "AddSection": {1: "section checkbox", 2: "tooltip"},
    "CreateImportExportUI": {1: "import box title"},
    "Choice": {1: "dropdown label", 4: "dropdown option"},
    "AddFrameColumn": {1: "column heading"},
    "AddColorButton": {2: "tooltip title"},
    "SetTitle": {0: "window title"},
    "AddLine": {0: "tooltip line"},
    "AddDoubleLine": {0: "tooltip line, left", 1: "tooltip line, right"},
    "Print": {0: "chat line after the addon's prefix"},
    "AddMessage": {1: "chat line", 0: "chat line"},
    "CreateButton": {0: "menu row"},
    "CreateRadio": {0: "menu row"},
    "CreateTitle": {0: "menu title"},
    "MenuTitle": {1: "menu title"},
    "SetDefaultText": {0: "dropdown with nothing picked"},
}
FIELDS = {"label": "label", "tooltip": "tooltip", "tooltipTitle": "tooltip title", "title": "title", "desc": "tooltip body",
          "text": "popup text or button", "move": "label", "crossTooltip": "tooltip",
          "searchExtraTerms": "search words (not drawn)", "searchName": "page name in the search",
          "category": "page name in the search", "name": "name"}

# (group, area, page name in notes, functions of gui.lua). The first group that reads a text is its home
PAGES = [
    (1, "General page", ("guiGeneralTab",)),
    (2, "Castbars page", ("guiCastbars",)),
    (3, "Advanced page", ("guiPositionAndScale", "guiForever", "CreateFeatureToggle")),
    (4, "Font and texture page", ("guiFrameLook",)),
    (5, "Auras page", ("guiFrameAuras", "CreateList", "CreateCDManagerList", "deleteEntry", "addOrUpdateEntry")),
    (6, "Misc page", ("guiMisc",)),
    (7, "Import, custom code and support pages", ("guiImportAndExport", "guiCustomCode", "guiSupport", "CreateImportExportUI")),
    (8, "Side windows", ("CreateNameLayoutCheckboxes", "OpenMoveNamesWindow", "CreateAuraTextWindow", "OpenActionBarCDTextWindow",
                         "OpenActionBarRangeWindow", "OpenInterruptRangeWindow", "OpenIconTweaksWindow", "OpenArenaNamesWindow",
                         "OpenOverShieldsWindow", "OpenPlayerDispelGlowWindow", "OpenQueueTimerWindow", "OpenFormatNumbersWindow",
                         "OpenBigDebuffsWindow", "CreateLossOfControlWindow", "SetupLossOfControlToggle", "CreateIconChangeWindow")),
]
GUI = "forever/gui.lua"
REST = (9, "Profiles, intro, search, popups, shared helpers")
OUTSIDE = (10, "Chat, popups and screen texts outside the settings")

# fixed boxes, letters. Widths from local/new-addon/BetterBlizzFrames-map-A.md 8; Cyrillic letters measured on real
# Ukrainian text: 4.85 px in the addon's arialn at 12, 6.2 px in ours at 12; a little over, for wide words
PX_ARIAL, PX_OURS, BUTTON_PAD = 5.2, 6.2, 4
CHECKBOX = {"General page": 31, "Castbars page": 27, "Advanced page": 27}     # (180 - 23) px; 140 px
SLIDER = {"General page": 27, "Castbars page": 23, "Advanced page": 23}       # room for ": 1.25"
GRID = re.compile(r"(?:Class|Power)_(?!Color)[A-Za-z]+")                       # the colour grids: 105 px a column
GRID_LETTERS = 16
ALIGN = {"Left", "Center", "Right"}                                           # the 72 px align dropdowns
ALIGN_LETTERS = 9
BOX = {}             # key -> letters: filled by bbf_source.source

MAX_BATCH, MAX_WORDS = 150, 1700
BATCHES = []         # [(number, area)], filled by split() in place
PLURAL = re.compile(r"\{([^{}|]*)\|([^{}|]*)\|([^{}|]*)\}")
NUMBER_BEFORE = re.compile(r"(?:%\d*(?:\.\d*)?[df]|%s)\s*$")     # a number slot right before a plural mark


def group_of(file, func=None):
    if file != GUI:
        return OUTSIDE[0]
    return next((n for n, _, fs in PAGES if func in fs), REST[0])


def area(n):
    return next((a for g, a, *_ in (*PAGES, REST, OUTSIDE) if g == n), "other")


def split(rows):
    """Rows (group in r[2]) with numbered batches: a big group is cut into equal parts of at most MAX_BATCH rows and
    about MAX_WORDS English words; small neighbours share a batch. Fills BATCHES in place."""
    groups, packs = {}, []
    for r in rows:
        groups.setdefault(r[2], []).append(r)
    words = lambda rs: sum(len(r[1].split()) for r in rs)  # noqa: E731
    for g in sorted(groups):
        rs = groups[g]
        parts = max(-(-len(rs) // MAX_BATCH), -(-words(rs) // MAX_WORDS))
        size = -(-len(rs) // parts)
        cut = [rs[i:i + size] for i in range(0, len(rs), size)]
        for i, part in enumerate(cut, 1):
            name = area(g) + (f", part {i} of {len(cut)}" if len(cut) > 1 else "")
            last = packs[-1] if packs else None
            if last and len(cut) == 1 and last[2] and len(last[1]) + len(part) <= MAX_BATCH \
                    and words(last[1]) + words(part) <= MAX_WORDS:
                last[0] += " + " + name
                last[1] += part
            else:
                packs.append([name, list(part), len(cut) == 1])
    BATCHES[:] = [(n, p[0]) for n, p in enumerate(packs, 1)]
    return [[*r[:2], n, *r[3:]] for n, p in enumerate(packs, 1) for r in p[1]]


def box(key, en, letters):
    """Mark `key` as standing in a box of `letters`: the narrowest place wins; the English itself always fits."""
    BOX[key] = max(min(letters, BOX.get(key, letters)), len(K.SPECIAL.sub("", en)))


def keep(en):
    """(kept, reason left out) of a locale value. One-word and one-letter values are drawn too, so they stay in."""
    if not en.strip():
        return False, "empty"
    if not re.search(r"[A-Za-z]", K.SPECIAL.sub("", en)):
        return False, "no words"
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
    if key in STAY_LIT:
        problems.append("not a text of ours (STAY_LIT)")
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
        n = len(K.SPECIAL.sub("", plain))
        if n > BOX[key]:
            problems.append(f"too long for its box: {n} letters, the box takes {BOX[key]}")
    return problems
