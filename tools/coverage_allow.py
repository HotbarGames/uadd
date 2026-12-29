#!/usr/bin/env python3
"""The coverage gate (tools/check_repo.py runs it): a text a module's addon can show that our module neither
translates nor keeps English on purpose (a GAP of tools/coverage_list.py) fails, unless it is allowed here.

Each allowed GAP has a reason, never a bare snapshot (a snapshot list would have hidden every past miss):
  ALLOW[module][key] = "<reason>: why"   reason one of REASONS
  tools/coverage_todo/<module>.txt       the old gaps of 2026-12-18 (reason "todo"): a to-do list, one key each
A GAP in neither fails ("new GAP"); an entry whose GAP is gone fails too ("stale": --prune drops todo ones).
The todo count per module is a note. A module whose addon is not where tools/addons_path.py points is a named
skip (lesson 63); a WIP module (tools/wip.py) is left out like the other checks do.

Keys hold no English (CLAUDE.md "Other addons' texts"): G.<GLOBAL>, L.<CAPS_KEY>, K.<CAPS_KEY>, else a hash:
L#<djb2 of the locale key>, K#<djb2 of the code key>, #<djb2 of the English>.

  python3 tools/coverage_allow.py             the gate alone, with its time
  python3 tools/coverage_allow.py --seed X    add module X's GAPs of today to its todo file (a new module)
  python3 tools/coverage_allow.py --prune [X] drop todo keys whose GAP is gone or allowed by now (of module X only)
`python3 tools/coverage_list.py --list X` shows each GAP's English (stdout). Test: tools/test_coverage_list.py
"""
import os
import re
import sys
import time
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import hashtext  # noqa: E402

REASONS = {"not-shown", "dev", "retail-only", "brand", "news", "todo"}
TODO_DIR = HERE / "coverage_todo"
CAPS = re.compile(r"^[A-Z][A-Z0-9_]*$")

