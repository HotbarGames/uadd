"""Which TellMeWhen texts UADD_TellMeWhen translates, what each template slot holds, and the review batches.
Used by tools/make_tmw_text.py (through tools/key_text.py) and tools/tmw_source.py. TellMeWhen is GPL-3.0, so its
English may be committed; we still keep it in local/tmw/ only, and the data holds hashes and our Ukrainian.

A row is one key of TellMeWhen's AceLocale table (Localization/TellMeWhen-enUS.lua):
  L.<hash>   hash = tools/hashtext.py djb2 of the locale key (UADD.Hash in Lua), keys exactly as written.
The tools write the locale key itself in each review row's header note, for the translator only.

Letters, one per slot (key_text.py): v a value (a number), f a free name kept as it is (the player, an icon,
group or profile name, text the player typed), n a game name or a game text (a spell name: English on Forever,
so the line stays English unless the name comes through U.UALL), t another text of ours glued in (a word of
TellMeWhen's own table, our word). Plurals are not used (nothing reads them).
"""
import re

import hashtext as H
import key_text as K

# Never written into TellMeWhen's locale table, with the reason (lesson 14: the addon compares or saves the
# word; lesson 43: the changelog stays English; lesson 9: no game name of ours).
STAY = {
    "CMD_OPTIONS": "a typed slash argument (/tmw options)",
    "CMD_ENABLE": "a typed slash argument",
    "CMD_DISABLE": "a typed slash argument",
    "CMD_TOGGLE": "a typed slash argument",
    "CMD_PROFILE": "a typed slash argument",
    "CMD_CHANGELOG": "a typed slash argument; the changelog stays English",
    "SUG_MATCH_WPNENCH_ENCH": "a pattern matched against the game's weapon enchant names",
    "GCD": "typed and compared by the suggester (Spells_config.lua)",
    "CODESNIPPETS_DEFAULTNAME": "the default name of a snippet: saved in the profile",
    "TEXTLAYOUTS_UNNAMED": "a layout name TellMeWhen compares and saves",
    "TEXTLAYOUTS_DEFAULTS_WRAPPER": "wraps a saved layout name",
    "CHANGELOG": "the changelog tab and popup title stay English (lesson 43)",
    "CHANGELOG_DESC": "the changelog tab tip stays English (lesson 43)",
    "CHANGELOG_LAST_VERSION": "the changelog window stays English (lesson 43)",
    "CHANGELOG_INFO2": "the changelog popup stays English (lesson 43)",
    "ECLIPSE": "StaticFormats replaces it with the game's own word",
    "BurstHaste": "built from two game spell names (StaticFormats)",
    "ICONMENU_LIGHTWELL": "built from a game spell name (StaticFormats)",
    "NONE": "a profile upgrade compares saved stance keys with it (TellMeWhen.lua, upgrade 40080)",
    "CASTERFORM": "a profile upgrade compares saved stance keys with it (TellMeWhen.lua, upgrade 40080)",
}
STAY_PREFIX = {
    "SUG_PATTERNMATCH_": "a pattern matched against the game's item tooltips",
    "TEXTLAYOUTS_DEFAULTS_": "default layout and string names: written into the profile",
    "TEXTLAYOUTS_fSTRING": "a default string name: written into the profile",
    "DR-": "a diminishing-returns category: its spell names come from the game (StaticFormats)",
}

