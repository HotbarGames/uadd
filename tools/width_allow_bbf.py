"""BetterBlizzFrames' part of width_allow.py (its rules are there), split for size.

Each row's places were read in its forever/gui.lua 2.2.5 (2026-12-27; the numbers are its lines) and our words measured
in our font at the size drawn. A plain button holds its width - 4 px, a dropdown its width - 24 px. What stands beside
a word on the real pages: step "layout" of tools/harness/flow_bbf_real.py.
"""
WHY = (
    ("only a tooltip's title or line, and tooltips grow: 2243, 3856 and 5936, 10422, 3499 and 12776, 5831",
     "11:81c6e4a1/0859e676 6:adde7058/04324881 23:91998f4e/968dc90f 18:c69b3c25/af755f95 22:546c8952/fc1d8ed1"),
    ("title centred over a 210 px box (2203-2218): 133 px at most at size 14",
     "12:2fee15c9/8928a6e0 14:6d99432b/4419f661 14:015e4be7/4878f571"),
    ("button 104 px (9804): 94 px", "10:0372ea7b/e6be7fd8"),
    ("button 132 px (10653), and 110 px where the short one stands too (5800): 102 and 82 px",
     "13:29e319b8/21f9e424 9:2c7e9eeb/bd4b39a4"),
    ("button 139 px (10640): 134 px", "15:e2f8a516/57b692f0"),
    ("button 150 px (16100, 16171): 114 px", "17:71c823e7/27076222"),
    ("button 120 px (15773): 53 px", "4:7c8c3f34/ecd859e6"),
    ("button 73 px (2240): 48 px", "6:b18dc667/6496a6a7"),
    ("buttons 85 px (11781) and 96 px (9841): 70 px; the popup's button is widened by Popups.lua", "9:fb82ab1a/4f5f6ff5"),
    ("buttons 50 px (3967, 5836) and 60 px (3723): 43 px", "3:0b87d4ae/fc6fa036"),
    ("narrowest button 48 px (4880): 49 px, half a pixel a side over the edge, centred and not clipped; the others are "
     "64 px and more", "5:0e043268/83f1e0c4"),
    ("button 37 px (13119): 42 px, and the module makes the button 50 px wide (Fit.lua; its room on the right is free). Its "
     "other places are checkboxes, a slider and a title", "4:7c86cb0e/e3900ac9"),
    ("a checkbox alone on its row (13806), 207 px; also the title of a 260 px window (13810)", "23:b2ec6d7a/498bf276"),
    ("a checkbox, the last in its row (12845): 154 px, ends at 554 of the page's 680 px", "18:82048297/9acab212"),
    ("text in a dropdown 155 px wide (480-488, 13811): 107 and 108 px", "14:ee1c50d6/2778cadd 13:18e5fa75/a662f784"),
    ("label centred over a 155 px dropdown (11934, 12533): 54 px", "7:3a31ad76/d30a74d0"),
    ("a dropdown 175 px wide (2341, 2383-2391) and its menu, which grows: 70 px at most",
     "3:0b8822b8/c37e8c8f 4:7c87eb30/f3d452f0 5:0df418c3/bc400dee 6:a93575c6/f5be1d5f"),
    ("a dropdown 72 px wide (4836), drawn at size 10: 37 and 48 px of 48; the others are 120 px and more",
     "4:7c887790/a97ad964 5:0e063143/e61d9492"),
    ("label before a menu, size 13: 45 px; free are 50 px (616-642, 13511) and 42 px after a slider (4844), whose last "
     "3 px are the empty edge of its frame", "5:0cd43e30/ea6b3786"),
    ("slider labels (4814-4820: 90 px wide, 100 px apart), size 11 with the number: 81 px at most; as a label before a "
     "menu (616-642: 50 px, size 13) the first is 42 px", "4:7c8c61c0/2490508e 8:e432f224/1cb15f49 8:d074c705/1cb15f4a"),
    ("headings over a 125 px dropdown, 178 px apart (2.2.6: 5688-5711), and headings alone on their row (4756, 4820): 100 px at size 14", "10:535068ab/5ae6b269 10:93402220/1ab30b23"),
    ("a checkbox with 205 px to the next column (2.2.6: 10686): 158 px", "18:be397578/6702f39e"),
    ("button at least 80 px (2.2.6 shared/functions.lua: 223): 62 px; the popup's is widened by Popups.lua", "7:5f12ec2b/01a01153"),
    ("red line of its own, the button is anchored to its right edge (2.2.6 shared/functions.lua: 216-224)",
     "20:f701c6c0/3e09cdf4"),
    ("a word alone in the middle of a window (16134, 16167)", "2:005974c6/f7b26334"),
)
ALLOW_BBF = {h: why for why, hashes in WHY for h in hashes.split()}
