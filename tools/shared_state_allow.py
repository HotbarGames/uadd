"""ALLOW for tools/test_shared_state.py: (file, kind) -> (how many, why), each risky call outside the core helpers.

More uses than the number fails (a new one: use a helper), fewer fails too (lower the number). "TODO: move to
helper" marks old uses that should go through a core helper.
"""

FONT_FIX = "module font helper: Cyrillic file on one FontString, back with its font object"
TODO = "TODO: move to helper (U.SaveFont / U.FontBack in UADD/Font.lua)"; CYRON = "CyrOn: after U.SaveFont, read back; U.FontBack"
OWN_FONT = "our own named font object (UADD_...), a copy with the Cyrillic file"
SWAP = "the addon's global strings (key binding names), swapped both ways on on/off"
PROBE = "the font probe (lesson 44): only FontStrings of its own hidden frame and its own UADD_ProbeFont"
GLYPHS = "the glyph probe (UADD/Glyphs.lua): only the one FontString of its own hidden frame, read back"
ALLOW = {
    ("UADD/Probe.lua", "set font"): (2, PROBE), ("UADD/Probe.lua", "new font"): (1, PROBE),
    ("UADD/Glyphs.lua", "set font"): (1, GLYPHS),
    ("UADD/SelfTestAudit.lua", "set font"): (1, "the audit's width probe (/uadd audit): only the one FontString of "
                                                "its own hidden frame"),
    ("UADD/BoxChars.lua", "set font"): (1, "the box probe (U.BoxChars): only the FontString of its own hidden frame, "
                                           "read back"),
    ("UADD/CharFix.lua", "new font"): (1, OWN_FONT + ": UADD_AltFont<n>, 64 at most"),
    ("UADD/Core.lua", "global write"): (1, "SLASH_UADD1: the /uadd command"),
    ("UADD/Core.lua", "game field"): (1, "SlashCmdList.UADD: the /uadd command"),
    ("UADD_Auctionator/Fonts.lua", "set font"): (3, FONT_FIX),
    ("UADD_AutoPotion/Bindings.lua", "global write"): (2, SWAP), ("UADD_Bagnon/Locale.lua", "global write"): (1, SWAP),
    ("UADD_LiteMount/Tables.lua", "global write"): (2, SWAP),
    ("UADD_DialogueUI/Fonts.lua", "set font"): (3, FONT_FIX + "; " + TODO),
    ("UADD_DungeonJournal/Fonts.lua", "set font"): (1, FONT_FIX + "; " + TODO),
    ("UADD_DungeonJournal/Fonts.lua", "new font"): (1, OWN_FONT),
    ("UADD_ForeverXPBar/Fonts.lua", "set font"): (3, FONT_FIX),
    ("UADD_GatherMate2/Swap.lua", "global write"): (2, SWAP),
    ("UADD_Pawn/Swap.lua", "global write"): (2, SWAP),
    ("UADD_Pawn/Scales.lua", "global write"): (2, "PawnAddTooltipLine: wrapped only while on; off puts the exact function under ours back"),
    ("UADD_Questie/HeaderFont.lua", "new font"): (1, OWN_FONT),
    ("UADD_Questie/HeaderFont.lua", "put object"): (1, "our own font object UADD_QuestieHeaderFont on its header"),
    ("UADD_DungeonJournal/Language.lua", "put object"): (1, "our own named copy (ns.Fonts.FontFor), else "
                                                            "GameFontHighlight"),
    ("UADD/Probe.lua", "put object"): (1, PROBE),
    ("UADD_Questie/Locale.lua", "global write"): (1, "QUESTIE_LOCALES_OVERRIDE: Questie's own documented locale switch"),
    ("UADD_Questie/ChatWords.lua", "game field"): (1, "Questie.Print: its arguments in English while the chat's font has no "
                                                      "Cyrillic; a post-hook cannot change them, U.ChatHook is off in instances"),
    ("UADD_WaypointUI/Fonts.lua", "set font"): (1, "Cyrillic file on Waypoint UI's own font objects after "
                                                   "U.SaveFont, read back; back with U.FontBack"),
    ("UADD_Mastercraft/Kept.lua", "set font"): (1, "Mastercraft's own SetFont wrapper on its own label, to give "
                                                   "its own file back; read back, else its raw setter"),
    ("UADD_Mastercraft/HomePage.lua", "set font"): (1, "the start page's own file back on its own label, when its "
                                                       "fitter read ours and an English text came (lesson 83)"),
    ("UADD_ForeverUwU/Screen.lua", "set font"): (1, "Forever UwU's own Mochiy file back on its own label after its "
                                                    "English (Mochiy has no Cyrillic, lesson 83); in pcall"),
    ("UADD_Scrap/Bindings.lua", "global write"): (2, SWAP), ("UADD_WhatTheWhisper/Swap.lua", "global write"): (1, SWAP),
    ("UADD_WhatTheWhisper/Fonts.lua", "set font"): (1, "Cyrillic file on WhatTheWhisper's own 12 font objects while the "
                                                       "font picked there has none, read back; its own file back"),
    ("UADD_WowheadQuickLink/Module.lua", "global write"): (1, SWAP),
    ("UADD_Baganator/Bindings.lua", "global write"): (2, SWAP),
    ("UADD_Wuber/Words.lua", "global write"): (1, "Wuber's own key binding names: only their own English put back"),
    ("UADD/Lines.lua", "chat replace"): (2, "core chat bus (U.ChatHook): one wrap for all modules, lesson 35"),
}
# "walk": none allowed. Every list of a frame's regions or children goes through U.Regions / U.Children
# (UADD/Guard.lua: count first, a list under pcall; lesson 73 again).