# StaticFormats.lua (run at TellMeWhen's load) rewrites these keys: the enUS text is a template, the table holds
# the English made from it. Our module rebuilds them from our template: the row's English is the enUS template
# and the letters below say what each slot of it holds (n a game spell name or game text, f the player's name,
# t one of our words, v a number; a literal "%s" the code formats later: f). Made by tools/tmw_source.py
# `static` from the pin; tools/test_tmw_text.py checks them against it. Locale key -> letters, one per slot.
STATIC = {
    "ICONMENU_UNITCOOLDOWN_DESC": "nn", "ICONMENU_REACTIVE_DESC": "nnn", "HELP_FIRSTUCD": "tnnnnn",
    "HELP_MISSINGDURS": "fn", "ICONTYPE_SWINGTIMER_TIP": "nttnv", "ICONTYPE_SWINGTIMER_TIP_APPLYSETTINGS": "n",
    "ICONMENU_IGNORENOMANA_DESC": "nn", "REACTIVECNDT_DESC": "nn", "CLEU_DAMAGE_SHIELD_DESC": "nnn",
    "CLEU_DAMAGE_SHIELD_MISSED_DESC": "nnn", "CLEU_SPELL_STOLEN_DESC": "n", "SPELLCHARGES_DESC": "nn",
    "SPELLCHARGETIME_DESC": "nn", "ICONMENU_ICD_DESC": "t", "MESSAGERECIEVE": "ft", "TEXTLAYOUTS_NOEDIT_DESC": "t",
    "PROFILES_COPY_DESC": "tt", "PROFILES_DELETE_DESC": "tt", "ICONMENU_UNIT_DESC": "f",
    "ICONMENU_UNIT_DESC_CONDITIONUNIT": "f", "SOUND_EVENT_ONSTACK_DESC": "t", "ICONMENU_APPENDCONDT": "t",
    "ICONMENU_SPELLCAST_COMPLETE_DESC": "t", "ICONMENU_SPELLCAST_START_DESC": "t", "ICONMENU_ICDAURA_DESC": "t",
    "SORTBYNONE_DESC": "t", "CLEU_TIMER_DESC": "t", "UIERROR_TIMER_DESC": "t", "SOUND_EVENT_ONSHOW_DESC": "t",
    "SOUND_EVENT_ONHIDE_DESC": "t", "CONDITIONPANEL_ICON_DESC": "t", "CONDITIONPANEL_ICONSHOWNTIME_DESC": "t",
    "CONDITIONPANEL_ICONHIDDENTIME_DESC": "t", "ICONMENU_META_DESC": "t", "UIPANEL_GROUPSORT_fakehidden": "t",
    "UIPANEL_GROUPSORT_fakehidden_DESC": "t", "ICONMENU_BUFFCHECK_DESC": "t", "UIPANEL_GROUPALPHA_DESC": "t",
    "HELP_CNDT_PARENTHESES_FIRSTSEE": "t", "HELP_BUFF_NOSOURCERPPM": "ft", "CODESNIPPET_ORDER_DESC": "tt",
    "CLEU_NOFILTERS": "tf", "CLEU_SPELL_DAMAGE_CRIT_DESC": "t", "CLEU_SPELL_DAMAGE_NONCRIT_DESC": "t",
    "CLEU_SPELL_HEAL_CRIT_DESC": "t", "CLEU_SPELL_HEAL_NONCRIT_DESC": "t", "UIPANEL_GROUPSORT_value_DESC": "t",
    "UIPANEL_GROUPSORT_valuep_DESC": "t", "IE_NOLOADED_ICON_DESC": "t", "SOUND_CHANNEL_DESC": "t",
    "ANIM_INFINITE_DESC": "t", "DT_DOC_AuraSource": "t", "DT_DOC_Source": "t", "DT_DOC_Destination": "t",
    "DT_DOC_Extra": "t", "DT_DOC_LocType": "t", "ICONTYPE_DEFAULT_INSTRUCTIONS": "tt", "ERRORS_FRAME_DESC": "n",
    "ERROR_NO_LOCKTOGGLE_IN_LOCKDOWN": "t", "ERROR_ACTION_DENIED_IN_LOCKDOWN": "t",
    "ICONMENU_SHOWTIMERTEXT_NOOCC_DESC": "t", "ANN_FCT_DESC": "n", "ICONMENU_DOTWATCH_GCREQ_DESC": "tt",
    "ICONMENU_LIGHTWELL_DESC": "n", "CONDITIONALPHA_METAICON_DESC": "tt", "DURATIONALPHA_DESC": "t",
    "STACKALPHA_DESC": "t", "VALUEALPHA_DESC": "t", "ICONMENU_CHOOSENAME_WPNENCH_DESC": "nn",
}
# StaticFormats keys that append another key's text with a blank line (no slot), and the keys that take
# ANOTHER key's template: the review row says so (the module rebuilds both).
STATIC_CONCAT = {"CLEU_SOURCEUNITS_DESC": "ICONMENU_UNIT_DESC", "CLEU_DESTUNITS_DESC": "ICONMENU_UNIT_DESC",
                 "ICONMENU_CUSTOMTEX_DESC": "ICONMENU_CUSTOMTEX_MOPAPPEND_DESC",
                 "ANIM_TEX_DESC": "ICONMENU_CUSTOMTEX_MOPAPPEND_DESC"}
