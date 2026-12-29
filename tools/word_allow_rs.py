"""RareScanner labels whose Ukrainian may differ from the glossary or from the other modules (split for size).

Same keys, reasons and rules as tools/word_allow.py, which merges this table into its ALLOW. Never the English here.
All of them are from its own settings window (1.60), where alerts are designed.
"""

ALLOW_RS = {
    ("RareScanner", "107249a7", "кошик"): ("SENSE", "a dustbin icon on a button, not weak enemies"),
    ("RareScanner", "192fd716", "продовжити"): ("SENSE", "resume a paused countdown (a button), not go to the next page"),
    ("RareScanner", "7c9e1b4b", "стоп"): ("SENSE", "stop the countdown (a button); the glossary's word is a stop on a route"),
    ("RareScanner", "0f393e5c", "скриня"): ("SENSE", "a picture of a treasure chest, not the armour slot"),
    ("RareScanner", "86079f9c", "смуга заголовка"): ("SENSE", "the strip behind an alert's title; the glossary's word is a window's top strip"),
    ("RareScanner", "7c9c525b", "пуск"): ("SENSE", "a player's play icon on a button, not playing a game"),
    ("RareScanner", "106daa27", "заголовок"): ("SENSE", "the heading of an alert, not a pin's name"),
    ("RareScanner", "1bca020f", "звичайна"): ("SENSE", "the ordinary look of the arrows, not a simple mode"),
    ("RareScanner", "00a2db26", "напрямні"): ("SENSE", "lines that things stick to in an editor, not guide books"),
}
