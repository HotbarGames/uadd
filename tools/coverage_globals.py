#!/usr/bin/env python3
"""The game's own words an addon draws (OVERVIEW, SHOW_MAP): none may be parked where nobody looks (lesson 1 again).

tools/coverage_allow.py's gate saw Questie's 55 game globals, but they lay in tools/coverage_todo/UADD_Questie.txt as
"old gaps", which it only counts in a note; --seed parks a new module's the same way. The owner met them in the game
(2026-12-27). So here:

  todo    a game global (G.<NAME>) in a module's coverage_todo fails, unless OLD counts it. OLD may only go down: fewer
          than it says fails too, until the number here is lowered. A module not in OLD has 0. The way out: translate it
          on the addon's own frames (UADD_Questie/GameWords.lua), STAY it, or ALLOW it with a reason.
  built   a global whose name the addon builds or reaches another way, which tools/scan_addon.py cannot see:
          _G["ITEM_QUALITY" .. n .. "_DESC"], GetText("FACTION_STANDING_LABEL" .. id), HelpTip.ButtonStyle.GotIt.
          The module's code has to name it (its start), or DONE says where it is handled; the old ones are in OLD_BUILT.

  python3 tools/coverage_globals.py [--list]     the check alone (check_repo.py runs it: tools/check_gates.py)
Test: python3 -m unittest tools.test_coverage_globals
"""
import os
import re
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import coverage_allow as CA  # noqa: E402

# Game globals parked in tools/coverage_todo on 2026-12-27, per module. Lower a number when its list gets shorter.
OLD = {
    "UADD_AtlasLoot": 51, "UADD_Attune": 4, "UADD_Auctionator": 3, "UADD_AutoPotion": 1, "UADD_Baganator": 49,
    "UADD_Bagnon": 76, "UADD_BigWigs": 3, "UADD_BugSack": 2, "UADD_DBM": 44, "UADD_DeleteCheapestItem": 5,
    "UADD_Details": 93, "UADD_DialogueUI": 29, "UADD_DungeonJournal": 11, "UADD_EllesmereUI": 40, "UADD_FitCraft": 6,
    "UADD_ForeverXPBar": 1, "UADD_GatherMate2": 2, "UADD_GearQuestForever": 10, "UADD_LayerSwap": 7,
    "UADD_LeatrixMaps": 1, "UADD_LeatrixPlus": 48, "UADD_LeatrixSounds": 4, "UADD_LiminalPassage": 4,
    "UADD_LiteMount": 109, "UADD_LootTriage": 5, "UADD_Mastercraft": 13, "UADD_OneForAll": 30, "UADD_OpenMap": 18,
    "UADD_Pawn": 145, "UADD_Plater": 13, "UADD_RareScanner": 5, "UADD_RoadToSixty": 18, "UADD_ShortestPathForever": 5,
    "UADD_SpeedyAutoLoot": 3, "UADD_SpellActivationOverlay": 40, "UADD_Syndicator": 29, "UADD_TellMeWhen": 86,
    "UADD_TomTom": 8, "UADD_WaypointUI": 6, "UADD_WhatsTraining": 17, "UADD_WoWFitness": 10,
    "UADD_WoWForeverFitness": 10,
}

# Built names of 2026-12-27 their module's code does not name: old gaps, as OLD. A gone one must leave the list.
OLD_BUILT = {
    "UADD_AtlasLoot": ["FACTION_STANDING_LABEL"],
    "UADD_Auctionator": ["EXPANSION_NAME", "ITEM_QUALITY"],
    "UADD_Baganator": ["ITEM_QUALITY"],
    "UADD_DBM": ["EXPANSION_NAME"],
    "UADD_Details": ["EXPANSION_NAME"],
    "UADD_DialogueUI": ["FACTION_STANDING_LABEL"],
    "UADD_DungeonJournal": ["LOOT_ROLL_"],
    "UADD_EllesmereUI": ["FACTION_", "RAID_TARGET_"],
    "UADD_LeatrixPlus": ["EXPANSION_NAME", "FACTION_STANDING_LABEL", "ITEM_QUALITY"],
    "UADD_LiteMount": ["BATTLE_PET_SOURCE_", "EXPANSION_NAME"],
    "UADD_OneForAll": ["RAID_TARGET_", "SPELL_STAT"],
    "UADD_RoadToSixty": ["ACTION_ENVIRONMENTAL_DAMAGE_", "FACTION_", "FACTION_STANDING_LABEL"],
    "UADD_SpellActivationOverlay": ["EXPANSION_NAME"],
    "UADD_Syndicator": ["ITEM_MOD_", "ITEM_QUALITY", "RESISTANCE"],
    "UADD_TellMeWhen": ["ACTION_ENVIRONMENTAL_DAMAGE_", "COMBAT_TEXT_RUNE_", "LOSS_OF_CONTROL_DISPLAY_", "RAID_TARGET_",
                        "SPELL_POWER_", "WEEKDAY_"],
    "UADD_WhatsTraining": ["FACTION_STANDING_LABEL"],
    "UADD_Wuber": ["CHAT_"],
}

