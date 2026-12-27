-- UADD glossary, unit frame terms, part 2 of frames.lua (auras, resource, look, windows, settings), 2026-12-27.
-- One line per meaning. Rules: docs/GLOSSARY.md. Not here: names of single settings only this addon has.
local E = UADD.Glossary.Add

-- Auras
E{ id = "frames.purge", en = "Purge", uk = "Зняття бафів", note = "Removing an enemy's buff. Better Blizz Frames, 2026-12-27." }
E{ id = "frames.purgeable", en = "Purgeable", uk = "Можна зняти", note = "A buff an enemy can remove (purge). Better Blizz Frames, 2026-12-27." }
E{ id = "frames.stack_size", en = "Aura Stack Size", uk = "Розмір числа стаків", note = "Size of the stack number on an aura. Better Blizz Frames, 2026-12-27." }
E{ id = "frames.big_debuffs", en = "Big Debuffs", uk = "Великі дебафи", note = "Better Blizz Frames, 2026-12-27." }
E{ id = "frames.enlarged", en = "Enlarged", uk = "Збільшений", note = "A bigger aura. Better Blizz Frames, 2026-12-27." }
E{ id = "frames.compacted", en = "Compacted", uk = "Зменшений", note = "A smaller aura, not compact frames. Better Blizz Frames, 2026-12-27." }
E{ id = "frames.important", en = "Important", uk = "Важливі", note = "Auras marked as important, a filter. Better Blizz Frames, 2026-12-27." }
E{ id = "frames.defensives", en = "Defensives", uk = "Захисні здібності", note = "Defensive cooldowns (raid.defensive_ability). Better Blizz Frames, 2026-12-27." }
E{ id = "frames.offensives", en = "Offensives", uk = "Атакувальні здібності", note = "Offensive cooldowns. Better Blizz Frames, 2026-12-27." }
E{ id = "frames.freedoms", en = "Freedoms", uk = "Бафи свободи руху", note = "Buffs that free movement. Better Blizz Frames, 2026-12-27." }
E{ id = "frames.immunity", en = "Immunity", uk = "Імунітет", note = "Better Blizz Frames, 2026-12-27." }
E{ id = "frames.trash_buffs", en = "Trash buffs", uk = "Непотрібні бафи", note = "Buffs not worth showing; not the trash mobs. Better Blizz Frames, 2026-12-27." }
E{ id = "frames.only_mine", en = "Only Mine", uk = "Лише мої", note = "Only auras the player cast. Better Blizz Frames, 2026-12-27." }
E{ id = "frames.whitelisted", en = "Whitelisted", uk = "З білого списку", note = "Better Blizz Frames, 2026-12-27." }
E{ id = "frames.blacklisted", en = "Blacklisted", uk = "З чорного списку", note = "Better Blizz Frames, 2026-12-27." }
E{ id = "frames.tag", en = "Tag", uk = "Мітка", note = "A small word on a list entry («Show Mine»). Better Blizz Frames, 2026-12-27." }
E{ id = "frames.buffs_on_top", en = "Buffs on Top", uk = "Бафи зверху", note = "Buffs drawn above the frame. Better Blizz Frames, 2026-12-27." }
E{ id = "frames.sort_by", en = "Sort by", uk = "Порядок сортування", note = "Better Blizz Frames, 2026-12-27." }
E{ id = "frames.time_remaining", en = "Time remaining", uk = "Залишилось часу", note = "The words Flight Path Fitness has. Better Blizz Frames, 2026-12-27." }
E{ id = "frames.duration_text", en = "Duration Text", uk = "Текст тривалості", note = "Better Blizz Frames, 2026-12-27." }
E{ id = "frames.timer_text", en = "Timer Text", uk = "Текст таймера", note = "Better Blizz Frames, 2026-12-27." }
E{ id = "frames.cooldown_spiral", en = "Cooldown spiral", uk = "Спіраль перезарядки", note = "Better Blizz Frames, 2026-12-27." }
E{ id = "frames.cooldown_edge", en = "Cooldown Edge", uk = "Край анімації перезарядки", note = "The bright line of the swipe. Better Blizz Frames, 2026-12-27." }
E{ id = "frames.proc_glow", en = "Proc Glow", uk = "Сяйво спрацювання", note = "Better Blizz Frames, 2026-12-27." }
E{ id = "frames.collapse_button", en = "Collapse Button", uk = "Кнопка згортання", note = "Folds the buff list. Better Blizz Frames, 2026-12-27." }
E{ id = "frames.weapon_enchants", en = "Weapon Enchants", uk = "Тимчасові чари зброї", note = "Poisons, oils and stones on a weapon. Better Blizz Frames, 2026-12-27." }

