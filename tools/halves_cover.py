"""Which modules the half-translation check covers, and checks of their free-slot marks.

A half translation: a template matched while a slot kept English ("Рівень card theme"); harness/halves.py fills every slot
with made-up English. tools/test_halves.py uses this file (no Lua) to check each UADD_* module is covered or listed as filling no slots, and that every free-slot mark points to a real slot.

  COVERED      module -> (the harness flow file that runs its check, the halves_mods.py function)
  NO_SLOTS     module -> why it fills no template slot from text on screen
  UNFIT        module -> {template id: why it stays English even with fitting values}: a real gap; halves.py fails on a missing or stale one
  marks()      module -> (problems, note): each module's free-slot marks against the real English (read from the installed addon; note says "skipped" when it is not installed)
"""
import re, sys  # noqa: E401
from pathlib import Path

HERE = Path(__file__).resolve().parent
REPO = HERE.parent
sys.path.insert(0, str(HERE))
import hashtext  # noqa: E402

COVERED = {
    "UADD_ForeverXPBar": ("flow_fxpb_mixed.py", "fxpb"),
    "UADD_LayerSwap": ("flow_lsw_mixed.py", "lsw"),
    "UADD_DialogueUI": ("flow_dialogueui_body.py", "dui"),
    "UADD_Auctionator": ("flow_auc_more.py", "auc"),
    "UADD_Attune": ("flow_att_fix.py", "att"),
    "UADD_OpenMap": ("flow_openmap.py", "openmap"),
    "UADD_DungeonJournal": ("flow_dj_summon.py", "dj"),
    "UADD_AutoPotion": ("flow_autopotion.py", "ap"),
    "UADD_Bagnon": ("flow_bagnon.py", "bgn"),
    "UADD_Mastercraft": ("flow_mastercraft.py", "mc"),
    "UADD_WhatsTraining": ("flow_whatstraining.py", "wt"),
    "UADD_TomTom": ("flow_tomtom.py", "tomtom"),
    "UADD_RareScanner": ("flow_rarescanner.py", "rs"),
    "UADD_Pawn": ("flow_pawn.py", "pawn"),
    "UADD_GatherMate2": ("flow_gm.py", "gm"),
    "UADD_Scrap": ("flow_scrap.py", "scrap"),
    "UADD_SpeedyAutoLoot": ("flow_sal.py", "sal"),
    "UADD_WaypointUI": ("flow_wp.py", "wp"),
    "UADD_ForeverQuestPins": ("flow_fqp.py", "fqp"),
    "UADD_LiteMount": ("flow_litemount.py", "litemount"),
    "UADD_WhatTheWhisper": ("flow_wtw.py", "wtw"),
    "UADD_LootTriage": ("flow_lt.py", "lt"),
    "UADD_DeleteCheapestItem": ("flow_dci.py", "dci"),
    "UADD_WowheadQuickLink": ("flow_wql.py", "wql"),
    "UADD_BugSack": ("flow_bs.py", "bs"),
    "UADD_GearQuestForever": ("flow_gq.py", "gq"),
    "UADD_LeatrixMaps": ("flow_lm.py", "lm"),
    "UADD_RoadToSixty": ("flow_rts_halves.py", "rts"),
    "UADD_OneForAll": ("flow_ofa_halves.py", "ofa"),
    "UADD_LeatrixSounds": ("flow_ls.py", "ls"),
    "UADD_Questie": ("flow_questie_coords.py", "questie"),
    "UADD_ShortestPathForever": ("flow_spf.py", "spf"),
    "UADD_EllesmereUI": ("flow_eui.py", "eui"),
    "UADD_Details": ("flow_dt.py", "dt"),
    "UADD_TellMeWhen": ("flow_tmw.py", "tmw"),
    "UADD_LiminalPassage": ("flow_lim.py", "lim"),
    "UADD_DBM": ("flow_dbm.py", "dbm"),
    "UADD_ForeverUwU": ("flow_uwu.py", "uwu"),
    "UADD_BigWigs": ("flow_bw.py", "bw"),
}
NO_SLOTS = {
    "UADD_LeatrixPlus": "its 10 templates (run through lp_source and lp_rules) hold only a free name or a number, so no slot "
                        "takes other English; the one line with an open part, the durability line, is checked in flow_lp.py",
}
UNFIT = {
    "UADD_ShortestPathForever": {
        "Code.e6f69df3": "its slot is a duration with English units (sort u): the line stays English by rule",
        "Code.babb8e05": "no Ukrainian on purpose: a debug print with a u slot (a typed command stays English)",
        "Code.ceba6bda": "its second slot holds one of our own texts (sort t); same as above, the sample is none of ours",
        "Code.411d066a": "its slot is an item name (an engineering device) with no item route here: the line stays English",
        "Code.c0174fad": "its slot is an item name (an engineering device) with no item route here: the line stays English",
        "Code.b8e570df": "not a template: the '0% s' in its sentence reads as a slot; the whole sentence "
                         "translates when asked as it is",
    },
    "UADD_GearQuestForever": {
        "L.b32b5450": "no entry in our data yet: glue alone (a number, a colour and one of its texts), no words; "
                      "built at run time with its text already ours, so only the hold key cannot turn it",
    },
    "UADD_ForeverXPBar": {
        "18:e82f8f8b": "no Ukrainian for it yet: its slot holds a whole message the addon sends to chat, "
                       "joined from parts at run time, so there is no fixed text to translate",
        **{k: "no Ukrainian on purpose: a line of the /fxpb camp dump debug print (aura ids, stack counts, names the game gives); the player never needs it, so it stays English"
           for k in ("28:b5912e3c", "113:3df693df", "16:76bb241f", "37:28386184", "32:d565699b", "46:21dc7d60", "21:78255399")},
        "36:e83c3354": "no Ukrainian for the template, and the food buff's name in its first slot ('Well Fed') has no word of ours, so the whole line stays English",
    },
    "UADD_LayerSwap": {
        "9:7dfdebfb": "stays English on purpose: the game's channel name with its number glued on (a game name, lesson 9)",
        "25:2288ecc9": "no Ukrainian for it on purpose: its name in front of a chat line; Chat.lua keeps the "
                       "name and translates the line after it",
    },
    "UADD_GatherMate2": {
        "L.adde7058": "stays English on purpose: the world map pin menu glues a node's game name after it, and "
                      "node names stay English (GatherMate2 matches them with the game's tooltip); the module "
                      "never writes this key into GatherMate2's table (Swap.lua PIN)",
    },
    "UADD_Scrap": {k: "stays English on purpose: a chat line with an item link (a game name) in it; the module "
                      "never writes this key into Scrap's table (scrap_rules.STAY)"
                   for k in ("L.Added", "L.Destroyed", "L.Forgotten", "L.Removed")},
    "UADD_WhatTheWhisper": {
        "L.17d2f1f2": "stays English on purpose: its slot holds a size with English units (sort u in "
                      "tools/wtw_rules.py); the module never writes this key into its table (Swap.lua W.Skip)",
        "L.26a34d4a": "a real gap: its second slot holds the zone's game name from the game's own API, English on "
                      "Forever; the module has no Zone route for it (lesson 34), so the line stays English",
    },
    "UADD_ForeverQuestPins": dict(
        {k: "debug line, kept English on purpose (Lc.NAMES): never written into its L"
         for k in ("59:a05b813a", "32:7421be4c", "19:716b8f42")},
        **{k: "/fqp debug or status output, kept English on purpose (data/uk_chat.lua): no Ukrainian for it"
           for k in ("34:a889335a", "37:a5d0a754", "34:cc8dc0a3")},
        **{"11:bb90bfca": "stays English on purpose: its Quest Finder's pin menu row (\"Set pin: %s\") is a game "
                          "menu row (MenuUtil, lesson 38), which Finder.lua leaves English",
           "198:5f528334": "a real gap: its Quest Finder's Loremaster tooltip holds a game title no source "
                           "(ClassicUA, UALL Forever) gives yet, so Finder.lua leaves it English"}),
    "UADD_RoadToSixty": dict(
        {"Code.205f37f2": "stays English on purpose: a slot holds a duration in the addon's English units (sort u in ns.SORT)"},
        **{k: "no Ukrainian on purpose: a line of the map's performance debug print (Map.lua), full of "
              "counters and English units; the player never needs it, so it stays English"
           for k in ("Code.679365d2", "Code.458565ce")},
        **{k: "stays English on purpose: a slot holds a day written with English day and month names, plus a "
              "clock and a duration in English units (Range.lua Day, sort u in ns.SORT)"
           for k in ("Code.2513eda5", "Code.c9f0528e", "Code.15a1b029")},
        **{"Code.9ff8af0a": "no Ukrainian for it yet: no sort and no text shipped in ns.RTS",
           "Code.3e8e05f0": "a real gap: its t slot holds how the item came, a small-letter word the addon "
                            "builds that our table lacks, so the whole line stays English",
           "Code.15605f45": "whole-line path leaves it English on purpose: only Journal.lua's History row reads "
                            "it, the killer through the Npc route (rts_rules2.ROUTED; flow_rts_mod 'killed')"},
        **{k: "stays English on purpose: the 0.2.x note on a journey another character left (Core.lua) fills its slots with English the addon writes itself (a fallback for the name, a sentence not in its table)" for k in ("Code.ede1ed4e", "Code.d4d1ac61")}),
    "UADD_OneForAll": dict(
        {"Code." + k: "a real gap: its t slot holds a capitalised text of ours (a profession, a filter), and Words.lua "
                      "Ours takes only small letters there, so the whole line stays English"
         for k in ("7d7ef18e 62fba321 93f737ea abccb153 268cf87e 0c54d8fb 1617a860 "
                   "699ab1d9 ecf3e226 efb22e55 9b269860 d8e9ae47 e39f3245 2e174645 dedd2926 "
                   "cb43a0f6 be5ed555 d25947f0 3e777cab").split()},
        **{"Code." + k: "a real gap: a free name with another slot (a value, a game name) in one line; Words.lua fills "
                        "a free name only in a template of one slot (NameSlot), so the whole line stays English"
           for k in "805fca38 dba8f5a8 6a448f9b dbee665a ca2a7b8b 71894578 31774ba8 9d8cd6f1 ef33a4f0 b40742bd "
                    "3299f542 27c6530f 494dd34e".split()},
        **{"Code." + k: "no Ukrainian for it yet: no text shipped in ns.OFA (6.9: slot sort not decided, ?)"
           for k in "ce10d379 a174ec26".split()},
        **{"Code.f0ecbcc1": "read by Bis.lua at the BiS list row (its class from the glossary, class.*), not by the "
                            "whole-line reader this check feeds; flow_ofa checks it there"},
        **{"Code.9856bfbc": "stays English: its literal 1 is read as a value slot, so the one-item line never "
                            "matches its own template",
           "Code.24423d3c": "stays English: two value slots glued with no gap between, which the sample values do not fit",
           "Code.7cd10afd": "stays English: an ability text with five value slots that the sample values do not fit"}),
    "UADD_Mastercraft": {
        "21:c3a7c5ff": "a real gap: two slots side by side (a guide step's title, then a crafts count the code glues on, or nothing); Words.lua gives the first nothing, so it fits only with no count, and a line with a count stays whole English",
        "33:53a904d5": "stays English on purpose (2.3.7): the ledger net line ends in two slots side by side (money, then a tail sorted N: Ledger code not in the pin); sample values do not fit; re-sort when pinned",
    },
    "UADD_DBM": dict({"Code." + k: "a real gap: a word slot (a boss, a difficulty, a time, a sender, a mod package, a tab name) beside another slot; U.Shapes finds a word slot only alone at an end, so the whole line stays English" for k in (
        "66f5567b 1bcfa818 b92b331a 66ce6bd3 6be9e160 23872303 cd5f9821 39ed0c9d 9acddf8d f553a57b 92858e44 2b35359f af6ce6a5 d58df7f8 1687fd3f ed60ff1f a6fc1f1c 5dc030d6 ddc2b858").split()},
        **{"Code.bfedfa93": "a real gap: its one word slot (a tab name of ours) is mid-sentence, where U.Shapes finds none", "Code.2bde375f": "stays English: the sentence's own numbers read as value slots, so it never matches its template", "Code.0f612e42": "nothing to translate: its one word (ID) stays as it is"}),
    "UADD_BigWigs": __import__("halves_unfit_bw").UNFIT,   # tools/halves_unfit_bw.py
}
DUI_KINDS = ("name", "quest", "npc", "item", "list", "addon", "player", "key")
SKIP = "skipped: the addon is not installed"


