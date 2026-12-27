# Glossary rows: even more UI terms

Split out of GLOSSARY-UI2.md on 2026-12-21 (size budget). Same form: `| English | meaning ("Українське") | entry |`. Entries: `UADD/glossary/ui5.lua`.

| English | Meaning | Entry |
| --- | --- | --- |
| Circling, Breathing, ants / clean / classic / original, Faded, Faded opacity, Rule set (Glowing Bars, 2026-12-21) | "Коло", "Дихання", "(пунктир)" "(чисте)" "(класика)" "(оригінал)", "Бляклий" (Leatrix Plus' word), "Непрозорість бляклих панелей", "Набір правил" | `ui.glow_circling`, `ui.glow_breathing`, `ui.glow_style_*`, `ui.faded`, `ui.faded_opacity`, `ui.rule_set` in `ui5.lua` |
| Essential Cooldowns, Utility cooldown, Tracked Buffs, Tracked Bars, Stance Bar, Old rank(s) | "Основні перезарядки", "Допоміжна перезарядка", "Відстежувані бафи", "Відстежувані смуги", "Панель стійок", "Старий ранг" / "Старі ранги" | `game.essential_cooldowns`, `game.utility_cooldown`, `game.tracked_buffs`, `game.tracked_bars`, `ui.stance_bar`, `game.old_rank(s)` in `ui5.lua` |
| Missing buff / seal / tracking / debuff | "Немає бафа / печатки / стеження / дебафа" | `ui.missing_*` in `ui5.lua` |
| Weapon buff, Totem gone, Cooldown ready, Ready cooldown, Low reagent, Low stock, Running low | "Баф на зброю", "Тотем зник", "Перезарядка завершена", "Готова перезарядка", "Мало реагентів", "Мало запасу", "Закінчується" | `ui.weapon_buff`, `ui.totem_gone`, `ui.cooldown_ready`, `ui.ready_cooldown`, `ui.low_reagent`, `ui.low_stock`, `ui.running_low` in `ui5.lua` |
| Cooldowns (tab), Glow on, Glow time, Until done, Repeat | "Перезарядки", "Сяйво на", "Час сяйва", "До кінця", "Повтор" | `ui.cooldowns_tab`, `ui.glow_on`, `ui.glow_time`, `ui.until_done`, `ui.repeat` in `ui5.lua` |
| When, Below, Before, Alert in town, + start | "Коли", "Менше" (not «Нижче»), "Завчасно" (not «Раніше»), "Сповіщення в місті", "+ початок" | `ui.when`, `ui.below`, `ui.before`, `ui.alert_in_town`, `ui.plus_start` in `ui5.lua` |
| Talent tree, Basic / Advanced (view), Rainbow when AFK, Scan, Welcome, Note, Zoom in / out | "Дерево талантів", "Базовий" / "Розширений", "Веселка в AFK", "Сканувати", "Вітання", "Нотатка", "Наблизити" / "Віддалити" | `game.talent_tree`, `ui.basic`, `ui.advanced_view`, `ui.rainbow_afk`, `ui.scan`, `ui.welcome`, `ui.note`, `ui.zoom_in`, `ui.zoom_out` in `ui5.lua` |
| Overview, World, Other, Cities, Show Map, Faction, Master Volume (Questie's Journey and options, 2026-12-27) | "Огляд", "Світ", "Інше", "Міста", "На карті", "Фракція", "Загальна гучність" | `ui.overview`, `ui.world`, `ui.other`, `ui.cities`, `ui.show_map`, `game.faction`, `ui.master_volume` in `ui5.lua` |
| Ready for turn-in, You are on this quest, Requires Level %d (Questie, 2026-12-27) | "Готово до здачі", "Ви виконуєте це завдання", "Потрібен рівень %d" | `quest.ready_to_turn_in`, `quest.active`, `game.requires_level` in `ui5.lua` |
| Reused, not added (Glowing Bars): Proc(s), Pulse | "Спрацювання" (not «Прок»), "Пульс" (not «Пульсація») | `plates.proc`, `meter.procs`, `plates.pulse` |
| Reused, not added (Glowing Bars): Main/Off hand, Consumables, Log, Help, In/Out of combat | "Основна рука" / "Друга рука", "Витратні матеріали" (not «Витратні»), "Журнал", "Довідка", "У бою" / "Поза боєм" | `gear.main_hand`, `gear.off_hand`, `bag.consumables`, `gear.log`, `ui.help`, `plates.in_combat`, `plates.out_of_combat` |