STATIC_OTHER = {"UIERROR_TIMER_DESC": "CLEU_TIMER_DESC"}

# Slots of the other keys, by locale key (one letter per slot, in order; v for %d). A key not listed here
# and not in STATIC has its %s slots unsorted: a row built from it is refused until it is (the lead's step;
# `check --skip-unsorted`). `python3 tools/tmw_source.py slots` prints each with where its code formats it.
SORTS = {
    # first slot: a mouse-button hint of ours, second: a texture path/id
    "BACK_IE_DESC": "tv", "FORWARDS_IE_DESC": "tv",
    "CDM_HIDDEN_BY_GROUP": "f", "CONFIRM_DELETE_GENERIC_DESC": "f",
    # date("%B ...") holds an English month name: the line stays English
    "DBRESTORED_INFO": "u",
    # the name is already "Group: %s" built from our fGROUP
    "ERROR_ANCHORSELF": "t", "ERROR_ANCHOR_CYCLICALDEPS": "tttt",
    "ERROR_INVALID_SPELLID2": "v",
    # version, then a file path or our ERROR_MISSINGFILE_REQFILE text
    "ERROR_MISSINGFILE": "vt", "ERROR_MISSINGFILE_NOREQ": "vt", "ERROR_MISSINGFILE_OPT": "vt",
    "ERROR_MISSINGFILE_OPT_NOREQ": "vt",
    "GROUP_CANNOT_INTERACTIVELY_POSITION": "f",
    # GetFullName: "Group: x, Icon: y" built from our L
    "GUIDCONFLICT_REGENERATE": "t",
    "LAYOUTDIRECTION_PRIMARY_DESC": "t", "LAYOUTDIRECTION_SECONDARY_DESC": "t",
    "NEWVERSION": "f", "PROFILE_LOADED": "f",
    # a game role / talent tree name
    "ROLEf": "n", "TREEf": "n",
    # an error message text
    "SAFESETUP_FAILED": "f",
    # domainName is our DOMAIN_* word
    "UIPANEL_ADDGROUP2": "t", "UIPANEL_ADDGROUP2_DESC": "t", "CODESNIPPET_ADD2": "t", "CODESNIPPET_ADD2_DESC": "t",
    "fCODESNIPPET": "f", "fGROUP": "f", "fGROUPS": "t", "fICON": "v", "fPROFILE": "f", "fTEXTLAYOUT": "f",
    "EXPORT_SPECIALDESC2": "f", "EXPORT_f": "t",
    "GROUPICON": "fv", "ICONGROUP": "tt",
    # a clock time, no date
    "IMPORT_FROMBACKUP_DESC": "v", "IMPORT_FROMBACKUP_WARNING": "v",
    "IMPORT_PROFILE_OVERWRITE": "f",
    # the first slot is a click hint of ours (SUG_INSERT_LEFT...)
    "SUG_INSERTALLIDS": "tv", "SUG_INSERTEQUIV": "t", "SUG_INSERTERROR": "t", "SUG_INSERTID": "t",
    "SUG_INSERTITEMSLOT": "t", "SUG_INSERTNAME": "t", "SUG_INSERTNAME_INTERFERE": "t", "SUG_INSERTTEXTSUB": "t",
    "SUG_INSERTTUNITID": "t",
    "SUG_MODULE_FRAME_LIKELYADDON": "f",
    "TEXTLAYOUTS_AURA_DRIVENINFO": "t", "TEXTLAYOUTS_AURA_TAGWARNING": "f",
    # our DOMAIN_GLOBAL word or a profile name, then a count
    "TEXTLAYOUTS_DELETELAYOUT_CONFIRM_LISTING": "tv",
    "TEXTLAYOUTS_ERR_ANCHOR_BADANCHOR": "f", "TEXTLAYOUTS_LAYOUTDISPLAYS": "f",
    # an anchor point name of ours
    "TEXTLAYOUTS_POINT2_DESC": "t", "TEXTLAYOUTS_RELATIVEPOINT2_DESC": "t",
    "UIPANEL_POINT2_DESC": "t", "UIPANEL_RELATIVEPOINT2_DESC": "t",
    "TEXTLAYOUTS_STRING_SETDEFAULT_DESC": "f", "TEXTLAYOUTS_fLAYOUT": "f",
    # a link; our ICONMENU_BUFFDEBUFF_CONTAINER word
    "UIPANEL_SECRETS_AURAS_ADVICE_121": "v", "UIPANEL_SECRETS_AURAS_CONVERT_121": "t",
    "UIPANEL_UPDATEINTERVAL_UPS": "vv",
    "ICONMENU_ABSENTEACH_DESC": "t",
    # group/icon full names built from our fGROUP/GROUPICON
    "ICONMENU_ANCHORTO": "t", "ICONMENU_ANCHORTO_DESC": "tttt", "ICONMENU_ANCHORTO_UIPARENT_DESC": "tf",
    # ranks, id, a spell name, ranks
    "ICONMENU_AURACONTAINER_CDM_RANK": "vvnv",
    "ICONMENU_AURACONTAINER_CDM_REQUIREOFF": "t", "ICONMENU_AURACONTAINER_CDM_REQUIREON": "t",
    "ICONMENU_AURACONTAINER_CDM_UNTRACKED": "n", "ICONMENU_BUFFDEBUFF_CONTAINER_NAMENOTID": "n",
    "ICONMENU_COPYCONDITIONS_DESC": "tvt", "ICONMENU_COPYEVENTHANDLERS_DESC": "tvt",
    "ICONMENU_GUARDIAN_TRIGGER": "n",
    "META_GROUP_INVALID_VIEW_DIFFERENT": "tt", "META_STACKED_RECURSIVE": "tt", "META_STACKED_TAKEN": "ttt",
    "GENERIC_NUMREQ_CHECK_DESC": "t", "ICONMENU_INSERTHERE_DESC": "tt",
    # no call site found: guessed a power type name
    "ICONMENU_OO_F": "n",
    "ICONMENU_SHOWWHEN_OPACITYWHEN_WRAP": "t", "ICONMENU_TOTEM_GENERIC_DESC": "n",
    "ICONMENU_VALUE_HIGH": "v", "ICONMENU_VALUE_LOW": "v",
    "CNDT_DEPRECATED_DESC": "t", "CNDT_SLIDER_DESC_CLICKSWAP_TOSLIDER_DISALLOWED": "v", "CNDT_UNKNOWN_DESC": "f",
    # RAID_FINDER, RAID_DIFFICULTY_10PLAYER: game globals
    "CONDITIONPANEL_INSTANCETYPE_LEGACY": "n",
    "PARENTHESIS_WARNING1": "vt", "RESOURCE_FRAGMENTS": "n",
    "ANIM_PIXELS": "v", "ANIM_SECONDS": "v", "EVENTHANDLER_LUA_LUAEVENTf": "f",
    "SOUND_EVENT_DISABLEDFORTYPE_DESC2": "t",
    "HELP_BUFFCHECK_NAMENOTID": "n", "HELP_BUFFCONTAINER_DISPELTYPE": "nt", "HELP_BUFFCONTAINER_NAMENOTID": "n",
    "HELP_COOLDOWN_VOIDBOLT": "nnnn",
    "MESSAGERECIEVE_SHORT": "f",
}

