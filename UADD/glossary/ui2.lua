-- UADD glossary, more UI words (ui.lua is at its size budget): bar, cast, cursor, combat-text and consumable terms. Shared by every module.
-- Split out of ui.lua on 2026-12-05 (size budget). One line per meaning. Rules: docs/GLOSSARY.md; rows: docs/GLOSSARY-UI2.md.
local E = UADD.Glossary.Add

E{ id = "ui.spark", en = "Spark", uk = "Іскра", note = "The moving dot on a cast or swing bar. EllesmereUI term picker, 2026-12-05." }
E{ id = "ui.tick", en = "Tick", uk = "Тік", note = "One pulse of a channelled spell (plural: тіки). EllesmereUI term picker, 2026-12-05." }
E{ id = "ui.tick_markers", en = "Tick Markers", uk = "Мітки тіків", note = "Marks on a bar at each tick. EllesmereUI term picker, 2026-12-05." }
E{ id = "ui.empowered_stage", en = "Empowered Stage", uk = "Етап посилення", note = "A charge level of an empowered spell (plural: етапи посилення). EllesmereUI term picker, 2026-12-05." }
E{ id = "ui.latency", en = "Latency", uk = "Затримка", note = "Network delay. EllesmereUI term picker, 2026-12-05." }
E{ id = "ui.flyout", en = "Flyout", uk = "Випадне меню", note = "A menu that pops out of a button. EllesmereUI term picker, 2026-12-05." }
E{ id = "ui.embed", en = "Embed", uk = "Вбудувати", note = "Put one element inside another. EllesmereUI term picker, 2026-12-05." }
E{ id = "ui.portrait", en = "Portrait", uk = "Портрет", note = "The head picture of a unit frame. EllesmereUI term picker, 2026-12-05." }
E{ id = "ui.overhang", en = "Overhang", uk = "Виступ", note = "How far an element sticks past its edge. EllesmereUI term picker, 2026-12-05." }
E{ id = "ui.wind_up", en = "Wind-Up", uk = "Підготовка", note = "Last stretch before a swing or shot. EllesmereUI term picker, 2026-12-05." }
E{ id = "ui.swing", en = "Swing", uk = "Замах", note = "A melee or ranged auto attack swing (Swing Timer = Таймер замаху). EllesmereUI term picker, 2026-12-05." }
E{ id = "ui.queued", en = "Queued", uk = "У черзі", note = "An attack waiting for the next swing. EllesmereUI term picker, 2026-12-05." }
E{ id = "ui.band", en = "Band", uk = "Діапазон", note = "A value range with its own colour (plural: діапазони). EllesmereUI term picker, 2026-12-05." }
E{ id = "ui.spender", en = "Spender", uk = "Витрата", note = "A spell that spends a resource (Spender Colors = Кольори витрат; plural: витрати). EllesmereUI term picker, 2026-12-05." }
E{ id = "ui.variant", en = "Variant", uk = "Варіант", note = "Another version of an entry. EllesmereUI term picker, 2026-12-05." }
E{ id = "ui.gap", en = "Gap", uk = "Проміжок", note = "Empty space between two elements; not Spacing (ui.spacing = Інтервал). EllesmereUI term picker, 2026-12-05." }
E{ id = "ui.padding", en = "Padding", uk = "Відступ", note = "Inner space around text in a frame. EllesmereUI term picker, 2026-12-05." }
E{ id = "ui.caster_form", en = "Caster", uk = "Заклинач", note = "A druid form: the plain, no-shapeshift form (label only). EllesmereUI term picker, 2026-12-05." }
E{ id = "ui.druid_form", en = "Form", uk = "Подоба", note = "A druid shapeshift form (plural: подоби). EllesmereUI term picker, 2026-12-05." }
E{ id = "ui.reactive", en = "Reactive", uk = "Реактивний", note = "A colour or effect that reacts to a state. EllesmereUI term picker, 2026-12-05." }
E{ id = "ui.grid_mode", en = "Grid Mode", uk = "Режим сітки", note = "Frames joined into one grid. EllesmereUI term picker, 2026-12-05." }
E{ id = "ui.cog", en = "Cog", uk = "Шестерня", note = "The small gear button that opens options. EllesmereUI term picker, 2026-12-05." }
E{ id = "ui.rez", en = "Rez", uk = "Воскресіння", note = "Resurrection. EllesmereUI term picker, 2026-12-05." }
E{ id = "ui.ping", en = "Ping", uk = "Пінг", note = "The player's map ping. EllesmereUI term picker, 2026-12-05." }
E{ id = "ui.overshield", en = "Overshield", uk = "Надлишковий щит", note = "Absorb beyond missing health. EllesmereUI term picker, 2026-12-05." }
E{ id = "ui.rendering", en = "Rendering", uk = "Відображення", note = "How a bar is drawn. EllesmereUI term picker, 2026-12-05." }
E{ id = "ui.free_move", en = "Free Move", uk = "Вільне переміщення", note = "Place a frame anywhere. EllesmereUI term picker, 2026-12-05." }
E{ id = "ui.hotkey", en = "Hotkey", uk = "Гаряча клавіша", note = "A key set for an action. EllesmereUI term picker, 2026-12-05." }
E{ id = "ui.stripe", en = "Stripe", uk = "Смужка", note = "A thin coloured line on a bar. EllesmereUI term picker, 2026-12-05." }
E{ id = "ui.desaturate", en = "Desaturate", uk = "Знебарвити", note = "Drain the colour from an icon. EllesmereUI term picker, 2026-12-05." }
E{ id = "ui.header", en = "Header", uk = "Заголовок", note = "The top strip of a window. EllesmereUI term picker, 2026-12-05." }
E{ id = "ui.slide_in", en = "Slide In", uk = "Виїзд", note = "Icons enter by sliding. EllesmereUI term picker, 2026-12-05." }
E{ id = "ui.fly_in", en = "Fly In", uk = "Влітання", note = "Icons enter by flying. EllesmereUI term picker, 2026-12-05." }
E{ id = "ui.refresh_rate", en = "Refresh Rate", uk = "Частота оновлення", note = "How often a display updates. EllesmereUI term picker, 2026-12-05." }
E{ id = "ui.idle", en = "Idle", uk = "Бездіяльність", note = "Nothing happening (Idle Behavior = Поведінка в бездіяльності). EllesmereUI term picker, 2026-12-05." }
E{ id = "ui.cue", en = "Cue", uk = "Сигнал", note = "A hint shown at a moment (Text Cue = Текстовий сигнал). EllesmereUI term picker, 2026-12-05." }
E{ id = "ui.batch", en = "Batch", uk = "Партія", note = "One craft run of many items. EllesmereUI term picker, 2026-12-05." }
E{ id = "ui.segments", en = "Segments", uk = "Сегменти", note = "Parts of a bar. EllesmereUI term picker, 2026-12-05." }
E{ id = "ui.wrap", en = "Wrap", uk = "Перенесення", note = "Continue icons on a new row (Wrap After = Переносити після). EllesmereUI term picker, 2026-12-05." }
E{ id = "ui.sorting", en = "Sorting", uk = "Сортування", note = "Ordering of frames. EllesmereUI term picker, 2026-12-05." }
E{ id = "ui.reskin", en = "Reskin", uk = "Змінити вигляд", note = "Re-style a Blizzard frame. EllesmereUI term picker, 2026-12-05." }
E{ id = "ui.reminder", en = "Reminder", uk = "Нагадування", note = "A prompt that tells you to do something (plural: нагадувань). EllesmereUI term picker, 2026-12-05." }
E{ id = "ui.transform", en = "Transform", uk = "Перетворення", note = "An item that changes your look (Item Transforms). EllesmereUI term picker, 2026-12-05." }
E{ id = "ui.crosshair", en = "Crosshair", uk = "Перехрестя", note = "Lines drawn at the screen centre. EllesmereUI term picker, 2026-12-05." }
E{ id = "ui.reticle", en = "Reticle", uk = "Приціл", note = "Small centre mark. EllesmereUI term picker, 2026-12-05." }
E{ id = "ui.cursor_circle", en = "Cursor Circle", uk = "Коло навколо курсора", note = "A ring drawn round the mouse cursor. EllesmereUI term picker, 2026-12-05." }
E{ id = "ui.trail", en = "Trail", uk = "Слід", note = "A fading line behind the cursor. EllesmereUI term picker, 2026-12-05." }
E{ id = "ui.ring_shape", en = "Ring", uk = "Кільце", note = "A round shape drawn round something; not gear.ring (the finger ring, Каблучка). EllesmereUI term picker, 2026-12-05." }
E{ id = "ui.fountain", en = "Fountain", uk = "Фонтан", note = "Combat text scroll style (Straight = Пряма, Static = Нерухома). EllesmereUI term picker, 2026-12-05." }
E{ id = "ui.abbreviate", en = "Abbreviate", uk = "Скорочувати", note = "Shorten numbers (1.2K). EllesmereUI term picker, 2026-12-05." }
E{ id = "ui.banner", en = "Banner", uk = "Банер", note = "A big text strip at the screen top. EllesmereUI term picker, 2026-12-05." }
E{ id = "ui.talking_head", en = "Talking Head", uk = "Говорюча голова", note = "Blizzard's NPC speech frame. Lead, 2026-12-05. EllesmereUI term picker." }
E{ id = "ui.sign_up", en = "Sign Up", uk = "Записатися", note = "Apply to a Group Finder listing (Signup = Запис). EllesmereUI term picker, 2026-12-05." }
E{ id = "game.keystone", en = "Keystone", uk = "Ключ", note = "The Mythic+ key item. EllesmereUI term picker, 2026-12-05." }
E{ id = "game.bonus_roll", en = "Bonus Roll", uk = "Додатковий кидок", note = "An extra loot roll. EllesmereUI term picker, 2026-12-05." }
E{ id = "game.brez", en = "Brez", uk = "БВ", note = "Combat resurrection, the short label (full form for longer labels: Бойове воскресіння; BattleRes Icon = Значок бойового воскресіння). EllesmereUI term picker, 2026-12-05." }
E{ id = "ui.lockout", en = "Lockout", uk = "Блокування", note = "A period when an effect cannot be used again. EllesmereUI term picker, 2026-12-05." }
E{ id = "ui.charges", en = "Charges", uk = "Заряди", note = "Uses stored on an ability; not game.stacks (Стаки). EllesmereUI term picker, 2026-12-05." }
E{ id = "ui.pass_roll", en = "Pass", uk = "Пропустити", note = "Give up a loot roll. EllesmereUI term picker, 2026-12-05." }
E{ id = "ui.swap", en = "Swap", uk = "Заміна", note = "Changing gear or talents (Auto-Swap = Автозаміна). EllesmereUI term picker, 2026-12-05." }
E{ id = "ui.rested_area", en = "Rested Area", uk = "Зона відпочинку", note = "A place where you rest (label only). EllesmereUI term picker, 2026-12-05." }
E{ id = "ui.action_picker", en = "Action Picker", uk = "Вибір дії", note = "The picker of the action for a slot. EllesmereUI term picker, 2026-12-05." }
E{ id = "ui.hide_completely", en = "Hide Completely", uk = "Сховати повністю", note = "A mode name. EllesmereUI term picker, 2026-12-05." }
E{ id = "ui.loadout", en = "Loadout", uk = "Набір", note = "A saved talent or gear set (Add Loadout = Додати набір). EllesmereUI term picker, 2026-12-05." }
E{ id = "ui.elixir", en = "Elixir", uk = "Еліксир", note = "A consumable potion-like buff item. EllesmereUI term picker, 2026-12-05." }
E{ id = "ui.poison", en = "Poison", uk = "Отрута", note = "A rogue weapon poison. EllesmereUI term picker, 2026-12-05." }
E{ id = "ui.imbue", en = "Imbue", uk = "Просочення", note = "A weapon enhancement (Weapon Imbues = Просочення зброї). EllesmereUI term picker, 2026-12-05." }
E{ id = "ui.preview", en = "Preview", uk = "Попередній перегляд", note = "Show how a setting looks before use. EllesmereUI term picker, 2026-12-05." }