ALLOW = {
    # "UADD_X": {"G.SOME_GLOBAL": "retail-only: the frame that shows it is mainline only"},
    "UADD_DialogueUI": {
        "G.ELITE": "not-shown: its elite tag asks C_QuestLog.IsEliteQuest, not in this game yet (its own comment, 2026-12-21)"},
    "UADD_BetterBlizzFrames": {
        **{"G." + g: "not-shown: a pattern it finds the game's own chat message by, to hide it (chatFrame.lua:35-82)"
           for g in ("ERR_ACTIVATE_SOULBIND_S ERR_LEARN_PASSIVE_S ERR_LEARN_ABILITY_S ERR_LEARN_SPELL_S ERR_SPELL_UNLEARNED_S "
                     "ERR_PARTY_CONVERTED_TO_RAID ERR_RAID_DIFFICULTY_CHANGED_S ERR_LEGACY_RAID_DIFFICULTY_CHANGED_S "
                     "ERR_INSTANCE_GROUP_ADDED_S ERR_INSTANCE_GROUP_REMOVED_S ERR_UNINVITE_YOU ERR_GROUP_DISBANDED "
                     "ERR_SOLO_JOIN_TRAINING_GROUND ERR_SOLO_JOIN_BATTLEGROUND_S ERR_SOLO_JOIN_BATTLEGROUND_SPEC_S "
                     "ERR_JOIN_SINGLE_SCENARIO_S ERR_LFG_ROLE_CHECK_INITIATED ERR_INSTANCE_GROUP_JOINED_WITH_PARTY "
                     "ERR_CROSS_FACTION_GROUP_JOINED ERR_NOT_IN_GROUP ERR_LFG_JOINED_QUEUE ERR_DUNGEON_DIFFICULTY_CHANGED_S "
                     "ERR_LOOT_SPEC_CHANGED_S ERR_BG_PLAYER_JOINED_SS ERR_PLAYERLIST_JOINED_BATTLE ERR_PLAYERS_JOINED_BATTLE_D "
                     "DURABILITYDAMAGE_DEATH CHAT_YELL_UNKNOWN_FEMALE CHAT_YELL_UNKNOWN CHAT_EMOTE_UNKNOWN "
                     "CHAT_SAY_UNKNOWN").split()},
        **{g: "not-shown: a word it looks for in the game's own tooltip lines, to colour them (colorTooltips.lua:158, 200)"
           for g in ("G.LEVEL", "G.PLAYER")},
        **{g: "not-shown: a table it finds a class token by its name in (BetterBlizzFrames.lua:1796)"
           for g in ("G.LOCALIZED_CLASS_NAMES_MALE", "G.LOCALIZED_CLASS_NAMES_FEMALE")},
        "G.ERR_PARTY_LFG_BOOT_NOT_ELIGIBLE_S": "not-shown: a pattern it lets the game's own error through by (hideFrames.lua:1519)",
        "G.UNIT_FRAME_SHOW_HEALTH_ONLY": "not-shown: a yes or no of the game (bigPlayerHealthbar.lua:253)",
        "G.EXHAUSTION_TICK_OFFSET_Y": "not-shown: a number, an offset (xpBarTexture.lua:386)",
        "G.BBP": "not-shown: another addon's table (auras.lua:2942)",
        **{"G.%s_KEY_TEXT" % k: "not-shown: a key's name it finds a short form by (actionBarTweaks.lua:855)"
           for k in ("SHIFT", "CTRL", "ALT", "META")},
        **{g: "not-shown: it only puts the game's own word back on the game's own frame (%s)" % w for g, w in (
            ("G.LEAVE_QUEUE", "queueTimer.lua:238"), ("G.INTERRUPTED", "castbar.lua:729"),
            ("G.PVP_ENABLED", "colorTooltips.lua:357"), ("G.SEARCH", "settingsSearch.lua:1140"))}},
    "UADD_EllesmereUI": {
        **{"G.%s_AMOUNT_SYMBOL" % k: "not-shown: only in the game's Colorblind Mode; its price box reads the same letter back"
           for k in ("GOLD", "SILVER", "COPPER")}},
    "UADD_RareScanner": {
        "G.TSM_API": "not-shown: another addon's table, asked for a price (RSLootTooltip.lua)",
        "G.ERR_DECLINE_GROUP_S": "not-shown: a pattern it matches a system message with (RSWanted.lua)",
        "#005973f2": "brand: the two letters every site uses for an NPC's number (RSCustomNpcImportOptions.lua)",
        "#23aa0839": "brand: the addon's own name, for its own icon (RSDesignerButtonOptions.lua)",
        "#45cdf4b7": "brand: a sample alert's title, a game place no source has (RSDesignerMixin.lua)",
        **{k: "not-shown: only number slots and a mark, no word (RSButtonSkin.lua)" for k in ("#0ad42dc6", "#0b876ef9")},
        **{k: "brand: a border named after the expansion or the game's own art (RSDesignerControls.lua)"
           for k in ("#42a2be52", "#9c8004fe")},
        "G.TOY": "not-shown: a line it looks for in the game's own item tooltip (RSLoot.lua)",
        **{g: "not-shown: a texture corner number passed to SetVertexOffset (RSOverlayZone.lua), never a text"
           for g in ("G.UPPER_LEFT_VERTEX", "G.LOWER_LEFT_VERTEX", "G.UPPER_RIGHT_VERTEX", "G.LOWER_RIGHT_VERTEX")}},
    "UADD_GearQuestForever": {
        "G.ERR_CHAT_PLAYER_NOT_FOUND_S": "not-shown: a pattern it matches a system message with (PlayerScore.lua)",
        **{g: "not-shown: a combat rating index passed to GetCombatRating (Log.lua hit rating), never a text"
           for g in ("G.CR_HIT_SPELL", "G.CR_HIT_RANGED", "G.CR_HIT_MELEE")}},
    "UADD_PriceHead": {
        "G.ITEM_CONJURED": "not-shown: a line it looks for in the game's own item tooltip (Holdings.lua)",
        "G.ATTACHMENTS_MAX_RECEIVE": "not-shown: a number, how many mail slots to read (Holdings.lua)",
        **{g: "not-shown: a pattern it compares a mail's subject with (Ledger.lua), never drawn"
           for g in ("G.AUCTION_EXPIRED_MAIL_SUBJECT", "G.AUCTION_REMOVED_MAIL_SUBJECT",
                     "G.AUCTION_SOLD_MAIL_SUBJECT", "G.AUCTION_WON_MAIL_SUBJECT")}},
    "UADD_Mastercraft": {
        **{k: "not-shown: a field of a frame table named L or a key suffix, not a locale text" for k in (
            "L.SIDE_ICON", "L#0feb2be2", "L#ebfa58f1", "L#f411a9aa", "L#047a87c3",
            "L#106148fe", "L#82460324", "L#ba772698",
            "L#7c94cda8", "L#7c9ffb3a", "L#7c95205f", "L#0f234587", "L#7c9e5671", "L#103dc58d", "L#107e57ef",
            "L#7c9bf101", "L#10a35204")},
        "G.BNET_CLIENT_WOW": "not-shown: the game client's code, compared with a friend's (Crafters.lua)",
        "G.ITEM_OPENABLE": "not-shown: a line it looks for in the game's own tooltip (Tooltip.lua)"},
    "UADD_DungeonJournal": {
        "#f1c1fb16": "news: a note by the new arrow button, shown once in all (MapPath.lua routeArrowNoteSeen)",
        "G.LOOTFRAME_NUMBUTTONS": "not-shown: a number, how many loot rows (BossSummon.lua)",
        "G.QUEST_MONSTERS_KILLED": "not-shown: a pattern it reads a quest's own line with (QuestText.lua)",
        "G.ERR_TAXINOSUCHPATH": "not-shown: compared with the game's own error, to try the flight again (RouteAuto.lua)"},
    "UADD_LeatrixPlus": {
        **{"G.INVTYPE_" + k: "not-shown: a slot whose items have no durability (its list drops them)"
           for k in ("BODY", "CLOAK", "FINGER", "NECK", "TABARD", "TRINKET")},
        "G.RECENT_ALLY_LABEL": "not-shown: a line it looks for in the game's own tooltip, to hide it"},
    "UADD_LeatrixMaps": {
        **{k: "not-shown: a row of map data its code splits (Leatrix_Maps_Caves.lua)"
           for k in ("#16d82f0c", "#9bc23b20", "#f85f1add")},
        **{k: "not-shown: a kind of map or pin its code compares, never drawn"
           for k in ("#0e64254d", "#09000a37", "#7c905061", "#d453bf9b", "#7c837924")},
        **{k: "news: a notice on the map about a new version, until it is closed for good"
           for k in ("#756828aa", "#d6d330e3", "#2f6aabdb", "#70a3e0a7", "#bc1554a7", "#a5d63e44", "#4b3706e5")},
        "G.WORLD_MAP_CURSOR_COORDS_INTEGER": "not-shown: two numbers, no words"},
    "UADD_Questie": {
        "#0002b5c5": "not-shown: a single space, a locale entry with no words (Generics.lua)",
        "G.DBM": "not-shown: another addon's table, not a text",
        "G.DONE": "not-shown: the rune tutorial's button (ShowRunes.lua), Season of Discovery only",
        "G.QUEST_WATCH_POPUP_CLICK_TO_COMPLETE": "retail-only: an auto-complete quest's box (AutoCompleteFrame.lua)",
        "G.RETRIEVING_ITEM_INFO": "not-shown: a moment in an item name's place, until the item loads (TrackerRecipes.lua)",
        **{g: "not-shown: the English is read, U.DateUk puts our date in its place (GameWords.lua)"
           for g in ("G.CALENDAR_FULLDATE_MONTH_NAMES", "G.CALENDAR_WEEKDAY_NAMES")},
        **{g: "not-shown: Questie only puts the game window's own title back (QuestieCoordinates.lua)"
           for g in ("G.MAP_AND_QUEST_LOG", "G.WORLD_MAP")},
        **{g: "not-shown: a pattern it reads the game's own message with"
           for g in ("G.ERR_QUEST_ACCEPTED_S", "G.ERR_QUEST_COMPLETE_S", "G.FACTION_STANDING_CHANGED", "G.LOOT_ITEM_SELF",
                     "G.LOOT_ITEM_BONUS_ROLL_SELF", "G.LOOT_ITEM_CREATED_SELF", "G.LOOT_ITEM_PUSHED_SELF")},
        **{g: "not-shown: a number" for g in (
            "G.HBD_PINS_WORLDMAP_SHOW_WORLD", "G.QUEST_WATCH_NO_EXPIRE", "G.UPPER_LEFT_VERTEX", "G.LOWER_LEFT_VERTEX",
            "G.UPPER_RIGHT_VERTEX", "G.LOWER_RIGHT_VERTEX")}},
    "UADD_ShortestPathForever": {
        **{k: "dev: a line of the bug report's copy text, for its author (Core/Report.lua)" for k in ("L#cb4a7bf1", "L#f5840ac6")},
        **{k: "news: a What's New line, no other file shows it (lesson 43)" for k in ("L#95f2f71d", "L#899827c1")},
        "L#4f5d108e": "brand: the addon's own name (UI/Broker.lua)"},
    "UADD_Wuber": {
        "G.ERR_CHAT_PLAYER_NOT_FOUND_S": "not-shown: a pattern it matches a system message with (Drive/Bell.lua)",
        "#ed53b31d": "not-shown: the names of a request's own fields (Drive/Queue.lua)",
        "G.WIDE": "not-shown: a function's parameter, a table of sizes (UI/Settings/Pages.lua), not a game text"},
}