# A key whose name has a TAB part is a tab label in a fixed box: keep the Ukrainian short.
BOX_TAB = 18

# Groups by locale-key prefix, in the order a player meets the texts (map section 9); split() cuts the review
# batches from them. Rule: (group, prefix, first, last): the key starts with the prefix and first <= key < last (alphabetical); the rule with the
# longest prefix takes the key; no rule fits: the last batch.
GROUPS = [
    (1, "options and groups: errors, chat, profiles, colours, the group panel (first half)"),
    (2, "the group panel (rest), import and export, snippets, text layouts, suggester, operators"),
    (3, "icon menu, first half: the icon main tab, type names, unit and name boxes"),
    (4, "icon menu, second half: per-type panels, auras, value, swing, icon modules, tags"),
    (5, "conditions: panels, names, categories, unit conditions"),
    (6, "icon events: sounds, animations, announcements, counters, timers, handlers"),
    (7, "combat log events, help, loss of control, diminishing returns, equivalencies, the tail"),
]
CUT_UIPANEL = "UIPANEL_GROUPSORT"
CUT_ICONMENU = "ICONMENU_ICD"
RULES = [(1, p, "", "~") for p in (
    "ERROR", "CHAT", "LDB", "ICON_TOOLTIP", "ICON", "PROFILE", "fPROFILE", "COLOR", "CONFIG", "RESIZE", "STRATA",
    "ANCHOR", "SAFESETUP", "LOADINGOPT", "LOADERROR", "ENABLINGOPT", "DBRESTORED", "NOGROUPS", "MAINOPTIONS",
    "LOCKED", "DOMAIN", "GLOBAL", "!!Main", "GUIDCONFLICT", "IE_", "GROUP", "fGROUP", "fICON", "fTEXTLAYOUT",
    "fCODESNIPPET", "TOPLEFT", "TOPRIGHT", "TOP", "CENTER", "BOTTOM", "UP", "DOWN", "LEFT", "RIGHT", "LAYOUTDIRECTION",
    "OUTLINE", "CDM", "FONT", "DEFAULT", "NONE", "ALLOWCOMM", "ALLOWVERSIONWARN", "NEWVERSION", "FROMNEWERVERSION",
    "WARN", "SENDSUCCESSFUL", "MAKENEWGROUP", "MAIN_", "ADDONSETTINGS", "GROUPSETTINGS", "GROUPSELECT", "PLAYER",
    "CONFIRM", "RESET", "UNDO", "REDO", "BACK", "FORWARDS", "CLICK", "CHOOSEICON", "UNNAMED", "NOTYPE", "DISABLED",
    "COPYGROUP", "COPYPOSSCALE", "MISCELLANEOUS", "TEXTMANIP", "ERRORS", "SORTBY", "CACHING", "SOUNDERROR",
    "TABGROUP", "SHOWGUIDS", "SHOWAURASPELLIDS", "TREEf", "ROLEf")]
