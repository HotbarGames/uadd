-- UADD glossary, still more UI words (ui2.lua is at its size budget): EllesmereUI's raid, loot, action bar, data bar and menu terms. Shared by every module.
-- Split out of ui2.lua on 2026-12-06 (size budget). One line per meaning. Rules: docs/GLOSSARY.md; rows: docs/GLOSSARY-UI2.md.
local E = UADD.Glossary.Add

E{ id = "ui.shifter", en = "Shifter", uk = "Шифтер", note = "A module that moves Blizzard windows (name kept as a product name). EllesmereUI, 2026-12-06." }
E{ id = "ui.waypoint_arrow", en = "Waypoint Arrow", uk = "Стрілка маршруту", note = "Arrow pointing to a waypoint. EllesmereUI, 2026-12-06." }
E{ id = "ui.hand_placed_pin", en = "Hand-Placed Pin", uk = "Власна позначка", note = "A pin you put yourself (map.pin = Позначка). EllesmereUI, 2026-12-06." }
E{ id = "ui.on_course", en = "On Course", uk = "На курсі", note = "Facing the destination. EllesmereUI, 2026-12-06." }
E{ id = "ui.auto_logging", en = "Auto Logging", uk = "Автозапис", note = "Automatic combat log recording. EllesmereUI, 2026-12-06." }
E{ id = "ui.recorder", en = "Recorder", uk = "Записувач", note = "A video recorder program. EllesmereUI, 2026-12-06." }
E{ id = "ui.raid_tools", en = "Raid Tools", uk = "Рейдові інструменти", note = "A raid helper panel. EllesmereUI, 2026-12-06." }
E{ id = "ui.quick_fire", en = "Quick Fire", uk = "Швидкі дії", note = "One-key world marker actions (label). EllesmereUI, 2026-12-06." }
E{ id = "game.pull_timer", en = "Pull Timer", uk = "Таймер пулу", note = "Countdown before a pull. EllesmereUI, 2026-12-06." }
E{ id = "game.pull", en = "Pull", uk = "Пул", note = "Start of a fight with mobs. EllesmereUI, 2026-12-06." }
E{ id = "ui.pull_aggro_bar", en = "Pull Aggro Bar", uk = "Смуга перехоплення агро", note = "Bar for the point where you take aggro. EllesmereUI, 2026-12-06." }
E{ id = "game.threat_meter", en = "Threat Meter", uk = "Вимірювач загрози", note = "Threat display (game.threat = Загроза). EllesmereUI, 2026-12-06." }
E{ id = "ui.focus_tracking", en = "Focus Tracking", uk = "Стеження за фокусом", note = "Follow the focus target. EllesmereUI, 2026-12-06." }
E{ id = "ui.display_mode", en = "Display Mode", uk = "Режим відображення", note = "Bar or icon mode. EllesmereUI, 2026-12-06." }
E{ id = "ui.text_to_speech", en = "Text-to-Speech", uk = "Озвучування тексту", note = "Speech from text (short label: ТТС). EllesmereUI, 2026-12-06." }
E{ id = "ui.voice", en = "Voice", uk = "Голос", note = "A speech voice. EllesmereUI, 2026-12-06." }
E{ id = "ui.movement_cooldown", en = "Movement Cooldown", uk = "Перезарядка пересування", note = "Cooldown of movement spells. EllesmereUI, 2026-12-06." }
E{ id = "ui.tracked_spells", en = "Tracked Spells", uk = "Відстежувані закляття", note = "The list of spells watched. EllesmereUI, 2026-12-06." }
E{ id = "ui.world_marker", en = "World Marker", uk = "Мітка на землі", note = "A flare on the ground (ui.flare = Мітка; Raid Marker on units = Маркер цілі). EllesmereUI, 2026-12-06." }
E{ id = "ui.role_check", en = "Role Check", uk = "Перевірка ролей", note = "A group action. EllesmereUI, 2026-12-06." }
E{ id = "ui.convert_to_raid", en = "Convert to Raid", uk = "Перетворити на рейд", note = "A group action. EllesmereUI, 2026-12-06." }
E{ id = "ui.disband", en = "Disband", uk = "Розпустити", note = "A group action. EllesmereUI, 2026-12-06." }
E{ id = "ui.buff_check", en = "Buff Check", uk = "Перевірка бафів", note = "Raid consumable check. EllesmereUI, 2026-12-06." }
E{ id = "ui.menu_grow_direction", en = "Menu Grow Direction", uk = "Напрямок розгортання меню", note = "The direction a menu opens. EllesmereUI, 2026-12-06." }
E{ id = "ui.compact_band", en = "Compact Band", uk = "Компактна смуга", note = "A one-row layout (Band here is a layout row, not a value range: ui.band). EllesmereUI, 2026-12-06." }
E{ id = "ui.loot_feed", en = "Loot Feed", uk = "Стрічка здобичі", note = "Scrolling list of loot lines. EllesmereUI, 2026-12-06." }
E{ id = "ui.loot_toast", en = "Loot Toast", uk = "Сповіщення про здобич", note = "Pop-up style (chat.toast = Сповіщення). EllesmereUI, 2026-12-06." }
E{ id = "ui.icon_tray", en = "Icon Tray", uk = "Лоток значків", note = "Tile style of the loot feed. EllesmereUI, 2026-12-06." }
E{ id = "ui.accent_bar", en = "Accent Bar", uk = "Акцентна смуга", note = "A coloured side line. EllesmereUI, 2026-12-06." }
E{ id = "ui.accent", en = "Accent", uk = "Акцент", note = "A highlight colour. EllesmereUI, 2026-12-06." }
E{ id = "ui.skill_ups", en = "Skill Ups", uk = "Підвищення навичок", note = "Skill gains. EllesmereUI, 2026-12-06." }
E{ id = "ui.gold_per_hour", en = "Gold per Hour", uk = "Золото за годину", note = "Tracker name. EllesmereUI, 2026-12-06." }
E{ id = "ui.quality_borders", en = "Quality Borders", uk = "Рамки якості", note = "Borders by item quality. EllesmereUI, 2026-12-06." }
E{ id = "ui.samples", en = "Samples", uk = "Приклади", note = "Fake rows for a preview. EllesmereUI, 2026-12-06." }
E{ id = "game.uprank", en = "Uprank", uk = "Підвищення рангу", note = "Use the highest spell rank. EllesmereUI, 2026-12-06." }
E{ id = "game.spell_rank_label", en = "Spell Rank", uk = "Ранг закляття", note = "The rank of a spell, the longer label (game.spell_rank = Ранг). EllesmereUI, 2026-12-06." }
E{ id = "ui.excluded_items", en = "Excluded Items", uk = "Виключені предмети", note = "Items left out. EllesmereUI, 2026-12-06." }
E{ id = "ui.sell_value", en = "Sell Value", uk = "Ціна продажу", note = "Vendor price. EllesmereUI, 2026-12-06." }
E{ id = "prof.fishing_reel_in", en = "Reel In", uk = "Підсікання", note = "Pull in the fishing line (verb: Підсікти). EllesmereUI, 2026-12-06." }
E{ id = "prof.fishing_cast", en = "Cast", uk = "Закинути", note = "Fishing: throw the line; not game.cast (a spell cast, Вимова). EllesmereUI, 2026-12-06." }
E{ id = "map.unexplored_short", en = "Unexplored", uk = "Недосліджені", note = "Unexplored map areas, the short label (map.unexplored = Недосліджені місця). EllesmereUI, 2026-12-06." }
E{ id = "map.reveal", en = "Reveal", uk = "Відкрити", note = "Uncover the fog on the map. EllesmereUI, 2026-12-06." }
E{ id = "map.map_marker", en = "Map Marker", uk = "Мітка на карті", note = "A marker on the map. EllesmereUI, 2026-12-06." }
E{ id = "ui.end_caps", en = "End Caps", uk = "Кінцеві точки", note = "Dots at the ends of a track. EllesmereUI, 2026-12-06." }
E{ id = "ui.flight_track", en = "Track", uk = "Доріжка", note = "The line a flight timer runs along; not quest.track (Стежити). EllesmereUI, 2026-12-06." }
E{ id = "ui.separator", en = "Separator", uk = "Роздільник", note = "A line between parts. EllesmereUI, 2026-12-06." }
E{ id = "map.early_exit", en = "Early Exit", uk = "Дострокова зупинка", note = "Leave a flight early. EllesmereUI, 2026-12-06." }
E{ id = "game.stance", en = "Stance", uk = "Стійка", note = "A warrior or paladin class stance. EllesmereUI, 2026-12-06." }
E{ id = "game.aspect", en = "Aspect", uk = "Аспект", note = "A hunter aspect (ClassicUA: Аспект яструба). EllesmereUI, 2026-12-06." }
E{ id = "ui.simplified_stats", en = "Simplified Stats", uk = "Спрощені характеристики", note = "Shorter stat lines. EllesmereUI, 2026-12-06." }
E{ id = "ui.equip_lines", en = "Equip Lines", uk = "Рядки екіпірування", note = "Equip lines in a tooltip. EllesmereUI, 2026-12-06." }
E{ id = "ui.macro_manager", en = "Macro Manager", uk = "Керування макросами", note = "EllesmereUI's macro editor. EllesmereUI, 2026-12-06." }
E{ id = "ui.paging", en = "Paging", uk = "Сторінки", note = "Action bar page swapping (full form: сторінки панелі дій). EllesmereUI, 2026-12-06." }
E{ id = "ui.action_bar_page", en = "Action Bar Page", uk = "Сторінка панелі дій", note = "A page of the main bar. EllesmereUI, 2026-12-06." }
E{ id = "ui.bonus_bar", en = "Bonus Bar", uk = "Бонусна панель", note = "A bar that replaces the main bar. EllesmereUI, 2026-12-06." }
E{ id = "ui.modifier", en = "Modifier", uk = "Модифікатор", note = "A Shift, Ctrl or Alt key. EllesmereUI, 2026-12-06." }
E{ id = "game.autocast", en = "Autocast", uk = "Автовикористання", note = "A pet ability toggle. EllesmereUI, 2026-12-06." }
E{ id = "game.pet_passive", en = "Passive", uk = "Пасивний", note = "A pet mode. EllesmereUI, 2026-12-06." }
E{ id = "game.pet_defensive", en = "Defensive", uk = "Захисний", note = "A pet mode. EllesmereUI, 2026-12-06." }
E{ id = "game.pet_aggressive", en = "Aggressive", uk = "Агресивний", note = "A pet mode. EllesmereUI, 2026-12-06." }
E{ id = "game.stealthed", en = "Stealthed", uk = "У непомітності", note = "A macro condition (ClassicUA: Stealth = Непомітність). EllesmereUI, 2026-12-06." }
E{ id = "game.dismount", en = "Dismount", uk = "Спішитися", note = "An action. EllesmereUI, 2026-12-06." }
E{ id = "game.assist", en = "Assist", uk = "Допомога", note = "Target your friend's target. EllesmereUI, 2026-12-06." }
E{ id = "chat.say", en = "Say", uk = "Сказати", note = "A chat channel. EllesmereUI, 2026-12-06." }
E{ id = "chat.yell", en = "Yell", uk = "Крикнути", note = "A chat channel. EllesmereUI, 2026-12-06." }
E{ id = "chat.raid_warning", en = "Raid Warning", uk = "Попередження рейду", note = "A chat channel. EllesmereUI, 2026-12-06." }
E{ id = "ui.else_variant", en = "Else Variant", uk = "Інший варіант", note = "A macro else branch (Variant = Варіант: ui.variant). EllesmereUI, 2026-12-06." }
E{ id = "ui.databar_block", en = "Block", uk = "Блок", note = "One piece of a DataBar; not chat.block (Заблокувати). EllesmereUI, 2026-12-06." }
E{ id = "ui.databar", en = "DataBar", uk = "Панель даних", note = "A bar of info blocks. EllesmereUI, 2026-12-06." }
E{ id = "ui.backdrop", en = "Backdrop", uk = "Підкладка", note = "A dim layer behind a bar. EllesmereUI, 2026-12-06." }
E{ id = "ui.dim", en = "Dim", uk = "Затемнення", note = "Darken. EllesmereUI, 2026-12-06." }
E{ id = "ui.hover_highlight", en = "Hover Highlight", uk = "Підсвітка при наведенні", note = "Lights up under the cursor. EllesmereUI, 2026-12-06." }
E{ id = "ui.force_centered", en = "Force Centered", uk = "Завжди по центру", note = "An option. EllesmereUI, 2026-12-06." }
E{ id = "ui.content_scale", en = "Content Scale", uk = "Масштаб вмісту", note = "Size of content. EllesmereUI, 2026-12-06." }
E{ id = "ui.coin_colored", en = "Coin Colored", uk = "Кольорові монети", note = "Gold, silver and copper colours. EllesmereUI, 2026-12-06." }
E{ id = "game.crest", en = "Crest", uk = "Герб", note = "An upgrade currency name (label). EllesmereUI, 2026-12-06." }
E{ id = "ui.mail_alert", en = "Mail Alert", uk = "Сповіщення про пошту", note = "The mail icon. EllesmereUI, 2026-12-06." }
E{ id = "ui.local_time", en = "Local Time", uk = "Місцевий час", note = "A clock. EllesmereUI, 2026-12-06." }
E{ id = "ui.resting_icon", en = "Resting Icon", uk = "Значок відпочинку", note = "Rested status. EllesmereUI, 2026-12-06." }
E{ id = "ui.zone_and_subzone", en = "Zone and Subzone", uk = "Зона і підзона", note = "A label. EllesmereUI, 2026-12-06." }
E{ id = "ui.tooltip_data", en = "Tooltip Data", uk = "Дані підказки", note = "Hover info. EllesmereUI, 2026-12-06." }
E{ id = "ui.plugin", en = "Plugin", uk = "Плагін", note = "An external module. EllesmereUI, 2026-12-06." }
E{ id = "ui.prefix", en = "Prefix", uk = "Префікс", note = "Text before a label. EllesmereUI, 2026-12-06." }
E{ id = "ui.strip_colors", en = "Strip Colors", uk = "Прибрати кольори", note = "Remove colour codes. EllesmereUI, 2026-12-06." }
E{ id = "ui.free_slot_threshold", en = "Free-Slot Threshold", uk = "Поріг вільних комірок", note = "A low space limit. EllesmereUI, 2026-12-06." }
E{ id = "ui.rebind", en = "Rebind", uk = "Перепризначити", note = "Give a key another action. EllesmereUI, 2026-12-06." }
E{ id = "ui.keybind", en = "Keybind", uk = "Призначення клавіші", note = "A key set for an action (ui.hotkey = Гаряча клавіша). EllesmereUI, 2026-12-06." }
E{ id = "ui.action_menu", en = "Action Menu", uk = "Меню дій", note = "A radial menu. EllesmereUI, 2026-12-06." }
E{ id = "ui.nest", en = "Nest", uk = "Вкладене меню", note = "A menu inside a menu (nested = вкладений). EllesmereUI, 2026-12-06." }
E{ id = "ui.arc", en = "Arc", uk = "Дуга", note = "A menu shape. EllesmereUI, 2026-12-06." }
E{ id = "ui.fan", en = "Fan", uk = "Віяло", note = "A menu shape. EllesmereUI, 2026-12-06." }
E{ id = "ui.grid", en = "Grid", uk = "Сітка", note = "A menu shape. EllesmereUI, 2026-12-06." }
E{ id = "ui.lane", en = "Lane", uk = "Смуга", note = "A row of a nested grid. EllesmereUI, 2026-12-06." }
E{ id = "ui.contained", en = "Contained", uk = "Всередині", note = "Stays in bounds. EllesmereUI, 2026-12-06." }
E{ id = "ui.overflowing", en = "Overflowing", uk = "За межами", note = "Goes past bounds. EllesmereUI, 2026-12-06." }
E{ id = "ui.quickdraw", en = "Quickdraw", uk = "Швидкий виклик", note = "An EllesmereUI feature name. EllesmereUI, 2026-12-06." }
E{ id = "ui.pips", en = "Pips", uk = "Поділки", note = "Small dots. EllesmereUI, 2026-12-06." }
E{ id = "ui.outfits", en = "Outfits", uk = "Образи", note = "Saved looks. EllesmereUI, 2026-12-06." }
E{ id = "ui.interface_panels", en = "Interface Panels", uk = "Панелі інтерфейсу", note = "A list of Blizzard windows. EllesmereUI, 2026-12-06." }
E{ id = "gear.equipment_sets", en = "Equipment Sets", uk = "Набори екіпірування", note = "Saved gear. EllesmereUI, 2026-12-06." }
E{ id = "ui.peek_modifier", en = "Peek Modifier", uk = "Клавіша перегляду", note = "A key that shows an extra tooltip. EllesmereUI, 2026-12-06." }
E{ id = "ui.health_strip", en = "Health Strip", uk = "Смужка здоров'я", note = "A thin bar in a tooltip (ui.stripe = Смужка). EllesmereUI, 2026-12-06." }
E{ id = "ui.away_tag", en = "Away Tag", uk = "Позначка відсутності", note = "An AFK tag. EllesmereUI, 2026-12-06." }
E{ id = "ui.widget_bar", en = "Widget Bar", uk = "Панель віджетів", note = "A Blizzard status bar. EllesmereUI, 2026-12-06." }
E{ id = "ui.queue_popup", en = "Queue Popup", uk = "Вікно черги", note = "The dungeon queue popup. EllesmereUI, 2026-12-06." }
E{ id = "ui.popups", en = "Popups", uk = "Спливні вікна", note = "Dialog windows. EllesmereUI, 2026-12-06." }
E{ id = "ui.native_colors", en = "Native Colors", uk = "Стандартні кольори", note = "Colours as the game has them. EllesmereUI, 2026-12-06." }
E{ id = "ui.power_bars", en = "Power Bars", uk = "Смуги ресурсів", note = "Mana and rage bars. EllesmereUI, 2026-12-06." }
E{ id = "ui.party_mode", en = "Party Mode", uk = "Режим вечірки", note = "EllesmereUI's fun mode. EllesmereUI, 2026-12-06." }
E{ id = "ui.celebration", en = "Celebration", uk = "Святкування", note = "A party effect. EllesmereUI, 2026-12-06." }
E{ id = "ui.corner_hit", en = "Corner Hit", uk = "Влучання в кут", note = "A logo touches a screen corner. EllesmereUI, 2026-12-06." }
E{ id = "ui.odds", en = "Odds", uk = "Шанс", note = "Chance. EllesmereUI, 2026-12-06." }
E{ id = "ui.spin", en = "Spin", uk = "Обертання", note = "Turn round. EllesmereUI, 2026-12-06." }
E{ id = "ui.bouncing", en = "Bouncing", uk = "Відскок", note = "A logo bouncing. EllesmereUI, 2026-12-06." }
E{ id = "ui.brightness", en = "Brightness", uk = "Яскравість", note = "Screen light. EllesmereUI, 2026-12-06." }
E{ id = "ui.sun_sign", en = "Sun Sign", uk = "Знак зодіаку", note = "A horoscope sign. EllesmereUI, 2026-12-06." }
E{ id = "ui.rising_sign", en = "Rising Sign", uk = "Висхідний знак", note = "A horoscope sign. EllesmereUI, 2026-12-06." }
E{ id = "game.group_wipe", en = "Wipe", uk = "Вайп", note = "The whole group dies; not ui.wipe (Стерти, delete entries). EllesmereUI, 2026-12-06." }
E{ id = "game.frontal", en = "Frontal", uk = "Фронтальна атака", note = "A boss cone attack. EllesmereUI, 2026-12-06." }
E{ id = "game.enrage_timer", en = "Enrage Timer", uk = "Таймер шаленства", note = "A boss time limit. EllesmereUI, 2026-12-06." }
E{ id = "game.bench", en = "Bench", uk = "Лава запасних", note = "Sit out a fight. EllesmereUI, 2026-12-06." }
E{ id = "game.transmog", en = "Transmog", uk = "Трансмог", note = "A look change (slang, short). EllesmereUI, 2026-12-06." }
E{ id = "game.flask", en = "Flask", uk = "Флакон", note = "A raid consumable. EllesmereUI, 2026-12-06." }
E{ id = "game.roster", en = "Roster", uk = "Склад", note = "Raid members. EllesmereUI, 2026-12-06." }
E{ id = "ui.guild_notes", en = "Guild Notes", uk = "Нотатки гільдії", note = "Guild member notes. EllesmereUI, 2026-12-06." }
E{ id = "ui.sort_order", en = "Order", uk = "Порядок", note = "The order of items in a list (not a crafting order: Замовлення). EllesmereUI, 2026-12-06." }
E{ id = "ui.craft_order", en = "Order", uk = "Замовлення", note = "A crafting or trade order. EllesmereUI, 2026-12-06." }
E{ id = "ui.look_style", en = "Look", uk = "Вигляд", note = "How something looks (a style). EllesmereUI, 2026-12-06." }
E{ id = "ui.ping_look", en = "Look", uk = "Погляньте", note = "A ping type that asks others to look. EllesmereUI, 2026-12-06." }
E{ id = "ui.spec_override", en = "Spec Override", uk = "Перевизначення для спеціалізації", note = "A setting kept for one spec instead of the shared one (ui.override = Перевизначення). EllesmereUI, 2026-12-07." }
E{ id = "ui.stranded_override", en = "Stranded Override", uk = "Осиротіле перевизначення", note = "An override whose spec is gone from the character. EllesmereUI, 2026-12-07." }
E{ id = "ui.conditional_override", en = "Conditional Override", uk = "Умовне перевизначення", note = "An override that applies only when a condition holds. EllesmereUI, 2026-12-07." }
E{ id = "ui.promote", en = "Promote", uk = "Підвищити", note = "Make an override the profile's own setting. EllesmereUI, 2026-12-07." }
E{ id = "ui.buff_manager", en = "Buff Manager", uk = "Менеджер бафів", note = "A tool that tracks buffs (Cooldown Manager = Менеджер перезарядження). EllesmereUI, 2026-12-07." }
E{ id = "ui.debuff_manager", en = "Debuff Manager", uk = "Менеджер дебафів", note = "A tool that tracks debuffs. EllesmereUI, 2026-12-07." }
E{ id = "ui.blacklist", en = "Blacklist", uk = "Чорний список", note = "Spells or items that never show. EllesmereUI, 2026-12-07." }
E{ id = "ui.sidebar", en = "Sidebar", uk = "Бічна панель", note = "A side strip of a window with icons or tabs. EllesmereUI, 2026-12-07." }
E{ id = "ui.tab", en = { "Tab", "Tabs" }, uk = "Вкладка", note = "A tab of a window (many: вкладки). EllesmereUI, 2026-12-07." }
E{ id = "ui.tile", en = "Tile", uk = "Плитка", note = "A friends-list row drawn as a card. EllesmereUI, 2026-12-07." }
E{ id = "ui.chat_bubbles", en = "Chat Bubbles", uk = "Бульбашки чату", note = "Speech bubbles above characters. EllesmereUI, 2026-12-07." }
E{ id = "ui.timestamps", en = "Timestamps", uk = "Мітки часу", note = "The time in front of chat lines. EllesmereUI, 2026-12-07." }
E{ id = "ui.setup_wizard", en = "Setup Wizard", uk = "Майстер налаштування", note = "A step-by-step first setup. EllesmereUI, 2026-12-07." }
E{ id = "ui.fade", en = "Fade", uk = "Згасання", note = "Slowly becoming see-through (Idle Fade = Згасання в бездіяльності). EllesmereUI, 2026-12-07." }
E{ id = "ui.gradient", en = "Gradient", uk = "Градієнт", note = "A colour that blends into another. EllesmereUI, 2026-12-07." }
E{ id = "ui.pinned_items", en = "Pinned Items", uk = "Закріплені предмети", note = "Items kept at the top of the bag (ui.pin_item = Закріпити). EllesmereUI, 2026-12-07." }
E{ id = "ui.recent_items", en = "Recent Items", uk = "Нещодавні предмети", note = "Items you got lately. EllesmereUI, 2026-12-07." }
E{ id = "ui.redo", en = "Redo", uk = "Повторити", note = "Do an undone change again (ui.undo = Скасувати). EllesmereUI, 2026-12-07." }
E{ id = "ui.alt_list", en = "Alt List", uk = "Список альтів", note = "Your other characters (game.alt = Альт). EllesmereUI, 2026-12-07." }
E{ id = "ui.match_mode", en = "Match Mode", uk = "Режим збігу", note = "Whether all or any condition must match. EllesmereUI, 2026-12-07." }
E{ id = "ui.quick_actions", en = "Quick Actions", uk = "Швидкі дії", note = "A menu of one-click actions. EllesmereUI, 2026-12-07." }
E{ id = "ui.extra_buttons", en = "Extra Buttons", uk = "Додаткові кнопки", note = "Extra action buttons (zone abilities, quest items). EllesmereUI, 2026-12-07." }
E{ id = "ui.experimental", en = "Experimental", uk = "Експериментальна", note = "A feature that may break (Experimental Feature = Експериментальна функція). EllesmereUI, 2026-12-07." }
E{ id = "ui.grow", en = "Grow", uk = "Ріст", note = "Direction a list grows (Grow Down = ріст вниз; Menu Grow Direction stays Напрямок розгортання меню). EllesmereUI, 2026-12-07." }
E{ id = "ui.applicant", en = "Applicant", uk = "Заявник", note = "A player who applied to your group. EllesmereUI, 2026-12-07." }
E{ id = "ui.application", en = "Application", uk = "Заявка", note = "A request to join a group. EllesmereUI, 2026-12-07." }
E{ id = "ui.delisted", en = "Delisted", uk = "Знято з публікації", note = "A group listing that was removed. EllesmereUI, 2026-12-07." }
E{ id = "ui.group_finder", en = "Group Finder", uk = "Пошук групи", note = "Blizzard's LFG tool (Dungeon Finder = Пошук підземелля). EllesmereUI, 2026-12-07." }
E{ id = "ui.premade_groups", en = "Premade Groups", uk = "Готові групи", note = "Player-made group listings. EllesmereUI, 2026-12-07." }
E{ id = "ui.playstyle", en = "Playstyle", uk = "Стиль гри", note = "How a group wants to play. EllesmereUI, 2026-12-07." }
E{ id = "ui.rating", en = "Rating", uk = "Рейтинг", note = "A score (Raider.IO, PvP). EllesmereUI, 2026-12-07." }
E{ id = "ui.indicator", en = "Indicator", uk = "Індикатор", note = "A small icon that shows a state (Rested Indicator). EllesmereUI, 2026-12-07." }
E{ id = "game.vehicle", en = "Vehicle", uk = "Транспорт", note = "A game vehicle you ride (a state). EllesmereUI, 2026-12-07." }
E{ id = "game.vigor", en = "Vigor", uk = "Бадьорість", note = "The skyriding resource of charges. EllesmereUI, 2026-12-07." }
E{ id = "game.skyriding", en = "Skyriding", uk = "Небесна їзда", note = "Dragon flight mode; same word as Dragonriding. EllesmereUI, 2026-12-07." }
E{ id = "combat.crit", en = { "crit", "crits" }, uk = "крит", note = "A critical hit, the event; the stat stays stat.crit. Forever UwU, 2026-12-12." }
E{ id = "ui.clip", en = { "clip", "clips" }, uk = "кліп", note = "A sound clip. Forever UwU, 2026-12-12." }
E{ id = "game.emote", en = { "Emote", "Emotes" }, uk = "Емоція", note = "A chat emote (/roar). Forever UwU, 2026-12-12." }
E{ id = "ui.volume", en = "Volume", uk = "Гучність", note = "Sound volume. Forever UwU, 2026-12-12." }
E{ id = "ui.floating_text", en = "Floating text", uk = "Спливний текст", note = "Pops up and fades; not «спливаючий». Forever UwU, 2026-12-12." }