-- Loss of control, combo points, resource
E{ id = "frames.loss_of_control", en = "Loss of Control", uk = "Втрата контролю", note = "The game's alert; UALL Forever's word. Better Blizz Frames, 2026-12-27." }
E{ id = "frames.red_lines", en = "Red-lines", uk = "Червоні лінії", note = "The lines around the loss of control alert. Better Blizz Frames, 2026-12-27." }
E{ id = "frames.interrupt_school", en = "School", uk = "Школа магії", note = "The school an interrupt locks. Better Blizz Frames, 2026-12-27." }
E{ id = "frames.combos", en = "Combos", uk = "Комбо", note = "Narrow short form, as EllesmereUI has it; the full term is game.combo_points «Очки серії». Better Blizz Frames, 2026-12-27." }
E{ id = "frames.legacy_combos", en = "Legacy Combos", uk = "Старі очки серії", note = "Combo points in the look before the update; Legacy is «старий». Better Blizz Frames, 2026-12-27." }
E{ id = "frames.supercharged", en = { "Supercharged", "Overstack" }, uk = "Підсилені очки серії", note = "Charged combo points. Better Blizz Frames, 2026-12-27." }
E{ id = "frames.filled_points", en = "Filled", uk = "Заповнені", note = "Combo points that are lit. Better Blizz Frames, 2026-12-27." }
E{ id = "frames.power", en = "Power", uk = "Ресурс", note = "Mana, rage, energy as one word (game.resource). Better Blizz Frames, 2026-12-27." }
E{ id = "frames.power_colors", en = "Power Colors", uk = "Кольори ресурсів", note = "Better Blizz Frames, 2026-12-27." }
E{ id = "frames.personal_resource", en = { "Personal Resource Display", "PRD" }, uk = "Особистий показ ресурсу", note = "The game's bars under the character; UALL Forever's word. Better Blizz Frames, 2026-12-27." }
E{ id = "frames.totem_frame", en = "Totem Frame", uk = "Рамка тотемів", note = "Better Blizz Frames, 2026-12-27." }
E{ id = "frames.caster_form", en = "Caster form", uk = "Звичайна подоба", note = "A druid out of any form. Better Blizz Frames, 2026-12-27." }