RULES += [(1, "UIPANEL_", "", CUT_UIPANEL), (2, "UIPANEL_", CUT_UIPANEL, "~")]
RULES += [(2, p, "", "~") for p in (
    "IMPORT", "EXPORT", "CODESNIPPET", "TEXTLAYOUTS", "SUG", "OPERATION", "UNKNOWN", "VALIDITY", "TRUE", "FALSE",
    "ASCENDING", "DESCENDING", "ICONGROUP", "GROUPICON")]
RULES += [(3, "ICONMENU_", "", CUT_ICONMENU), (4, "ICONMENU_", CUT_ICONMENU, "~")]
RULES += [(3, p, "", "~") for p in ("ICONTYPE", "META", "ICONCONDITIONS", "ICONALPHAPANEL", "CHOOSENAME", "CONDITIONALPHA",
                                   "DURATIONALPHA", "STACKALPHA", "VALUEALPHA")]
RULES += [(4, p, "", "~") for p in (
    "IconModule", "DT_", "DURATION", "STACKS", "VALUE", "ALPHA", "SPELLCHARGE", "TOTEMS", "FIRE", "EARTH", "WATER",
    "AIR", "MUSHROOM", "RUNEOFPOWER", "RUNES", "GENERICTOTEM", "BURNING", "TOOLTIPSCAN", "SORTBYNONE", "ONLYCHECKMINE",
    "NUMAURAS", "GENERIC", "ANCHORTO", "MOUSEOVER", "LUA_", "LUA", "ENCOUNTERTOCHECK", "RAID", "SEAL", "ASPECT",
    "SHAPESHIFT", "AURA", "STANCE", "PET", "SPEED", "RUNSPEED", "EMPOWEREDSTAGE")]
RULES += [(5, p, "", "~") for p in (
    "CONDITIONPANEL", "CNDT", "CONDITION", "UNITCONDITIONS", "SPELL", "ITEM", "BUFF", "DEBUFF", "CODETOEXE",
    "MACRO", "COMPARISON", "SWINGTIMER", "RANGEDHASTE", "RANGEDCRIT", "MP5", "REACTIVECNDT", "BUFFCNDT", "RESOURCE",
    "ACTIVE", "CASTERFORM", "MOON", "SUN", "INRANGE", "NOTINRANGE", "EQUIPSETTOCHECK", "QUESTIDTOCHECK",
    "GLYPHTOCHECK", "ICONTOCHECK", "LUACONDITION", "LUAVALUE", "MOUSEOVERCONDITION", "MODTIMER", "MAINTANK",
    "MAINASSIST", "UNITTWO", "INCHEALS", "ABSORBAMT", "PERCENTAGE", "GROUPCONDITIONS", "EVENTCONDITIONS",
    "PARENTHESIS", "METAPANEL", "INCHEAL")]
