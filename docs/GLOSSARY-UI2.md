# Glossary rows: more UI terms

Split out of GLOSSARY.md on 2026-12-05 (size budget). Same form: `| English | meaning ("Українське") | entry |`. Entries: `UADD/glossary/ui2.lua`.

| English | Meaning | Entry |
| --- | --- | --- |
| Spark, Tick, Tick Markers | cast bar dot, a channel pulse, marks per pulse ("Іскра", "Тік", "Мітки тіків") | `ui.spark`, `ui.tick`, `ui.tick_markers` |
| Empowered Stage | a charge level of an empowered spell ("Етап посилення") | `ui.empowered_stage` |
| Latency, Ping | network delay ("Затримка"); the map ping ("Пінг") | `ui.latency`, `ui.ping` |
| Flyout, Cog, Header | "Випадне меню", the small gear button ("Шестерня"), top strip of a window ("Заголовок") | `ui.flyout`, `ui.cog`, `ui.header` |
| Embed, Reskin | put inside ("Вбудувати"); re-style a Blizzard frame ("Змінити вигляд") | `ui.embed`, `ui.reskin` |
| Portrait, Overhang | unit frame head picture ("Портрет"); how far it sticks past the edge ("Виступ") | `ui.portrait`, `ui.overhang` |
| Wind-Up, Swing, Queued | "Підготовка", "Замах", "У черзі" | `ui.wind_up`, `ui.swing`, `ui.queued` |
| Band, Spender, Variant | value range ("Діапазон"), resource spender ("Витрата"), "Варіант" | `ui.band`, `ui.spender`, `ui.variant` |
| Gap | empty space between two elements ("Проміжок"; Spacing stays «Інтервал») | `ui.gap`, not `ui.spacing` |
| Padding | inner space around text ("Відступ") | `ui.padding` |
| Caster, Form | druid plain form ("Заклинач", label only); a shapeshift form ("Подоба") | `ui.caster_form`, `ui.druid_form` |
| Reactive, Grid Mode | "Реактивний", "Режим сітки" | `ui.reactive`, `ui.grid_mode` |
| Rez, Brez | resurrection ("Воскресіння"); combat resurrection, short label ("БВ"; long form "Бойове воскресіння") | `ui.rez`, `game.brez` |
| Overshield, Rendering, Free Move | "Надлишковий щит", "Відображення", "Вільне переміщення" | `ui.overshield`, `ui.rendering`, `ui.free_move` |
| Hotkey, Stripe, Desaturate | "Гаряча клавіша", "Смужка", "Знебарвити" | `ui.hotkey`, `ui.stripe`, `ui.desaturate` |
| Slide In, Fly In | icons enter ("Виїзд", "Влітання") | `ui.slide_in`, `ui.fly_in` |
| Refresh Rate, Idle, Cue | "Частота оновлення", "Бездіяльність", "Сигнал" | `ui.refresh_rate`, `ui.idle`, `ui.cue` |
| Batch, Segments, Wrap, Sorting | "Партія", "Сегменти", "Перенесення", "Сортування" (Expand stays with the modules: «Розгорнути») | `ui.batch`, `ui.segments`, `ui.wrap`, `ui.sorting` |
| Reminder, Transform | "Нагадування", "Перетворення" (an item that changes your look) | `ui.reminder`, `ui.transform` |
| Crosshair, Reticle, Cursor Circle, Trail | "Перехрестя", "Приціл", "Коло навколо курсора", "Слід" | `ui.crosshair`, `ui.reticle`, `ui.cursor_circle`, `ui.trail` |
| Ring | a drawn circle shape ("Кільце"); the finger ring of gear stays «Каблучка» | `ui.ring_shape`, `gear.ring` |
| Fountain, Abbreviate, Banner | "Фонтан", "Скорочувати", "Банер" | `ui.fountain`, `ui.abbreviate`, `ui.banner` |
| Talking Head | Blizzard's NPC speech frame ("Говорюча голова"; lead 2026-12-05) | `ui.talking_head` |
| Sign Up | apply to a Group Finder listing ("Записатися") | `ui.sign_up` |
| Keystone, Bonus Roll | "Ключ", "Додатковий кидок" | `game.keystone`, `game.bonus_roll` |
| Lockout, Charges | "Блокування"; uses stored on an ability ("Заряди", not «Стаки») | `ui.lockout`, `ui.charges` |
| Pass | give up a loot roll ("Пропустити") | `ui.pass_roll` |
| Swap | changing gear or talents ("Заміна") | `ui.swap` |
| Rested Area, Action Picker, Hide Completely | "Зона відпочинку", "Вибір дії", "Сховати повністю" | `ui.rested_area`, `ui.action_picker`, `ui.hide_completely` |
| Loadout, Preview | a saved talent or gear set ("Набір"); "Попередній перегляд" | `ui.loadout`, `ui.preview` |
| Elixir, Poison, Imbue | consumables: "Еліксир", "Отрута", "Просочення" | `ui.elixir`, `ui.poison`, `ui.imbue` |
| Shifter, Waypoint Arrow, Hand-Placed Pin, On Course | "Шифтер", "Стрілка маршруту", "Власна позначка", "На курсі" | `ui.shifter`, `ui.waypoint_arrow`, `ui.hand_placed_pin`, `ui.on_course` |
| Auto Logging, Recorder | "Автозапис", "Записувач" | `ui.auto_logging`, `ui.recorder` |
| Raid Tools, Quick Fire, Role Check, Convert to Raid, Disband, Buff Check | "Рейдові інструменти", "Швидкі дії", "Перевірка ролей", "Перетворити на рейд", "Розпустити", "Перевірка бафів" | `ui.raid_tools`, `ui.quick_fire`, `ui.role_check`, `ui.convert_to_raid`, `ui.disband`, `ui.buff_check` |
| Pull, Pull Timer, Pull Aggro Bar, Threat Meter | "Пул", "Таймер пулу", "Смуга перехоплення агро", "Вимірювач загрози" | `game.pull`, `game.pull_timer`, `ui.pull_aggro_bar`, `game.threat_meter` |
| World Marker | flare on the ground ("Мітка на землі"; on units Raid Marker stays "Маркер цілі") | `ui.world_marker` |
| Focus Tracking, Display Mode, Movement Cooldown, Tracked Spells | "Стеження за фокусом", "Режим відображення", "Перезарядка пересування", "Відстежувані закляття" | `ui.focus_tracking`, `ui.display_mode`, `ui.movement_cooldown`, `ui.tracked_spells` |
| Text-to-Speech, Voice | "Озвучування тексту", "Голос" (TTS: DialogueUI's «Озвучення тексту» stands, no entry) | `ui.text_to_speech`, `ui.voice` |
| Menu Grow Direction, Compact Band | "Напрямок розгортання меню", "Компактна смуга" (a layout row, not `ui.band`) | `ui.menu_grow_direction`, `ui.compact_band` |
| Loot Feed, Loot Toast, Icon Tray, Quality Borders, Samples | "Стрічка здобичі", "Сповіщення про здобич", "Лоток значків", "Рамки якості", "Приклади" | `ui.loot_feed`, `ui.loot_toast`, `ui.icon_tray`, `ui.quality_borders`, `ui.samples` |
| Accent, Accent Bar | "Акцент", "Акцентна смуга" | `ui.accent`, `ui.accent_bar` |
| Skill Ups, Gold per Hour, Excluded Items, Sell Value | "Підвищення навичок", "Золото за годину", "Виключені предмети", "Ціна продажу" | `ui.skill_ups`, `ui.gold_per_hour`, `ui.excluded_items`, `ui.sell_value` |
| Uprank, Spell Rank | "Підвищення рангу", "Ранг закляття" (`game.spell_rank` = "Ранг") | `game.uprank`, `game.spell_rank_label` |
| Reel In, Cast (fishing) | "Підсікання"; "Закинути" (not `game.cast`) | `prof.fishing_reel_in`, `prof.fishing_cast` |
| Unexplored, Reveal, Map Marker | "Недосліджені" (`map.unexplored` = "Недосліджені місця"), "Відкрити", "Мітка на карті" | `map.unexplored_short`, `map.reveal`, `map.map_marker` |
| End Caps, Track, Separator, Early Exit | flight timer parts: "Кінцеві точки", "Доріжка" (not `quest.track`), "Роздільник"; "Дострокова зупинка" | `ui.end_caps`, `ui.flight_track`, `ui.separator`, `map.early_exit` |
| Stance, Aspect, Aura | "Стійка", "Аспект" (ClassicUA: Аспект яструба), "Аура" | `game.stance`, `game.aspect`, `game.aura` (in addons.lua) |
| Simplified Stats, Equip Lines | "Спрощені характеристики", "Рядки екіпірування" | `ui.simplified_stats`, `ui.equip_lines` |
| Macro Manager, Else Variant, Modifier | "Керування макросами", "Інший варіант", "Модифікатор" | `ui.macro_manager`, `ui.else_variant`, `ui.modifier` |
| Paging, Action Bar Page, Bonus Bar | "Сторінки", "Сторінка панелі дій", "Бонусна панель" | `ui.paging`, `ui.action_bar_page`, `ui.bonus_bar` |
| Autocast, Passive, Defensive, Aggressive | pet: "Автовикористання", "Пасивний", "Захисний", "Агресивний" | `game.autocast`, `game.pet_passive`, `game.pet_defensive`, `game.pet_aggressive` |
| Stealthed, Dismount, Assist | "У непомітності" (ClassicUA: Stealth = Непомітність), "Спішитися", "Допомога" | `game.stealthed`, `game.dismount`, `game.assist` |
| Say, Yell, Raid Warning | chat channels: "Сказати", "Крикнути", "Попередження рейду" | `chat.say`, `chat.yell`, `chat.raid_warning` |
| DataBar, Block | "Панель даних"; one piece of it "Блок" (not `chat.block`) | `ui.databar`, `ui.databar_block` |
| Backdrop, Dim, Hover Highlight | "Підкладка", "Затемнення", "Підсвітка при наведенні" | `ui.backdrop`, `ui.dim`, `ui.hover_highlight` |
| Force Centered, Content Scale, Coin Colored | "Завжди по центру", "Масштаб вмісту", "Кольорові монети" | `ui.force_centered`, `ui.content_scale`, `ui.coin_colored` |
| Crest | upgrade currency label ("Герб") | `game.crest` |
| Mail Alert, Local Time, Resting Icon, Zone and Subzone, Tooltip Data | "Сповіщення про пошту", "Місцевий час", "Значок відпочинку", "Зона і підзона", "Дані підказки" | `ui.mail_alert`, `ui.local_time`, `ui.resting_icon`, `ui.zone_and_subzone`, `ui.tooltip_data` |
| Plugin, Prefix, Strip Colors, Free-Slot Threshold | "Плагін", "Префікс", "Прибрати кольори", "Поріг вільних комірок" | `ui.plugin`, `ui.prefix`, `ui.strip_colors`, `ui.free_slot_threshold` |
| Rebind, Keybind | "Перепризначити", "Призначення клавіші" | `ui.rebind`, `ui.keybind` |
| Action Menu, Nest, Arc, Fan, Grid, Lane | "Меню дій", "Вкладене меню", "Дуга", "Віяло", "Сітка", "Смуга" | `ui.action_menu`, `ui.nest`, `ui.arc`, `ui.fan`, `ui.grid`, `ui.lane` |
| Contained, Overflowing | "Всередині", "За межами" | `ui.contained`, `ui.overflowing` |
| Quickdraw, Pips | "Швидкий виклик", "Поділки" | `ui.quickdraw`, `ui.pips` |
| Outfits, Equipment Sets, Interface Panels | "Образи", "Набори екіпірування", "Панелі інтерфейсу" | `ui.outfits`, `gear.equipment_sets`, `ui.interface_panels` |
| Peek Modifier, Health Strip, Away Tag | "Клавіша перегляду", "Смужка здоров'я", "Позначка відсутності" | `ui.peek_modifier`, `ui.health_strip`, `ui.away_tag` |
| Widget Bar, Queue Popup, Popups, Native Colors, Power Bars | "Панель віджетів", "Вікно черги", "Спливні вікна", "Стандартні кольори", "Смуги ресурсів" | `ui.widget_bar`, `ui.queue_popup`, `ui.popups`, `ui.native_colors`, `ui.power_bars` |
| Party Mode, Celebration, Corner Hit, Odds, Spin, Bouncing, Brightness | "Режим вечірки", "Святкування", "Влучання в кут", "Шанс", "Обертання", "Відскок", "Яскравість" | `ui.party_mode`, `ui.celebration`, `ui.corner_hit`, `ui.odds`, `ui.spin`, `ui.bouncing`, `ui.brightness` |
| Sun Sign, Rising Sign | "Знак зодіаку", "Висхідний знак" | `ui.sun_sign`, `ui.rising_sign` |
| Wipe, Frontal, Enrage Timer, Bench | "Вайп" (not `ui.wipe`), "Фронтальна атака", "Таймер шаленства", "Лава запасних" | `game.group_wipe`, `game.frontal`, `game.enrage_timer`, `game.bench` |
| Transmog, Flask, Roster, Guild Notes | "Трансмог", "Флакон", "Склад", "Нотатки гільдії" | `game.transmog`, `game.flask`, `game.roster`, `ui.guild_notes` |
| Order, Look | list order ("Порядок"), a craft order ("Замовлення"); how it looks ("Вигляд"), the ping ("Погляньте") | `ui.sort_order`, `ui.craft_order`, `ui.look_style`, `ui.ping_look` |
| Spec Override, Stranded Override, Conditional Override, Promote | a setting for one spec ("Перевизначення для спеціалізації"), one whose spec is gone ("Осиротіле перевизначення"), "Умовне перевизначення", "Підвищити" | `ui.spec_override`, `ui.stranded_override`, `ui.conditional_override`, `ui.promote` |
| Buff Manager, Debuff Manager, Blacklist | "Менеджер бафів", "Менеджер дебафів", "Чорний список" | `ui.buff_manager`, `ui.debuff_manager`, `ui.blacklist` |
| Sidebar, Tab, Tile | "Бічна панель", "Вкладка", "Плитка" | `ui.sidebar`, `ui.tab`, `ui.tile` |
| Chat Bubbles, Timestamps, Setup Wizard | "Бульбашки чату", "Мітки часу", "Майстер налаштування" | `ui.chat_bubbles`, `ui.timestamps`, `ui.setup_wizard` |
| Fade, Gradient | "Згасання", "Градієнт" | `ui.fade`, `ui.gradient` |
| Pinned Items, Recent Items, Redo, Alt List | "Закріплені предмети", "Нещодавні предмети", "Повторити", "Список альтів" | `ui.pinned_items`, `ui.recent_items`, `ui.redo`, `ui.alt_list` |
| Match Mode, Quick Actions, Extra Buttons, Experimental, Grow | "Режим збігу", "Швидкі дії", "Додаткові кнопки", "Експериментальна", "Ріст" | `ui.match_mode`, `ui.quick_actions`, `ui.extra_buttons`, `ui.experimental`, `ui.grow` |
| Applicant, Application, Delisted | "Заявник", "Заявка", "Знято з публікації" | `ui.applicant`, `ui.application`, `ui.delisted` |
| Group Finder, Premade Groups, Playstyle, Rating | "Пошук групи", "Готові групи", "Стиль гри", "Рейтинг" | `ui.group_finder`, `ui.premade_groups`, `ui.playstyle`, `ui.rating` |
| Indicator, Vehicle, Vigor, Skyriding | "Індикатор", "Транспорт", "Бадьорість", "Небесна їзда" (same word as Dragonriding) | `ui.indicator`, `game.vehicle`, `game.vigor`, `game.skyriding` |
| Mythic+, Affix, Delve, Instance Lockouts, Diminishing Returns | "М+", "Афікс", "Вилазка", "Збереження підземель", "Спадна ефективність" | `game.mythic_plus`, `game.affix`, `game.delve`, `game.instance_lockouts`, `game.diminishing_returns` |
| Combat Text, Edit Box, Speaker, Kick Tracker, Detached | "Текст бою", "Поле введення", "Мовець", "Трекер переривань", "Відкріплено" | `ui.combat_text`, `ui.edit_box`, `ui.speaker`, `ui.kick_tracker`, `ui.detached` |
