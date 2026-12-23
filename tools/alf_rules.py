"""Which AtlasLoot Forever texts UADD_AtlasLoot translates, which stay English, which are game names, what each
template slot holds, and the review batches. Used by tools/make_alf_text.py (through tools/key_text.py) and
tools/alf_source.py. AtlasLoot Forever is GPL-2.0 (AtlasLootClassic/LICENSE); we still keep its English in local/alf/
only: the data holds hashes and our Ukrainian.

A row is one English text as shown: "Code.<hash>", hash = tools/hashtext.py djb2 (UADD.Hash in Lua) of the text
exactly as the code shows it. An AL key (`AtlasLoot.Locales`; English is the key) and a literal English text of the
code that never goes through AL are the same kind of row (the module matches English on AtlasLoot's frames and writes
no AL; this replaces the hand-off's "L."/AL-write design). The review row's header note names where it sits.

Three classes (alf_source.classes prints them):
  own    translated in the batches (the row exists);
  stay   English on purpose, with the why in STAY (lesson 14: saved or compared; brand and abbreviations);
  game   a game name (boss, NPC, zone, item, event ...) that sits in a data table: NO Ukrainian of ours ever (lesson 9);
         the module routes it at runtime (ClassicUA first, then UALL Forever; none: English). GAME_KIND letters:
         n npc or boss, z zone or instance part, i item, o other (event, chest, object, faction), f faction, c class.
         `UADD_AtlasLoot/data/game.lua` fills ns.GAME["Code.<hash>"] = U.NameText kind ("npc", "zone", "item",
         "text"; GAME_NAME maps the letters), no English.

Slot letters (key_text.py), one per %s slot: v a value (a number), f a free name kept as it is (a player, a list, a
folder name), n a game name (the line stays English), t another text of ours glued in, u units in English (the line
stays English). A |cff%s slot is always v. Plurals are not used (nothing reads them).
"""
import re

import hashtext as H
import key_text as K

# ── stay ───────────────────────────────────────────────────────────────────────────────────────

STAY = {
    "AtlasLoot": "the addon's name (header, Key Bindings, group titles)",
    "AtlasLoot Classic Forever": "the addon's name (window title)",
    "Profile base list": "default favourites list name: SAVED into AtlasLootClassicDB (lesson 14)",
    "Global base list": "default favourites list name: SAVED into AtlasLootClassicDB (lesson 14)",
    "Forever": "the brand word of the custom Forever dungeons",
    "BC": "an abbreviation the module list shows",
    "CR": "an instance abbreviation", "CoT": "an instance abbreviation", "HC": "an abbreviation of Heroic",
    "TK": "an instance abbreviation",
    "Trash": "compared with the item table keys (Sources.lua trashIdentifier lowercases AtlasLocales[\"Trash\"])",
}
STAY_RE = [
    (r"^/\S+$", "a typed slash command"),
    (r"^Arcanite Reaper Hoooooo!$", "a joke line"),
    (r"^AtlasLoot Forever Tweaks: use the Tweaks button.*/alt reset", "names the typed command `/alt reset`"),
]
# Texts inside LITERALS' files that show nothing (or must stay): file -> English -> why; alf_source.unlisted skips them
LITERAL_OUT = {
    "AtlasLootClassic/GUI/GUI.lua": {
        "TBC Phase 1 Karazhan": "holds a zone name (lesson 9)", "TBC Phase 2 SSC & TK": "holds zone names (lesson 9)",
        "TBC Phase 3 BT & Hyjal": "holds zone names (lesson 9)", "AtlasLoot Classic Forever": "the addon's name",
    },
}
LITERAL_STAY = {
    "AtlasLoot Classic Forever": "the addon's name", "TBC Phase 1 Karazhan": "holds a zone name (lesson 9)",
    "TBC Phase 2 SSC & TK": "holds zone names (lesson 9)", "TBC Phase 3 BT & Hyjal": "holds zone names (lesson 9)",
    "NEW Tier 1 Sets": "a news line (lesson 43)",
}