# Handled without the name in our code: where.
DONE = {
    "UADD_Questie": {
        "FACTION_STANDING_LABEL": "GameNames.lua STANDING, HERS: the glossary's word by the standing's number",
        "HELP_TIP_BUTTON_GOT_IT": "GameWords.lua GAME, GameHints.lua"},
}

BUILT = re.compile(r'(?:\bGetText\(|\b_G\[|\bgetglobal\()\s*"([A-Z][A-Z_]*[A-Z_])"\s*\.\.')
STYLE = re.compile(r"\bButtonStyle\.(GotIt|Okay|Next)\b")
STYLES = {"GotIt": "HELP_TIP_BUTTON_GOT_IT", "Okay": "OKAY", "Next": "NEXT"}
# Not a text on the screen: a command, a key binding's or a frame's name, an enum, a chat pattern.
NOT_TEXT = re.compile(r"^(SLASH_|BINDING_|LE_|EMOTE|KEY_|BUTTON_|ADDON_|DRUNK_|NUM_)")
LIBS = re.compile(r"/(libs?|externallibs|packages)/", re.I)


def todo_problems(todo_dir=None, old=None):
    old = OLD if old is None else old
    base = Path(todo_dir) if todo_dir else CA.TODO_DIR
    out, have = [], {}
    for p in sorted(base.glob("UADD_*.txt")):
        have[p.stem] = sorted(k for k in CA.todo(p.stem, base) if k.startswith("G."))
    for mod in sorted(set(have) | set(old)):
        n, was = len(have.get(mod, [])), old.get(mod, 0)
        if n > was:
            out.append("coverage: %s: %d game words parked in tools/coverage_todo, %d allowed (lesson 1 again): %s: translate "
                       "each on the addon's own frames, STAY it, or ALLOW it with a reason (tools/coverage_allow.py)" % (
                           mod, n, was, " ".join(have[mod][:8]) + (" ..." if n > 8 else "")))
        elif n < was:
            out.append("coverage: %s: %d game words parked now: lower OLD in tools/coverage_globals.py from %d" % (mod, n, was))
    return out


def built_in(folder):
    """{global or the start of its name: file:line} of one addon folder, its libraries left out."""
    out = {}
    for p in sorted(Path(folder).rglob("*.lua")):
        rel = p.relative_to(folder).as_posix()
        if LIBS.search("/" + rel):
            continue
        text = p.read_text(encoding="utf-8", errors="replace")
        if "ButtonStyle" not in text and not BUILT.search(text):
            continue
        for n, line in enumerate(text.splitlines(), 1):
            code = line.split("--", 1)[0]
            for name in BUILT.findall(code) + [STYLES[s] for s in STYLE.findall(code)]:
                if not NOT_TEXT.search(name):
                    out.setdefault(name, "%s:%d" % (rel, n))
    return out


def built_problems(modules, root=None, old=None, done=None):
    """modules: {module: [its addon folders, as paths]}."""
    old, done = OLD_BUILT if old is None else old, DONE if done is None else done
    root = Path(root or HERE.parent)
    out = []
    for mod, folders in sorted(modules.items()):
        ours = "\n".join(p.read_text(encoding="utf-8", errors="replace") for p in sorted((root / mod).rglob("*.lua")))
        found = {}
        for f in folders:
            for name, where in built_in(f).items():
                found.setdefault(name, "%s/%s" % (Path(f).name, where))
        gap = {n for n in found if n not in ours and n not in done.get(mod, {})}
        for n in sorted(gap - set(old.get(mod, ()))):
            out.append("coverage: %s: new built game word %s at %s: translate it, or name it in tools/coverage_globals.DONE "
                       "with where (lesson 1 again)" % (mod, n, found[n]))
        for n in sorted(set(old.get(mod, ())) - gap):
            out.append("coverage: %s: built game word %s is no gap any more: remove it from OLD_BUILT" % (mod, n))
        for n in sorted(set(done.get(mod, {})) - set(found)):
            out.append("coverage: %s: the addon has no built game word %s any more: remove it from DONE" % (mod, n))
    return out


def gate(root):
    """(problems, notes) for tools/check_gates.py; only in this repo (a test's fake repo has no modules)."""
    if os.path.realpath(root) != os.path.realpath(HERE.parent):
        return [], []
    import coverage_src as SRC
    base, notes, there = SRC.addons_root(), [], {}
    addons = SRC.module_addons()
    for mod in CA.checked_modules(root)[0]:
        missing = [a for a in addons[mod] if not (base / a).is_dir()]
        if missing:
            notes.append("coverage: NOT CHECKED %s for built game words: %s not in %s" % (mod, " ".join(missing), base))
        else:
            there[mod] = [base / a for a in addons[mod]]
    return todo_problems() + built_problems(there, root), notes


def main(argv):
    if argv not in ([], ["--list"]):
        print("unknown argument(s) %s: use --list" % argv)
        return 2
    if argv:                                        # what stands in the two old lists' place today
        for p in sorted(CA.TODO_DIR.glob("UADD_*.txt")):
            n = sum(k.startswith("G.") for k in CA.todo(p.stem))
            if n:
                print("todo  %s %d" % (p.stem, n))
    problems, notes = gate(str(HERE.parent))
    print("\n".join(notes + problems + ["coverage globals: %d problem(s)" % len(problems)]))
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
