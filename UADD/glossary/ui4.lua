-- UADD glossary, more UI words (ui3.lua is at its size budget): EllesmereUI's Mythic+, combat and chat terms. Shared by every module.
-- Split out of ui3.lua on 2026-12-07 (size budget). One line per meaning. Rules: docs/GLOSSARY.md; rows: docs/GLOSSARY-UI2.md.
local E = UADD.Glossary.Add

E{ id = "game.mythic_plus", en = "Mythic+", uk = "М+", note = "Mythic Plus dungeons, alone and inside sentences (Cyrillic М). EllesmereUI, 2026-12-07." }
E{ id = "ui.combat_text", en = "Combat Text", uk = "Текст бою", note = "Floating numbers in combat. EllesmereUI, 2026-12-07." }
E{ id = "game.delve", en = "Delve", uk = "Вилазка", note = "A retail solo or small-group run. EllesmereUI, 2026-12-07." }
E{ id = "ui.edit_box", en = "Edit Box", uk = "Поле введення", note = "The chat input box. EllesmereUI, 2026-12-07." }
E{ id = "ui.speaker", en = "Speaker", uk = "Мовець", note = "Who said a chat line. EllesmereUI, 2026-12-07." }
E{ id = "ui.kick_tracker", en = "Kick Tracker", uk = "Трекер переривань", note = "Tracks the group's interrupts. EllesmereUI, 2026-12-07." }
E{ id = "game.affix", en = "Affix", uk = "Афікс", note = "A Mythic+ week modifier. EllesmereUI, 2026-12-07." }
E{ id = "ui.detached", en = "Detached", uk = "Відкріплено", note = "A mode: a bar or frame moved off its parent (Attached = Прикріплено). EllesmereUI, 2026-12-07." }
E{ id = "game.diminishing_returns", en = "Diminishing Returns", uk = "Спадна ефективність", note = "Shorter crowd control on repeats (DR). EllesmereUI, 2026-12-07." }
E{ id = "game.instance_lockouts", en = "Instance Lockouts", uk = "Збереження підземель", note = "Saved dungeon and raid IDs. EllesmereUI, 2026-12-07." }
E{ id = "ui.meta_icon", en = "Meta Icon", uk = "Метазначок", note = "An icon that shows other icons. TellMeWhen, 2026-12-08." }
E{ id = "ui.icon_editor", en = "Icon Editor", uk = "Редактор значків", note = "The big icon settings window. TellMeWhen, 2026-12-08." }
E{ id = "ui.global_group", en = "Global Group", uk = "Глобальна група", note = "A group shared by all profiles. TellMeWhen, 2026-12-08." }
E{ id = "ui.global", en = "Global", uk = "Глобальний", note = "Shared by all profiles (feminine: Глобальна). TellMeWhen, 2026-12-08." }
E{ id = "ui.domain", en = "Domain", uk = "Область", note = "Where a group lives (Global or Profile). TellMeWhen, 2026-12-08." }
E{ id = "ui.group_controller", en = "Group Controller", uk = "Керівний значок групи", note = "The first icon that controls a group. TellMeWhen, 2026-12-08." }
E{ id = "ui.controller", en = "Controller", uk = "Контролер", note = "A unit controller (server or human player). TellMeWhen, 2026-12-08." }
E{ id = "ui.component_icons", en = "Component Icons", uk = "Складові значки", note = "Icons inside a meta icon. TellMeWhen, 2026-12-08." }
E{ id = "ui.code_snippet", en = { "Snippet", "Code Snippet" }, uk = "Фрагмент коду", note = "A saved Lua piece that runs by itself. TellMeWhen, 2026-12-08." }
E{ id = "ui.condition_icon", en = "Condition Icon", uk = "Значок умов", note = "An icon type that tracks conditions. TellMeWhen, 2026-12-08." }
E{ id = "ui.macro_conditional", en = "Macro Conditional", uk = "Умова макросу", note = "A [mod:shift] style test in a macro. TellMeWhen, 2026-12-08." }
E{ id = "ui.event_handler", en = "Event Handler", uk = "Обробник подій", note = "The part that reacts to an icon event. TellMeWhen, 2026-12-08." }
E{ id = "ui.notification", en = "Notification", uk = "Сповіщення", note = "What an event handler does (sound, text, animation). TellMeWhen, 2026-12-08." }
E{ id = "ui.notification_handlers", en = "Notification Handlers", uk = "Обробники сповіщень", note = "The list of notifications. TellMeWhen, 2026-12-08." }
E{ id = "ui.data_processor", en = "Data Processor", uk = "Обробник даних", note = "An internal icon data stage. TellMeWhen, 2026-12-08." }
E{ id = "ui.trigger", en = "Trigger", uk = "Тригер", note = "The event that starts a notification. TellMeWhen, 2026-12-08." }
E{ id = "ui.dogtag", en = "DogTag", uk = "DogTag", note = "Text-tag system name, stays English. TellMeWhen, 2026-12-08." }
E{ id = "ui.sweep", en = "Sweep", uk = "Розгортка", note = "The clock-like cooldown animation on an icon. TellMeWhen, 2026-12-08." }
E{ id = "ui.cooldown_sweep", en = "Cooldown Sweep", uk = "Розгортка перезарядки", note = "The module name. TellMeWhen, 2026-12-08." }
E{ id = "ui.timer_sweep", en = "Timer Sweep", uk = "Розгортка таймера", note = "The same, for timers. TellMeWhen, 2026-12-08." }
E{ id = "ui.timer", en = "Timer", uk = "Таймер", note = "A named timer an icon can start and check. TellMeWhen, 2026-12-08." }
E{ id = "ui.counter", en = "Counter", uk = "Лічильник", note = "A named counter an icon can change and check. TellMeWhen, 2026-12-08." }
E{ id = "ui.timer_bar", en = "Timer Bar", uk = "Смуга таймера", note = "A bar showing remaining time. TellMeWhen, 2026-12-08." }
E{ id = "ui.value_bar", en = "Value Bar", uk = "Смуга значення", note = "A bar showing a value. TellMeWhen, 2026-12-08." }
E{ id = "ui.bar_backdrop", en = "Bar Backdrop", uk = "Підкладка смуги", note = "ui.backdrop for a bar. TellMeWhen, 2026-12-08." }
E{ id = "ui.shown", en = "Shown", uk = "Показано", note = "State: an icon is visible (Hidden = Сховано). TellMeWhen, 2026-12-08." }
E{ id = "ui.always_hide", en = "Always Hide", uk = "Завжди ховати", note = "The icon is never shown. TellMeWhen, 2026-12-08." }
E{ id = "ui.unit", en = "Unit", uk = "Юніт", note = "A target slot such as player, target, party1 (loanword, like «таймер»). TellMeWhen, 2026-12-08." }
E{ id = "ui.unit_conditions", en = "Unit Conditions", uk = "Умови юніта", note = "Conditions about a unit. TellMeWhen, 2026-12-08." }
E{ id = "ui.equivalency", en = "Equivalency", uk = "Еквівалент", note = "One name that stands for a list of spells. TellMeWhen, 2026-12-08." }
E{ id = "ui.suggestion_list", en = "Suggestion list", uk = "Список підказок", note = "The pop-up list of spell and item names. TellMeWhen, 2026-12-08." }
E{ id = "ui.text_layout", en = "Text Layout", uk = "Розташування тексту", note = "A saved set of text displays (ui.layout). TellMeWhen, 2026-12-08." }
E{ id = "ui.text_display", en = "Text Display", uk = "Показ тексту", note = "One text line on an icon. TellMeWhen, 2026-12-08." }
E{ id = "ui.text_anchor", en = "Text Anchor", uk = "Прив'язка тексту", note = "Where a text sits (ui.anchor). TellMeWhen, 2026-12-08." }
E{ id = "ui.layout_direction", en = "Layout Direction", uk = "Напрямок розміщення", note = "Which way icons fill a group. TellMeWhen, 2026-12-08." }
E{ id = "ui.display_method", en = "Display Method", uk = "Спосіб відображення", note = "Icon, bar or vertical bar. TellMeWhen, 2026-12-08." }
E{ id = "ui.config_mode", en = "Config mode", uk = "Режим налаштування", note = "The unlocked mode to edit; «config» is not left English. TellMeWhen, 2026-12-08." }
E{ id = "ui.hue", en = "Hue", uk = "Відтінок", note = "Colour picker. TellMeWhen, 2026-12-08." }
E{ id = "ui.saturation", en = "Saturation", uk = "Насиченість", note = "Colour picker. TellMeWhen, 2026-12-08." }
E{ id = "ui.hex_string", en = "Hex String", uk = "Шістнадцятковий код", note = "Colour picker, (A)RGB text. TellMeWhen, 2026-12-08." }
E{ id = "ui.tint", en = "Tint", uk = "Тонування", note = "Colouring a texture. TellMeWhen, 2026-12-08." }
E{ id = "ui.recent_colors", en = "Recent Colors", uk = "Нещодавні кольори", note = "Colour picker list. TellMeWhen, 2026-12-08." }
E{ id = "ui.outline", en = "Outline", uk = "Контур", note = "Font outline (No / Thin / Thick: Без контуру, Тонкий, Товстий). TellMeWhen, 2026-12-08." }
E{ id = "ui.monochrome", en = "Monochrome", uk = "Монохромний", note = "A font outline kind. TellMeWhen, 2026-12-08." }
E{ id = "ui.sticky", en = "Sticky", uk = "Липкий", note = "A chat-style message flag (text that stays on screen). TellMeWhen, 2026-12-08." }
E{ id = "ui.smoothing", en = "Smoothing", uk = "Згладжування", note = "Bar animation. TellMeWhen, 2026-12-08." }
E{ id = "ui.flash", en = "Flash", uk = "Спалах", note = "An animation. TellMeWhen, 2026-12-08." }
E{ id = "ui.shake", en = "Shake", uk = "Трясіння", note = "An animation. TellMeWhen, 2026-12-08." }
E{ id = "ui.animation", en = "Animation", uk = "Анімація", note = "An icon or screen animation. TellMeWhen, 2026-12-08." }
E{ id = "ui.pixel_border", en = "Pixel Border", uk = "Піксельна рамка", note = "ui.border. TellMeWhen, 2026-12-08." }
E{ id = "ui.activation_border", en = "Activation Border", uk = "Рамка активації", note = "The proc glow border around a button. TellMeWhen, 2026-12-08." }
E{ id = "ui.autocast_border", en = "Autocast Border", uk = "Рамка автовикористання", note = "The pet autocast frame. TellMeWhen, 2026-12-08." }
E{ id = "ui.texture", en = "Texture", uk = "Текстура", note = "The picture of an icon. TellMeWhen, 2026-12-08." }
E{ id = "ui.custom_texture", en = "Custom Texture", uk = "Власна текстура", note = "A texture the player picks. TellMeWhen, 2026-12-08." }
E{ id = "ui.sorting_priority", en = "Sorting Priority", uk = "Пріоритет сортування", note = "Ordered sort rules of a group. TellMeWhen, 2026-12-08." }
E{ id = "ui.priority", en = "Priority", uk = "Пріоритет", note = "One sort rule. TellMeWhen, 2026-12-08." }
E{ id = "ui.frame_level", en = "Frame Level", uk = "Рівень рамки", note = "Draw order inside a strata (ui.strata «Шар»). TellMeWhen, 2026-12-08." }
E{ id = "ui.update_interval", en = "Update Interval", uk = "Інтервал оновлення", note = "How often an icon refreshes. TellMeWhen, 2026-12-08." }
E{ id = "ui.performance", en = "Performance", uk = "Продуктивність", note = "A settings tab. TellMeWhen, 2026-12-08." }
E{ id = "map.subzone", en = "Sub-Zone", uk = "Підзона", note = "Part of a zone. TellMeWhen, 2026-12-08." }
E{ id = "ui.operator", en = "Operator", uk = "Оператор", note = "A comparison sign (=, <, >). TellMeWhen, 2026-12-08." }
E{ id = "ui.comparison", en = "Comparison", uk = "Порівняння", note = "How to compare a value. TellMeWhen, 2026-12-08." }
E{ id = "ui.equals", en = "Equals", uk = "Дорівнює", note = "Comparison. TellMeWhen, 2026-12-08." }
E{ id = "ui.not_equal_to", en = "Not Equal to", uk = "Не дорівнює", note = "Comparison. TellMeWhen, 2026-12-08." }
E{ id = "ui.greater_than", en = "Greater Than", uk = "Більше за", note = "Comparison. TellMeWhen, 2026-12-08." }
E{ id = "ui.less_than", en = "Less Than", uk = "Менше за", note = "Comparison. TellMeWhen, 2026-12-08." }
E{ id = "ui.and_join", en = "And", uk = "І", note = "Condition join. TellMeWhen, 2026-12-08." }
E{ id = "ui.or_join", en = "Or", uk = "Або", note = "Condition join. TellMeWhen, 2026-12-08." }
E{ id = "ui.present", en = "Present", uk = "Наявний", note = "An aura is on the unit (feminine: Наявна). TellMeWhen, 2026-12-08." }
E{ id = "ui.absent", en = "Absent", uk = "Відсутній", note = "An aura is not on the unit (feminine: Відсутня). TellMeWhen, 2026-12-08." }
E{ id = "game.internal_cooldown", en = "Internal Cooldown", uk = "Внутрішня перезарядка", note = "The proc cooldown of an item or talent. TellMeWhen, 2026-12-08." }
E{ id = "game.crowd_control", en = "Crowd Control", uk = "Контроль", note = "Stuns, fears, roots; the short form in lists. TellMeWhen, 2026-12-08." }
E{ id = "game.enrage", en = "Enrage", uk = "Шаленство", note = "The dispel type (game.enrage_timer uses the same word). TellMeWhen, 2026-12-08." }
E{ id = "game.stealable", en = "Stealable", uk = "Можна вкрасти", note = "An aura Spellsteal can take. TellMeWhen, 2026-12-08." }
E{ id = "game.interruptible", en = "Interruptible", uk = "Можна перервати", note = "A cast that can be interrupted. TellMeWhen, 2026-12-08." }
E{ id = "game.empowered", en = "Empowered", uk = "Посилений", note = "An Evoker empowered spell (Empower: Посилення). TellMeWhen, 2026-12-08." }
E{ id = "game.shapeshift", en = "Shapeshift", uk = "Зміна форми", note = "Druid forms. TellMeWhen, 2026-12-08." }
E{ id = "game.seal", en = "Seal", uk = "Печатка", note = "A paladin seal. TellMeWhen, 2026-12-08." }
E{ id = "game.guardian", en = "Guardian", uk = "Вартовий", note = "A unit type: a guardian creature. TellMeWhen, 2026-12-08." }
E{ id = "game.minion", en = "Minion", uk = "Прислужник", note = "A unit classification. TellMeWhen, 2026-12-08." }
E{ id = "game.weapon_imbue", en = "Weapon Imbue", uk = "Зачарування зброї", note = "A temporary weapon enchant. TellMeWhen, 2026-12-08." }
E{ id = "game.swing_timer", en = "Swing Timer", uk = "Таймер замаху", note = "The auto-attack timer (ui.swing «Замах»). TellMeWhen, 2026-12-08." }
E{ id = "game.resource", en = "Resource", uk = "Ресурс", note = "Mana, rage, energy. TellMeWhen, 2026-12-08." }
E{ id = "ui.percentage_thresholds", en = "Percentage Thresholds", uk = "Пороги у відсотках", note = "Threshold: «поріг». TellMeWhen, 2026-12-08." }
E{ id = "ui.secret", en = "Secret", uk = "Секретний", note = "A value the game hides from addons in combat. TellMeWhen, 2026-12-08." }
E{ id = "game.cdm", en = "CDM", uk = "CDM", note = "Short for Cooldown Manager (game.cooldown_manager). TellMeWhen, 2026-12-08." }
E{ id = "game.boss_mods", en = "Boss Mods", uk = "Бос-моди", note = "Boss timer addons (Big Wigs, DBM), a category label. TellMeWhen, 2026-12-08." }
E{ id = "game.encounter", en = "Encounter", uk = "Битва з босом", note = "One boss fight. TellMeWhen, 2026-12-08." }
E{ id = "ui.instructions", en = "Instructions", uk = "Інструкції", note = "A help text heading. TellMeWhen, 2026-12-08." }
E{ id = "ui.caveats", en = "Caveats", uk = "Застереження", note = "The list of limits of an icon type. TellMeWhen, 2026-12-08." }
E{ id = "ui.clone", en = "Clone", uk = "Клонувати", note = "Copy a layout or notification. TellMeWhen, 2026-12-08." }
E{ id = "ui.swap_with", en = "Swap with", uk = "Поміняти місцями з", note = "A drag action. TellMeWhen, 2026-12-08." }
E{ id = "ui.counter_operation", en = "Operation", uk = "Операція", note = "What a counter does (Set, Add, Subtract). TellMeWhen, 2026-12-08." }
E{ id = "game.glyph", en = "Glyph", uk = "Гліф", note = "A class glyph (EllesmereUI's word). TellMeWhen, 2026-12-08." }
E{ id = "game.dispel_type", en = "Dispel Type", uk = "Тип розвіювання", note = "Magic, Curse, Disease, Poison (game.dispel «Розвіяти»). TellMeWhen, 2026-12-08." }
E{ id = "ui.flip_icon", en = "Flip Icon", uk = "Віддзеркалити значок", note = "Mirror an icon's texture. TellMeWhen, 2026-12-08." }
E{ id = "ui.prioritize", en = "Prioritize", uk = "Пріоритет", note = "A sort option (ui.priority). TellMeWhen, 2026-12-08." }
E{ id = "ui.communication", en = "Communication", uk = "Обмін даними", note = "Sharing settings between players. TellMeWhen, 2026-12-08." }
E{ id = "ui.true_value", en = "True", uk = "Істина", note = "A condition value. TellMeWhen, 2026-12-08." }
E{ id = "ui.false_value", en = "False", uk = "Хиба", note = "A condition value. TellMeWhen, 2026-12-08." }
E{ id = "game.dual_spec", en = "Dual Spec", uk = "Подвійна спеціалізація", note = "Two saved specs. TellMeWhen, 2026-12-08." }
E{ id = "game.primary_spec", en = "Primary Spec", uk = "Основна спеціалізація", note = "The first spec. TellMeWhen, 2026-12-08." }
E{ id = "game.secondary_spec", en = "Secondary Spec", uk = "Додаткова спеціалізація", note = "The second spec. TellMeWhen, 2026-12-08." }
E{ id = "ui.anchor_target", en = "Anchor Target", uk = "Ціль прив'язки", note = "What a group is anchored to (ui.anchor). TellMeWhen, 2026-12-08." }
E{ id = "ui.aura_container", en = "Aura Container", uk = "Контейнер аур", note = "An aura holder frame. TellMeWhen, 2026-12-08." }
E{ id = "ui.underlay", en = "Underlay", uk = "Підкладка", note = "A layer under an icon (ui.backdrop). TellMeWhen, 2026-12-08." }
E{ id = "game.out_of_power", en = "Out of Power", uk = "Бракує ресурсу", note = "Not enough mana, rage or energy. TellMeWhen, 2026-12-08." }
E{ id = "game.global_cooldown", en = "Global Cooldown", uk = "Загальна перезарядка", note = "The shared cooldown after any spell (EllesmereUI's word). TellMeWhen, 2026-12-08." }
E{ id = "game.combo_points", en = "Combo Points", uk = "Очки серії", note = "Rogue and druid points. TellMeWhen, 2026-12-08." }
E{ id = "game.challenge_mode", en = "Challenge Mode", uk = "Режим випробувань", note = "A dungeon mode. TellMeWhen, 2026-12-08." }
E{ id = "game.ffa_pvp", en = "Free-For-All PvP", uk = "Вільне PvP", note = "PvP flag where everyone is an enemy. TellMeWhen, 2026-12-08." }
E{ id = "game.bleeding", en = "Bleeding", uk = "Кровотеча", note = "A bleed effect. TellMeWhen, 2026-12-08." }
E{ id = "game.main_assist", en = "Main Assist", uk = "Головний асистент", note = "The raid main assist. TellMeWhen, 2026-12-08." }
E{ id = "game.heal", en = "Heal", uk = "Зцілення", note = "A healing event (stat.healing uses the same word). TellMeWhen, 2026-12-08." }
E{ id = "game.silenced", en = "Silenced", uk = "Мовчання", note = "The silence effect. TellMeWhen, 2026-12-08." }
E{ id = "game.damage_shield", en = "Damage Shield", uk = "Щит шкоди", note = "A combat log event. TellMeWhen, 2026-12-08." }
E{ id = "game.spell_cast", en = "Spell Cast", uk = "Вимова закляття", note = "A cast event. TellMeWhen, 2026-12-08." }
E{ id = "game.aura_stack", en = "Aura Stack", uk = "Стак аури", note = "Number of stacks of an aura. TellMeWhen, 2026-12-08." }
-- Game globals TellMeWhen shows (UALL Forever's words), 2026-12-09.
E{ id = "game.mana", en = "Mana", uk = "Мана", note = "The mana resource. UALL Forever's word. TellMeWhen, 2026-12-09." }
E{ id = "game.energy", en = "Energy", uk = "Енергія", note = "The rogue's energy resource. UALL Forever's word. TellMeWhen, 2026-12-09." }
E{ id = "game.rage", en = "Rage", uk = "Лють", note = "The warrior's rage resource. UALL Forever's and ClassicUA's word. TellMeWhen, 2026-12-09." }
E{ id = "game.runic_power", en = "Runic Power", uk = "Сила рун", note = "The death knight's resource. UALL Forever's word. TellMeWhen, 2026-12-09." }
E{ id = "stat.combat_regen", en = "Combat Regen", uk = "Відновлення в бою", note = "Mana back over time in combat. UALL Forever's word. TellMeWhen, 2026-12-09." }
E{ id = "stat.block", en = "Block", uk = "Блок", note = "Character stat: the block chance. Not chat.block (Заблокувати). UALL Forever's word. TellMeWhen, 2026-12-09." }
E{ id = "ui.role", en = "Role", uk = "Роль", note = "A group role (tank, healer, damage), a settings header. TellMeWhen, 2026-12-09." }
E{ id = "game.specialization", en = "Specialization", uk = "Спеціалізація", note = "Talent spec, a header (game.spec in a sentence). TellMeWhen, 2026-12-09." }
E{ id = "ui.dir_primary", en = "Primary", uk = "Основний", note = "The first layout direction of icons in a group. TellMeWhen, 2026-12-09." }
E{ id = "ui.dir_secondary", en = "Secondary", uk = "Другорядний", note = "The second layout direction of icons in a group. TellMeWhen, 2026-12-09." }
E{ id = "ui.none", en = "None", uk = "Немає", note = "Nothing picked in a dropdown. UALL Forever's word. TellMeWhen, 2026-12-09." }
E{ id = "ui.sound_effects", en = "Effects", uk = "Ефекти", note = "The game's sound effects channel (a sound setting). TellMeWhen, 2026-12-09." }
E{ id = "ui.music", en = "Music", uk = "Музика", note = "The game's music channel (a sound setting). TellMeWhen, 2026-12-09." }
E{ id = "ui.dialog_channel", en = "Dialog", uk = "Діалог", note = "The game's dialog sound channel (a sound setting). TellMeWhen, 2026-12-09." }
E{ id = "ui.seconds_unit", en = "seconds", uk = "сек.", note = "Unit after a number on a slider or setting (\"3 сек.\"), as stat.mp5. GTFO, 2026-12-12." }
E{ id = "ui.alert_sound_effect", en = "Sound Effect", uk = "Звук ефекту", note = "Slider: the volume of the sound an alert plays. Not ui.sound_effects (the game's effects channel). SpellActivationOverlay, 2026-12-12." }
