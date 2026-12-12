# Glossary rows: loot terms

Split out of GLOSSARY.md on 2026-12-12 (size budget). Same form: `| English | meaning ("Українське") | entry |`.
Words first needed by AtlasLoot Forever; each entry's file is in its row.

| English | Meaning | Entry |
| --- | --- | --- |
| Hide Frame, Improve Contrast, My Class only, Class Filter, Sort:, Order: high to low / low to high (AtlasLoot, 2026-12-12) | "Сховати вікно", "Підвищити контрастність", "Лише мій клас", "Фільтр за класом", "Сортування:", "Порядок: від більшого до меншого / від меншого до більшого" | `ui.hide_frame` ... `ui.order_asc` in `ui2.lua` |
| Mouse wheel changes pages, Chat Link, Dress up, Undress item, Set Favourite, Active list, Global lists, Lists, Profile (AtlasLoot, 2026-12-12) | "Колесо миші гортає сторінки", "Посилання в чат", "Приміряти", "Зняти предмет", "Додати в Обране", "Активний список", "Глобальні списки", "Списки", "Профіль" | `ui.mouse_wheel_pages` ... `ui.profile` in `ui2.lua` |
| ItemID, Contains, Content, Background, Copy Box, Prediction, overcapped (AtlasLoot, 2026-12-12) | "ID предмета", "Містить", "Вміст", "Фон", "Поле копіювання", "Прогноз", "перевищено ліміт" | `ui.item_id` ... `ui.overcapped` in `ui2.lua` |
| Pre-BiS, Equip level, Set item, Sets, Dungeon / Class / Raid Sets, Non Set (AtlasLoot, 2026-12-12) | "Пре-БіС" (BiS stays «БіС»), "Рівень екіпірування", "Предмет комплекту", "Комплекти", "Комплекти підземель / Класові комплекти / Рейдові комплекти", "Поза комплектом" | `gear.pre_bis` ... `gear.non_set` in `gear.lua` |
| Tabards, Unobtainable, tokens, Companion (AtlasLoot, 2026-12-12) | "Табарди", "Недоступне", "жетони", "Компаньйон" | `gear.tabards` ... `gear.companion` in `gear.lua` |
| mats, required skill, Recipe source, Secondary Professions, Smelting, Transmutes, Enhancements (AtlasLoot, 2026-12-12) | "матеріали", "потрібна навичка" (not «майстерність»; Skill is «навичка»), "джерело рецепта", "Другорядні професії", "Плавлення", "Трансмутації", "Підсилення" | `prof.mats` ... `prof.enhancements` in `professions.lua` |
| Raw Gems, Oil, Armor Kits, Plans, Books, Bait (fishing) (AtlasLoot, 2026-12-12) | "Необроблені самоцвіти", "Олія", "Набори для броні" (UALL Forever's words), "Креслення", "Книги", "Наживка" (not DBM's raid slang «Байт» `raid.bait`) | `prof.raw_gems` ... `prof.bait` in `professions.lua` |
| Normal, Heroic (difficulty), Hard Mode, Trash Mobs, Loot table, Sells (AtlasLoot, 2026-12-12) | "Звичайний", "Героїчний" (the quest tag stays «Героїчне»), "Складний режим", "Звичайні вороги" (the landed Trash word), "таблиця здобичі", "Продає" | `journal.difficulty_normal` ... `journal.sells` in `loot.lua` |
| Content phase, Honor / Point Calculator, Quest objective, Open World, Capitals, Misc (AtlasLoot, 2026-12-12) | "Фаза контенту", "Калькулятор честі / очок", "Ціль завдання" (landed Objective word), "Відкритий світ", "Столиці", "Різне" | `journal.content_phase` ... `journal.misc` in `loot.lua` |
