"""OneForAll's half-translation check (halves.py): every real template of the installed addon (read at run time
by tools/ofa_source.py, never kept), sent through the module's own Words.Translate in a game with the stand-in,
UADD and UADD_OneForAll (flow_ofa.game). What each slot holds comes from the module's data (ns.SORT): f a free
name ("Quix"), t one of our texts (a capitalised one-word text of ours, picked from the installed addon at run time), v
and n a value. Run alone: python3 tools/harness/flow_ofa_halves.py
"""
import os
import re
import sys

import flow_ofa
import halves_mods

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import hashtext  # noqa: E402
import ofa_source  # noqa: E402
from flow import Check  # noqa: E402
from loader import txt  # noqa: E402

LINK = "|cff1eff00|Hitem:6948::::::::|h[Quix]|h|r"
ABILITY = "Bite"                     # a pet ability for a teach sentence's n slot, its Spell route stubbed below
TAUGHT = re.compile(r"(?:; teaches | and )([A-Z][A-Za-z' ]*?) (?:%s|\d+)")


def spell_stub(tps):
    """Lua that makes the Spell route know each ability its teach sentences name (Rares.lua): those in its old L
    keys ("...; teaches Claw %s.") and ABILITY, each a made-up Cyrillic word; any other name still unknown."""
    names = {ABILITY} | {n for tp in tps for n in TAUGHT.findall(tp["en"])}
    table = ", ".join(f'["{n}"] = true' for n in sorted(names) if '"' not in n and "\\" not in n)
    return ('local known = { ' + table + ' }\n'
            'UADD.UALL.Spell = function(n) if known[n] then return "Укус" end end').encode("utf-8")


# Its item tooltip's boss line (QoL.lua: L["Drops from:"] .. " " .. nameList(drops, 2), each entry "<boss> (<dungeon>)"
# from bossDrops; Joined.lua Drops): glued in code, so no L key holds it. Each boss through the Npc route, each place
# through Zone or Text; one made-up name in any slot keeps the whole line English. BOSS and PLACE: made-up names the
# stubbed routes know (DROPS_STUB), so the line fits.
BOSS, PLACE = "Gizmo Plonker", "Sprocket Vale"
DROPS = ["Drops from: %s (%s)", "Drops from: %s (%s), %s (%s)", "Drops from: %s (%s), %s (%s) +3"]
DROPS_STUB = ('local npc, zone = UADD.UALL.Npc, UADD.UALL.Zone\n'
              'UADD.UALL.Npc = function(n) if n == "' + BOSS + '" then return "Плонкач гаджетів" end '
              'return npc and npc(n) end\n'
              'UADD.UALL.Zone = function(n) if n == "' + PLACE + '" then return "Долина зубчиків" end '
              'return zone and zone(n) end').encode("utf-8")


def drops():
    """The boss line's templates, one per shape nameList builds (one entry, two, two and a count)."""
    return [halves_mods.tpl(f"code.drops.{i}", en, {}, {k: (BOSS if k % 2 else PLACE) for k in range(1, en.count("%s") + 1)})
            for i, en in enumerate(DROPS, 1)]


# Its quest share popup (UI/QuestShare.lua render and describe; Glued.lua Subtitled and Missing): glued in code, so no
# L key holds them. The subtitle's dungeon through the Zone route, only one of its own dungeons (SHARE_STUB makes PLACE
# one); the members' names free; each reply a text of ours. One made-up piece keeps the whole line English.
SHARE_STUB = b'OneForAll.DUNGEONS = { { name = "' + PLACE.encode() + b'" } }'
SHARE = [("%s: quests your group members can still accept.", {}, {1: PLACE}, {}),
         ("%s: test mode - nothing is shared.", {}, {1: PLACE}, {}),
         ("Missing for: %s", {1: halves_mods.NAME}, {}, {1: ", "}),
         ("Missing for: %s, %s (%s)   |cff9d9d9d%s: %s, %s: %s|r", {1: halves_mods.NAME, 2: halves_mods.NAME,
          4: halves_mods.NAME, 6: halves_mods.NAME}, {3: "busy", 5: "accepted", 7: "already done"}, {}),
         ("Shared. %s: %s", {1: halves_mods.NAME}, {2: "accepted"}, {}),
         # small joins of the same sweep (Glued.lua Piped, Tagged): each part ours whole or a number
         ("Bosses | %s", {}, {1: "12 recipes"}, {}),
         ("%s | 5", {}, {1: "Bosses"}, {}),
         ("Other users |cff9d9d9d(%s)|r", {}, {1: "only visible when online"}, {}),
         ("%s |cffffd200(3)|r", {}, {1: "Guild Games"}, {})]