def kinds(en):
    """The kinds of en's slots, in order (slot 1 first)."""
    return [t[1] for t in hashtext.tokens(en) if t[0] == "slot"] if en else []


def s_slot(en, i):
    k = kinds(en)
    return 1 <= i <= len(k) and k[i - 1] == "s"


def _src(rel): return (REPO / rel).read_text(encoding="utf-8")  # noqa: E704


def _block(text, start):
    # A block it cannot find (say, a closing brace moved onto the last line) would read as "no free slots"
    # and fail far away, in the half-translation check: say so here instead.
    m = re.search(r"\n" + re.escape(start) + r" = \{\n(.*?)\n\}", text, re.S)
    if not m:
        raise ValueError(f"{start} = {{ ... }} not found: its closing brace must stand alone on a line")
    return m.group(1)


def auc_free():
    """Words.lua FREE: Auctionator locale key -> slot numbers that take any text."""
    block = _block(_src("UADD_Auctionator/Words.lua"), "local FREE")
    return {k: [int(i) for i in v.split(",")] for k, v in re.findall(r"([A-Z0-9_]+) = \{ ([\d, ]+) \}", block)}


def dui_slots():
    """Slots.lua SLOTS: DialogueUI locale key -> what its %s holds."""
    block = _block(_src("UADD_DialogueUI/Slots.lua"), "local SLOTS")
    return dict(re.findall(r'\["([^"]+)"\] = "(\w+)"', block))


