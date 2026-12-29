"""Which Scrap2 texts UADD_Scrap translates, what each template slot holds, and the review batches.
Used by tools/make_scrap_text.py (through tools/key_text.py).

Scrap's TOCs say All Rights Reserved (CLAUDE.md "Other addons' texts"): nothing here names its English. Its
locale keys are plain names, so every row is keyed by one:
  M.<key>      a key of its main table (AceLocale "Scrap2", main/localization/en.lua)
  W.<key>      a key of its window's table (AceLocale "Scrap2_Window", window/localization/en.lua)
  C.<key>      a key of its settings' table (AceLocale "Scrap2_Config", config/localization/en.lua)
  FAQ.<n>      the n-th line of its questions list (C's key FAQs); FAQ.<n>_more: that line with the part its
               code adds only when the game has the addon menu next to the minimap
  Code.<hash>  a text of its libraries: UADD.Hash of the English (a number in it is %d)
Run `python3 tools/make_scrap_text.py review` to see the texts.

Letters, one per slot (key_text.py): v a value, f a free name kept as it is, n an item's game name (ours only
when UADD's item route has one, else the line stays English), t another text of ours (a tag's name: ours for the
addon's own tags, as typed for the player's).
"""
import re

import key_text as K

# Never shown in Ukrainian, with the reason (lesson 9).
STAY = {
    "M.Destroyed": "a chat line with an item link in it (a game name): the line stays English",
}
COVERAGE_STAY = {"L.Destroyed": "the same key, as tools/coverage_list.py names it (it reads this file)"}

# A letter per %s, by key.
SORTS = {
    "M.Banked": "vt", "M.ConfirmDestroy": "v", "M.Destroyed": "n", "M.GuildRepaired": "v", "M.MissingAddon": "f",
    "M.Repaired": "v", "M.SoldJunk": "tv", "M.TagBinding": "t", "M.TagItem": "nt",
    "W.CleanupPromptsTip": "t", "W.ConfirmDelete": "f", "W.DeleteTag": "t", "W.SafeSellTip": "t",
    "C.About": "f", "C.AutoDepositTip": "t", "C.AutoSellTip": "t", "C.DropItemText": "tt",
}

NOTES = {
    "M.SellJunk": "a tooltip title on the merchant button; the questions list and the tutorial name it: same words",
    "M.TagBinding": "a key binding name: the tag's icon and name follow",
    "M.TagItem": "a tooltip (what a click will do) and a chat line (what was done)",
    "M.Banked": "a count with a plural {one|few|many} after it",
    "W.NewTag": "a button 142 wide",
    "W.ItemFilters": "a dropdown button; the questions list and the tutorial name it: same words",
    "W.SafeSell": "a checkbox; the questions list names it: same words",
    "W.LowLevel": "a menu row; the questions list names it",
    "W.AutoSell": "a checkbox in a menu and in the tutorial (216 wide column)",
    "C.Window": "a card's title; the questions list names it: same words",
    "C.AutoBank": "a checkbox in the tutorial (216 wide column)",
}
MISSING_NOTE = "its code asks for this key and en.lua has none: the key's own name is shown"
CODE_NOTE = "a text of its libraries, not in its locale tables"

BATCHES = [
    (1, "chat lines, key bindings, tooltips; the window and its menus", lambda k: k[:2] in ("M.", "W.")),
    (2, "the settings page, the questions list, the tutorial, its libraries' texts", lambda k: True),
]
CN = re.compile(r"\|cn[A-Za-z0-9_]+:")


def batch_of(key):
    return next(b for b, _, test in BATCHES if test(key))


def stay(key):
    return key in STAY


def keep(key, en):
    """(kept, reason left out)."""
    if stay(key):
        return False, "stay"
    if not en.strip():
        return False, "empty"
    if not K.LATIN_WORD.search(K.SPECIAL.sub("", en)):
        return False, "no words"
    return True, ""


def sorts(key, en):
    return K.sorts_from(SORTS, key, en)


def check(key, en, ua):
    """What makes `ua` unfit as the Ukrainian of `en`."""
    problems = K.base_check(en, K.PLURAL.sub("", ua), sorts(key, en))
    for p in K.PLURAL.findall(ua):
        if p.count("|") != 2 or not re.search(r"%d\s?$", ua[:ua.index(p)]):
            problems.append("a plural is {one|few|many} right after its %d")
    if stay(key):
        problems.append("a STAY key (never shown)")
    if sorted(CN.findall(en)) != sorted(CN.findall(ua)):
        problems.append("colour names (|cn...:) differ")
    if en.count("|r") != ua.count("|r"):
        problems.append("colour ends (|r) differ in number")
    if re.search("[—–•·→]", ua):
        problems.append("a mark the Cyrillic font may lack (a long dash, a dot): use '-'")
    if "|4" in ua:
        problems.append("the game's |4 plural has two forms only: use {one|few|many}")
    return problems