-- Look, textures, colours
E{ id = "frames.darkness", en = "Darkness", uk = "Рівень темності", note = "How dark dark mode is. Better Blizz Frames, 2026-12-27." }
E{ id = "frames.bronze_tint", en = "Bronze Tint", uk = "Бронзовий відтінок", note = "Darker Bronze is «темніша бронза». Better Blizz Frames, 2026-12-27." }
E{ id = "frames.class_color_verb", en = "Class Color (verb)", uk = "Фарбувати в колір класу", note = "Action; the noun is «Колір класу». Better Blizz Frames, 2026-12-27." }
E{ id = "frames.recolor", en = "Recolor", uk = "Перефарбувати", note = "Better Blizz Frames, 2026-12-27." }
E{ id = "frames.reputation_color", en = "Reputation Color", uk = "Колір репутації", note = "Better Blizz Frames, 2026-12-27." }
E{ id = "frames.reaction_colors", en = "Reaction Colors", uk = "Кольори ставлення", note = "Enemy, neutral, friendly. Better Blizz Frames, 2026-12-27." }
E{ id = "frames.faction_color", en = "Faction Color", uk = "Колір фракції", note = "Better Blizz Frames, 2026-12-27." }
E{ id = "frames.range_alpha", en = "Range Alpha", uk = "Непрозорість, якщо далеко", note = "Better Blizz Frames, 2026-12-27." }
E{ id = "frames.range_color", en = "Range Color", uk = "Колір поза радіусом дії", note = "Better Blizz Frames, 2026-12-27." }
E{ id = "frames.color_overlay", en = "Color Overlay", uk = "Кольорова накладка", note = "Overlay is ui.overlay. Better Blizz Frames, 2026-12-27." }
E{ id = "frames.hd_textures", en = "HD Textures", uk = "HD-текстури", note = "Better Blizz Frames, 2026-12-27." }
E{ id = "frames.art", en = "Art", uk = "Арт", note = "Gryphons and slot art of the bars; the word EllesmereUI has. Better Blizz Frames, 2026-12-27." }
E{ id = "frames.custom_code", en = "Custom Code", uk = "Власний код", note = "Better Blizz Frames, 2026-12-27." }

-- Action bars, minimap, windows
E{ id = "frames.pet_action_bar", en = "Pet ActionBar", uk = "Панель дій вихованця", note = "Better Blizz Frames, 2026-12-27." }
E{ id = "frames.macro_name", en = "Macro Name", uk = "Назва макросу", note = "Better Blizz Frames, 2026-12-27." }
E{ id = "frames.quality_icon", en = "Quality Icon", uk = "Значок якості", note = "Better Blizz Frames, 2026-12-27." }
E{ id = "frames.bags_bar", en = "Bags Bar", uk = "Панель сумок", note = "Better Blizz Frames, 2026-12-27." }
E{ id = "frames.honor_bar", en = "Honor Bar", uk = "Смуга честі", note = "Better Blizz Frames, 2026-12-27." }
E{ id = "frames.objective_tracker", en = "Objective Tracker", uk = "Відстежувач цілей", note = "The game's quest list at the side; UALL Forever's word. Better Blizz Frames, 2026-12-27." }
E{ id = "frames.zone_title", en = "Zone title", uk = "Назва зони", note = "Better Blizz Frames, 2026-12-27." }
E{ id = "frames.expansion_button", en = "Expansion Button", uk = "Кнопка доповнення", note = "Better Blizz Frames, 2026-12-27." }
E{ id = "frames.queue_eye", en = { "Queue Status Eye", "Queue Eye" }, uk = "Око черги", note = "The eye button of the group queue. Better Blizz Frames, 2026-12-27." }
E{ id = "frames.queue_pop", en = "Queue pop", uk = "Виклик із черги", note = "The queue found a group. Better Blizz Frames, 2026-12-27." }
E{ id = "frames.queue_timer", en = "Queue Timer", uk = "Таймер черги", note = "Better Blizz Frames, 2026-12-27." }
E{ id = "frames.error_frame", en = "UI Error Frame", uk = "Вікно помилок", note = "The red error text of the game. Better Blizz Frames, 2026-12-27." }
E{ id = "frames.game_menu", en = "Game Menu", uk = "Головне меню", note = "The word EllesmereUI has (UALL Forever: «Меню гри»). Better Blizz Frames, 2026-12-27." }
E{ id = "frames.honor_panel", en = "Honor Panel", uk = "Вікно честі", note = "Better Blizz Frames, 2026-12-27." }
E{ id = "frames.fps_counter", en = "FPS Counter", uk = "Лічильник FPS", note = "Better Blizz Frames, 2026-12-27." }
E{ id = "frames.addon_list", en = { "AddOn List", "AddonList" }, uk = "Список аддонів", note = "UALL Forever's word. Better Blizz Frames, 2026-12-27." }