def _unlua(lit): return __import__("make_dui_data").unlua(lit)  # noqa: E704


def openmap_free():
    """Locale.lua Lc.FREE: OpenMap's English key -> slot numbers that take any text."""
    block = _block(_src("UADD_OpenMap/Locale.lua"), "Lc.FREE")
    pairs = re.findall(r'\[("(?:[^"\\]|\\.)*")\] = \{ ([\d, ]+) \}', block)
    return {_unlua(k): [int(i) for i in v.split(",")] for k, v in pairs}


def openmap_keys():
    """The English keys of UADD_OpenMap/ui/locale.lua (OpenMap is MIT: the repo keeps them)."""
    return {_unlua(k) for k in re.findall(r'^\s*\[("(?:[^"\\]|\\.)*")\]\s*=', _src("UADD_OpenMap/ui/locale.lua"), re.M)}


def att_marks():
    """Pairs.lua: {place name: kind}, {locale key: {place: kind}}, the free kinds."""
    text = _src("UADD_Attune/Pairs.lua")
    kind = dict(re.findall(r'(\w+) = "(\w+)"', _block(text, "local KIND")))
    by = {k: {p: v} for k, p, v in re.findall(r'(\w+) = \{ (\w+) = "(\w+)" \}',
                                              re.search(r"local BYKEY = \{(.*)\}\n", text).group(1))}
    free = set(re.findall(r"(\w+) = true", re.search(r"local FREE = \{(.*)\}\n", text).group(1)))
    return kind, by, free


