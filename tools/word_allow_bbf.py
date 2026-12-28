"""BetterBlizzFrames' part of word_allow.py (its rules are there), split for size. Widths: our font, px of the
addon's own code (tools/width_allow.py names the lines)."""

ALLOW_BBF = {
    ("BetterBlizzFrames", "7c9b47f5", "нікого"): ("SENSE", "the value after «Без портрета для:»: no unit, not an empty «Немає»"),
    ("BetterBlizzFrames", "9b8f53ea", "сховати рамку"): ("SENSE", "a unit frame on screen, not a window"),
    ("BetterBlizzFrames", "4dc790be", "розмір рамки"): ("SENSE", "the size of the whole border art, not the thickness of its line"),
    ("BetterBlizzFrames", "0f704b8d", "ім'я"): ("SENSE", "the first name of a character, not the first in an order"),
    ("BetterBlizzFrames", "7c99f459", "прізвище"): ("SENSE", "the last name of a character, not the last in an order"),
    ("BetterBlizzFrames", "e65d1c61", "не для класу: %s"): ("SENSE", "a setting skips a class; the slot is a class name in the nominative"),
    ("BetterBlizzFrames", "1c8a8bad", "закріпити"): ("SENSE", "lock the cast bar in place, not a glow that does not move"),
    ("BetterBlizzFrames", "894cc417", "розмір назви макросу"): ("SENSE", "the size of the macro's name on a button, not of the text inside the macro"),
    ("BetterBlizzFrames", "106d8b86", "час"): ("SHORT", "the seconds shown on a cast bar; a checkbox in the page's last column has 36 px to the edge: «Час» is 22 px, «Таймер» 44"),
    ("BetterBlizzFrames", "ba8a9282", "системний чат"): ("SHORT", "a checkbox with 89 px to the next column: «Системний чат» is 87 px, 13 letters, «Системні повідомлення» is 21"),
    ("BetterBlizzFrames", "8b10cf7a", "перезапуск"): ("SHORT", "a button 85 px wide holds 81 px, 13 letters: «Перезапуск» is 10 (70 px), «Перезавантажити» is 15"),
    ("BetterBlizzFrames", "2b81de08", "без значка"): ("SHORT", "two checkboxes share a 169 px column with their words, 10 letters each: «Без значка» is 10, «Сховати значок» is 14"),
    ("BetterBlizzFrames", "bb3b830e", "без кнопок чату"): ("SHORT", "a second checkbox starts after these words and its own words ran under the next column (owner's screenshot, 2026-12-28): «Без кнопок чату» is 15 letters, «Сховати кнопки чату» is 19"),
    ("BetterBlizzFrames", "590a5f04", "грати звук"): ("SHORT", "a second checkbox starts after these words and must stay in the frame: 10 letters, as the English; «Грати звук» is 10, «Відтворити звук» is 15"),
    ("BetterBlizzFrames", "0f174e50", "рівняти"): ("SHORT", "a label with 42 px between a slider and its menu, 7 letters: «Рівняти» is 7 (45 px), «Вирівняти» is 9 (61 px)"),
    ("BetterBlizzFrames", "0f667509", "ще"): ("SHORT", "a slider's label, 55 px, 9 letters with the number: «ще: -20» is 7, «додатково: -20» is 14 (82 px)"),
}
