"""Reviewed texts for tools/test_game_names.py (docs/LESSONS.md, lesson 9), split from it for its size.

ALLOW: module -> {key of the English: key of the Ukrainian that was read}. Each one has a word the check takes for a
name, and a person found no game name of ours in the Ukrainian. Say why. The big modules keep theirs in a file each
(game_names_allow_<module>.py).
"""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from game_names_allow_dbm import DBM_ALLOW  # noqa: E402
from game_names_allow_bw import BW_ALLOW  # noqa: E402
from game_names_allow_bgt import BGT_ALLOW, SYN_ALLOW  # noqa: E402
from game_names_allow_dt import DT_ALLOW  # noqa: E402
from game_names_allow_dui import DUI_ALLOW  # noqa: E402
from game_names_allow_eui import EUI_ALLOW  # noqa: E402
from game_names_allow_fcr import FCR_ALLOW  # noqa: E402
from game_names_allow_lim import LIM_ALLOW  # noqa: E402
from game_names_allow_mc import MC_ALLOW_2111  # noqa: E402
from game_names_allow_tmw import TMW_ALLOW  # noqa: E402
from game_names_allow_wub import WUB_ALLOW  # noqa: E402

ALLOW = {
    "UADD_AutoPotion": {
        "15:abb9c630": "31:e40d7e4e",    # a plain word in British spelling (the addon writes it US style)
        "25:c31a35ab": "42:b852d0b3",    # a label's first word is a plain adjective
        "140:956c20e3": "328:05f0bd2d",  # another addon's blurb: the game's UI layout mode, no game name
        "167:7fe635ae": "270:cc1584c2",  # two example items UALLF lacks: our Ukrainian leaves them out
        "134:750b46f4": "286:a5b49e1f",  # a buff name UALLF lacks, in our words: the owner to confirm
        "206:d52285e4": "390:4b6e80d6",  # the same buff name: the owner to confirm
        "12:06f889ca": "19:c3497a4e",    # 4.1.1 stat labels: plain stat words in capitals, no game name
        "12:0b506c0c": "38:36e8fe9a",
        "10:8fc6e8b3": "31:ea033f9a",
        "17:583b028f": "27:7071cdd6",
        "176:f52dda02": "395:f37de361",  # the warlock option: the spell is ClassicUA's word, the rest UALLF's
    },
    "UADD_LayerSwap": {
        "66:9351f041": "107:3afd6b7c",   # the addon's own option name (auto-leave), not a game name
        "20:321c330a": "36:4a0f3909",    # a plain settings page label (languages and chat), no game name
        "19:99cc0f0f": "39:9b494c19",    # the addon's own option (auto-leave), no game name
        "178:236e5000": "290:8442e00d",  # the addon's own option (auto-leave) in a sentence, no game name
        "211:8321a37c": "342:5e44d51d",  # the addon's own option (auto-leave) in a sentence, no game name
        "23:7e35d4d9": "68:9b75b74d",    # the greeting box's own Save button in quotes, no game name (read 2026-12-15)
    },
    "UADD_Mastercraft": {   # reviewed 2026-11-19
        "103:8808fe5b": "174:1ef37597",  # the auction window, glossary auction.house (2026-12-05)
        "104:cec99228": "189:c224f602",  # the auction window, glossary auction.house (2026-12-05)
        "12:449ac1e3": "28:9bc563af",    # a ruleset label: the plain words «Рольова гра ПвП», no game name
        "30:b39fadc8": "32:99020882",    # the author's name, kept in Latin letters as it is
    },
    "UADD_ForeverQuestPins": {   # reviewed 2026-11-20
        "89:a188e9e3": "177:f584fb5c",   # the event's name: ClassicUA's word (UALLF's tables lack the event)
        "48:6fd894f0": "91:f78ef03d",    # a plain verb (Select) on a slash-command help line, no game name
    },
    "UADD_ShortestPathForever": {   # reviewed 2026-12-03
        "Code.7effc3e2": "31:4143f767",  # a filter label for an NPC role: the glossary's map.flight_masters, no NPC's name
    },
    "UADD_WhatsTraining": {   # reviewed 2026-12-22
        "10:8804a762": "33:483ab149",    # a creature rank (rare elite): plain glossary words, no game name
        "24:99bff251": "51:d22faa9a",    # a talent specialization in capitals: a plain word, no game name
        "34:d3eb23fa": "65:f3742b0f",    # the same specialization line: plain words, no game name
    },
}
ALLOW["UADD_Mastercraft"].update(MC_ALLOW_2111)   # reviewed 2026-11-23 (2.1.1)
ALLOW["UADD_EllesmereUI"] = dict(EUI_ALLOW)        # read 2026-12-07 on the pin
ALLOW["UADD_TellMeWhen"], ALLOW["UADD_LiminalPassage"] = dict(TMW_ALLOW), dict(LIM_ALLOW)  # read on the pin (12-08, 12-10)
ALLOW["UADD_DBM"] = dict(DBM_ALLOW)                 # read on the pin (12-10)
ALLOW["UADD_Details"] = dict(DT_ALLOW)              # read on the pin (12-10)
ALLOW["UADD_DialogueUI"] = dict(DUI_ALLOW)          # read 12-12
ALLOW["UADD_FitCraft"] = dict(FCR_ALLOW)            # read on the pin (12-15)
ALLOW["UADD_BigWigs"] = dict(BW_ALLOW)              # read 12-12 on the pin
ALLOW["UADD_Baganator"], ALLOW["UADD_Syndicator"] = dict(BGT_ALLOW), dict(SYN_ALLOW)   # read 12-17 on the pin
ALLOW["UADD_Wuber"] = dict(WUB_ALLOW)               # read 12-24 on the pin