def _fxpb():
    import fxpb_words
    import make_fxpb_data
    if not make_fxpb_data.have_addon():
        return None
    kept, _ = make_fxpb_data.collect()
    fmt = {hashtext.key(en): en for kind, en in make_fxpb_data.texts(kept) if kind == "format"}
    marks = (list(fxpb_words.FREE.items()) + list(fxpb_words.BLANK.items())
             + list(getattr(fxpb_words, "COLOUR", {}).items()))
    return [(k, i) for k, ii in marks for i in ii if not s_slot(fmt.get(k), i)]


def _lsw():
    import lsw_words
    import make_lsw_data
    if not make_lsw_data.have_addon():
        return None
    kept, _ = make_lsw_data.collect()
    fmt = {hashtext.key(en): en for kind, en in make_lsw_data.texts(kept) if kind == "format"}
    marks = list(lsw_words.FREE.items()) + list(lsw_words.BLANK.items())
    return [(k, i) for k, ii in marks for i in ii if not s_slot(fmt.get(k), i)]


def _dui():
    import make_dui_data
    path = make_dui_data.DEFAULT / "Locales" / "enUS.lua"
    if not path.is_file():
        return None
    real, _ = make_dui_data.read_enus(path)
    real = {make_dui_data.unlua(k): v[1] for k, v in real.items()}
    ours = {make_dui_data.unlua(k) for k, _ in make_dui_data.read_locale()}
    return [(k, v) for k, v in dui_slots().items()
            if v not in DUI_KINDS or k not in ours or "s" not in kinds(real.get(k))]