# Shown-looking literals of those files that show nothing or are game names/debug output (alf_source.unlisted skips)
NOT_SHOWN = {
    "Warsong", "Arathi", "Alterac", "Center", "Favourites", "Camping", "Horde", "Alliance", "Cloak", "Head", "Shoulder",
    "Chest", "Feet", "Hand", "Legs", "Body", "Waist", "Wrist", "Bag", "Shield", "Axe", "Mace", "Polearm", "Sword", "Fist",
    "Dagger", "Weapon", "Neck", "Wand", "Oil", "Misc", "First Aid", "Trade Goods", "Cooking", "Profession", "Dummy",
    "Item", "Salt Shaker", "Quest: A Fair Trade", "Quest: Arrows Are For Sissies", "Enh",
    "Trade in at Bounty Hunter Kolark in Orgrimmar", "Trade in at Artilleryman Sheldonore in Ironforge",
    "  %s - spell %d, item %d (%s)", "  %d %s: req=%s lines=%d %s", "Configuration module initialized.",
    "System hooks established.", "|cFF00FF00[System]|r ", "No SetPoint found ( :SetPointOri() )", "Work in Progress!",
    "work", "progress", "frames", "gui", "togglebg", "next", "prev", "title", "font", "fade", "remove",
}


def literal_out(f, en):
    """True when `en` of file `f` is a literal that needs no row: a stay text or one a list names with a reason."""
    return en in LITERAL_OUT.get(f, {}) or en in LITERAL_STAY or len(en.strip()) < 3 \
        or not K.LATIN_WORD.search(K.SPECIAL.sub("", en))


# ── game names ─────────────────────────────────────────────────────────────────────────────────

DATA_FOLDERS = ("AtlasLootClassic_DungeonsAndRaids", "AtlasLootClassic_Collections", "AtlasLootClassic_Factions")
GAME_CTX = set("NJR")        # a `name =` field, a name piece glued with `..`, a row of a loot table

# Own words that sit where the game names sit (a `name =` of a boss table): a label, a group, a template.
OWN_IN_DATA = {
    "%s Sets", "'%s %s' Vendor", "'%s' Vendor", "All bosses", "Balcony Minibosses", "Books", "Capitals",
    "Class books", "Drops", "Dungeon Set %s", "Dungeon Set 1", "Dungeon Sets", "Enchants", "Equip", "Faction Mounts",
    "Food", "Keys", "Legendaries", "Legendarys", "Level 25", "Level 25 Raid Sets", "Level 40 Raid Sets",
    "Level 50 Raid Sets", "One-Handed Weapons", "Ranged Weapons", "Two-Handed Weapons", "Patterns", "Quest Rewards",
    "Tier Sets", "Timed Chest", "Toys", "Trash Mobs", "Tribute", "Unobtainable", "Unobtainable Tabards", "Vendors",
    "World Bosses", "World Epics", "World Spawn", "High Priest Shared loot", "Bug Trio", "Plans", "Boots, Gloves",
    "Bracers", "Card Game Tabards", "Helm, Chest, Legs", "Idols", "Librams", "Masks", "Totems", "Wands",
    "Shoulders, Belt", "Rare Fish", "Rare Fish Rewards", "Sells:", "Key", "Raid", "Heat 2+", "Heat 3 Only",
    "Hard Mode Mounts", "Various Spawn Locations", "Shared Loot", "Use Scroll on Blade", "%s killed last",
    "Timed Reward Chest %d", "AQ opening", "Tier %s Sets", "First Prize", "Ahn'Qiraj scarabs", "Ahn'Qiraj enchants",
}
# Where a game name is not an NPC: the kind by key. Chest-like and event words are "o" (objects, events).
# In both ZONES and OTHER: a zone that only the PvP folder names (classify needs OTHER there, the kind comes from ZONES).
ZONES = {"Darkspear Islands", "Dire Maul East", "Dire Maul North", "Dire Maul West", "Lower Blackrock Spire", "Upper Blackrock Spire",
         "The Molten Core", "Scarlet Monastery - Graveyard", "Gurubashi Arena", "Armory", "Cathedral", "Graveyard",
         "Library", "Servant Quarters", "West", "Ring of Law", "Auch"}
