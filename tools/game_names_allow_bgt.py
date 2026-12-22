"""Baganator and Syndicator texts read by a person for tools/test_game_names.py (their part of ALLOW, read 2026-12-17 on
the pin, Baganator 874, Syndicator 295).

{key of the English: key of the Ukrainian that was read}. Each Ukrainian below was read and has no game name of ours.
A change of the Ukrainian is read again.
"""

BGT_ALLOW = {
    # Mouse hints: the key's name (Shift, Ctrl) is kept, "click" is a plain word, no game name.
    "Code.31add64f": "49:0e86b061", "Code.15b005ef": "42:2980cf05", "Code.ca654b68": "53:43cf0bab",
    "Code.3b051596": "46:e8600d4d", "Code.b877a298": "50:c32e81f6", "Code.b536f41e": "74:47b6f569",
    # Bind on equip: the item binding rule in plain words (the game's own tooltip line), not a name UALLF has.
    "Code.ce0634e6": "100:c9286d48", "Code.3ca8d603": "49:0e9e2856",
    "Code.219a95ee": "35:927dcb15",  # "grey out" is a verb (dim the junk), not UALLF's item 'Grey'
    "Code.f610e09c": "14:157a997c",  # the auction house as a place items sit: the glossary's «аукціон», not the zone
}

SYN_ALLOW = {
    "Code.6850a96c": "41:35a4e601",  # a count label in Title Case: plain words, no game name
    "Code.3e3ecd44": "22:15f53724",  # the /syns header in Title Case: plain words, no game name
}