def _auc():
    import make_auc_text
    addon = make_auc_text.addon_dir()
    if not (addon / "Locales" / "enUS.lua").is_file():
        return None
    real, _ = make_auc_text.read_enus(addon)
    ua = make_auc_text.read_ua()
    code = {hashtext.key(en): en for _, en in make_auc_text.all_code_texts(addon) if hashtext.is_template(en)}
    free = auc_free()
    bad = [(k, i) for k, ii in free.items() for i in ii if k not in ua or not s_slot(real.get(k, ("",))[0], i)]
    bad += [(k, i) for k, mk in make_auc_text.SLOTS.items() for i in sum(mk.values(), [])
            if not s_slot(code.get(k), i)]
    return bad + ([("FREE", "almost empty")] if len(free) <= 5 else [])


def _att():
    import make_att_text
    real, _ = make_att_text.enus(make_att_text.addon_dir())
    if not real:
        return None
    kind, by, free = att_marks()
    places = {p for en in real.values() for p in re.findall(r"##([A-Z][A-Z0-9_]*)##", en)}
    bad = [(p, k) for p, k in kind.items() if k in free and p not in places]
    bad += [(key, p) for key, m in by.items() for p in m if f"##{p}##" not in real.get(key, "")]
    return bad


def _openmap():
    keys = openmap_keys()
    return [(en, i) for en, ii in openmap_free().items() for i in ii if en not in keys or not s_slot(en, i)]


def _bgn():
    import make_bgn_text
    rows, _ = make_bgn_text.texts(make_bgn_text.addon_dir())
    if not rows:
        return None
    real = {k: en for k, _, en, _ in rows}
    return [(k, i) for k, ii in make_bgn_text.FREE.items() for i in ii if not s_slot(real.get(k), i)]


def marks():
    out = {}
    for mod, fn in (("UADD_ForeverXPBar", _fxpb), ("UADD_DialogueUI", _dui), ("UADD_Auctionator", _auc),
                    ("UADD_Attune", _att), ("UADD_OpenMap", _openmap), ("UADD_LayerSwap", _lsw),
                    ("UADD_Bagnon", _bgn)):
        bad = fn()
        out[mod] = ([], SKIP) if bad is None else (bad, "")
    return out
