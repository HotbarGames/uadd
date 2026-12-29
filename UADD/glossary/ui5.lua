-- UADD glossary, even more UI words (ui4.lua is at its size budget): Glowing Bars' reminders, glow and cooldown terms. Shared by every module.
-- Split out of ui4.lua on 2026-12-21 (size budget). One line per meaning. Rules: docs/GLOSSARY.md; rows: docs/GLOSSARY-UI3.md.
local E = UADD.Glossary.Add

-- Glowing Bars, 2026-12-21
local GB = "Glowing Bars, 2026-12-21."
E{ id = "ui.glow_circling", en = "Circling", uk = "Коло", note = "Glow animation going round the button edge. " .. GB }
E{ id = "ui.glow_breathing", en = "Breathing", uk = "Дихання", note = "Glow animation fading in and out (raid.breath is a boss breath attack). " .. GB }
E{ id = "ui.glow_style_ants", en = "ants", uk = "пунктир", note = "Glow style label in brackets: «Коло (пунктир)». " .. GB }
E{ id = "ui.glow_style_clean", en = "clean", uk = "чисте", note = "Glow style label in brackets. " .. GB }
E{ id = "ui.glow_style_classic", en = "classic", uk = "класика", note = "Glow style label in brackets. " .. GB }
E{ id = "ui.glow_style_original", en = "original", uk = "оригінал", note = "Glow style label in brackets. " .. GB }
E{ id = "ui.faded", en = "Faded", uk = "Бляклий", note = "A bar dimmed until a button glows; Leatrix Plus already says «Бляклий» (picker had «Згаслий»). " .. GB }
E{ id = "ui.faded_opacity", en = "Faded opacity", uk = "Непрозорість бляклих панелей", note = "ui.opacity of a faded bar. " .. GB }
E{ id = "ui.rule_set", en = "Rule set", uk = "Набір правил", note = "A group of rules (ui.rule). " .. GB }
E{ id = "game.essential_cooldowns", en = "Essential Cooldowns", uk = "Основні перезарядки", note = "Cooldown Manager bar; pattern of meter.utility_cooldowns. " .. GB }
E{ id = "game.utility_cooldown", en = "Utility cooldown", uk = "Допоміжна перезарядка", note = "One cooldown of the Cooldown Manager's utility bar (plural: meter.utility_cooldowns). " .. GB }
E{ id = "game.tracked_buffs", en = "Tracked Buffs", uk = "Відстежувані бафи", note = "Cooldown Manager bar. " .. GB }
E{ id = "game.tracked_bars", en = "Tracked Bars", uk = "Відстежувані смуги", note = "Cooldown Manager bar. " .. GB }
E{ id = "ui.stance_bar", en = "Stance Bar", uk = "Панель стійок", note = "The bar of stance buttons (game.stance, ui.action_bar). " .. GB }
E{ id = "game.old_rank", en = "Old rank", uk = "Старий ранг", note = "A lower rank of a spell (game.spell_rank). " .. GB }
E{ id = "game.old_ranks", en = "Old ranks", uk = "Старі ранги", note = "Tab or heading. " .. GB }
E{ id = "ui.missing_buff", en = "Missing buff", uk = "Немає бафа", note = "Reminder: a buff you lack. " .. GB }
E{ id = "ui.missing_seal", en = "Missing seal", uk = "Немає печатки", note = "Reminder: a paladin seal you lack. " .. GB }
E{ id = "ui.missing_tracking", en = "Missing tracking", uk = "Немає стеження", note = "Reminder: no tracking active. " .. GB }
E{ id = "ui.missing_debuff", en = "Missing debuff", uk = "Немає дебафа", note = "Reminder: a debuff not on the target. " .. GB }
E{ id = "ui.weapon_buff", en = "Weapon buff", uk = "Баф на зброю", note = "An oil, poison or imbue on a weapon. " .. GB }
E{ id = "ui.totem_gone", en = "Totem gone", uk = "Тотем зник", note = "Reminder: your totem is gone. " .. GB }
E{ id = "ui.cooldown_ready", en = "Cooldown ready", uk = "Перезарядка завершена", note = "Notice text; Mastercraft already says «завершена» (picker had «готова»). " .. GB }
E{ id = "ui.ready_cooldown", en = "Ready cooldown", uk = "Готова перезарядка", note = "A cooldown that is ready (a kind of reminder). " .. GB }
E{ id = "ui.low_reagent", en = "Low reagent", uk = "Мало реагентів", note = "Reminder kind. " .. GB }
E{ id = "ui.low_stock", en = "Low stock", uk = "Мало запасу", note = "Reminder kind. " .. GB }
E{ id = "ui.running_low", en = "Running low", uk = "Закінчується", note = "Notice: «Закінчується: <item> (0)». " .. GB }
E{ id = "ui.cooldowns_tab", en = "Cooldowns", uk = "Перезарядки", note = "Tab or heading; game.cooldown many. " .. GB }
E{ id = "ui.glow_on", en = "Glow on", uk = "Сяйво на", note = "Column: what the glow shows on (ui.glow). " .. GB }
E{ id = "ui.glow_time", en = "Glow time", uk = "Час сяйва", note = "Column: how long it glows. " .. GB }
E{ id = "ui.until_done", en = "Until done", uk = "До кінця", note = "Column: glow lasts until the thing ends. " .. GB }
E{ id = "ui.repeat", en = "Repeat", uk = "Повтор", note = "Column: repeat the reminder (quest.tag_repeatable is a quest tag). " .. GB }
E{ id = "ui.when", en = "When", uk = "Коли", note = "Column: when to remind. " .. GB }
E{ id = "ui.below", en = "Below (fewer than)", uk = "Менше", note = "Column: remind when fewer than this. Not «Нижче». Lead's choice. " .. GB }
E{ id = "ui.before", en = "Before (time left)", uk = "Завчасно", note = "Column: how long before it runs out (box: 9 letters, «Заздалегідь» has 11). Not «Раніше». Lead's choice. " .. GB }
E{ id = "ui.alert_in_town", en = "Alert in town", uk = "Сповіщення в місті", note = "Setting. " .. GB }
E{ id = "ui.plus_start", en = "+ start", uk = "+ початок", note = "Short label: a time added to the start. " .. GB }
E{ id = "game.talent_tree", en = "Talent tree", uk = "Дерево талантів", note = "One tree (game.talent_trees many; UALL Forever: Talents «Таланти»). " .. GB }
E{ id = "ui.basic", en = "Basic", uk = "Базовий", note = "A simple view (ui.advanced «Розширені»; here as a view: Розширений). " .. GB }
E{ id = "ui.advanced_view", en = "Advanced", uk = "Розширений", note = "The advanced view, agrees with «вигляд» (ui.advanced is the tab «Розширені»). " .. GB }
E{ id = "ui.rainbow_afk", en = "Rainbow when AFK", uk = "Веселка в AFK", note = "Setting. " .. GB }
E{ id = "ui.scan", en = "Scan", uk = "Сканувати", note = "Button: look through bags or bars. " .. GB }
E{ id = "ui.welcome", en = "Welcome", uk = "Вітання", note = "A welcome tab. " .. GB }
E{ id = "ui.note", en = "Note", uk = "Нотатка", note = "One note, as OpenMap and raid.alert_note say it (ui.notes «Примітки» is the addon's hint heading). " .. GB }
E{ id = "ui.player_notes", en = "Notes", uk = "Нотатки", note = "The player's own notes (more than one ui.note), as a filter or tab; not the addon's hint heading ui.notes «Примітки». Questie's Journey, 2026-12-22." }
E{ id = "ui.show_everything", en = "Everything", uk = "Усе", note = "Filter choice that shows every row; meter.everything is a meter mode. Questie's Journey, 2026-12-22." }
E{ id = "quest.journey", en = "Journey", uk = "Подорож", note = "Questie's My Journey: the record of a character's play (levels, quests, notes); not spf.journey, one planned trip. Questie, 2026-12-22." }
E{ id = "ui.zoom_in", en = "Zoom in", uk = "Наблизити", note = "Button, a verb (as DialogueUI's camera zoom; map.zoom «Наближення» is the noun). «зум» is banned. " .. GB }
E{ id = "ui.zoom_out", en = "Zoom out", uk = "Віддалити", note = "Button, a verb; opposite of Zoom in. " .. GB }
-- The game's own words on Questie's Journey window (UADD_Questie/GameWords.lua), 2026-12-27.
E{ id = "ui.overview", en = "Overview", uk = "Огляд", note = "The first page of a window or a list. Questie's Journey, 2026-12-27." }
E{ id = "ui.world", en = "World", uk = "Світ", note = "Heading over the places of the world. Questie's Journey, 2026-12-27." }
E{ id = "ui.other", en = "Other", uk = "Інше", note = "Heading over the rest that fits no group. Questie's Journey, 2026-12-27." }
E{ id = "ui.cities", en = "Cities", uk = "Міста", note = "Heading over the capital cities. Questie's Journey, 2026-12-27." }
E{ id = "ui.show_map", en = "Show Map", uk = "На карті", note = "Button: open the map at this place; short, its room is the English width (map.show_on_map is the long form). Questie's Journey, 2026-12-27." }
E{ id = "ui.master_volume", en = "Master Volume", uk = "Загальна гучність", note = "The game's main sound slider; ui.master_channel is the channel. Questie's options, 2026-12-27." }
E{ id = "game.faction", en = "Faction", uk = "Фракція", note = "A group the player has reputation with. Questie's Journey, 2026-12-27." }
E{ id = "quest.ready_to_turn_in", en = "Ready for turn-in", uk = "Готово до здачі", note = "Quest state: every goal is done. As Dungeon Journal, EllesmereUI and OneForAll say it. Questie, 2026-12-27." }
E{ id = "quest.active", en = "You are on this quest", uk = "Ви виконуєте це завдання", note = "Tooltip line: the quest is in the log. Questie, 2026-12-27." }
E{ id = "game.requires_level", en = "Requires Level %d", uk = "Потрібен рівень %d", note = "What an item or a quest asks for. Questie, 2026-12-27." }
E{ id = "ui.lfg_timer", en = "LFG Timer", uk = "Таймер пошуку групи", note = "BigWigs: the group finder's countdown bar, 2026-12-23." }
E{ id = "item.containers", en = "Containers", uk = "Контейнери", note = "Item category: bags and other containers (UALL Forever). Auctionator, 2026-12-28." }
E{ id = "item.gems", en = "Gems", uk = "Самоцвіти", note = "Item category, many (UALL Forever); gear.gem is one gem. Auctionator, 2026-12-28." }
E{ id = "item.prof_equipment", en = "Profession Equipment", uk = "Спорядження професій", note = "Item category: tools and gear for professions; as EllesmereUI's bags say it. Auctionator, 2026-12-28." }
E{ id = "game.glyphs", en = "Glyphs", uk = "Гліфи", note = "Item category, many (UALL Forever); game.glyph is one. Auctionator, 2026-12-28." }