# An empty source never passes silently (lesson 63). A folder of which tools/coverage_src.py reads 0 texts fails,
# unless it is the main folder and the module's extractor gave rows, or it is listed here with why (a named skip:
# "NOT CHECKED" note). A listed folder that gives texts now fails too ("stale").
_NO_OWN = "0 texts read: no game global and no enUS locale table of its own; its texts are not checked here"
EMPTY = {"BigWigs_Core": _NO_OWN, "BigWigs_Options": _NO_OWN,
         "Bagnon_Config": _NO_OWN, "DBM-StatusBarTimers": _NO_OWN, "Scrap_Config": _NO_OWN,
         "Scrap_Window": _NO_OWN, "TellMeWhen_Options": _NO_OWN}
# UADD_* modules the gate leaves out on purpose, with why (any other module without a source list fails).
OUT = {}


def folder_problems(folders, empty=None):
    """(problems, notes, modules with a folder not read) for {module: {folder: n or None, "code": n}}."""
    empty = EMPTY if empty is None else empty
    problems, notes, partial = [], [], set()
    for mod, fc in sorted(folders.items()):
        if not sum(n or 0 for n in fc.values()):
            problems.append("coverage: %s: no text read at all (an empty source is no pass, lesson 63)" % mod)
        for a, n in sorted((a, n) for a, n in fc.items() if a != "code"):
            main = a == next(iter(k for k in fc if k != "code"), None)
            if n is None:
                partial.add(mod)
                notes.append("coverage: NOT CHECKED %s/%s: not where tools/addons_path.py points (its stale "
                             "entries are not judged)" % (mod, a))
            elif n == 0 and a in empty:
                notes.append("coverage: NOT CHECKED %s/%s: %s" % (mod, a, empty[a]))
            elif n == 0 and not (main and fc.get("code")):
                problems.append("coverage: %s: 0 texts read from %s: fix tools/coverage_src.py, or list it in "
                                "tools/coverage_allow.EMPTY with why" % (mod, a))
            elif n and a in empty:
                problems.append("coverage: %s: %s gives %d texts now: remove it from EMPTY" % (mod, a, n))
    return problems, notes, partial


