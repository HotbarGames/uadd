-- UADD glossary, raid and boss-fight words: Deadly Boss Mods (DBM). Shared by every module.
-- One line per meaning. Rules: docs/GLOSSARY.md. Words DBM shares with other addons stay in their own files.
local E = UADD.Glossary.Add

E{ id = "raid.special_warning", en = { "Special Warning", "Special Announce", "Special Announces" }, uk = "Особливе попередження", note = "A big on-screen alert for a key mechanic (many: особливі попередження; short SA = ОП). Plain Warning stays ui.warning. DBM, lead's choice 2026-12-10." }
E{ id = "raid.announce", en = { "Announce", "Announces" }, uk = "Оголошення", note = "A text alert for the raid, a noun (the verb is meter.announce «Оголошувати»). Kinds: Загальні, Цільові, Особисті, Рольові оголошення. DBM, 2026-12-10." }
E{ id = "raid.add", en = { "Add", "Adds" }, uk = "Адд", note = "An extra enemy that joins a boss fight (many: адди, аддів, на аддах); raid slang like Пул, Вайп, Баф. DBM, lead's choice 2026-12-10." }
E{ id = "raid.intermission", en = "Intermission", uk = "Перехідна фаза", note = "A short phase between two phases of a fight (meter.phase «Фаза»; Stage is the same «Фаза»). DBM, 2026-12-10." }
E{ id = "raid.roleplay_scene", en = { "Roleplay", "RP" }, uk = "Сценка", note = "A scripted talking scene in a fight (timer). Not ui.roleplay (a realm kind). DBM, 2026-12-10." }
E{ id = "raid.engage", en = { "Combat start", "Engage" }, uk = "Початок бою", note = "The moment a boss is engaged; the verb is «вступити в бій». DBM, 2026-12-10." }
E{ id = "raid.victory", en = { "Victory", "Victories" }, uk = "Перемога", note = "A boss kill (many: перемоги). DBM, 2026-12-10." }
E{ id = "raid.best_clear", en = "Best Clear", uk = "Найкраще проходження", note = "The fastest run of a zone. DBM, 2026-12-10." }
E{ id = "raid.soak", en = "Soak", uk = "Поглинути", note = "Stand in a mechanic to take its damage (поглинання; plain word, no slang). DBM, lead's choice 2026-12-10." }
E{ id = "raid.dodge", en = "Dodge", uk = "Ухилитися", note = "Alert verb: step out of an attack (ухиляйтеся). The item stat stays stat.dodge. DBM, 2026-12-10." }
E{ id = "raid.spread", en = "Spread", uk = "Розійтися", note = "Alert verb: move away from other players; «відійти» is move away. DBM, 2026-12-10." }
E{ id = "raid.stack_gather", en = "Stack", uk = "Зібратися", note = "Alert verb: gather together. Not game.stacks (aura charges) nor auction.stack. DBM, 2026-12-10." }
E{ id = "raid.stacked_layout", en = "Stacked", uk = "Складені", note = "Small icons placed over each other, a layout; not a mechanic. DBM, 2026-12-10." }
E{ id = "raid.run_away", en = "Run away", uk = "Тікайте", note = "Alert verb for a deadly mechanic (infinitive: тікати). DBM, 2026-12-10." }
E{ id = "raid.keep_moving", en = "Keep moving", uk = "Не стійте", note = "Alert verb. DBM, 2026-12-10." }
E{ id = "raid.stop_moving", en = "Stop moving", uk = "Зупиніться", note = "Alert verb. DBM, 2026-12-10." }
E{ id = "raid.look_away", en = "Look away", uk = "Відвернутися", note = "Alert verb. DBM, 2026-12-10." }
E{ id = "raid.jump", en = "Jump", uk = "Стрибнути", note = "Alert verb. DBM, 2026-12-10." }
E{ id = "raid.switch_targets", en = { "Switch targets", "Target Change" }, uk = "Змініть ціль", note = "Alert; the noun «Target Change» is «Зміна цілі». DBM, 2026-12-10." }
E{ id = "raid.taunt", en = "Taunt", uk = "Таунт", note = "The tank action (таунтити; raider slang like Пул). The creature voice line stays sound.role_taunt «Насмішка». DBM, lead's choice 2026-12-10." }
E{ id = "raid.tank_swap", en = "Tank swap", uk = "Заміна танка", note = "Tanks change places (ui.swap «Заміна»). DBM, 2026-12-10." }
E{ id = "raid.tank_buster", en = "Tank Buster", uk = "Танкобій", note = "A hit that nearly kills a tank. DBM, 2026-12-10." }
E{ id = "raid.defensive_ability", en = "Defensive", uk = "Захисна здібність", note = "Alert: use a defensive ability. Not game.pet_defensive (a pet mode). DBM, 2026-12-10." }
E{ id = "raid.bait", en = "Bait", uk = "Байт", note = "Lure a mechanic onto a chosen spot or target (байтити); raid slang. DBM, 2026-12-10." }
E{ id = "raid.linked_with", en = "Linked with", uk = "Пов'язаний з", note = "Two players tied by a mechanic. DBM, 2026-12-10." }
E{ id = "raid.pre_warning", en = "Pre-warning", uk = "Попереднє попередження", note = "An early alert before a cast. DBM, 2026-12-10." }
E{ id = "raid.countdown", en = "Countdown", uk = "Відлік", note = "A spoken or shown count before an event (Countdown Voice = Голос відліку; Count pack = Пакет відліку). DBM, 2026-12-10." }
E{ id = "raid.voice_pack", en = "Voice Pack", uk = "Голосовий пакет", note = "A set of spoken alert sounds (Music pack = Музичний пакет). DBM, 2026-12-10." }
E{ id = "raid.break_timer", en = "Break Timer", uk = "Таймер перерви", note = "Timer of a raid break (the break itself: raid.break). Pull Timer is game.pull_timer. DBM, 2026-12-10." }
E{ id = "raid.custom_timer", en = { "Custom Timer", "User Timer" }, uk = "Власний таймер", note = "A timer the player adds. DBM, 2026-12-10." }
E{ id = "raid.generic_timer", en = "Generic Timer", uk = "Звичайний таймер", note = "A timer that every fight has. DBM, 2026-12-10." }
E{ id = "raid.break", en = "Break", uk = "Перерва", note = "A raid break, a time. DBM, 2026-12-10." }
E{ id = "raid.range_check", en = { "Range Check", "Range frame" }, uk = "Перевірка дистанції", note = "A window of players within range (R-Range Check = Зворотна перевірка дистанції). DBM, 2026-12-10." }
E{ id = "raid.radar", en = "Radar", uk = "Радар", note = "A small map of players around you. DBM, 2026-12-10." }
E{ id = "raid.info_frame", en = { "Info Frame", "Infoframe" }, uk = "Інфовікно", note = "A window with extra fight data («Інформаційне вікно» in long text). DBM, 2026-12-10." }
E{ id = "raid.submodule", en = "sub-mod", uk = "підмодуль", note = "A part of a boss module (ui.addon_module «Модуль»; the package for a zone is «Пакет»). DBM, 2026-12-10." }
E{ id = "raid.target_icon", en = { "Raid icon", "Set icons" }, uk = "Позначка", note = "A raid target mark (skull, star): «Ставити позначки»; the picture in an interface stays ui.icons «Значки». Same word as map.pin. DBM, lead's choice 2026-12-10." }
E{ id = "raid.alert_note", en = "Alert note", uk = "Нотатка до сповіщення", note = "Text the player adds to an alert («Нотатка»). DBM, 2026-12-10." }
E{ id = "raid.note_sync", en = "Note sync", uk = "Обмін нотатками", note = "Sharing alert notes with the raid (ui.sync «Синхронізація» is the general word). DBM, 2026-12-10." }
E{ id = "raid.trivial_content", en = { "Trivial content", "Outleveled" }, uk = "Низькорівневий", note = "Content too easy for your level (trivial raids, dungeons). Not quest.trivial_quest (a grey quest). DBM, 2026-12-10." }
E{ id = "raid.throttle", en = "Throttle", uk = "Обмеження повторів", note = "A limit on repeated alerts (Throttle duration = Тривалість обмеження). DBM, 2026-12-10." }
E{ id = "raid.variance", en = "Variance", uk = "Розкид", note = "The time range of an ability's cooldown (Variance bar = Смуга розкиду). DBM, 2026-12-10." }
E{ id = "raid.urgent", en = "Urgent", uk = "Терміново", note = "Highlight below a number of seconds (Urgent color = Колір терміновості). DBM, 2026-12-10." }
E{ id = "raid.bar_large", en = { "Huge bar", "Large" }, uk = "Велика смуга", note = "Bar size; Small bar = Мала смуга; Enlarged anchor = Збільшена прив'язка. Bar is ui.status_bar «Смуга». DBM, 2026-12-10." }
E{ id = "raid.fill_up", en = "Fill up", uk = "Заповнювати", note = "Bar fill direction (Expand upward = Зростати вгору; Grow direction = Напрямок росту). DBM, 2026-12-10." }
E{ id = "raid.type_add", en = "Add", uk = "Адд", note = "A bar colour type, as raid.add. Other types: AOE «АоЕ», Targeted «Цільова», Role «Роль», Important «Важливе». DBM, 2026-12-10." }
E{ id = "raid.important_bar", en = { "Important bar", "Emphasized bar" }, uk = "Важлива смуга", note = "A bar the player marked (Emphasized = Виділена смуга). DBM, 2026-12-10." }
E{ id = "raid.private_aura", en = { "Private Aura", "Private Auras" }, uk = "Приватна аура", note = "A game aura hidden from addons (many: приватні аури). DBM, 2026-12-10." }
E{ id = "raid.aura_sound", en = "Aura sound", uk = "Звук аури", note = "The sound when an aura appears. DBM, 2026-12-10." }
E{ id = "raid.respawn", en = "Respawn", uk = "Поява", note = "A boss comes back after a wipe (Respawn timer = Таймер появи). DBM, 2026-12-10." }
E{ id = "raid.voice_override", en = "Voice Override", uk = "Заміна голосу", note = "A sound swapped for a spoken one. DBM, 2026-12-10." }
E{ id = "raid.spell_key", en = "Spell Key", uk = "Ключ заклинання", note = "The copied spell ID for WeakAuras (Spell rename = Перейменування заклинання). DBM, 2026-12-10." }
E{ id = "raid.gear_check", en = "Gear Check", uk = "Перевірка екіпірування", note = "A raid check. Also Durability Check = Перевірка міцності, Latency Check = Перевірка затримки, Consumables Check = Перевірка витратних, Keystone Check = Перевірка ключа. DBM, 2026-12-10." }
E{ id = "raid.rune", en = "Augment Rune", uk = "Руна", note = "A raid consumable (flask is game.flask «Флакон»). DBM, 2026-12-10." }
E{ id = "raid.healthstone", en = { "Healthstone", "HS" }, uk = "Камінь здоров'я", note = "The warlock's healing stone. DBM, 2026-12-10." }
E{ id = "raid.missing_gems", en = "Missing Gems", uk = "Немає самоцвітів", note = "Gear check column; Missing Enchants = Немає чарів. DBM, 2026-12-10." }
E{ id = "raid.cinematic", en = { "Cut scene", "Cinematic" }, uk = "Ролик", note = "An in-game movie (Block cut scenes = Блокувати ролики). DBM, 2026-12-10." }
E{ id = "raid.follower", en = "Follower", uk = "Супутник", note = "A follower dungeon type. DBM, 2026-12-10." }
E{ id = "raid.duos", en = "Duos", uk = "Дуети", note = "A two-player dungeon type. DBM, 2026-12-10." }
E{ id = "raid.lairs", en = "Lairs", uk = "Лігва", note = "A lair list tab. DBM, 2026-12-10." }
E{ id = "raid.lieutenant", en = "Lieutenant", uk = "Лейтенант", note = "A strong trash type. DBM, 2026-12-10." }
E{ id = "raid.world_bosses", en = "World Bosses", uk = "Світові боси", note = "A tab (a world buff is «світовий баф»). DBM, 2026-12-10." }
E{ id = "raid.current_season", en = "Current Season", uk = "Поточний сезон", note = "A tab; pvp.season is the PvP word. DBM, 2026-12-10." }
E{ id = "raid.silent_mode", en = "Silent mode", uk = "Тихий режим", note = "The addon mutes its alerts. DBM, 2026-12-10." }
E{ id = "raid.whisper_autorespond", en = { "Whisper auto-respond", "Auto-reply" }, uk = "Автовідповідь", note = "A reply to whispers during a fight (шепотом). DBM, 2026-12-10." }
E{ id = "raid.guild_group", en = "Guild group", uk = "Гільдійна група", note = "A guild raid or dungeon party. DBM, 2026-12-10." }
E{ id = "raid.vibration", en = "Controller vibration", uk = "Вібрація контролера", note = "A setting for game controllers. DBM, 2026-12-10." }
E{ id = "raid.raid_leader_controls", en = "Raid Leader Controls", uk = "Керування лідера рейду", note = "A tab (short RL = ЛР). DBM, 2026-12-10." }
E{ id = "raid.test_mode", en = { "Test Mod", "Test-mode" }, uk = "Тестовий режим", note = "Test strings (Test Mod = Тестовий модуль; Dummy = Манекен). DBM, 2026-12-10." }
E{ id = "raid.mod_stats", en = "Mod stats", uk = "Статистика модуля", note = "Kills, wipes, best time. DBM, 2026-12-10." }
E{ id = "raid.hardcoded_timers", en = "Hardcoded timers", uk = "Вбудовані таймери", note = "Timers from the addon's code, not added by users. DBM, 2026-12-10." }
E{ id = "raid.fail_alert", en = "Fail", uk = "Провал", note = "A kind of alert: you stood in a boss mechanic you should have avoided (noun; not quest.state_failed). GTFO, 2026-12-12." }
