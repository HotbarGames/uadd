"""TellMeWhen texts read by a person for tools/test_game_names.py (its part of ALLOW, read 2026-12-08 on the pin, 12.1.6).

{key of the English: key of the Ukrainian that was read}. TellMeWhen's labels are in Title Case: after its own words
(tools/game_names_src2.py, _tmw_own) the check still takes these capital words for names. Each Ukrainian below was
read and has no game name of ours. A change of the Ukrainian is read again.

Fixed on the way (2026-12-08): its "Increased <stat>" buff groups now say «Підвищен-», UALL Forever's word.
"""

TMW_ALLOW = {
    # Chat channels, other addons and their parts (DogTags, BigWigs, the Encounter Journal), game versions, mouse
    # actions, the game's assistant features and aura flags, comparisons, a texture: plain words in capitals.
    # A guardian example (an imp of a class) is left out of our sentence, not named.
    "L.087d09ca": "333:acb7d6aa", "L.0b9ff462": "262:c99d2313", "L.0bafdfe2": "26:bab6a8d1",
    "L.111b909c": "129:f6b4329a", "L.2b14d764": "461:164c14cd", "L.3c9f096b": "207:efbd82e7",
    "L.3ec02993": "281:776e5a6a", "L.459156b8": "99:37115f36", "L.465a41ef": "314:0058ee6f",
    "L.49fd2bf9": "177:8c8882e1", "L.4fb75a81": "143:ef3c86ee", "L.5000b9f9": "212:b21a171f",
    "L.53a51784": "21:3796ded4", "L.54774dbd": "375:383e9ba7", "L.5891b469": "212:05c16039",
    "L.6fdbc5c2": "177:597f98e7", "L.6fe48c38": "174:c03c1511", "L.778fcdaa": "39:39de61d4",
    "L.7f1ee80b": "248:d68f7ac7", "L.8f041d5d": "41:116d8c86", "L.9208317a": "39:5192b051",
    "L.b337f2da": "157:df0de735", "L.b95a8187": "200:5bf967e2", "L.bb1ade44": "35:e8adffc8",
    "L.bc5a4931": "51:8d40523b", "L.bcc8cc0f": "129:3ce32135", "L.cdfdbd93": "582:0a14050d",
    "L.d7f8e94d": "38:2042e440", "L.e9bcc849": "103:31375363", "L.ed86f348": "204:c68c2bce",
    "L.ff23da55": "58:58c4b4ac",
    # Also among them: combat-log event kinds and stat groups, not spells: a damage shield is one that hurts
    # attackers (UALL Forever's spell of the same English name says a shield from damage); spell crit, spell haste
    # and spell damage taken say «закляття», the glossary's word.
    "L.bf9689c4": "17:706c6a56", "L.f376eb5d": "17:706c6a56", "L.01fb13c8": "30:626cc831",
    "L.b7124bbc": "44:2b901944", "L.0e5d4ec8": "60:cef3fa07", "L.a25e6197": "55:9e6633a2",
}