def share():
    """The share popup's glued lines, one template per shape its code builds."""
    return [halves_mods.tpl(f"code.share.{i}", en, free, good, lists=lists)
            for i, (en, free, good, lists) in enumerate(SHARE, 1)]


# Its trainer window (UI/TrainerSpells.lua; Trained.lua): the title's class slot holds the game's class word (the
# glossary's class.*, CLASS); each row a spell (the Spell route: ABILITY) with its tails glued in code, so no L key
# holds them; the demon through the Npc route (BOSS, DROPS_STUB). One made-up piece keeps the whole line English.
CLASS = "Mage"
CLASS_TITLES = ("Class trainer - %s", "Class quests - %s", "Weapon skills - %s")
TRAINER = [("%s   |cff9d9d9dRank 3|r", {1: ABILITY}),
           (ABILITY + "   |cff9d9d9d%s|r", {1: "Rank 3"}),
           (ABILITY + "   |cff9d9d9dRank 3|r  |cff9d9d9d%s|r", {1: "(talent)"}),
           (ABILITY + "   |cff9d9d9dRank 4|r   |cff9d9d9d%s|r", {1: "12 TP"}),
           (ABILITY + "   |cff9d9d9dRank 1|r   |cffa38ad6%s|r", {1: BOSS})]


# Its player tooltip's spec line (GearScore.lua) and its map pin's dungeon line (MapLandmarks.lua), glued in code
# (PlayerTip.lua): the spec a tree of its talent data, the dungeon through the Zone route (PLACE). TIP_STUB: that tree, and
# a quest's title (BOSS again) through the Quest route.
TREE = "Affliction"
TIP = [("%s (40/11/0)", {1: TREE}), ("%s  |cffb0b0b013-18|r", {1: PLACE})]
TIP_STUB = ('OneForAll.TALENT_DATA = { [9] = { trees = { "' + TREE + '" } } }\n'
            'UADD.UALL.Quest = function(_, n) if n == "' + BOSS + '" then return "Хитке завдання" end end').encode("utf-8")
QUEST_SLOT = "Code.8156e1b5"            # its trainer row's quest line: its one n slot a quest's title


def tip():
    """The player tooltip's and the map pin's glued lines."""
    return [halves_mods.tpl(f"code.tip.{i}", en, {}, good) for i, (en, good) in enumerate(TIP, 1)]


# templates whose one slot is an NPC's name (Extras.lua Fly; Books.lua Four, its Library Books page)
NPC_SLOT = {"Code.7564be0e", "Code.01273e23"}
# Its 6.23.0 gear set questions (SetWords.lua): the item a link whose name the Item route knows (SETS_STUB)
SET_LINK = "|cff1eff00|Hitem:501::::::::|h[Sprocket Hat]|h|r"
SET_ASKS = {"Code.d1eae22c", "Code.6337c45d", "Code.64bb9d51", "Code.b092b4e2"}
# Its 6.11 gear sets (Sets.lua Named): a slot holds only a set the player has (SETS_STUB makes the free name one),
# its macro note "/ofa set <set>", its chat list the sets joined with ", ".
SETS_STUB = ('OneForAllCharDB = OneForAllCharDB or {} '
             'OneForAllCharDB.gearSets = { { name = "' + halves_mods.NAME + '" } }\n'
             'local item = UADD.UALL.Item\n'
             'UADD.UALL.Item = function(n, id) if n == "Sprocket Hat" then return "Капелюх зубчика" end '
             'return item and item(n, id) end').encode("utf-8")