ITEMS = {"Badge of Justice", "Sunmote", "Box of Chocolates", "Gift of Adoration", "Darkstone Tablet", "Tablet of Will",
         "Overcharged Manacell", "Jordan's Smithing Hammer", "Unforged Rune Covered Breastplate", "Defias Gunpowder",
         "Firelands Embers", "The Book of Ur", "The Saga of Terokk", "Crowd Pummeler 9-60", "Cookie",
         "Sothos and Jarien's Heirlooms", "Lunar Festival Fireworks Pack", "Fel Steed / Shadow Charger"}
OTHER = {"Darkspear Islands", "Blood Moon", "The Opera Event", "Path of the Violet Assassin", "Path of the Violet Mage",
         "Path of the Violet Protector", "Path of the Violet Restorer", "Opera of Malediction", "Chess Event",
         "Elemental Invasions", "Scourge Invasion", "Stranglethorn Fishing Extravaganza", "Silithus Abyssal"}
OTHER_RE = re.compile(r"\b(Chest|Coffer|Cache|Strongbox|Urn|Safe|Pile|Waters|Supplies|Offerings|Hoard|Reliquary|Gift|"
                      r"Present|Egg|Envelope|Festival|Week|Winter Veil|Love is in|Noblegarden|Brewfest|Hallow's End|"
                      r"Harvest Festival)\b")
# Own words of the data folders' templates that are not game names even though their folder says so
MAYBE_OWN_FOLDERS_ONLY = set(DATA_FOLDERS)


GAME_NAME = {"n": "npc", "z": "zone", "i": "item", "o": "text", "f": "text", "c": "text"}


def game_kind(key):
    if key in ZONES:
        return "z"
    if key in ITEMS:
        return "i"
    if key in OTHER or OTHER_RE.search(key):
        return "o"
    return "n"


def classify(key, uses):
    """(class, detail) of an AL key; `uses` = [(folder name, context kind)] (alf_source.ctx_kind)."""
    if key in STAY:
        return "stay", STAY[key]
    for rx, why in STAY_RE:
        if re.search(rx, key):
            return "stay", why
    if key in OWN_IN_DATA:
        return "own", ""
    if uses and all(f in DATA_FOLDERS for f, _ in uses):
        kinds = {k for _, k in uses}
        if kinds <= GAME_CTX | {"o"} and not ("o" in kinds and re.search(r"%[sd]", key)):
            return "game", game_kind(key)
    if key in OTHER and uses and all(f in DATA_FOLDERS + ("AtlasLootClassic_PvP",) for f, _ in uses):
        return "game", game_kind(key)
    return "own", ""


# ── slots ──────────────────────────────────────────────────────────────────────────────────────

