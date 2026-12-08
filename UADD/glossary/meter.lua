-- UADD glossary, damage meter terms, Details! Damage Meter, 2026-12-08. Shared by every module.
-- One line per meaning. Rules: docs/GLOSSARY.md. Terms the glossary already had are not repeated here.
local E = UADD.Glossary.Add

E{ id = "meter.segment", en = "Segment", uk = "Сегмент", note = "One fight's saved data. Not ui.segments (parts of a bar). Details, 2026-12-08." }
E{ id = "meter.overall", en = "Overall", uk = "Загальний", note = "Mode: all fights added up. Details, 2026-12-08." }
E{ id = "meter.overall_data", en = "Overall Data", uk = "Загальні дані", note = "The sum of all segments. Details, 2026-12-08." }
E{ id = "meter.total", en = "Total", uk = "Разом", note = "The sum column. Details, 2026-12-08." }
E{ id = "meter.current", en = "Current", uk = "Поточний", note = "The fight now. Details, 2026-12-08." }
E{ id = "meter.current_segment", en = "Current Segment", uk = "Поточний сегмент", note = "The fight now. Details, 2026-12-08." }
E{ id = "meter.fight_no", en = "Fight #", uk = "Бій №", note = "A numbered fight. Details, 2026-12-08." }
E{ id = "meter.combat", en = "Combat", uk = "Бій", note = "A fight (in combat: у бою). Details, 2026-12-08." }
E{ id = "meter.combat_time", en = "Combat Time", uk = "Час бою", note = "Details, 2026-12-08." }
E{ id = "meter.attribute", en = "Attribute", uk = "Показник", note = "What a meter window counts (damage, healing). Details, 2026-12-08." }
E{ id = "meter.hps", en = "HPS", uk = "ХПС", note = "Healing per second; letters spelled out like role.dps (ДПС). Details, 2026-12-08." }
E{ id = "meter.damage_done", en = "Damage Done", uk = "Завдана шкода", note = "Details, 2026-12-08." }
E{ id = "meter.damage_taken", en = "Damage Taken", uk = "Отримана шкода", note = "Details, 2026-12-08." }
E{ id = "meter.healing_done", en = "Healing Done", uk = "Виконане зцілення", note = "Healing a player did. Details, 2026-12-08." }
E{ id = "meter.healing_taken", en = "Healing Taken", uk = "Отримане зцілення", note = "Details, 2026-12-08." }
E{ id = "meter.overheal", en = { "Overheal", "Overhealing" }, uk = "Надлишкове зцілення", note = "Healing beyond full health. Details, 2026-12-08." }
E{ id = "meter.damage_prevented", en = "Damage Prevented", uk = "Запобігнута шкода", note = "Details, 2026-12-08." }
E{ id = "meter.absorbs", en = { "Absorb", "Absorbs" }, uk = "Поглинання", note = "Damage soaked by shields, a column. Details, 2026-12-08." }
E{ id = "meter.absorbed", en = "Absorbed", uk = "Поглинено", note = "A state: soaked by a shield. Details, 2026-12-08." }
E{ id = "meter.heal_absorbed", en = "Heal Absorbed", uk = "Поглинене зцілення", note = "Details, 2026-12-08." }
E{ id = "meter.shield_damage", en = "Damage on Shields", uk = "Шкода щитам", note = "Details, 2026-12-08." }
E{ id = "meter.friendly_fire", en = "Friendly Fire", uk = "Шкода по своїх", note = "Details, 2026-12-08." }
E{ id = "meter.frags", en = "Frags", uk = "Фраги", note = "PvP kills. Details, 2026-12-08." }
E{ id = "meter.enemy", en = "Enemy", uk = "Ворог", note = "Details, 2026-12-08." }
E{ id = "meter.enemy_damage_taken", en = "Enemy Damage Taken", uk = "Шкода по ворогах", note = "Details, 2026-12-08." }
E{ id = "meter.voidzones", en = "Voidzones", uk = "Зони шкоди", note = "Bad ground effects. Details, 2026-12-08." }
E{ id = "meter.auras_voidzones", en = "Auras & Voidzones", uk = "Аури та зони шкоди", note = "Details, 2026-12-08." }
E{ id = "meter.resources", en = "Resources", uk = "Ресурси", note = "Details, 2026-12-08." }
E{ id = "meter.alternate_power", en = "Alternate Power", uk = "Альтернативний ресурс", note = "Details, 2026-12-08." }
E{ id = "meter.restored", en = "Restored", uk = "Відновлено", note = "Mana restored. Details, 2026-12-08." }
E{ id = "meter.generated", en = "Generated", uk = "Згенеровано", note = "Rage generated. Details, 2026-12-08." }
E{ id = "meter.interrupts", en = { "Interrupt", "Interrupts" }, uk = "Переривання", note = "Stopping a cast (verb: перервати). Details, 2026-12-08." }
E{ id = "meter.dispels", en = "Dispels", uk = "Розвіювання", note = "Meter column, a noun; game.dispel is the verb. Details, 2026-12-08." }
E{ id = "meter.cc_breaks", en = "CC Breaks", uk = "Зриви контролю", note = "Crowd control broken. Details, 2026-12-08." }
E{ id = "meter.cc", en = "CC", uk = "Контроль", note = "Short for game.crowd_control. Details, 2026-12-08." }
E{ id = "meter.ress", en = "Ress", uk = "Воскресіння", note = "Short label. Details, 2026-12-08." }
E{ id = "meter.deaths", en = { "Death", "Deaths" }, uk = "Смерті", note = "Details, 2026-12-08." }
E{ id = "meter.death_log", en = "Death Log", uk = "Журнал смертей", note = "Details, 2026-12-08." }
E{ id = "meter.killed", en = "Killed", uk = "Убитий", note = "Details, 2026-12-08." }
E{ id = "meter.alive", en = "Alive", uk = "Живий", note = "Details, 2026-12-08." }
E{ id = "meter.cd_short", en = "CD", uk = "Перез.", note = "Cooldown in a narrow box. Details, 2026-12-08." }
E{ id = "meter.defensive_cooldowns", en = "Defensive Cooldowns", uk = "Захисні перезарядки", note = "Details, 2026-12-08." }
E{ id = "meter.offensive_cooldowns", en = "Offensive Cooldowns", uk = "Атакувальні перезарядки", note = "Details, 2026-12-08." }
E{ id = "meter.utility_cooldowns", en = "Utility Cooldowns", uk = "Допоміжні перезарядки", note = "Details, 2026-12-08." }
E{ id = "meter.uptime", en = "Uptime", uk = "Тривалість дії", note = "Share of time an aura is on. Details, 2026-12-08." }
E{ id = "meter.buff_uptime", en = "Buff Uptime", uk = "Тривалість бафу", note = "Details, 2026-12-08." }
E{ id = "meter.debuff_uptime", en = "Debuff Uptime", uk = "Тривалість дебафу", note = "Details, 2026-12-08." }
E{ id = "meter.activity_time", en = "Activity Time", uk = "Час активності", note = "Details, 2026-12-08." }
E{ id = "meter.effective_time", en = "Effective Time", uk = "Ефективний час", note = "Details, 2026-12-08." }
E{ id = "meter.phase", en = "Phase", uk = "Фаза", note = "A boss fight phase. Details, 2026-12-08." }
E{ id = "meter.damage_per_phase", en = "Damage Per Phase", uk = "Шкода за фазу", note = "Details, 2026-12-08." }
E{ id = "meter.my_threat", en = "My Threat", uk = "Моя загроза", note = "Details, 2026-12-08." }
E{ id = "meter.spell_list", en = "Spell List", uk = "Список закляттів", note = "Details, 2026-12-08." }
E{ id = "meter.statistics", en = "Statistics", uk = "Статистика", note = "Details, 2026-12-08." }
E{ id = "meter.merge_trash", en = "Merge Trash", uk = "Об'єднувати звичайних ворогів", note = "Details, 2026-12-08." }
E{ id = "meter.overlaps", en = "Overlaps", uk = "Накладання", note = "Details, 2026-12-08." }
E{ id = "meter.reflected", en = "Reflected", uk = "Відбито", note = "Details, 2026-12-08." }
E{ id = "meter.spells_reflected", en = "Spells Reflected", uk = "Відбиті закляття", note = "Details, 2026-12-08." }
E{ id = "meter.glancing", en = "Glancing", uk = "Ковзний удар", note = "Details, 2026-12-08." }
E{ id = "meter.miss", en = "Miss", uk = "Промах", note = "Details, 2026-12-08." }
E{ id = "meter.defenses", en = "Defenses", uk = "Захист", note = "Details, 2026-12-08." }
E{ id = "meter.heal_critical", en = "Heal Critical", uk = "Критичне зцілення", note = "Details, 2026-12-08." }
E{ id = "meter.procs", en = "Procs", uk = "Спрацювання", note = "Details, 2026-12-08." }
E{ id = "meter.ppm", en = "PPM", uk = "PPM", note = "Procs per minute; stays Latin. Details, 2026-12-08." }
E{ id = "meter.avg", en = "Avg", uk = "Серед.", note = "Short label. Details, 2026-12-08." }
E{ id = "meter.average", en = "Average", uk = "Середнє", note = "Details, 2026-12-08." }
E{ id = "meter.min", en = "Min", uk = "Мін.", note = "Short label. Details, 2026-12-08." }
E{ id = "meter.max", en = "Max", uk = "Макс.", note = "Short label. Details, 2026-12-08." }
E{ id = "meter.window", en = "Window", uk = "Вікно", note = "A meter window (never «інстанс»). Details, 2026-12-08." }
E{ id = "meter.instance_chat", en = "Instance Chat", uk = "Чат підземелля", note = "Details, 2026-12-08." }
E{ id = "meter.row", en = "Row", uk = "Рядок", note = "One player's row (a drawn line is «Лінія»). Details, 2026-12-08." }
E{ id = "meter.window_row", en = "Window Row", uk = "Рядок вікна", note = "Details, 2026-12-08." }
E{ id = "meter.lines_per_column", en = "Lines Per Column", uk = "Рядків у стовпці", note = "Details, 2026-12-08." }
E{ id = "meter.column", en = "Column", uk = "Стовпець", note = "Details, 2026-12-08." }
E{ id = "meter.columns_gap", en = "Columns Gap", uk = "Проміжок між стовпцями", note = "Details, 2026-12-08." }
E{ id = "meter.title_bar", en = "Title Bar", uk = "Заголовок вікна", note = "Top strip of a window. Details, 2026-12-08." }
E{ id = "meter.titlebar_plugins", en = "Titlebar Plugins", uk = "Плагіни заголовка", note = "Details, 2026-12-08." }
E{ id = "meter.status_bar", en = { "Status Bar", "Statusbar" }, uk = "Рядок стану", note = "Bottom strip of a window. Details, 2026-12-08." }
E{ id = "meter.window_body", en = "Window Body", uk = "Тіло вікна", note = "Details, 2026-12-08." }
E{ id = "meter.micro_displays", en = "Micro Displays", uk = "Мікропанелі", note = "Tiny text widgets. Details, 2026-12-08." }
E{ id = "meter.wallpaper", en = "Wallpaper", uk = "Шпалери", note = "Picture behind the rows. Details, 2026-12-08." }
E{ id = "meter.custom_skin", en = "Custom Skin", uk = "Власний скін", note = "Details, 2026-12-08." }
E{ id = "meter.auto_hide", en = "Auto Hide", uk = "Автоприховування", note = "Details, 2026-12-08." }
E{ id = "meter.auto_erase", en = "Auto Erase", uk = "Автовидалення", note = "Details, 2026-12-08." }
E{ id = "meter.auto_close", en = "Auto Close", uk = "Автозакриття", note = "Details, 2026-12-08." }
E{ id = "meter.auto_switch", en = "Auto Switch", uk = "Автоперемикання", note = "Details, 2026-12-08." }
E{ id = "meter.stretch", en = "Stretch", uk = "Розтягнути", note = "Details, 2026-12-08." }
E{ id = "meter.stretch_button", en = "Stretch Button", uk = "Кнопка розтягування", note = "Details, 2026-12-08." }
E{ id = "meter.full_body", en = "Full Body", uk = "На все вікно", note = "Details, 2026-12-08." }
E{ id = "meter.ungroup", en = "Ungroup", uk = "Розгрупувати", note = "Windows stuck together. Details, 2026-12-08." }
E{ id = "meter.maximize", en = "Maximize", uk = "Розгорнути", note = "Details, 2026-12-08." }
E{ id = "meter.click_through", en = "Click Through", uk = "Наскрізне клацання", note = "Details, 2026-12-08." }
E{ id = "meter.mass_toggle", en = "Mass Toggle", uk = "Масове перемикання", note = "Details, 2026-12-08." }
E{ id = "meter.rounded_corners", en = "Rounded Corners", uk = "Округлі кути", note = "Details, 2026-12-08." }
E{ id = "meter.thick_outline", en = "Thick Outline", uk = "Товстий контур", note = "Details, 2026-12-08." }
E{ id = "meter.text_shadow", en = "Text Shadow", uk = "Тінь тексту", note = "Details, 2026-12-08." }
E{ id = "meter.font_shadow", en = "Font Shadow", uk = "Тінь шрифту", note = "Details, 2026-12-08." }
E{ id = "meter.highlight", en = "Highlight", uk = "Підсвітка", note = "Details, 2026-12-08." }
E{ id = "meter.grayscale", en = "Grayscale", uk = "Відтінки сірого", note = "Details, 2026-12-08." }
E{ id = "meter.thickness", en = "Thickness", uk = "Товщина", note = "Details, 2026-12-08." }
E{ id = "meter.align", en = "Align", uk = "Вирівняти", note = "Details, 2026-12-08." }
E{ id = "meter.alignment", en = "Alignment", uk = "Вирівнювання", note = "Details, 2026-12-08." }
E{ id = "meter.left", en = "Left", uk = "Ліворуч", note = "Details, 2026-12-08." }
E{ id = "meter.center", en = "Center", uk = "По центру", note = "Details, 2026-12-08." }
E{ id = "meter.right", en = "Right", uk = "Праворуч", note = "Details, 2026-12-08." }
E{ id = "meter.top", en = "Top", uk = "Угорі", note = "Details, 2026-12-08." }
E{ id = "meter.bottom", en = "Bottom", uk = "Унизу", note = "Details, 2026-12-08." }
E{ id = "meter.attach", en = "Attach", uk = "Прикріпити", note = "Details, 2026-12-08." }
E{ id = "meter.growth_direction", en = "Growth Direction", uk = "Напрямок росту", note = "Details, 2026-12-08." }
E{ id = "meter.top_to_bottom", en = "Top to Bottom", uk = "Зверху вниз", note = "Details, 2026-12-08." }
E{ id = "meter.bottom_to_top", en = "Bottom to Top", uk = "Знизу вгору", note = "Details, 2026-12-08." }
E{ id = "meter.left_to_right", en = "Left to Right", uk = "Зліва направо", note = "Details, 2026-12-08." }
E{ id = "meter.right_to_left", en = "Right to Left", uk = "Справа наліво", note = "Details, 2026-12-08." }
E{ id = "meter.ascending", en = "Ascending", uk = "За зростанням", note = "Details, 2026-12-08." }
E{ id = "meter.descending", en = "Descending", uk = "За спаданням", note = "Details, 2026-12-08." }
E{ id = "meter.rank_place", en = "Rank", uk = "Місце", note = "Place in a meter list; not game.spell_rank. Details, 2026-12-08." }
E{ id = "meter.percent", en = "Percent", uk = "Відсоток", note = "Details, 2026-12-08." }
E{ id = "meter.per_second", en = "Per Second", uk = "За секунду", note = "Details, 2026-12-08." }
E{ id = "meter.number_format", en = "Number Format", uk = "Формат чисел", note = "Details, 2026-12-08." }
E{ id = "meter.numeral_system", en = "Numeral System", uk = "Система числення", note = "Details, 2026-12-08." }
E{ id = "meter.bracket", en = "Bracket", uk = "Дужка", note = "Details, 2026-12-08." }
E{ id = "meter.wheel_speed", en = "Wheel Speed", uk = "Швидкість колеса", note = "Mouse wheel. Details, 2026-12-08." }
E{ id = "meter.scroll", en = "Scroll", uk = "Прокрутка", note = "Details, 2026-12-08." }
E{ id = "meter.bookmark", en = "Bookmark", uk = "Закладка", note = "A saved window view. Details, 2026-12-08." }
E{ id = "meter.report", en = { "Report", "Report:" }, uk = "Звіт", note = "Data sent to chat (a noun); chat.report is reporting a player. Details, 2026-12-08." }
E{ id = "meter.report_data", en = "Report Data", uk = "Дані для звіту", note = "Data sent to chat. Not chat.report. Details, 2026-12-08." }
E{ id = "meter.solo_play", en = "Solo Play", uk = "Гра наодинці", note = "Details, 2026-12-08." }
E{ id = "meter.everything", en = "Everything", uk = "Усе", note = "Mode name. Details, 2026-12-08." }
E{ id = "meter.custom_display", en = "Custom Display", uk = "Власне відображення", note = "A user-written list. Details, 2026-12-08." }
E{ id = "meter.custom_script", en = "Custom Script", uk = "Власний скрипт", note = "Details, 2026-12-08." }
E{ id = "meter.script", en = "Script", uk = "Скрипт", note = "Details, 2026-12-08." }
E{ id = "meter.function", en = "Function", uk = "Функція", note = "Details, 2026-12-08." }
E{ id = "meter.event_tracker", en = "Event Tracker", uk = "Трекер подій", note = "Details, 2026-12-08." }
E{ id = "meter.action_tracker", en = "Action Tracker", uk = "Трекер дій", note = "Details, 2026-12-08." }
E{ id = "meter.aura_tracker", en = "Aura Tracker", uk = "Трекер аур", note = "Details, 2026-12-08." }
E{ id = "meter.cooldown_tracker", en = "Cooldown Tracker", uk = "Трекер перезарядок", note = "Details, 2026-12-08." }
E{ id = "meter.coach", en = "Coach", uk = "Тренер", note = "Plugin name part. Details, 2026-12-08." }
E{ id = "meter.framerate", en = "Framerate", uk = "Частота кадрів", note = "Details, 2026-12-08." }
E{ id = "meter.clock", en = "Clock", uk = "Годинник", note = "Details, 2026-12-08." }
E{ id = "meter.real_time", en = "Real Time", uk = "Реальний час", note = "Details, 2026-12-08." }
E{ id = "meter.chronometer", en = "Chronometer", uk = "Хронометр", note = "Details, 2026-12-08." }
E{ id = "meter.continuous", en = "Continuous", uk = "Безперервний", note = "Details, 2026-12-08." }
E{ id = "meter.context", en = "Context", uk = "Контекст", note = "Details, 2026-12-08." }
E{ id = "meter.invert", en = "Invert", uk = "Інвертувати", note = "Details, 2026-12-08." }
E{ id = "meter.observer", en = "Observer", uk = "Спостерігач", note = "Details, 2026-12-08." }
E{ id = "meter.announce", en = "Announce", uk = "Оголошувати", note = "Details, 2026-12-08." }
E{ id = "meter.troubleshoot", en = "Troubleshoot", uk = "Усунення проблем", note = "Details, 2026-12-08." }
E{ id = "meter.alerts", en = "Alerts", uk = "Сповіщення", note = "Details, 2026-12-08." }
E{ id = "meter.suppress", en = "Suppress", uk = "Приглушувати", note = "Details, 2026-12-08." }
E{ id = "meter.helptips", en = { "Helptips", "Help Text" }, uk = "Підказки", note = "Details, 2026-12-08." }
E{ id = "meter.anonymize", en = "Anonymize", uk = "Анонімізувати", note = "Details, 2026-12-08." }
E{ id = "meter.translit", en = "Translit", uk = "Транслітерація", note = "Details, 2026-12-08." }
E{ id = "meter.last_name", en = "Last Name", uk = "Прізвище", note = "Details, 2026-12-08." }
E{ id = "meter.ungrouped_players", en = "Ungrouped Players", uk = "Гравці поза групою", note = "Details, 2026-12-08." }
E{ id = "meter.class_colors", en = "Class Colors", uk = "Кольори класів", note = "Details, 2026-12-08." }
E{ id = "meter.faction_icon", en = "Faction Icon", uk = "Значок фракції", note = "Details, 2026-12-08." }
E{ id = "meter.dungeon_run_time", en = "Dungeon Run Time", uk = "Час проходження підземелля", note = "Details, 2026-12-08." }
E{ id = "meter.record", en = { "Record", "Records" }, uk = "Запис", note = "Saved entries; not ui.records (personal bests). Details, 2026-12-08." }
E{ id = "meter.cache", en = "Cache", uk = "Кеш", note = "Details, 2026-12-08." }
E{ id = "meter.avoidance", en = "Avoidance", uk = "Уникнення", note = "Details, 2026-12-08." }
E{ id = "meter.index", en = "Index", uk = "Індекс", note = "Details, 2026-12-08." }
E{ id = "meter.chat_tab_embed", en = "Chat Tab Embed", uk = "Вбудувати у вкладку чату", note = "Details, 2026-12-08." }
E{ id = "meter.latin", en = "Latin Alphabet", uk = "Латиниця", note = "Details, 2026-12-08." }
E{ id = "meter.cyrillic", en = "Cyrillic Alphabet", uk = "Кирилиця", note = "Details, 2026-12-08." }
E{ id = "meter.update_available", en = "Update Available", uk = "Є оновлення", note = "Details, 2026-12-08." }
E{ id = "meter.apply", en = "Apply", uk = "Застосувати", note = "Details, 2026-12-08." }
E{ id = "meter.expand", en = "Expand", uk = "Розгорнути", note = "Details, 2026-12-08." }
E{ id = "meter.feedback", en = "Feedback", uk = "Відгук", note = "Details, 2026-12-08." }
E{ id = "meter.time_measure", en = "Time Measure", uk = "Вимірювання часу", note = "Details, 2026-12-08." }
E{ id = "meter.relevance_time", en = "Relevance Time", uk = "Час актуальності", note = "Details, 2026-12-08." }
E{ id = "meter.chart", en = { "Chart", "Charts" }, uk = "Діаграма", note = "Details, 2026-12-08." }
E{ id = "meter.label", en = "Label", uk = "Мітка", note = "Text label in a custom display; not ui.markers. Details, 2026-12-08." }
E{ id = "meter.source", en = "Source", uk = "Джерело", note = "Custom display. Details, 2026-12-08." }
E{ id = "meter.racial", en = "Racial", uk = "Расова", note = "A racial ability. Details, 2026-12-08." }