def key(kind, k, en):
    if kind == "global":
        return "G." + k
    if kind == "locale":
        return "L." + k if CAPS.match(k) else "L#" + hashtext.djb2(k)
    if en:
        return "#" + hashtext.djb2(en)
    return "K." + str(k) if CAPS.match(str(k)) else "K#" + hashtext.djb2(str(k))


def gaps(rows):
    """{key: first GAP row} of one module's rows."""
    out = {}
    for r in rows:
        if r[4] == "GAP":
            out.setdefault(key(r[0], r[1], r[2]), r)
    return out


def todo(mod, base=None):
    p = (base or TODO_DIR) / (mod + ".txt")
    return set(p.read_text(encoding="utf-8").split()) if p.is_file() else set()


def write_todo(mod, keys, base=None):
    base = base or TODO_DIR
    p = base / (mod + ".txt")
    if not keys:
        if p.is_file():
            p.unlink()
        return
    base.mkdir(exist_ok=True)
    lines, cur = [], ""
    for k in sorted(keys):
        if cur and len(cur) + len(k) + 1 > 110:
            lines.append(cur)
            cur = ""
        cur = (cur + " " + k).strip()
    p.write_text("\n".join(lines + [cur]) + "\n", encoding="utf-8")


def judge(got, skipped, allow=None, todo_base=None, folders=None, empty=None):
    """(problems, notes) for {module: rows} and {module: why not checked} (and the folders' counts of collect)."""
    allow = ALLOW if allow is None else allow
    problems, notes, partial = folder_problems(folders or {}, empty)
    counts = {}
    for mod, entries in sorted(allow.items()):
        for k, why in sorted(entries.items()):
            if why.split(":")[0].strip() not in REASONS - {"todo"}:
                problems.append("coverage: %s %s: reason %r is not one of %s (todo goes in %s)" % (
                    mod, k, why, sorted(REASONS - {"todo"}), TODO_DIR.name))
    for mod, rows in sorted(got.items()):
        g, own, td = gaps(rows), allow.get(mod, {}), todo(mod, todo_base)
        for k, r in sorted(g.items()):
            if k not in own and k not in td:
                problems.append("coverage: %s: new GAP %s %s at %s (python3 tools/coverage_list.py --list %s shows "
                                "it): translate it, STAY it with a reason, or ALLOW it in tools/coverage_allow.py"
                                % (mod, r[0], k, r[3], mod))
        for k in sorted((set(own) | td) - set(g)) if mod not in partial else []:
            problems.append("coverage: %s: stale %s (no GAP any more): remove it%s" % (
                mod, k, " (python3 tools/coverage_allow.py --prune)" if k in td else " from ALLOW"))
        counts[mod] = len(td & set(g))
    for mod, why in sorted(skipped.items()):
        notes.append("coverage: NOT CHECKED %s: %s" % (mod, why))
    top = sorted(((n, m) for m, n in counts.items() if n), reverse=True)
    if top:
        notes.append("coverage: todo %d in %d modules: %s" % (sum(n for n, _ in top), len(top),
                                                          " ".join("%s=%d" % (m[5:], n) for n, m in top)))
    return problems, notes