# Slots of the templates, by the English text of the key (one letter per slot, in order; a %d is always v).
# `python3 tools/alf_source.py slots` prints the ones nobody sorted yet.
# v value, f free name (kept as it is), n game name (the line stays English without its word), t our text,
# u English unit/suffix (the line stays English). One letter per slot, in order of the format.
SORTS = {
    "Received unexpected favourite list '%s' (expected '%s')": "ff",
    "Requesting favorite list from %s ...": "f",
    "Enter a note for %s": "n",
    "Command %s not found. Use '/al slash' for a full list of commands": "f",
    "Brutal %s": "n", "Savage %s": "n", "Conqueror's %s": "n", "Hateful %s": "n", "Deadly %s": "n",
    "Furious %s": "n", "Relentless %s": "n", "Wrathful %s": "n", "Heroes' %s": "n", "Valorous %s": "n",
    "Triumphant %s": "n", "Sanctified %s": "n", "Heroic Sanctified %s": "n",
    "%s will finish loading after combat.": "f",
    "Required module %s is currently disabled.": "f",
    "Required module %s is not installed.": "f",
    "Module %s is deactivated.": "f",
    "Module %s is not installed.": "f",
    "Added |cff00ff00%d|r items into list |cff00ff00%s|r.": "vf",
    "Always active for profile: |cff00ff00%s|r": "f",
    "Always marks items as favourite for profile |cff00ff00%s|r if enabled.": "f",
    "This loads the |cff999999%s|r module.": "f",
    "Reset position of the |cff33ff99\"%s\"|r window.": "f",
    "Tier %s Sets": "v", "Dungeon Set %s": "v", "%s Sets": "n",
    "'%s' Vendor": "n", "'%s %s' Vendor": "nn",
    "%s killed last": "n",
    "|cff33ff99Rank:|r %s": "v",
    "Season %s": "v",
    "Non Set '%s'": "n",
    "AtlasForever %s BiS for": "t",   # the phase word in its colour run ("|cFF00FF00Phase 1|r"): a literal of ours
    "All %d recipe%s in this category are hidden by your Tweaks settings (bind-on-pickup crafts, or items that "
    "need a profession you don't know).\nCheck %s and the BoP / profession options under Tweaks.": "vuf",  # recipe%s: "s"
    "AtlasLoot Forever Tweaks: %d recipe(s) whose item the client has no data for%s.": "vu",
}

_SORTS = {}


def _fill():
    for en, v in SORTS.items():
        _SORTS["Code." + H.djb2(en)] = v


_fill()


def sorts(key, en):
    return K.sorts_from(_SORTS, key, en)


# ── rows ───────────────────────────────────────────────────────────────────────────────────────

BOX = 22   # a tab or tile label in a fixed box: keep the UA at most this long (keys named below)
BOX_KEYS = set()


def keep(lk, en=""):
    """(kept, reason left out) for an AL key (the English is the key)."""
    en = en or lk
    if not en.strip():
        return False, "empty"
    if not K.LATIN_WORD.search(K.SPECIAL.sub("", en)):
        return False, "no words"
    return True, ""


def keep_literal(en):
    if en in LITERAL_STAY:
        return False, "stay"
    if len(en.strip()) < 3 or not K.LATIN_WORD.search(K.SPECIAL.sub("", en)):
        return False, "no words"
    return True, ""


def group_of(folders, literal):
    """Base group of a row: 1 core and Options, 2 data folders, 3 literals of the code."""
    if literal:
        return 3
    return 2 if all(f not in ("AtlasLootClassic", "AtlasLootClassic_Options") for f in folders) else 1


def note(lk, uses):
    out = []
    ds = sorted({u[0].replace("AtlasLootClassic", "core").replace("core_", "") for u in uses})
    out.append("in " + ", ".join(ds))
    if any(k == "D" for *_, k in uses):
        out.append("a difficulty name, copied into a table at load")
    if any(k == "C" for *_, k in uses):
        out.append("a group header, copied at load")
    return "; ".join(out)


def note_literal(en, where):
    f = where[0][0]
    if f.startswith("AtlasBIStooltips/ClassDataBase"):
        return "a spec word of the BiS tooltip (a game term: use the glossary word)"
    return "literal English in " + f.split("/", 1)[-1]


def split(rows):
    """Rows in review order, cut into two batches of about the same size: the core and Options words first, then the
    data folders', then the literals."""
    rows = sorted(rows, key=lambda r: (r[2], r[3][0][0], r[3][0][1], r[0]))
    half = -(-len(rows) // 2)
    return [(r[0], r[1], 1 if i < half else 2, r[3], r[4]) for i, r in enumerate(rows)]


def areas(rows):
    n = {}
    for _, _, b, *_ in rows:
        n[b] = n.get(b, 0) + 1
    return {b: ("core and Options, then data folders" if b == 1 else "data folders, then literals of the code")
            + f" ({c} texts)" for b, c in n.items()}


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
    if key in BOX_KEYS and len(ua) > BOX:
        problems.append(f"too long for its box: {len(ua)} > {BOX}")
    return problems
