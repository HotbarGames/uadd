"""More of BetterBlizzFrames that stays English on purpose, for tools/coverage_list.py (it reads each *STAY* table of
tools/bbf_rules*.py): rows whose UA is left empty, and game globals. A global here is the game's own word on the game's own frame or in its fight HUD (decisions 3 and 5 of the module)."""

_HUD = "a word of the fight HUD, as the game shows it (decision 3)"
STAY_ROWS = {        # Code.<hash> -> why its review row has no Ukrainian
    "Code.b88d72c2": "a power's own name in the colour grid; no source has a word for it (lesson 9)",
    "Code.1b61271e": "a game edition's name on a background's row (names stay)",
    "Code.72e36e5c": "a library's name on a background's row (names stay)",
}
STAY_GLOBALS = {     # game global -> why
    "COMBO_POINTS_POWER": "the title of the game's own combo point tooltip, set back as the game has it",
    "BN_UNABLE_TO_RESOLVE_NAME": "the game's own system message in chat, printed as the game would",
    "DEAD": _HUD, "YOU": _HUD,
    "LOSS_OF_CONTROL_DISPLAY_INTERRUPT": _HUD, "LOSS_OF_CONTROL_DISPLAY_INTERRUPT_SCHOOL": _HUD,
    "LOSS_OF_CONTROL_DISPLAY_STUN": _HUD, "LOSS_OF_CONTROL_SECONDS": _HUD,
}
