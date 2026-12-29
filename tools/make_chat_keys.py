"""Write UADD_<module>/ChatKeys.lua: the keys of an addon's own word table that it prints to the chat (UADD/ChatTable.lua).

python3 tools/make_chat_keys.py            say which of our files differ from the installed (pinned) addons
python3 tools/make_chat_keys.py --write    write them again

After an addon update tools/test_chat_keys.py fails when it prints a new key; --write adds it. The keys themselves come
from tools/extract_chat_keys.py. An addon whose licence keeps its English out of this repo and whose keys are English
sentences: hashes of the keys (tools/hashtext.py djb2, as U.Hash).
"""
import argparse
import re
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import addons_path  # noqa: E402
import extract_chat_keys as xck  # noqa: E402
import hashtext  # noqa: E402

REPO = Path(__file__).resolve().parent.parent
HASHED = {"BugSack", "EllesmereUI", "GatherMate2", "TomTom", "WhatTheWhisper"}
# Printed keys the extractor cannot reach, found by reading the code: a name built at run time (BUILT in
# tools/test_chat_keys.py), a list handed to a callback that prints it (RareScanner's import of NPCs).
EXTRA = {
    "RareScanner": ("CUSTOM_NPC_IMPORT_OK", "DESIGNER_ALERT_KIND_CONTAINER_NAME", "DESIGNER_ALERT_KIND_EVENT_NAME"),
    "DungeonJournal": ("MAP_MARKED", "MAP_PAD_ELSEWHERE", "MAP_PAD_MARKED", "RPG_LOCKED_MSG", "RPG_LOCKED_MSG_RAID"),
}
# A list of the addon's own words, one of which goes into a printed line: module -> (file, the list's name).
LISTS = {"EllesmereUI": ("EllesmereUIAuraBuffReminders/EUI_AuraBuffReminders_Loadouts.lua", "ACTIVITY_LABELS")}
# Printed keys that stay ours in the table, "slot": they also fill the lines of its windows, and half a line in English
# is never shown. The module turns them in what is printed (UADD_TellMeWhen/ChatLines.lua).
SLOT = {"TellMeWhen": {"fGROUP", "GROUPICON", "DOMAIN_GLOBAL"}}
# Found by the extractor, but no word of ours in the chat, by reading the code: left out of the list, so the addon's
# windows keep them.
NOT_PRINTED = {
    "DungeonJournal": {"DUNGEON_JOURNAL"},      # FDJ.PostQuestsToChat, which nothing calls (tools/test_chat_keys.py looks)
    "EllesmereUI": {"None", "All", "%1$d of %2$d",               # Bags Options prints a pcall's result, only on an error
                    "Row", "BoundedLabel"},                      # Simple Loot Council's L is its layout, no word table
    "OpenMap": {"Gold", "Red", "Green", "Blue", "Purple"},       # AddAll gives two counts
    # Chests' names in a link: not ours (STAY in tools/rs_rules.py).
    "RareScanner": {"CONTAINERS_ALLIANCE_CHESTS", "CONTAINERS_BATTERED_CHESTS", "CONTAINERS_SOLID_CHESTS"},
}


def keys(name, root=None):
    """{key: True, "sent" or "slot"} of one module, as its ChatKeys.lua holds them (not hashed yet)."""
    root = Path(root or addons_path.addons_dir())
    printed, _, sent, _ = xck.module(name, root)
    out = {k: True for k in (*printed, *EXTRA.get(name, ())) if k not in NOT_PRINTED.get(name, ())}
    if name in LISTS:
        file, var = LISTS[name]
        body = re.search(r"local %s = \{(.*?)\}" % var, (root / file).read_text(encoding="utf-8"), re.S).group(1)
        out.update({k: True for k in re.findall(r'= "([^"]+)"', body)})
    out.update({k: "sent" for k in set(sent) & set(out)})
    out.update({k: "slot" for k in SLOT.get(name, ())})
    return out


def lua(name, root=None):
    found = keys(name, root)
    if name in HASHED:
        found = {hashtext.djb2(k): how for k, how in found.items()}
    lines, row = [], "   "
    for k in sorted(found):
        how = found[k]
        one = f' [{hashtext.lua_str(k)}] = {"true" if how is True else hashtext.lua_str(how)},'
        if len(row) + len(one) > 118:
            lines.append(row)
            row = "   "
        row += one
    return "\n".join([
        "-- Made by tools/make_chat_keys.py --write; do not edit. The words of its own table the addon prints to the chat"
        + (" (hashes)" if name in HASHED else "") + ":",
        "-- English while the chat's font has no Ukrainian letters (UADD/ChatTable.lua). \"sent\", \"slot\": stays ours there.",
        "local _, ns = ...",
        "ns.chatKeys = {", *lines, row, "}", ""])


def path(name):
    return REPO / f"UADD_{name}" / "ChatKeys.lua"


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("--write", action="store_true")
    args = ap.parse_args(argv)
    stale = 0
    for name in sorted(xck.ADDONS):
        new = lua(name)
        old = path(name).read_text(encoding="utf-8") if path(name).is_file() else None
        if old == new:
            continue
        stale += 1
        if args.write:
            path(name).write_text(new, encoding="utf-8", newline="\n")
        print(f"{'wrote' if args.write else 'differs'}: UADD_{name}/ChatKeys.lua")
    return 0 if args.write or not stale else 1


if __name__ == "__main__":
    sys.exit(main())
