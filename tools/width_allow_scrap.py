"""Scrap2's part of width_allow.py (its rules are there), split for size. Read in Scrap2 1.0 (the lines are its code's)."""
_MENU = "a row of a game menu (window/menus.lua), and the menu grows with its widest row"
ALLOW_SCRAP = {
    "7:6c138a0b/b7649af2": "the button under the tags is 142 px wide (window/window.xml:94): our two words fit",
    **{h: _MENU for h in ("11:86f57b6b/375144a8", "8:ee808c6b/e1d76f66", "9:1029624f/e192f0e2", "9:29b6af8f/fe382fc8",
                          "9:d5266334/8c766254")},
}
