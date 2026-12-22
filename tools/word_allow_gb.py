"""Glowing Bars short labels whose Ukrainian may differ from the glossary or from the other modules (2026-12-21).

Same keys, reasons and rules as tools/word_allow.py (module without UADD_, hash of the normalised English, our
Ukrainian normalised) -> (reason, why); word_allow.py merges this table into its ALLOW. Never the English here.
"""

ALLOW_GB = {
    ("GlowingBars", "1132f97b", "сповіщення рейду"): ("SHORT", "sound label in a 17-letter list box: «Сповіщення рейду» has 16, the glossary's «Попередження рейду» 18"),
    ("GlowingBars", "07e1c198", "готовність групи"): ("SHORT", "sound label in a 17-letter list box: «Готовність групи» has 16, EllesmereUI's «Перевірка готовності» 20"),
    ("GlowingBars", "be463eea", "сповіщення"): ("SHORT", "table column head in an 11-letter box: «Сповіщення» has 10, «Повідомлення» 12 (the tip names the column the same)"),
    ("GlowingBars", "192be55c", "перезапуск"): ("SHORT", "button in a 10-letter box: «Перезапуск» has 10, «Перезавантажити» 15"),
    ("GlowingBars", "7c94786d", "панелі"): ("SENSE", "a tab of the action bars (ui.action_bar «Панель дій»), not status bars (ui.status_bar «Смуга»)"),
    ("GlowingBars", "192ddc68", "відновити"): ("SENSE", "bring hidden windows back, not repair worn gear at a vendor (vendor.repair «Ремонт»)"),
    ("GlowingBars", "0f259dfe", "менше"): ("SENSE", "a column and rule word: fewer than a number (ui.below), not the position «Знизу»"),
    ("GlowingBars", "f3d61338", "завчасно"): ("SENSE", "a column: how long before it runs out (ui.before), not the plain preposition «До» of ForeverXP Bar"),
    ("GlowingBars", "88f02be5", "менеджер cdm"): ("SHORT", "tab and Glow on choice, 18-letter box: «Менеджер CDM» has 12, the glossary's «Менеджер перезарядження» 23"),
    ("GlowingBars", "774e3c3c", "сигнал у місті"): ("SHORT", "choice in a 14-letter button: «Сигнал у місті» has 14, the glossary's «Сповіщення в місті» 18"),
    ("GlowingBars", "f83b9c24", "дпс"): ("SENSE", "the group role in a role picker (Tank, Healer, Damage; role.dps «ДПС»), not damage dealt («шкода»)"),
    ("GlowingBars", "0b88b3d2", "вибрати"): ("SHORT", "button in a 10-letter box: «Вибрати» has 7, «Використання» 12 and «Використати» 11 do not fit"),
    ("GlowingBars", "192cc41d", "змінити"): ("SHORT", "button in an 8-letter box: «Змінити» has 7, the glossary's «Перейменувати» 13"),
}
