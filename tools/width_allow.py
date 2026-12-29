"""The known flags of tools/width_check.py (lesson 5): per module {flag hash: why it is allowed}.

A flag hash is "<English's key>/<hash of our Ukrainian>" (tools/hashtext.py: "<bytes>:<djb2>" and djb2), so a
changed Ukrainian that is still too wide is a new flag. Hashes only: most addons are all rights reserved, so no
English of theirs goes in a tracked file. To see a text: python3 tools/width_check.py UADD_<Module> (prints it,
from the installed addon).

tools/test_width.py fails on a flag that is not here (a new Ukrainian label too wide for its place: shorten the
words, lesson 5; or list it here with the reason) and on an entry that is not flagged any more (delete it).

BASE: seeded on 2026-12-18 from the first run. These were not looked at one by one: most are labels whose place
is a guess of the rule (a tab or button template within 6 lines), not a cut text. Work them down: shorten the
words (or look in the game), then delete the entry. A new entry needs a real reason, never BASE: write it as
`"<hash>": "why"` in a module's dict (the _base() blocks below hold only baseline entries).
"""
BASE = "baseline"


def _base(hashes):
    return {h: BASE for h in hashes.split()}


ALLOW = {
    "UADD_AtlasLoot": _base("""
        10:f0e90ecf/af948d4a 17:14df764c/2046a1e9 4:7c8cdcea/8a38e3eb 6:ab41f40b/ee8ae3e3
    """),
    "UADD_Attune": _base("""
        13:e3e025cf/95550b5c 16:f9696374/f3f75b1f 5:0cf88a3b/b3a0942a 6:c5ea658e/4489ba95 6:d200ea93/f3f6c54d
        7:9fe31fd7/1085aa6b 9:29c9fa34/82ea622a
    """),
    "UADD_Auctionator": _base("""
        11:114cdfc1/b2b896e3 18:c0e7cda1/3c6f54ae 22:a98a34af/70412554 7:ec59b413/876195bd 8:7c9663eb/9a108de6
    """),
    "UADD_AutoPotion": _base("""
        16:1ead0710/2fd1946e 16:657f430a/82ff5b12
    """),
    "UADD_Baganator": _base("""
        5:0d602d41/e38ff9c3 6:d12bf159/89e6c796 7:041e406b/c84139b8 9:668bf7f0/3a7bfb1e
    """),
    "UADD_Bagnon": _base("""
        11:180f1e69/510ffa17 12:05423b03/e1ca5069 13:3fce8abd/7b29568d 14:217b8c0d/e110f367 14:3f0057f9/11ad748c
        7:4eaabd1d/9917af63 9:c7616af4/ce7b718e
    """),
    "UADD_BigWigs": _base("""
        10:55e9ddcb/13e45047 10:97e9cd2f/1a6079ba 10:b12365f0/16dd4ddb 10:c7e4b8a7/db2c347d 11:2b4fdbad/3124d455
        16:97648864/13194f8f 17:291e7b0d/01138751 4:7c82ec4d/2f064981 4:7c887790/a97ad964 4:7c8cdcea/8a38e3eb
        5:0e063143/e61d9492 6:ac3e6717/fd736ecc 6:b18dc667/6496a6a7 6:ce876053/e53d571a
        7:dbfead75/0ea993cc 7:ff262e9a/1572f0af 8:e326e01d/55b2fb32
    """) | {
        "9:cb45b55f/a1270749": "an options toggle in the import/export lists (Sharing.lua), not a tab; ~128 px in a 170 px control",
        "4:7c89bbd5/43ef1b88": "a dropdown choice, not a tab: 38 px",
        "5:0e2dcf16/f356df27": "the main window's Tools tab: «Сервіс» is 39 px to the English's 31 px (the rule allows 37); "
                               "the tab row pads each tab, about 41 px of text room by the owner's screenshot of "
                               "2026-12-20, where «Інструменти» (72 px) was cut. No shorter whole word",
    },
    "UADD_BugSack": _base("""
        15:3da8907e/a8d9efc3 4:7c8c4f2f/3c435775 8:f063e92f/3333d7ff
    """),
    "UADD_DBM": _base("""
        4:7c887790/a97ad964 5:0e063143/e61d9492
    """),
    "UADD_DeleteCheapestItem": _base("""
        14:d041cb6a/45ed83ff 16:ab2e29dc/41196dcb 6:ce876053/e53d571a
    """),
    "UADD_Details": _base("""
        10:0775f942/7139f5bc 13:902dcf9e/795e8b36 13:a30fb401/aae29f1f 14:6af4bb8f/ac39dbb5 14:cdb0b499/ba77741d
        15:ffdaef12/22c6ccfc 19:5c259f95/dcb560de 20:8a0b74a2/6527ee78 4:7c9a2dce/4f55ed20 5:0cd45c0b/8ffc4274
        6:20ce3c11/fb4a9166 6:ae8f08c2/04a467b5 6:c99777ed/26deb2e8 6:d651a3b9/bf1c3999 7:2344dd27/5a3ec549
        7:7385af7b/2f611cd7 7:cadc5170/02d42084 8:1327375d/57f66c28 8:b4e2b743/8a64eee5
    """),
    "UADD_DialogueUI": _base("""
        13:4e8b1348/c8b7b724
    """),
    "UADD_DungeonJournal": _base("""
        5:0cf88a3b/b3a0942a 6:17f481aa/b1a0691c 6:c3266907/7a79d921
    """),
    "UADD_EllesmereUI": _base("""
        10:07642315/f1a92af1 11:61aa82de/5228a658 11:9a671a30/d12249da 13:05b48dcd/3970d3f9 13:f9f6c260/e681d99d
        14:a9ac27e3/f701b2a8 15:3c4063fb/0d4707a8 16:2604edd3/da630d6c 18:668a07ee/91201fc3 18:d6b6db0d/2ca3f5ae
        20:37b556c6/24420085 4:7c8cdcea/8a38e3eb 5:0d3074cf/68b6e1a6 6:d146dc77/d5519446 8:796c4981/7433d435
        9:3bcbcd98/e6cc7064
    """),
    "UADD_FitCraft": _base("""
        10:b0293f59/c3c7943a 12:66f31223/6e3683dd 12:fab42933/d5e0cf64 24:bdffd0cb/18ecdca9 4:7c8c681c/c0833d1e
        5:0d0c418c/c9c19a08
    """),
    "UADD_FlightPathFitness": _base("""
        13:6ffd9b85/aa7bfb04 3:0b885dde/f91c95b0 4:7c849d0b/01e2654f 4:7c95404e/12af7943 4:7c9b47f5/d37d3ba8
        4:7c9d4f3f/8dac39a5 5:0cd68e2b/29c492df 5:0e1e39b3/1bb090f5 6:adde7058/04324881 6:b0d05f8c/01a01153
        7:65a8ac8b/88dd899f 7:737d4c99/547eec01 8:438e590f/540fb3b8 8:607de70e/039b1c9e
    """),
    "UADD_ForeverQuestPins": _base("""
        11:950ec22f/787f178a 14:0e8a7c7a/68aa142b 14:73704e0a/4bb2d8d4 23:e7747180/552c5f65
    """),
    "UADD_ForeverUwU": _base("""
        4:7c832812/7bee8c82 5:0dddcd53/eda79e0c 6:a75c7bdb/b19482f2
    """) | {
        "4:7c84400b/5b727907": "the placing bar's button is a fixed 80 px (Placer.lua SetSize 80, 22): the English uses "
                               "about a third of it, the glossary's six-letter word (ui.done) still fits with room",
    },
    "UADD_ForeverXPBar": _base("""
        13:bee59c74/b153c760 14:8e37f7a1/4853885e 18:bd257932/b0c13879 19:e2415e2e/d2446c27 21:1b7077b1/cce7f626
        2:3aa4c3c8/0db3d006 3:0b87d89a/2f064979 3:0b881080/9c68e153 4:7c8656bf/85b6e777 4:7c8cdcea/8a38e3eb
        6:108f79ae/9fc5fab5 6:ac3e6717/fd736ecc 7:268b72bb/a05f67a4 8:323c8a78/1e6f8fc1 8:45fab598/1a0f4d4d
        8:ee507a83/c8442009 9:166bce31/76a43af7
    """),
    "UADD_GatherMate2": _base("""
        5:0da9b3d5/06abcaec 7:0cfd935e/6fb84374 9:3c2b4eac/ea49213a
    """),
    "UADD_GearQuestForever": _base("""
        11:cb609b81/22908df0 12:481898d1/73e7aa8a 12:766f00af/eb0a6f87 12:d3f2480b/98046ca0 12:e0af9825/7d468a51
        13:de1434f7/9de88554 13:f21b2ab1/a0f59837 16:b2e820c7/60e84e1a 16:fb68a7f8/204235ab 17:66b6bb50/dff0ca85
        17:7e850e72/d30e7254 18:b4a8ecb7/b7eb9659 19:6132a3e7/a2ee5635 19:8a29a27f/b5e4e537 19:acb699fe/d5a3c218
        19:daa7c965/dd79e852 21:acc068c6/15fbc5e1 21:c91d6339/1b55a473 21:e7c9f03a/76af7f4b 4:7c83b400/1038b4cf
        4:7c84f21f/294e75f3 5:0cf88a3b/b3a0942a 5:0e043268/83f1e0c4 5:0e1e39f4/f5f071e5 5:0e2f377a/11ba85b7
        6:adde7058/04324881 6:b2d1618b/3d753cec 6:ce876053/e53d571a 7:56db0b63/970c5d3d 7:9be0861d/e53d571a
        7:9fe29fe9/8d67de92 8:8aca3ff6/51b7b779 8:ae729e89/15f54cc5 9:33ea0d4a/a19c8223 9:7cc67165/4778c6bb
    """) | {
        "6:ab41f40b/ee8ae3e3": "the paste window's button grows to its text (CustomSpec.lua, GQ:FitButton)",
    },
    "UADD_LayerSwap": _base("""
        17:7c8885a3/2fd1946e 21:22c8f688/3f6e6cf4 23:29960de9/faf524ec 23:7e35d4d9/9b75b74d 4:7c8c3f34/ecd859e6
    """),
    "UADD_LeatrixMaps": _base("""
        18:786e9901/530c91de 19:d5292878/2cbe824c 4:7c89bbd5/43ef1b88 4:7c8a9822/415c4e06 5:0d602d41/e38ff9c3
        5:0e043268/83f1e0c4 7:2344dd27/59a71ac1 7:7385af7b/2f611cd7 8:8aca3ff6/51b7b779
    """) | {
        "4:7c8c61c0/2490508e": "not a tab: a MakeTx section heading on the points of interest Display page, left-aligned "
                               "with the whole page width free to its right; one word, no shorter Ukrainian",
        "9:ea984629/a3bfcf0d": "not a tab: a MakeSL slider caption (points of interest and dungeon map icon size) over a "
                               "slider about 220 px wide; the Ukrainian fits it, and «Розмір» alone would lose «значків»",
        "13:41ebb675/27ad00b9": "the map kind beside the terrain button: right-aligned, free to its left (Leatrix_Maps.lua 18530)",
        "8:fac852bc/5e363a8b": "the map kind beside the terrain button: right-aligned, free to its left (Leatrix_Maps.lua 18530)",
        "3:0b880763/63adcbd3": "a panel tab takes its text's width plus 30 (MakePanelTabs), and a page title with the row to itself",
        "5:0cf29e17/03ab09ef": "a panel tab takes its text's width plus 30 (MakePanelTabs)",
        "5:0e09617e/46dab901": "a panel tab takes its text's width plus 30 (MakePanelTabs)",
    },
    "UADD_LeatrixPlus": _base("""
        10:29852c66/8c639d3d 10:62ffd2a3/a1dd2c87 10:c6499c98/48645dcf 10:f8bd278d/2c3bf4b0 11:61bf4bdc/f5c7c66e
        11:92d257ec/ca71c923 11:a9cbed53/2040d551 11:e2c1806f/e794e918 12:1c7c57ce/faee9d4b 12:a87841a3/260e65ef
        13:c38d03db/76c8d6a5 14:5b45d907/b15c26bd 15:2375f582/ff01dcfe 15:db468a52/b9922772 15:fa8b7c02/1c770893
        17:5fff42ee/1d76899c 17:6e8cfaef/d3a0e307 18:10405c40/3508f9db 18:652d04be/16a29d1b 18:9ff1def6/95451390
        20:1efefcd8/45f4f1f0 20:332eda1d/2ba74e74 20:4fc63b4f/21f8c658 20:7ab760b7/148899fb 21:d1a377c5/a59bd989
        3:0b87d89a/2f064979 3:0b87db09/056a8519 3:0b881080/9c68e153 3:0b8814ae/d40210fb 4:7c89bbd5/43ef1b88
        4:7c8cdcea/8a38e3eb 4:7c8d11b5/2dd7df34 5:0dfaa637/3271c78c 5:0e043268/83f1e0c4 6:c9991ee7/8ecf29ac
        6:ca554e72/35413594 7:175bb05b/15972ff5 7:85792eca/fe08db41 8:8aca3ff6/de3b38a2 8:ba7951f9/e41dceb5
        9:29c729a5/d59444d7 9:87516da5/12cf0e49 9:87da50bc/74070e85 9:96ea8b75/d2d76d88 9:9bf2abde/4b27c960
    """) | {h: why for why, hashes in (
        # Leatrix Plus 1.60.47, read in its code (2026-12-22): flagged by the 6-line guess only
        ("no tab: a check label in a settings list, 302 px before the addon cuts it and shows it on hover", """
            19:c6b51912/fbbee12e 19:cb8bbdad/671b6d56 20:a08a77eb/9155ccc8 20:e3926a0a/fd3029c6
            21:2b038745/92269988 21:4f0e6615/10a6895e 21:7f21b7ec/1e89e98a 21:88af66c9/2233d036
            21:b966afe8/63534138 22:83719db2/448169ce 22:b384ef89/8cbf81fa 24:3fcb186f/1dea590a
            24:b4bd819e/a0b1ba50 25:41af1151/a843aa34 25:5bcd06ec/e16c857a 16:3199c6d9/b96178fe 9:29cd2101/2597127b
            10:639a1ec8/fe5b5307 12:69153b6a/aa28e451 13:5c5797b6/a7d2732b 18:49b2a4a1/d9b17992"""),
        ("section heading over a settings list: free text on its own line", "10:624627f0/64aa0f1a 13:8c9ca91d/a8b43cc2"),
        ("tooltip line, list row, list heading or search hint with room to spare", """
            12:1167ade7/737f86bc 13:055e9447/9a3cc70a 15:d1502418/daa1a5e6 19:7f460fb1/f8c2d15e 25:78423057/25ea64a9"""),
        ("panel tab: the tab takes its text's width and the addon fits the row (tighter padding, then cut with "
         "hover); three or four short words fit", "5:0e0cdab0/edec463a 6:a6b5d595/f47f843e 6:b190027c/d6d8a9c0"),
        ("dropdown caption or choice in a 146 px dropdown; the word fits", "6:a77cefc0/b493b1c7 6:acae5503/9068ff05 "
         "11:1959670e/1310a444 12:44f51081/0c519772"),
        ("list column heading or the line over the list: nothing beside it to run into",
         "3:0b88120b/7ed416ed 6:c3266907/7a79d921 9:1e363afc/18838d79"),
    ) for h in hashes.split()},
    "UADD_LeatrixSounds": _base("""
        12:04548556/cc455143 19:00695877/d3823866 21:cb6e7ea1/f1f74492 7:3f2ab7f7/0b6a3da3
    """),
    "UADD_Mastercraft": _base("""
        10:864fb261/f9050031 10:c360937c/54fa2553 11:a192ba14/c903a44a 11:a1f68518/77ec4112
        12:4bb4b9e6/d2630f0d 12:fa0b1e27/bd57b6d1 14:953c7c7a/c251111f 15:6c42ece1/67cac899 15:b7b7e6db/acd2a9ad
        19:07028216/95c95aad 20:41a6fa83/937b65c0
        24:83c27475/fe04381a 24:aa54bb04/5683d353 25:590262f6/eda9e69e 3:0b87d6a4/7cba2245
        3:0b88a540/50a3c157 4:7c828ef9/266b2428 4:7c82ea56/c2b1713d 4:7c834188/ee842306
        4:7c84400b/5b727907 4:7c86cb0e/e3900ac9 4:7c8a4b57/70457d70 4:7c8c5c1f/f73add78
        5:0cd81d0d/e0786b91 5:0ce66fb0/f85eefc1 5:0cf88a3b/b3a0942a 5:0e196b84/d551943e 6:12cf302a/cfe5f84d
        6:a6b5d595/f47f843e 6:ab41f40b/ee8ae3e3 6:c3266907/7a79d921 7:3a3ece0c/177dd955
        7:50ddfed0/3d7de8e2 7:ba5956a8/ff01e5bf 7:e0412919/cd02d87b 7:fabd1b29/fcc0ad80
        9:1cb24333/951379ce 9:1e363afc/18838d79 9:42f7605d/9b66b0bd
    """) | {
        "18:1f16c8e9/be5c5547": "a copy hint beside its box: LayoutSite measures the text; tooltip lines size themselves",
        "7:7383ffe1/e53d571a": "its button takes the text's width plus 24 (OrderTracker.lua), so ours is not cut",
        "4:7c95cc2b/07092127": "a short state word, 39 px; not seen cut in the game yet",
        # Mastercraft 2.4.7 pin (2026-12-21): new places of old labels, or new labels, flagged by the rule's guess
        # (nowrap / tab / fit-en within 6 lines). Each is the glossary's word or already the shortest whole one
        # (the longer ones were cut: «Усі рецепти», «Що розчаклувати?», «Відійшов?», «у мережі»). Not seen cut
        # in the game yet: look at them in the next /uadd audit and shorten what the measure shows cut.
        "10:f65c7586/a4004aed": "party announce toggle; no shorter verb that keeps 'to the party'",
        "14:29bf8561/9cb62044": "Gold page total line; «Разом» plus the estimate mark, no shorter whole form",
        "18:7167926c/4f298243": "the slot holds a character name; the line's width follows the name",
        "5:0f3ea775/3887f4ee": "a verb button word; «створити» is the module's word for this sense",
        "6:d3ea407c/b672f243": "«Підсумки» is the word other modules use (glossary follow); «Разом» would split it",
        "7:8b227988/246cde51": "the slot holds an age; «бачили» is the shortest whole word",
        "9:c52819c9/03dc0ed3": "a filter label; no shorter whole phrase for 'can be crafted'",
        "7:db588576/9b37df71": "its dropdown hangs on the label's right edge (Goals.lua), so the label takes what it needs",
    },
    "UADD_OneForAll": _base("""
        10:0df6f7a1/8f4bec8c 10:13a22b9e/8c6e5054 10:71d7112c/23f791da 10:7e64cf6d/84d4517d 10:84b1f05c/ef60ea98
        10:a32ab8c6/59e3add0 11:0af08079/47c69d73 11:40cabab4/5ad73a7f 11:40eb84d3/b82adada 11:9b9f4593/b2a59ce3
        11:b8cc6413/a0faadb9 11:ccb4d5f7/fa43ffbb 11:f9484e84/89f52f8e 12:24a8628e/11c8c73a 12:50ae4230/5225980d
        12:6a04642b/d3fe46b7 13:997026d2/4c0945c3 13:997026d3/4c0945c4 13:bb6c1be2/8b35ecaa
        13:d92c6b2f/6c10db5b 13:f581f678/160b79dc 14:11027bc1/baa12fe6 14:1e475c02/4143f767 14:4cd9193b/2e1ee1bc
        14:b7c97263/c00cec5f 15:686ac1e6/1496971c 15:aa6cc66b/28065e3f 15:d37e9e36/37ad0aac 16:2ce32bff/7f0750ee
        16:3f6b9c31/b30a3bf8 16:68645144/42ce2b37 16:9aeea611/440ffe58 16:c3cee895/4f9c4ab0 16:daa2c7d9/e20e139b
        17:1ad17c87/c5d9668d 17:5139a534/54c83e66 17:52a67a0b/d65c35a4 17:7b0732d7/13875bdb 17:f9263237/558cbb5c
        18:7bbdb7f3/df06bf65 18:818ccf93/86030e38 19:8f06c3bb/ad014fb0 20:1537d15b/0f8cf505 20:2d0bc167/0518d782
        20:ff1d4c92/f7b7f786 22:176023aa/8756d56e 22:6263b96b/5dc463fd 22:821c83c3/cf260a6f 22:ec7ac105/a7c54711
        23:a47172cc/c5aedff9 24:609c44ca/8f76d429 24:8c5f4cd2/3e97ccdb 24:a0c4104b/f1f4931b 25:5b510a32/8da1fa42
        25:9f91e07e/356bf5c9 3:0b87d5be/f90a7d2f 3:0b87db35/9749c5f5 3:0b87ff6e/b296c8b1 3:0b880763/63adcbd3
        4:7c87eb0a/9973587b 4:7c887790/a97ad964 4:7ca037eb/b8be1c3e 5:0cf61be8/42c0a751 5:0cf88a3b/b3a0942a
        5:0e063143/e61d9492 5:0e17a518/85753c4d 5:0e2de2e9/2026ffd6 5:0fac6527/3a49255a 6:12cf302a/cfe5f84d
        6:a6b5d595/f47f843e 6:ab41f40b/ee8ae3e3 6:adde7058/04324881 6:b2d1618b/3d753cec 6:c41d3959/ba39f049
        6:cd4f6d8a/3271c78c 6:d3bc4948/693f0f2e 7:a654977a/1c90da2f 8:04f0ff75/435aec32
        8:3db4952e/3175d837 8:6c8dc93c/e2beb7e8 8:8aca3ff6/51b7b779 8:a0d33c75/2f5947a6 8:bb59ce3f/fc53dd30
        9:3e32f8b5/0185cebc 9:468c47ae/baff3821 9:8d9e02f3/0c73e218 9:a0e1f890/2212a558
        9:fe0fe2d3/003ebc37
    """) | {
        "7:47be333f/b45eeb8a": "a legend and a filter menu entry that size themselves to the text (ProfessionRecipes.lua)",
        "8:c6a9167c/f7a05cf6": "inside a full-width row (396 px, ProfessionRecipes.lua and Dungeons.lua), not a narrow column",
        "13:9822978a/5c61b87c": "its book popup's snooze button is 130 wide (Proximity.lua SetSize(130, 25), 6.19.1); "
                                "ours is 108 px at size 12",
        "10:66d0a2c0/ea6a5311": "no tab: a check label (UI/QoL.lua), a What's New title and the Characters info line, "
                                "whose label has 124 px before its value (UI/Characters.lua infoLine, x 6 to 130)",
        "24:d35200af/e31aa19d": "a chip that takes its text's width, a row's second line and a detail line (Dungeons.lua "
                                "keyLabel, Attunements.lua det.sub)",
        "11:9148045c/6eda6b1a": "a tooltip's title line (AllBossLoot.lua, Dungeons.lua): the tooltip sizes itself",
    },
    "UADD_OpenMap": _base("""
        12:43eb8c49/b2407ad1 12:60f85514/78158c8f 13:8d16698c/589207c5 14:1e475c02/4143f767 15:510f627c/ed12599e
        19:25f99e92/b9a91c7a 19:3933dff3/007641e3 20:5020b27b/6be42016 21:7312bb94/0a6a9b91 21:7f695b11/1c25025e
        22:3324c5bd/9d9777f3 22:c4ec7d50/21c3e160 23:3dd9c412/3c150e54 23:ba8d5299/6c90677b 23:e6d3f9ec/91da5267
        2:00597902/0db3d006 3:0b8898a0/24a37d73 4:7c82ea56/c2b1713d 4:7c88a33a/ea9897c1 4:7c88a343/0182273f
        4:7c892ff8/5793e2b3 5:0ce7db7e/0ed3db01 6:b3093c9a/d7b3d9f8 6:cd4f6d8a/3271c78c 7:8f241115/9d148c32
        8:05a13e77/9b1e5981 8:c5616232/c9bcd1a3 8:f6f7d3cc/992f8a79
    """),
    "UADD_Plater": _base("""
        12:7a845ce9/28b547ee 12:d0e9af5e/4d468d56 13:47f2e15b/04bf0800 13:a08096d9/dd2becb8 20:8a0b74a2/6527ee78
        4:7c83b400/1038b4cf 4:7c887790/a97ad964 4:7c88f34a/33ffdae0 4:7c8cdcea/8a38e3eb 5:0cd45c0b/8ffc4274
        5:0e063143/e61d9492 8:904612a5/19004667
    """),
    "UADD_Questie": _base("""
        10:4faf50f7/7b3cbe33 10:97e9cd2f/1a6079ba 11:dde2718f/f5432eaf 12:0613b03a/57e83a98 14:903dbaa1/05bf97a9
        15:077eea11/18083d19 15:1412642f/f3f75b1f 15:1cc7a39d/3e034be2 15:c6693412/b413899e 16:0d257c07/2046a1e9
        17:4481c4a9/f650dc35 17:c4e85868/c9762c95 19:6f69fbd9/b00fdfc8 3:0b880763/63adcbd3 5:0d602d41/e38ff9c3
        6:cd4f6d8a/3271c78c
    """) | {
        # 12.21 Advanced > IDs rows (pinned NativeOptionsAdvanced.lua 107-118). The "tab" signal is the options
        # engine's `tabs.advanced` a few lines below, not a tab. A place checkbox sits in a "quarter" control:
        # 0.24 of the canvas minus 5 px (QuestieOptionsLayout.lua 30, 238), its label that minus 40 px
        # (QuestieOptionsControls.lua 33, 186): about 100 px on a 600 px canvas, and it wraps.
        "7:50ddfed0/3d7de8da": "IDs place checkbox label in a quarter control (~100 px, wraps): «Підказка» is 52 px",
        "7:4f876291/757944d9": "IDs place checkbox label in a quarter control (~100 px, wraps): «Подорож» is 57 px",
        "5:0e1c1865/8ae79ce7": "shown only in the Journey details' requirement line (JourneyQuestDetails.lua 716, a "
                               "wrapping text row, label: value); «Закляття» is 49 px",
    },
    "UADD_RareScanner": {
        **{k: "an icon button's tooltip (RSCustomNpcList.lua CreateRowButton): the tooltip sizes itself"
           for k in ("15:6cd9bd40/a4b53e6a", "17:0c15e16c/82885323")},
        "4:7c887790/a97ad964": "a row of a full-width dropdown (RSDesignerControls.lua)", "5:0e063143/e61d9492": "same",
        "4:7c8cdcea/8a38e3eb": "a group's heading over the whole panel (RSDesignerControls.lua Group)",
        "6:adde7058/04324881": "a button half the panel wide (RSDesignerThemeOptions.lua, relWidth 0.49)",
    },
    "UADD_RoadToSixty": _base("""
        10:654ca02e/14c6b05e 11:cb609b81/22908df0 12:8fd0686d/a8a1ec21 21:0f3807ac/3881969c 23:fbcb2fdd/d83d0247
        24:17a20aae/dc6ae6e0 3:0b87d4ae/fc6fa036 3:0b880763/63adcbd3 3:0b881080/55b2fb32 4:7c89bbd5/43ef1b88
        4:7c8ca442/cdebf00c 5:0cf88a3b/b3a0942a 7:ba5956a8/3c850c8d
    """),
    "UADD_ShortestPathForever": _base("""
        22:2957e856/317ee8be 4:7c8a4b57/70457d70
    """),
    "UADD_Syndicator": _base("5:0f88d15a/177dd022"),
    "UADD_TellMeWhen": _base("""
        12:00fda57b/8fa9adc1 18:87ec0205/df2c0966 4:7c8646ce/09eb118e 4:7c86cb0e/e3900ac9
    """),
    "UADD_TomTom": _base("""
        5:0cf88a3b/b3a0942a 5:0dddd1c2/a2134b51
    """),
    "UADD_WhatTheWhisper": _base("""
        10:61f7390f/b426eecc 12:7b96daf7/a3194fd7 12:91ae3cbd/517aa123 12:f1c6e738/caab6a15 16:75431b37/f7d44ff3
        17:0ec2c71e/d3261ef5 22:8168c8fc/c6894fc4 4:7c8cc90f/53427952 4:7c8cdcea/8a38e3eb 5:0cf88831/c1e6c4ae
        5:0cf88a3b/b3a0942a 5:0e2d9ee6/a60778aa 6:adde7058/04324881 8:8aca3ff6/51b7b779 9:90337739/fef9cd89
    """),
    "UADD_WoWForeverFitness": _base("""
        11:e2e78031/d7884fe2 12:047fc9af/c3c9b252 13:57d51985/b44974f0 14:6a3bbac5/bbbcbd9c 14:fb02e9c5/e00adfc4
        15:477da8fd/5b9cd4c3 15:ccf4209c/a2116801 16:e1c43900/c46dd73d 17:56e55a78/7b6ee19e 18:6aa367d2/80c96877
        20:159dd0b4/950822c1 24:7f229f40/ada93fc9 24:f49184d0/12265b49 3:0b881080/55b2fb32 4:7c82ea56/c2b1713d
        4:7c85e4eb/a85ac054 4:7c8672a5/4938d165 4:7c888a95/e8694ed0 4:7c88a236/c3a4c559 4:7c88a343/0182273f
        5:0d0690ab/2516bfa8 5:0e14e66d/bb274650 6:a6b5d595/f47f843e 6:b190027c/83793c56 6:b72d048e/688c59f0
        7:47ad15b9/f909be40 7:690d4839/8bf5127e 7:d14d83de/8ffc4274 8:32330da6/49637a07 8:88c95426/9ebeed7f
        8:8aca3ff6/51b7b779 8:9c0a8761/251ddb8d 9:e2a184b3/4bd37335
    """),
    "UADD_Wuber": {
        "10:acb4e328/1d0daa54": "a T.Badge, which grows with its words (text + 18); the no-wrap near it is the note "
                                "beside it on the Confirm card (UI/Rider/Confirm.lua), not this label",
    },
}
from width_allow_bbf import ALLOW_BBF  # noqa: E402  (BetterBlizzFrames, split for size)
from width_allow_scrap import ALLOW_SCRAP  # noqa: E402
ALLOW.update(UADD_BetterBlizzFrames=ALLOW_BBF, UADD_Scrap=ALLOW_SCRAP)