def checked_modules(root):
    """The module folders the gate checks: on disk in root, not WIP, with a source list."""
    import coverage_src as SRC
    import wip
    have = {p.name for p in Path(root).glob("UADD_*") if (p / (p.name + ".toc")).is_file()}
    have -= set(wip.wip_modules(root)) | set(OUT)
    known = SRC.module_addons()
    return sorted(have & set(known)), sorted(have - set(known))


def gate(root):
    """(problems, notes) for check_repo.py. Only for this repo (a fake repo of a test has no modules here)."""
    if os.path.realpath(root) != os.path.realpath(HERE.parent):
        return [], []
    import coverage_list as CL
    mods, unknown = checked_modules(root)
    problems = ["coverage: %s has no source list: add it to tools/drift_sources.MODULES (or coverage_src.ALSO)"
                % m for m in unknown]
    if not mods:
        return problems, []
    folders = {}
    got, skipped = CL.collect(mods, folders=folders)
    p, n = judge(got, skipped, folders=folders)
    problems += ["coverage: OUT %s: %s is not a module folder" % (m, m) for m in OUT if not (Path(root) / m).is_dir()]
    return problems + p, n + ["coverage: OUT %s: %s" % kv for kv in sorted(OUT.items())]


def main(argv):
    root = str(HERE.parent)
    if argv[:1] in (["--seed"], ["--prune"]):
        import coverage_list as CL
        mods = argv[1:] or (checked_modules(root)[0] if argv[0] == "--prune" else [])
        if argv[0] == "--seed" and not mods:
            print("--seed needs the module(s) to seed, e.g. --seed UADD_X")
            return 2
        got, skipped = CL.collect(mods)
        for mod, rows in sorted(got.items()):
            g = set(gaps(rows))
            g -= set(ALLOW.get(mod, {}))            # allowed with a reason: no to-do any more
            keys = todo(mod) | g if argv[0] == "--seed" else todo(mod) & g
            write_todo(mod, keys)
            print("%s: %d todo" % (mod, len(keys)))
        for mod, why in sorted(skipped.items()):
            print("%s NOT CHECKED: %s" % (mod, why))
        return 0
    if argv:
        print("unknown argument(s) %s: use --seed <module> or --prune" % argv)
        return 2
    t0 = time.time()
    problems, notes = gate(root)
    for line in notes + problems:
        print(line)
    print("coverage gate: %d problem(s), %.1fs" % (len(problems), time.time() - t0))
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
