"""UNFIT for the half-translation check (moved out of halves_cover.py, which imports it, to keep that file
under the size limit as modules are added).

  UNFIT        module -> {template id: why it stays English even with fitting values}: a real gap,
               not a bug (halves.py fails on one missing here, and on a stale entry)
"""
UNFIT = {
    "UADD_BetterBlizzFrames": {k: "its n slot is a class or spell name: no name source in the stand-in, so the line stays English by rule"
        for k in ("Code.56cefc41", "Code.4ba94b2d", "Code.71f9cd96", "Code.51ca2f97", "Code.d7c38295", "Code.ab26e43c",
                  "Code.b2227b54", "Code.e2ba8e0c")},
    "UADD_Baganator": {
        "Code.8d701756": "its two t slots hold a coloured count or one of our words in the game; the fit sample feeds a t slot an icon string, which Ours rightly refuses (harness shape, not seen in the module)",
    },
    "UADD_Syndicator": {
        "Code.3670bd09": "no Ukrainian for it: «Void» names the mainline Void Storage, a game name no source has (lesson 9)",
    },
    "UADD_ShortestPathForever": {
        "Code.e6f69df3": "its slot is a duration with English units (sort u): the line stays English by rule",
        "Code.babb8e05": "no Ukrainian on purpose: a debug print with a u slot (a typed command stays English)",
        "Code.411d066a": "its slot is an item name (an engineering device) with no item route here: the line stays English",
        "Code.c0174fad": "its slot is an item name (an engineering device) with no item route here: the line stays English",
        "Code.b8e570df": "not a template: the '0% s' in its sentence reads as a slot; the whole sentence "
                         "translates when asked as it is",
    },
    "UADD_GearQuestForever": {
        "L.b32b5450": "no entry in our data yet: glue alone (a number, a colour and one of its texts), no words; "
                      "built at run time with its text already ours, so only the hold key cannot turn it",
    },
    "UADD_ForeverXPBar": {
        "18:e82f8f8b": "no Ukrainian for it yet: its slot holds a whole message the addon sends to chat, "
                       "joined from parts at run time, so there is no fixed text to translate",
        **{k: "no Ukrainian on purpose: a line of the /fxpb camp dump debug print (aura ids, stack counts, names the game gives); the player never needs it, so it stays English"
           for k in ("28:b5912e3c", "113:3df693df", "16:76bb241f", "37:28386184", "32:d565699b", "46:21dc7d60", "21:78255399")},
        "36:e83c3354": "no Ukrainian for the template, and the food buff's name in its first slot ('Well Fed') has no word of ours, so the whole line stays English",
    },
    "UADD_LayerSwap": {
        "9:7dfdebfb": "stays English on purpose: the game's channel name with its number glued on (a game name, lesson 9)",
        "25:2288ecc9": "no Ukrainian for it on purpose: its name in front of a chat line; Chat.lua keeps the "
                       "name and translates the line after it",
    },
    "UADD_GatherMate2": {
        "L.adde7058": "stays English on purpose: the world map pin menu glues a node's game name after it, and "
                      "node names stay English (GatherMate2 matches them with the game's tooltip); the module "
                      "never writes this key into GatherMate2's table (Swap.lua PIN)",
    },
    "UADD_Scrap": {k: "stays English on purpose: a chat line with an item link (a game name) in it; the module "
                      "never writes this key into Scrap's table (scrap_rules.STAY)"
                   for k in ("L.Added", "L.Destroyed", "L.Forgotten", "L.Removed")},
    "UADD_WhatTheWhisper": {
        "L.17d2f1f2": "stays English on purpose: its slot holds a size with English units (sort u in "
                      "tools/wtw_rules.py); the module never writes this key into its table (Swap.lua W.Skip)",
        "L.26a34d4a": "a real gap: its second slot holds the zone's game name from the game's own API, English on "
                      "Forever; the module has no Zone route for it (lesson 34), so the line stays English",
    },
    "UADD_ForeverQuestPins": dict(
        {k: "debug line, kept English on purpose (Lc.NAMES): never written into its L"
         for k in ("59:a05b813a", "32:7421be4c", "19:716b8f42")},
        **{k: "/fqp debug or status output, kept English on purpose (data/uk_chat.lua): no Ukrainian for it"
           for k in ("34:a889335a", "37:a5d0a754", "34:cc8dc0a3")},
        **{"11:bb90bfca": "stays English on purpose: its Quest Finder's pin menu row (\"Set pin: %s\") is a game "
                          "menu row (MenuUtil, lesson 38), which Finder.lua leaves English",
           "198:5f528334": "a real gap: its Quest Finder's Loremaster tooltip holds a game title no source "
                           "(ClassicUA, UALL Forever) gives yet, so Finder.lua leaves it English"}),
    "UADD_RoadToSixty": dict(
        {"Code.205f37f2": "stays English on purpose: a slot holds a duration in the addon's English units (sort u in ns.SORT)"},
        **{k: "no Ukrainian on purpose: a line of the map's performance debug print (Map.lua), full of "
              "counters and English units; the player never needs it, so it stays English"
           for k in ("Code.679365d2", "Code.458565ce")},
        **{k: "stays English on purpose: a slot holds a day written with English day and month names, plus a "
              "clock and a duration in English units (Range.lua Day, sort u in ns.SORT)"
           for k in ("Code.2513eda5", "Code.c9f0528e", "Code.15a1b029")},
        **{"Code.9ff8af0a": "no Ukrainian for it yet: no sort and no text shipped in ns.RTS",
           "Code.3e8e05f0": "a real gap: its t slot holds how the item came, a small-letter word the addon "
                            "builds that our table lacks, so the whole line stays English",
           "Code.15605f45": "whole-line path leaves it English on purpose: only Journal.lua's History row reads "
                            "it, the killer through the Npc route (rts_rules2.ROUTED; flow_rts_mod 'killed')"},
        **{k: "stays English on purpose: the 0.2.x note on a journey another character left (Core.lua) fills its slots with English the addon writes itself (a fallback for the name, a sentence not in its table)" for k in ("Code.ede1ed4e", "Code.d4d1ac61")}),
    "UADD_OneForAll": dict(
        {"Code." + k: "a real gap: its t slot holds a capitalised text of ours (a profession, a filter), and Words.lua "
                      "Ours takes only small letters there, so the whole line stays English"
         for k in ("7d7ef18e 62fba321 93f737ea abccb153 268cf87e 0c54d8fb 1617a860 "
                   "699ab1d9 ecf3e226 efb22e55 9b269860 d8e9ae47 e39f3245 2e174645 dedd2926 "
                   "cb43a0f6 be5ed555 d25947f0 3e777cab").split()},
        **{"Code." + k: "a real gap: a free name with another slot (a value, a game name) in one line; Words.lua fills "
                        "a free name only in a template of one slot (NameSlot), so the whole line stays English"
           for k in "805fca38 dba8f5a8 6a448f9b dbee665a ca2a7b8b 71894578 31774ba8 9d8cd6f1 ef33a4f0 b40742bd "
                    "3299f542 27c6530f 494dd34e".split()},
        **{"Code." + k: "no Ukrainian for it yet: no text shipped in ns.OFA (6.9: slot sort not decided, ?)"
           for k in "ce10d379 a174ec26".split()},
        **{"Code." + k: "stays English on purpose (6.22.0): a slot holds an NPC's name (sort u), and we give an NPC's name "
                        "only where the source is asked for it" for k in "ac39474a bfe008af 925587bf".split()},
        **{"Code.9b89211d": "a real gap: a spell's name with two values in one line, a shape Words.lua does not read",
           "Code.4ad783a3": "a real gap: its t slot is a capitalised ability name of ours, which Ours does not take"},
        **{"Code.f0ecbcc1": "read by Bis.lua at the BiS list row (its class from the glossary, class.*), not by the "
                            "whole-line reader this check feeds; flow_ofa checks it there"},
        **{"Code.9856bfbc": "stays English: its literal 1 is read as a value slot, so the one-item line never "
                            "matches its own template",
           "Code.24423d3c": "stays English: two value slots glued with no gap between, which the sample values do not fit",
           "Code.7cd10afd": "stays English: an ability text with five value slots that the sample values do not fit"},
        **{"Code." + k: "stays English on purpose (6.16.1): a slot holds a piece the code glues (sort u in ns.SORT: an icon, "
                        "colour and spec labels around the set; a zone with coordinates and distance; a list of bar places), "
                        "which no reader fills, so the whole line stays English"
           for k in "69922694 407375e1 953b1038".split()}),
    "UADD_Mastercraft": {
        "21:c3a7c5ff": "a real gap: two slots side by side (a guide step's title, then a crafts count the code glues on, or nothing); Words.lua gives the first nothing, so it fits only with no count, and a line with a count stays whole English",
        "9:4cd698c9": "a real gap: the same line with no money at its end (21:c3a7c5ff)",
        "33:53a904d5": "stays English on purpose (2.3.7): the ledger net line ends in two slots side by side (money, then a tail sorted N: Ledger code not in the pin); sample values do not fit; re-sort when pinned",
    },
    "UADD_DBM": dict({"Code." + k: "a real gap: a word slot (a boss, a difficulty, a time, a sender, a mod package, a tab name) beside another slot; U.Shapes finds a word slot only alone at an end, so the whole line stays English" for k in (
        "66f5567b 1bcfa818 b92b331a 66ce6bd3 6be9e160 23872303 cd5f9821 39ed0c9d 9acddf8d f553a57b 92858e44 2b35359f af6ce6a5 d58df7f8 1687fd3f ed60ff1f a6fc1f1c 5dc030d6 ddc2b858 9a441a79").split()},
        **{"Code.bfedfa93": "a real gap: its one word slot (a tab name of ours) is mid-sentence, where U.Shapes finds none", "Code.2bde375f": "stays English: the sentence's own numbers read as value slots, so it never matches its template", "Code.0f612e42": "nothing to translate: its one word (ID) stays as it is"}),
    "UADD_BigWigs": __import__("halves_unfit_bw").UNFIT,   # tools/halves_unfit_bw.py
    "UADD_AtlasLoot": {**{"Code." + k: "a real gap: a game-name slot (n: a set, a vendor, a boss, an item) the sample fills with "
                          "a number, no name; without a ClassicUA or UALL Forever word the whole line stays English (lesson 9)" for k in (
        "78fd4419 738db567 a08308b4 4f93ccd5 decb1966 351dad50 60d658ca 8d903d5e 77b320ca d760636a 287b1ed8 f621b869 ea4e3f37 951726b1 "
        "329df63c 93438339 8b8eda11 e3a3cf26 6b15d0e2").split()},
        "Code.f9e70fb0": "no Ukrainian for it yet: the 2026-12-12 rows are being translated (local/alf drafts); drop this once it lands",
        **{"Code." + k: "stays English by rule: a slot holds an English ending or suffix (u: 'recipe' + 's', a tail)" for k in ("51fbcd04", "3889fa94")}},
    "UADD_FitCraft": {
        "Code.43363a32": "a real gap: its slot holds a glued status line (a count template of its own) or nothing; no reader for the glued pair, so the hint stays English",
        **{"Code." + k: "stays English by rule: a slot holds a game name glued with the dungeon progress (n and t, lesson 6); no reader for the glued parts" for k in ("9e6e7b05", "ca294bf8")},
        "Code.0dcd5087": "a real gap: its tail slot is a slash word (' | custom', kept English) or a list of typed workout names; no reader for that tail",
    },
    # WoW Forever Fitness (all rights reserved: keys only). Sorts: tools/wff_sorts.py; mid-line word slots: Index.lua
    "UADD_WoWForeverFitness": {
        **{"Code." + k: "nothing to translate: no word but XP or AP, which our Ukrainian keeps as they are" for k in (
            "63357ee0 6f0a05d0").split()},
        **{"Code." + k: "not text a player reads: an addon message, a unit token, a saved week key or a slash command"
           for k in "0dcb4d49 0dd75d9f 0dd41359 18e1a7bd 9bcf242d 18c6bc61 2e0327c5".split()},
        "Code.70856a21": "stays English: a guild-list line printed with no [WFF] prefix, which Chat.lua never reads (open: "
                         "no-prefix list lines); its slots are a count and its plural letter (vp), no Ukrainian for it",
        "Code.66694968": "a real gap: no Ukrainian for it yet (its slot is a number, sort v); it shows only inside the Live "
                         "Feed streak line, which stays English (Code.87602d3c, sort u)",
        **{"Code." + k: "stays English: no word but XP around its t slot (our Ukrainian keeps XP), and a Ukrainian the same as "
                        "the English is refused, so the name of ours in it stays English too" for k in (
            "b6793bd6 d5c898e2 144f88ae f01e1a08").split()},
        "Code.a895db54": "a real gap: its English ends in a carriage return the review file cannot hold, so the build refuses ours",
        **{"Code." + k: "stays English by rule: a slot holds English the addon writes (on/off, open/locked, a skin part, a role or "
                        "list code, an error text, a status), sort u" for k in (
            "d25e956d f6358148 4d4acfd9 2e030168 444b36d7 eb0ea4a9 4b68f641 bc13e70c 905dc233 91991dab 003d0963 9f406338 "
            "47990f1e b3661369 65a47e4d ed04a2b2 bd21d49b 55160d46 037795a7 88b71c3e e4d8b999 d81a2629 482354eb 140a664b "
            "14268081 0b593ff8 266c1ca2 dc07a20a 45e23790 e9d64cff").split()},
        **{"Code." + k: "stays English by rule: a slot holds a time or count in English units (an age, hours and minutes, a "
                        "countdown, an ET clock, a day or game count word), sort u" for k in (
            "e4699fc5 ac824d30 3673bee4 ac1326f1 e01a8b41 bb0850bd cb1aa1e7 ca7931cf e79b62bd c8616998 87602d3c "
            "ff638ea1 89c388f8 ac5f3766 99690796 567135b5 65434cb5 a2734ec0 23d7bf6a cef65bff 62bca45e").split()},
        **{"Code." + k: "stays English by rule: a slot holds a bet's title, which is English the addon fills with its zone, sort u"
           for k in ("c740fd65", "3ac93840", "d4176ee4")},
        "Code.08a85f18": "stays English: colour codes fill its %s slots and its own 3 reads as a value, so it never matches its template",
    },
}
