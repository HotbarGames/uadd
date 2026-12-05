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