RULES += [(6, p, "", "~") for p in (
    "EVENT", "SOUND", "ANIM", "ANN", "CHOOSE")]
RULES += [(7, p, "", "~") for p in ("CLEU", "HELP", "LOSECONTROL")]


def batch_of(lk):
    best = max(((len(p), b) for b, p, first, last in RULES if lk.startswith(p) and first <= lk < last), default=None)
    return best[1] if best else GROUPS[-1][0]


def areas(rows):
    """{batch: text}: what a batch holds, by the families of locale keys in it (for the review file head)."""
    fam = {}
    for _, _, b, _, note in rows:
        name = note.split(";")[0]
        name = name.split("_")[0] if "_" in name else name
        fam.setdefault(b, {}).setdefault(name, 0)
        fam[b][name] += 1
    return {b: "keys of " + ", ".join(f"{n} {c}" for n, c in sorted(f.items(), key=lambda kv: -kv[1])[:6])
            + (" ..." if len(f) > 6 else "") for b, f in fam.items()}


MAX_KEYS, MAX_WORDS = 330, 2900   # one review batch (map section 9: ~300 keys, up to ~2.8k words)


def split(rows):
    """Rows in review-batch order. The groups above are the order a player meets the texts; inside a group the
    rows go by locale key (the note starts with it), so a family stays together. The batches are cut from that
    order, greedily, at MAX_KEYS keys or MAX_WORDS English words: overflow flows to the next batch."""
    out, n, keys, words = [], 1, 0, 0
    for r in sorted(rows, key=lambda r: (r[2], r[4].split(";")[0])):
        w = len(r[1].split())
        if keys and (keys + 1 > MAX_KEYS or words + w > MAX_WORDS):
            n, keys, words = n + 1, 0, 0
        keys, words = keys + 1, words + w
        out.append((r[0], r[1], n, r[3], r[4]))
    return out


def stay_reason(lk):
    if lk in STAY:
        return STAY[lk]
    return next((why for p, why in STAY_PREFIX.items() if lk.startswith(p)), "")


def keep(lk, en):
    """(kept, reason left out)."""
    if stay_reason(lk):
        return False, "stay"
    if not en.strip():
        return False, "empty"
    if not K.LATIN_WORD.search(K.SPECIAL.sub("", en)):
        return False, "no words"
    return True, ""


def note(lk, static=None):
    """The header note of a review row: the locale key, then what the code does to it."""
    out = [lk]
    if lk in STATIC_CONCAT:
        out.append(f"StaticFormats appends the text of {STATIC_CONCAT[lk]} after a blank line: our text of that key too")
    elif lk in STATIC_OTHER:
        out.append(f"StaticFormats builds it from the template of {STATIC_OTHER[lk]}; the English here is its own enUS")
    elif lk in STATIC or (static and static[1] == "format"):
        out.append("StaticFormats formats this template at load (the EN is the enUS template): slots n spell name, "
                   "f player name, v number, t our text")
    if re.search(r"(?:^|_)TAB(?:_|$)", lk) and not lk.endswith("_DESC"):
        out.append(f"box: a tab label, keep the UA at most {BOX_TAB} letters")
    return "; ".join(out)


_SORTS = {"L." + H.djb2(lk): v for lk, v in {**STATIC, **SORTS}.items()}


def sorts(key, en):
    return K.sorts_from(_SORTS, key, en)


def check(key, en, ua):
    """What makes `ua` unfit as the Ukrainian of `en`."""
    problems = K.base_check(en, ua, sorts(key, en))
    if en.strip() != en and en.strip(K.WS) and not ua.startswith(en[:len(en) - len(en.lstrip(K.WS))]):
        problems.append("the English starts with a space or line break (something is glued before it): keep it")
    if en.endswith(" ") and not ua.endswith(" "):
        problems.append("the English ends with a space (something is glued after it): keep it")
    m = re.match(r"\|c[0-9a-fA-F]{8}", en)
    if m and not ua.startswith(m.group(0)):
        problems.append("the colour code at the start moved")
    if en.count("|c") != ua.count("|c") or en.count("|r") != ua.count("|r"):
        problems.append("colour codes (|c...|r) differ in number")
    return problems
