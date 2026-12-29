"""Mastercraft texts read by a person for tools/test_game_names.py (the part of ALLOW from 2026-11-23, 2.1.1).

{key of the English: key of the Ukrainian that was read}. Each Ukrainian below was read: every game name in
it is ClassicUA's word (UALL Forever's where ClassicUA lacks it), and the check flags it only because it
compares with UALL Forever alone, or takes a plain word for a name. A change of the Ukrainian is read again.
No English of the addon goes here (it is all rights reserved).
"""

MC_ALLOW_2111 = {
    # (Mastercraft 2.3.1 dropped the texts of the zone, NPC, gathering-item and item-suffix entries read here.)
    # Events and Forever's own words: «Зимова Покрова» and «Місячний фестиваль» (ClassicUA), «смачнориба»
    # (ClassicUA), «Рибальський Фестиваль» (UALL Forever's UI.lua event name, place left out), «Прихильність
    # Крамаря» (UALL Forever; the short form is «Прихильність»), «Спадкове дерево», «Бойова Ватага».
    "41:edbe5a88": "58:bba11738",
    "16:834baebe": "42:fe2add23",
    "16:6462ad0c": "43:16c15bbf",
    "9:ce6ea5ea": "80:169c2828",
    "27:0f57aa52": "116:ba6bc4de",
    "62:d500384f": "113:85a4b5cf",
    "8:02c5c6cc": "79:21f146ca",
    # Plain words, no game name: the server's region and ruleset labels.
    "175:677d56f1": "313:1cf270ce",
    # The crates said without their name; a vendor neither addon names said without it, places as ClassicUA has them.
    "42:86a30975": "93:64567ecc",  # Mooncloth: ClassicUA's «місячне полотно» (owner rule 2026-11-20)
    # Mastercraft 2.3.1 (2026-11-30): its own tab and page names, now only in capitals in its code (Suggestions,
    # Gold > Loot Advisor): «Поради», «Порадник зі здобичі», no game name. (Since the 2.3.9 pin the check no
    # longer flags the specializations line, so it left this list.)
    "12:42a7f57b": "36:d5b2ca45",
    "39:78d0e59c": "97:51db9c79",
    "79:8ea804c9": "171:6188e52f",
    "68:be0d1ca4": "169:9eb4e893",
    # Mastercraft 2.3.1 words B (2026-12-01): the crates said without their name (camping/bank lines), the
    # event name «Прихильність Крамаря» (UALL Forever), the sample item as ClassicUA names it (lowercase tail).
    "98:8adaf5e1": "177:37c90936",
    "198:27604b48": "347:664eb108",
    "198:10903f68": "407:248c3063",
    "14:025892de": "38:b666f325",
    # The addon's own page and tab words (a market page, a ledger): plain words, no game name.
    "38:bb1a7d9f": "82:82038285",
    "9:fe94129e": "30:bb175540",
    # The addon's own settings page named in a hint, a plain word (read 2026-12-23, 2.4.8).
    "64:61ea4ba4": "146:fd671a8f", "30:ecf86fc9": "59:522bdbf5",
    "55:9f58f4d5": "117:65e46469", "29:497df181": "60:916faf06",
    # Read 2026-12-29 on the pin (2.5.4). The runes (ClassicUA's and UALL Forever's «руна телепортації»), Favor
    # («прихильність», as above), the crates said without their name, UALL Forever's «Рибальський Фестиваль»:
    "25:4225132e": "42:ce87a249", "48:f2e275e3": "118:a3ef3c34", "13:be8e8a00": "31:9a1fface",
    "43:69ef3ec7": "75:1faa5d6e", "311:9668a0f4": "596:7ef80de1", "209:aaa86eb2": "385:09336551",
    "72:657c66b8": "128:1b21c2fe", "45:3dc2af9d": "81:016fa25e",
    # the glossary's mining trainer (UALL Forever's word); the rest are plain words and the addon's own page name
    "91:63f637f2": "171:28867fd5", "80:8165d79a": "153:11e18ddb", "113:69434508": "185:a813d54a",
    "29:488e7569": "48:0114ad50", "317:62764712": "706:af406b5e",
}
