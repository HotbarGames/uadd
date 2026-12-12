"""Dialogue UI texts read by a person for tools/test_game_names.py (its part of ALLOW, read 2026-12-12).

{Dialogue UI's locale key: key of the Ukrainian that was read}. Each Ukrainian below was read and has no game name of
ours. A change of the Ukrainian is read again.

Fixed on the way (2026-12-12): the bonfire in the auto-complete list is UALL Forever's «Багаття Середини Літа»; the
Timewalking quiz says «Мандрівки часом», UALL Forever's word (glossary event.timewalking).
"""

DUI_ALLOW = {
    # Coin words in money lines (the game's gold, silver and copper), not the items of the same names.
    "Format Gold Amount": "15:3ebe662f", "Format Silver Amount": "15:e736ef44", "Format Copper Amount": "11:c5560eec",
    # Plain words in capitals: a quest kind, story chapters, a gamepad, a feature, crafting tables, UI motions, the
    # book window.
    "Format Breadcrumb Quests Available": "58:b3e0939b", "Format Chapter Progress": "23:ddb946c4",
    "Camera Movement Invalid Due To Gamepad UI": "145:666d5789", "Mobile Device Mode Desc": "183:a17a9e17",
    "Skip GameObject Desc": "117:ea0834f3", "Disable UI Motions Desc": "137:fd01b519",
    "BookUI Frame Size Desc": "50:360a4993",
    # The holiday is the glossary's event.hallows_end (ClassicUA's word too); quest names stay English; the bonfire
    # is UALL Forever's word.
    "Auto Complete Quest Desc": "369:18f1ea64",
    # Timewalking: UALL Forever's UI word, glossary event.timewalking (its name tables lack it).
    "Show Hint Desc": "218:a1bc8a56",
}
