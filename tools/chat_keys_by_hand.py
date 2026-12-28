"""Printed keys found WITHOUT the reader (tools/chat_key_reader.py), to check the lists it makes: a list and a test that
share one blind reader agree about what it does not see (RareScanner's logger, docs/LESSONS18.md lesson 114).

  * PINS: keys seen printed by reading each addon's code; for most of them the way to the chat has a turn in it.
  * straight(module): the keys that stand on the line of a call in CALLS, by a plain search of the addon's files.
Standard library only; reads the addons (tools/addons_path.py), writes nothing.
"""
import re
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import addons_path  # noqa: E402

# module -> keys, or hashes of them where its ChatKeys.lua holds hashes.
PINS = {
    "Bagnon": ("CmdShowBank", "UpgradeError", "SkinError"),
    "BugSack": ("b5429fca",),                                                    # after the sack is emptied
    "DungeonJournal": ("MAP_MARKER_REMOVED", "MINIMAP_HIDDEN", "RPG_UNLOCKED_MSG", "MAP_MARKED"),
    "EllesmereUI": ("33db5ff2", "b16c42c3"),                                     # its PrintError
    "ForeverQuestPins": ("on", "Show trivial quests", "Quest tracking is unavailable in combat."),
    "GatherMate2": ("ffe91014",),                                                # the cleanup's end
    "LiteMount": ("LM_SUMMON_CHAT_MESSAGE", "LM_ERR_BAD_RULE"),
    "OpenMap": ("The map is off.",),
    "Pawn": ("ImportScaleAlreadyExistsMessage",),
    "RareScanner": ("CMD_DISABLE_ALERTS", "WANTED_HOST_NOBODY", "MAP_ROUTES_NOT_ENOUGH_RARES", "TELEMETRY_NO_DATA",
                    "WANTED_POPUP_REJECTION_GROUP_FULL", "WANTED_POPUP_COMBAT_HINT", "DUNGEON_RARE_CANDIDATES",
                    "CUSTOM_NPC_ERROR1_NPCID", "CUSTOM_NPC_IMPORT_OK"),
    "Scrap": ("Added", "Destroyed"),
    "TellMeWhen": ("NEWVERSION", "ERROR_INVALID_SPELLID2", "META_STACKED_TAKEN", "VALIDITY_META_DESC", "VALIDITY_ISINVALID"),
    "TomTom": ("7e99a6e5", "4247b056"),
    "WhatTheWhisper": ("675b0b9c", "3d8f8002"),                                  # a help line; the offline notice
}
# module -> (its folders, its word table, its calls that print, the least of keys there now).
CALLS = {
    "ForeverQuestPins": (("ForeverQuestPins",), "L", r"(?:print|Print|Report)", 75),
    "LiteMount": (("LiteMount",), "L", r"LM\.Print(?:Error)?", 5),
    "OpenMap": (("OpenMap",), r"(?:ns\.)?L", r"ns:Print", 50),
    "RareScanner": (("RareScanner",), "AL", r"RSLogger:Print(?:Telemetry)?Message", 65),
    "Scrap": (("Scrap", "Scrap_Config", "Scrap_Merchant"), "L", r"(?:Scrap|self):Print(?:Money)?", 5),
    "TellMeWhen": (("TellMeWhen", "TellMeWhen_Options"), "L", r"TMW:(?:Printf?|Warn)", 20),
}
NOT_CODE = re.compile(r"/Lib/|/Libs/[^/]+/|/[Ll]ocal")
NOT_A_CALL = re.compile(r"\s*(?:--|(?:local )?function\b)")


def straight(module):
    """{key: "file:line"} of the keys on the line of such a call."""
    folders, word, call, _ = CALLS[module]
    root = Path(addons_path.addons_dir())
    start = re.compile(r"(?<![\w.:])" + call + r"\(")
    key = re.compile(r"(?<![\w.])" + word + r"(?:\[\"((?:[^\"\\]|\\.)*)\"\]|\.(\w+))")
    out = {}
    for folder in folders:
        for path in sorted((root / folder).rglob("*.lua")):
            rel = path.relative_to(root).as_posix()
            if NOT_CODE.search(rel):
                continue
            for n, line in enumerate(path.read_text(encoding="utf-8", errors="replace").splitlines(), 1):
                at = None if NOT_A_CALL.match(line) else start.search(line)
                for a, b in key.findall(line[at.end():]) if at else ():
                    out.setdefault(a or b, f"{rel}:{n}")
    return out