-- Settings window
E{ id = "frames.checkbox", en = "Checkbox", uk = "Прапорець", note = "Better Blizz Frames, 2026-12-27." }
E{ id = "frames.dropdown", en = "Dropdown", uk = "Випадний список", note = "Better Blizz Frames, 2026-12-27." }
E{ id = "frames.popup", en = "Popup", uk = "Спливне вікно", note = "One of ui.popups. Better Blizz Frames, 2026-12-27." }
E{ id = "frames.tweaks", en = "Tweaks", uk = "Зміни", note = "Small changes to the look or behaviour. Better Blizz Frames, 2026-12-27." }
E{ id = "frames.nudge", en = "Nudge", uk = "Посунути", note = "Move by small steps. Better Blizz Frames, 2026-12-27." }
E{ id = "frames.force_fit", en = "Force Fit", uk = "Вмістити примусово", note = "Better Blizz Frames, 2026-12-27." }
E{ id = "frames.truncation", en = "Truncation", uk = "Обрізання", note = "Cutting a long name. Better Blizz Frames, 2026-12-27." }
E{ id = "frames.multi_line", en = "Multi-line", uk = "Кілька рядків", note = "Better Blizz Frames, 2026-12-27." }
E{ id = "frames.party_id", en = "Party ID", uk = "Номер у групі", note = "Unit number in the party. Better Blizz Frames, 2026-12-27." }
E{ id = "frames.arena_id", en = "Arena ID", uk = "Номер на арені", note = "Unit number in the arena. Better Blizz Frames, 2026-12-27." }
E{ id = "frames.case_sensitive", en = "Case-sensitive", uk = "З урахуванням регістру", note = "Better Blizz Frames, 2026-12-27." }
E{ id = "frames.wip", en = "WIP", uk = "В роботі", note = "Not finished yet. Better Blizz Frames, 2026-12-27." }
E{ id = "frames.sound_alert", en = "Sound Alert", uk = "Звуковий сигнал", note = "Better Blizz Frames, 2026-12-27." }

-- Class resources (names from the game's translations; a name no source has, Ebon Might, stays English)
E{ id = "frames.res_astral_power", en = { "Astral Power", "Lunar Power" }, uk = "Астральна сила", note = "The balance druid's resource. UALL Forever, ClassicUA. BetterBlizzFrames, 2026-12-27." }
E{ id = "frames.res_maelstrom", en = "Maelstrom", uk = "Мальстрем", note = "The shaman's resource, not the zone. UALL Forever. BetterBlizzFrames, 2026-12-27." }
E{ id = "frames.res_insanity", en = "Insanity", uk = "Божевілля", note = "The shadow priest's resource. UALL Forever, ClassicUA. BetterBlizzFrames, 2026-12-27." }
E{ id = "frames.res_chi", en = "Chi", uk = "Чі", note = "The monk's resource. UALL Forever, ClassicUA. BetterBlizzFrames, 2026-12-27." }
E{ id = "frames.res_fury", en = "Fury", uk = "Лють", note = "The demon hunter's resource. UALL Forever. BetterBlizzFrames, 2026-12-27." }
E{ id = "frames.res_stagger", en = "Stagger", uk = "Хитання", note = "The brewmaster monk's delayed damage. UALL Forever. BetterBlizzFrames, 2026-12-27." }
E{ id = "frames.res_soul_fragments", en = "Soul Fragments", uk = "Фрагменти душі", note = "The demon hunter's resource. ClassicUA's word for a Soul Fragment. BetterBlizzFrames, 2026-12-27." }
E{ id = "frames.res_arcane_charges", en = "Arcane Charges", uk = "Арканні заряди", note = "The arcane mage's resource; the spell school is school.arcane. UALL Forever. BetterBlizzFrames, 2026-12-27." }
E{ id = "frames.res_holy_power", en = { "Holy Power", "Holy Charges" }, uk = "Свята сила", note = "The paladin's resource. UALL Forever, ClassicUA. BetterBlizzFrames, 2026-12-27." }
