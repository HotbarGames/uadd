"""Leatrix Plus labels whose Ukrainian may differ from the glossary or from the other modules (split 2026-12-22).

Same keys, reasons and rules as tools/word_allow.py (module without UADD_, hash of the normalised English, our
Ukrainian normalised) -> (reason, why); word_allow.py merges this table into its ALLOW. Never the English here.
"""

ALLOW_LP = {
    ("LeatrixPlus", "f3940cd3", "смугастий"): ("SENSE", "an XP bar style with barber-pole stripes, not the game's barber"),
    ("LeatrixPlus", "55629573", "непрозорість смуги"): ("SENSE", "the XP status bar (ui.status_bar), not an action bar "
                                                                "panel as in EllesmereUI"),
    ("LeatrixPlus", "fe132c43", "вікна"): ("SENSE", "the game's windows (a settings page); the glossary's word is a drawn border"),
    ("LeatrixPlus", "fa83f7de", "покращення"): ("SENSE", "a settings section of interface improvements (the minimap), "
                                                         "not crafted item enhancements (prof.enhancements)"),
    ("LeatrixPlus", "7c9e1b4b", "стоп"): ("SENSE", "stop a sound or action (a button); the glossary's word is a stop on a route"),
    ("LeatrixPlus", "f66674e6", "виберіть"): ("FORM", "the imperative of the glossary's verb"),
    ("LeatrixPlus", "7c9f191b", "назад"): ("SHORT", "undo button: box fits 6 letters, the glossary's word has 9"),
    ("LeatrixPlus", "1304dc16", "параметри"): ("SHORT", "settings button: box fits 10 letters, the glossary's word has 12"),
    ("LeatrixPlus", "7c989e34", "річ"): ("SHORT", "item button: box fits 6 letters, the glossary's word has 7"),
    ("LeatrixPlus", "7c97d2ee", "інфо"): ("SHORT", "help button: box fits 6 letters, the glossary's word has 7"),
    ("LeatrixPlus", "7c97fd8e", "старт"): ("SHORT", "home button: box fits 6 letters, the other modules' word has 7"),
}