SET_MACRO, SET_LIST = "Code.85d75b60", "Code.980fd4a0"


def trainer():
    """The trainer rows, one template per shape its code glues."""
    return [halves_mods.tpl(f"code.trainer.{i}", en, {}, good) for i, (en, good) in enumerate(TRAINER, 1)]


def our_word(rows, ours):
    """A one-word English text of the addon that has our Ukrainian, capitalised as the addon fills a t slot (a
    profession, a filter), or a link."""
    for key, en, *_ in rows:
        if re.fullmatch(r"[A-Z][a-z]{3,11}", en) and key in ours:
            return en
    return LINK


def templates(sorts, ours=()):
    """[tpl] for each real template; ([], why) when the addon is not installed. ours: the keys with our Ukrainian."""
    try:
        addon = ofa_source.addon_dir()
    except Exception:  # noqa: BLE001
        addon = None
    rows, why = ofa_source.source(addon) if addon else ([], "not installed")
    word, tps = our_word(rows, ours), []
    for key, en, *_ in rows:
        if not hashtext.is_template(en):
            continue
        s = sorts.get(key) or ""
        free = {i: halves_mods.NAME for i, c in enumerate(s, 1) if c == "f"}
        good = {i: word for i, c in enumerate(s, 1) if c == "t"}
        if en in ofa_source.R.TEACH:       # "...; teaches %s %s.": each n slot an ability (Rares.lua, the Spell route)
            good.update({i: ABILITY for i, c in enumerate(s, 1) if c == "n"})
        if en in CLASS_TITLES:             # "Class trainer - %s": its n slot a class (Trained.lua, the glossary)
            good.update({1: CLASS})
        if key in NPC_SLOT or key == QUEST_SLOT:                # its flight reminder: the flight master (Extras.lua, the Npc route: BOSS)
            good.update({1: BOSS})
        if key in SET_ASKS:
            good.update({1: SET_LINK})
        if key == SET_MACRO:
            free = {1: "/ofa set " + halves_mods.NAME}
        tps.append(halves_mods.tpl(key, en, free, good, sorts=s, **({"lists": {1: ", "}} if key == SET_LIST else {})))
    return tps, why


def run_checks():
    checks = []

    def check(name, ok, detail=""):
        checks.append(Check("ofah: " + name, bool(ok), str(detail)))
    if not flow_ofa.module_there():
        halves_mods.ofa(check, None, [], "skipped: " + flow_ofa.MODULE + " folder missing")
        return checks, {}
    c, _, _ = flow_ofa.game()
    ns = c.H.ns.UADD_OneForAll
    sorts = {txt(k): txt(v) for k, v in ns.SORT.items() if isinstance(v, (str, bytes))}
    tps, why = templates(sorts, {txt(k) for k in ns.OFA.keys()})
    c.lua.execute(spell_stub(tps))
    c.lua.execute(DROPS_STUB)
    c.lua.execute(SHARE_STUB)
    c.lua.execute(SETS_STUB)
    c.lua.execute(TIP_STUB)
    ns.Words.Forget()
    if tps:
        tps += drops() + share() + trainer() + tip()
    halves_mods.ofa(check, ns.Words, tps, "" if tps else halves_mods.SKIP)
    return checks, {"templates": len(tps), "source": why if not tps else ""}


if __name__ == "__main__":
    cs, fs = run_checks()
    for x in cs:
        print(("PASS  " if x.ok else "FAIL  ") + x.name + (f"  [{str(x.detail)[:400]}]" if not x.ok else ""))
    print(fs)
    print(f"{sum(x.ok for x in cs)}/{len(cs)} ok")
    sys.exit(0 if all(x.ok for x in cs) else 1)
