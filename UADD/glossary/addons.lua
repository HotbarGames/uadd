-- UADD glossary: game words first picked for one translated addon (Mastercraft, What's Training?,
-- Speedy AutoLoot, OneForAll, Road to Sixty). Moved out of game.lua on 2026-11-29 (size budget).
-- One line per meaning. Rules: docs/GLOSSARY.md.
local E = UADD.Glossary.Add

-- Mastercraft (lead's choices 2026-11-19)
E{ id = "game.rested_xp", en = "Rested XP", uk = "Досвід відпочинку", note = "Bonus experience stored while resting; the same as UADD_ForeverXPBar ships. lead's choice 2026-11-19, Mastercraft." }
E{ id = "game.camping", en = "Camping", uk = "Табір", note = "UALL Forever's camp system (its quests: «Табірна наука 101: ...»). Never «чатування»: that is waiting at a spawn. lead's choice 2026-11-19, Mastercraft." }
E{ id = "game.crafting", en = "Crafting", uk = "Ремесло", note = "Forever's quest category for crafting quests (Questie's event list), and Bagnon's bag filter. ClassicUA's word; UALL Forever says «Виготовлення»." }
E{ id = "game.camp_item", en = "camp item", uk = "похідний предмет", note = "The item of the camp system, as UALL Forever names it. lead's choice 2026-11-19, Mastercraft." }

-- What's Training? (lead's choices 2026-11-19)
E{ id = "game.spellbook", en = "Spellbook", uk = "Книга заклять", note = "The game's spellbook window, as UALL Forever names it. lead's choice 2026-11-19, What's Training?." }
E{ id = "game.grimoire", en = "Grimoire", uk = "Гримуар", note = "A warlock pet's spell tome. lead's choice 2026-11-19, What's Training?." }
E{ id = "game.train", en = "Train", uk = "Вивчити", note = "Learn a spell or skill from a trainer (a button, an action). lead's choice 2026-11-19, What's Training?." }
-- Speedy AutoLoot (lead's choices 2026-11-20; each is UALL Forever's own word)
E{ id = "game.auto_loot", en = "Auto Loot", uk = "Автозбір здобичі", note = "Taking all loot at once, as the game's setting does. lead's choice 2026-11-20, Speedy AutoLoot." }
E{ id = "game.inventory", en = "Inventory", uk = "Інвентар", note = "Your bags as a whole (\"inventory is full\"). lead's choice 2026-11-20, Speedy AutoLoot." }
E{ id = "game.bind_on_pickup", en = "Bind on Pickup", uk = "Прив'язується при отриманні", note = "An item that binds when you loot it. lead's choice 2026-11-20, Speedy AutoLoot." }
E{ id = "game.need_greed", en = "Need/Greed", uk = "Потреба/Жадібність", note = "The group loot roll. Neither UALL Forever nor ClassicUA names it (checked 2026-11-22). lead's choice, DeleteCheapestItem Reloaded." }
E{ id = "game.bag_slot", en = "slot", uk = "комірка", note = "One place in a bag (many: комірки), as LootTriage says it. Not a gear slot. 2026-11-22." }
E{ id = "game.loot_display", en = "Loot Display", uk = "Показ здобичі", note = "Speedy AutoLoot's list of what you just looted. lead's choice 2026-11-20, Speedy AutoLoot." }
-- OneForAll (lead's choices 2026-11-23)
E{ id = "game.pet", en = { "Pet", "Pets" }, uk = "Вихованець", note = "A hunter's or warlock's pet (many: вихованці). ClassicUA's word; UALL Forever says «улюбленець», banned in UADD_OneForAll. lead's choice 2026-11-23, OneForAll." }
E{ id = "game.pet_ability", en = "Ability", uk = "Вміння", note = "A pet's ability (Bite, Claw). Not a profession's skill (game.skill_points). lead's choice 2026-11-23, OneForAll." }
E{ id = "game.pet_family", en = "Family", uk = "Родина", note = "A hunter pet's family (cats, wolves). Not game.mount_family. lead's choice 2026-11-23, OneForAll." }
E{ id = "game.pet_diet", en = "Diet", uk = "Раціон", note = "What a hunter pet eats (meat, fish). Neither UALL Forever nor ClassicUA names it. lead's choice 2026-11-23, OneForAll." }
E{ id = "game.stable", en = "Stable", uk = "Стайня", note = "Where a hunter keeps extra pets. UALL Forever's word. lead's choice 2026-11-23, OneForAll." }
E{ id = "game.tame", en = "Tame", uk = "Приборкати", note = "Make a beast your pet (UALL Forever: Tame Beast «Приборкання звіра»). lead's choice 2026-11-23, OneForAll." }
E{ id = "game.pet_trainer", en = "Pet Trainer", uk = "Тренер вихованців", note = "NPC who teaches hunter pets. Not npc.trainer_battle_pet. lead's choice 2026-11-23, OneForAll." }
E{ id = "game.training_points", en = "Training Points", uk = "Очки навчання", note = "A hunter pet's points to learn abilities; short form after a number «оч. навч.». lead's choice 2026-11-23, OneForAll." }
E{ id = "game.spell_rank", en = "Rank", uk = "Ранг", note = "A spell's or ability's rank (Rank 3). Not a profession rank (prof.rank_*). lead's choice 2026-11-23, OneForAll." }
E{ id = "game.skill_points", en = "Skill", uk = "Навичка", note = "A profession's skill points (150/300). Not a pet ability (game.pet_ability). lead's choice 2026-11-23, OneForAll." }
E{ id = "game.skill_up", en = "Skill-Up", uk = "Підвищення навички", note = "A craft that raises your profession skill. lead's choice 2026-11-23, OneForAll." }
E{ id = "game.crafting_list", en = "Crafting List", uk = "Список ремесла", note = "OneForAll's list of things to craft. lead's choice 2026-11-23, OneForAll." }
E{ id = "game.durability", en = "Durability", uk = "Міцність", note = "Gear wear. UALL Forever's word. lead's choice 2026-11-23, OneForAll." }
E{ id = "game.disenchant", en = "Disenchant", uk = "Розчаклування", note = "A label for the enchanting action (UALL Forever's verb: «Розчаклувати»). lead's choice 2026-11-23, OneForAll." }
E{ id = "game.bind_on_equip", en = "Bind on Equip", uk = "Прив'язується при одяганні", note = "An item that binds when you put it on. Pairs with game.bind_on_pickup. lead's choice 2026-11-23, OneForAll." }
E{ id = "game.talent_trees", en = "Talent Trees", uk = "Дерева талантів", note = "The three talent trees of a class (UALL Forever: Talents «Таланти»). lead's choice 2026-11-23, OneForAll." }
E{ id = "game.buff", en = { "Buff", "Buffs" }, uk = "Баф", note = "A helpful aura on you (many: бафи). «бафф» is banned in UADD_OneForAll. lead's choice 2026-11-23, OneForAll." }
E{ id = "game.death_roll", en = "Death Roll", uk = "Смертельний кидок", note = "A /roll game for gold between players. lead's choice 2026-11-23, OneForAll." }
E{ id = "game.tic_tac_toe", en = "Tic Tac Toe", uk = "Хрестики-нулики", note = "The game, played in OneForAll's guild games. lead's choice 2026-11-23, OneForAll." }
E{ id = "item.junk_list", en = "junk list", uk = "список мотлоху", note = "The items you mark to sell as junk (item.junk «Мотлох»). lead's choice 2026-11-23, OneForAll." }
E{ id = "gear.armory", en = "Armory", uk = "Арсенал", note = "OneForAll's gear window. lead's choice 2026-11-23, OneForAll." }
E{ id = "gear.planner", en = "Gear Planner", uk = "Планувальник спорядження", note = "OneForAll's tab to plan gear. lead's choice 2026-11-23, OneForAll." }
E{ id = "gear.value", en = "Gear Value", uk = "Цінність спорядження", note = "How good an item is for your spec, as one number. lead's choice 2026-11-23, OneForAll." }
E{ id = "gear.pre_raid", en = "Pre Raid", uk = "Перед рейдом", note = "Gear to get before raiding (a list name). lead's choice 2026-11-23, OneForAll." }
E{ id = "gear.cheap_upgrades", en = "Cheap Upgrades", uk = "Дешеві покращення", note = "Better gear that costs little (a list name; gear.upgrade «Покращення»). lead's choice 2026-11-23, OneForAll." }
E{ id = "ui.wishlist", en = "Wishlist", uk = "Список бажань", note = "Items you want, kept in a list. lead's choice 2026-11-23, OneForAll." }
E{ id = "ui.quality_of_life", en = "Quality of Life", uk = "Зручності", note = "A tab of small helpers. lead's choice 2026-11-23, OneForAll." }
E{ id = "ui.lock_frame", en = "Lock", uk = "Закріпити", note = "Button: stop a window from moving. Not ui.locked (closed, «Замкнено»). lead's choice 2026-11-23, OneForAll." }
E{ id = "ui.social", en = "Social", uk = "Спілкування", note = "A tab for chat, guild and friends. lead's choice 2026-11-23, OneForAll." }
E{ id = "ui.info_bar", en = "Info bar", uk = "Інфопанель", note = "A thin bar of facts (gold, time, FPS). lead's choice 2026-11-23, OneForAll." }
E{ id = "ui.unit_frames", en = "Unit Frames", uk = "Рамки істот", note = "The player, target and party frames. lead's choice 2026-11-23, OneForAll." }
E{ id = "game.guild", en = "Guild", uk = "Гільдія", note = "A player guild (Road to Sixty history filter, 2026-11-27)." }
E{ id = "game.duels", en = "Duels", uk = "Дуелі", note = "Player duels as a history filter (Road to Sixty, 2026-11-27)." }
E{ id = "game.riding", en = "Riding", uk = "Верхова їзда", note = "The riding skill (Road to Sixty, 2026-11-27)." }
E{ id = "travel.hearth", en = "Hearthstones", uk = "Повернення додому", note = "Uses of a hearthstone, said without the item name (lesson 9). Road to Sixty, 2026-11-27." }
-- OneForAll rare-tame row and hunter pet families (2026-11-29; families from UALL Forever's "Улюбленець — x" words)
E{ id = "game.level_short", en = "lvl", uk = "рів.", note = "Level, short. OneForAll's rare-tame row only (2026-11-29); the tooltip keeps the full game.level word." }
E{ id = "game.attack_speed_short", en = "atk spd", uk = "шв.", note = "Attack speed, short. OneForAll's rare-tame row only (2026-11-29); the tooltip keeps the full word «швидкість»." }
E{ id = "game.pet_named", en = "Named", uk = "Іменний", note = "A named rare beast, OneForAll (2026-11-29); feminine Іменна." }
E{ id = "game.pet_teaches", en = "teaches:", uk = "навчає:", note = "A tameable beast teaches this ability, OneForAll (2026-11-29)." }
E{ id = "pet.family_bat", en = "Bat", uk = "Кажан", note = "Hunter pet family. UALL Forever's «Улюбленець — Кажан» (2026-11-29), OneForAll." }
E{ id = "pet.family_bird_of_prey", en = "Bird of Prey", uk = "Хижий птах", note = "Hunter pet family. UALL Forever's word (2026-11-29), OneForAll." }
E{ id = "pet.family_carrion_bird", en = "Carrion Bird", uk = "Стерв'ятник", note = "Hunter pet family. UALL Forever's word (2026-11-29), OneForAll." }
E{ id = "pet.family_crocolisk", en = "Crocolisk", uk = "Кроколіск", note = "Hunter pet family. UALL Forever's word (2026-11-29), OneForAll." }
E{ id = "pet.family_hyena", en = "Hyena", uk = "Гієна", note = "Hunter pet family. UALL Forever's word (2026-11-29), OneForAll." }
E{ id = "pet.family_tallstrider", en = "Tallstrider", uk = "Довгоступ", note = "Hunter pet family. UALL Forever's word (2026-11-29), OneForAll." }
E{ id = "pet.family_wind_serpent", en = "Wind Serpent", uk = "Вітряний змій", note = "Hunter pet family. UALL Forever's word (2026-11-29), OneForAll." }
E{ id = "mc.supply_crate", en = { "supply crate", "Supplies crate" }, uk = "ящик із припасами", note = "The Waylaid Supplies crate a player hands in (kind of item, not its name). Mastercraft, 2026-12-01." }
E{ id = "mc.never_send", en = "Never send", uk = "Не слати", note = "Mastercraft: the list of items the mailbox helper never sends to alts. A button and a list name, 2026-12-01." }
E{ id = "mc.accept_mats", en = "accept order with own materials", uk = "Прийняти, з мат.", note = "Mastercraft: button that accepts a crafting order and brings the mats. Short on purpose, 2026-12-01." }
E{ id = "mc.net", en = "Net", uk = "Чисте", note = "Mastercraft: profit after costs (a column). Short on purpose, 2026-12-01." }
E{ id = "realm.pve", en = "PvE", uk = "ПвЕ", note = "Realm type: player against environment. Mastercraft, 2026-12-01." }
E{ id = "realm.rp", en = "RP", uk = "РП", note = "Realm type: role-play. Mastercraft, 2026-12-01." }
E{ id = "realm.rppvp", en = "RP-PvP", uk = "РП-ПвП", note = "Realm type: role-play with PvP. Mastercraft, 2026-12-01." }
E{ id = "day.sun", en = "Sun", uk = "Нд", note = "Short weekday. Mastercraft, 2026-12-01." }
E{ id = "day.mon", en = "Mon", uk = "Пн", note = "Short weekday. Mastercraft, 2026-12-01." }
E{ id = "day.tue", en = "Tue", uk = "Вт", note = "Short weekday. Mastercraft, 2026-12-01." }
E{ id = "day.wed", en = "Wed", uk = "Ср", note = "Short weekday. Mastercraft, 2026-12-01." }
E{ id = "day.thu", en = "Thu", uk = "Чт", note = "Short weekday. Mastercraft, 2026-12-01." }
E{ id = "day.fri", en = "Fri", uk = "Пт", note = "Short weekday. Mastercraft, 2026-12-01." }
E{ id = "day.sat", en = "Sat", uk = "Сб", note = "Short weekday. Mastercraft, 2026-12-01." }
E{ id = "dj.boss_icons", en = "Boss icons", uk = "Значки босів", note = "Dungeon Journal: the box on a dungeon map that sets the boss icons' size, 2026-12-01." }
E{ id = "dj.hide_quests", en = "Hide quests", uk = "Сховати завдання", note = "Dungeon Journal: the box on a dungeon map that hides quest marks, 2026-12-01." }
E{ id = "dj.optional_chain", en = "Optional chain", uk = "Необов’язковий ланцюжок", note = "Dungeon Journal: a quest chain you may skip, 2026-12-01." }
E{ id = "dj.always_show_places", en = "Always show dungeon places", uk = "Завжди показувати місця підземель", note = "Dungeon Journal option: show dungeon places on the map at all times, 2026-12-01." }
E{ id = "rts.zone_in", en = "In %s", uk = "Зона: %s", note = "Road to Sixty: a history row that says where (a zone name after the colon; the name stays nominative). Same colon form as rts.inside_in, 2026-12-01." }
E{ id = "rts.inside_in", en = "Inside %s", uk = "Усередині: %s", note = "Road to Sixty: a history row inside an instance or zone (colon form; «Усередині» + name gave the wrong case), 2026-12-01." }
E{ id = "rts.days_short", en = "d", uk = "дн.", note = "Road to Sixty: short unit for days in a duration («2 дн. 3 год»), 2026-12-01." }
E{ id = "rts.hours_short", en = "h", uk = "год", note = "Road to Sixty: short unit for hours («3 год 5 хв»), 2026-12-01." }
E{ id = "rts.minutes_short", en = "m", uk = "хв", note = "Road to Sixty: short unit for minutes, 2026-12-01." }
E{ id = "rts.got", en = "Got", uk = "Отримано", note = "Road to Sixty: how an item reached you, at the head of its history line. 2026-12-02." }
E{ id = "rts.worn_until", en = "Worn until", uk = "Знято", note = "Road to Sixty: the date an item was taken off (Знято: <дата>). 2026-12-02." }
E{ id = "rts.dropped_by", en = "Dropped by", uk = "Випало з", note = "Road to Sixty: the mob an item dropped from. 2026-12-02." }
E{ id = "rts.won_auction", en = "bought on the auction", uk = "Куплено на аукціоні", note = "Road to Sixty: an item bought on the auction (auction.house). 2026-12-02." }
E{ id = "rts.won_roll", en = "Won in a roll", uk = "Виграно в розіграші", note = "Road to Sixty: an item won in a group loot roll (game.need_greed). 2026-12-02." }
E{ id = "rts.enchanter", en = "Enchanted by", uk = "Зачаровувач", note = "Road to Sixty: who put the enchant on («Зачаровувач: <гравець>»). UALL Forever's word for an enchanter; ClassicUA has none. 2026-12-02." }
E{ id = "rts.auto_sync", en = "Automatic sync", uk = "Автоматична синхронізація", note = "Road to Sixty: its setting that shares data on its own. 2026-12-02." }
E{ id = "rts.played", en = "Played", uk = "Награно", note = "Road to Sixty: time played on a character («Награно: 3 год 5 хв»). 2026-12-02." }
E{ id = "rts.every_swap", en = "Every swap", uk = "Усі заміни", note = "Road to Sixty: the gear bar view that shows each item change. 2026-12-02." }
E{ id = "rts.kept_gear", en = "Kept gear", uk = "Сталі речі", note = "Road to Sixty: the gear bar view of items worn for long. 2026-12-02." }
E{ id = "rts.lv", en = "Lv", uk = "Рів.", note = "Road to Sixty: short level before a number («Рів. 20»). 2026-12-02." }

-- EllesmereUI (lead's choices 2026-12-04)
E{ id = "ui.frame", en = { "Frame", "Frames" }, uk = "Рамка", note = "A box on screen (a unit frame, a bar's box); many: рамки. UALL Forever's «Рамки рейду». In EllesmereUI a Frame is always «рамка», its Border is «кайма» (ui.border_edge). 2026-12-04." }
E{ id = "ui.border_edge", en = { "Border", "Borders" }, uk = "Кайма", note = "EllesmereUI: the edge line of a frame, icon or bar («Товщина кайми», «Кайма рамки»); there Frame is «рамка», so ui.border «Рамка» would read «рамка рамки». Font Outline stays «Контур» (UALL Forever). 2026-12-04." }
E{ id = "game.debuff", en = { "Debuff", "Debuffs" }, uk = "Дебаф", note = "A harmful aura (many: дебафи); pattern of game.buff «Баф». EllesmereUI, 2026-12-04." }
E{ id = "game.aura", en = { "Aura", "Auras" }, uk = "Аура", note = "A buff or debuff, either kind. EllesmereUI, 2026-12-04." }
E{ id = "game.cast", en = "Cast", uk = "Вимова", note = "Casting a spell (ClassicUA's word; UALL Forever's «прочитання» is not used). EllesmereUI, 2026-12-04." }
E{ id = "ui.cast_bar", en = { "Cast Bar", "Castbar" }, uk = "Смуга вимови", note = "The bar that fills while a spell is cast. EllesmereUI, 2026-12-04." }
E{ id = "ui.status_bar", en = "Bar", uk = "Смуга", note = "A bar that fills (health, power, cast, XP); an Action Bar is ui.action_bar «Панель дій». EllesmereUI, 2026-12-04." }
E{ id = "ui.action_bar", en = { "Action Bar", "Action Bars" }, uk = "Панель дій", note = "A row of spell buttons. EllesmereUI, 2026-12-04." }
E{ id = "ui.databars", en = "Data Bars", uk = "Панелі даних", note = "EllesmereUI's text bars (XP, reputation, clock). 2026-12-04." }
E{ id = "ui.micro_menu", en = "Micro Menu", uk = "Мікроменю", note = "The row of small game menu buttons. EllesmereUI, 2026-12-04." }
E{ id = "ui.unlock_mode", en = "Unlock Mode", uk = "Режим переміщення", note = "EllesmereUI's mode for dragging its frames around. 2026-12-04." }
E{ id = "game.cooldown_manager", en = "Cooldown Manager", uk = "Менеджер перезарядження", note = "The game window of that name, as UALL Forever calls it. EllesmereUI, 2026-12-04." }
E{ id = "ui.snap", en = "Snap", uk = "Прилипання", note = "Frames sticking to a grid or each other when moved. EllesmereUI, 2026-12-04." }
E{ id = "ui.spacing", en = "Spacing", uk = "Інтервал", note = "The gap between buttons or icons. EllesmereUI, 2026-12-04." }
E{ id = "ui.overlay", en = "Overlay", uk = "Накладка", note = "A layer drawn over a frame. EllesmereUI, 2026-12-04." }
E{ id = "ui.layout", en = "Layout", uk = "Макет", note = "How frames are placed on screen. EllesmereUI, 2026-12-04." }
E{ id = "ui.preset", en = { "Preset", "Presets" }, uk = "Набір налаштувань", note = "A saved set of settings to pick from. EllesmereUI, 2026-12-04." }
E{ id = "ui.opacity", en = "Opacity", uk = "Непрозорість", note = "How solid a frame is drawn (100% = fully solid). EllesmereUI, 2026-12-04." }
E{ id = "ui.height", en = "Height", uk = "Висота", note = "EllesmereUI, 2026-12-04." }
E{ id = "ui.position", en = "Position", uk = "Позиція", note = "Where a frame sits on screen. EllesmereUI, 2026-12-04." }
E{ id = "ui.middle_click", en = "Middle Click", uk = "Середній клік", note = "The mouse wheel button. EllesmereUI, 2026-12-04." }
E{ id = "game.mouseover", en = "Mouseover", uk = "Під курсором", note = "The unit or frame under the mouse. EllesmereUI, 2026-12-04." }
E{ id = "game.focus_unit", en = "Focus", uk = "Фокус", note = "The focus target (a second target). Not game.focus_resource. EllesmereUI, 2026-12-04." }
E{ id = "game.focus_resource", en = "Focus", uk = "Концентрація", note = "The hunter pet's resource, ClassicUA's word. Not game.focus_unit. EllesmereUI, 2026-12-04." }
E{ id = "game.power", en = "Power", uk = "Ресурс", note = "A unit's main resource (mana, rage, energy). EllesmereUI, 2026-12-04." }
E{ id = "game.threat", en = "Threat", uk = "Загроза", note = "Aggro level on a mob. EllesmereUI, 2026-12-04." }
E{ id = "game.dispel", en = { "Dispel", "Dispellable" }, uk = "Розвіяти", note = "Removing a magic, curse, poison or disease effect («можна розвіяти»). EllesmereUI, 2026-12-04." }
E{ id = "game.stacks", en = "Stacks", uk = "Стаки", note = "Charges of one aura; a stack of items stays auction.stack «Стос». EllesmereUI, 2026-12-04." }
E{ id = "game.warband", en = "Warband", uk = "Бойова ватага", note = "All characters of one account (retail word). EllesmereUI, 2026-12-04." }
E{ id = "role.dps", en = "DPS", uk = "ДПС", note = "The damage role. EllesmereUI, 2026-12-04." }
E{ id = "ui.pandemic", en = "Pandemic", uk = "Пандемія", note = "The window at an aura's end when a recast adds time («Кайма пандемії»). EllesmereUI, 2026-12-04." }
E{ id = "game.warbank", en = "Warbank", uk = "Банк ватаги", note = "The bank shared by a warband (game.warband «Бойова ватага»). EllesmereUI, 2026-12-04." }
E{ id = "ui.threshold", en = "Threshold", uk = "Поріг", note = "A value where something turns on (a colour, a warning). EllesmereUI, 2026-12-04." }
E{ id = "ui.spacer", en = "Spacer", uk = "Проміжок", note = "An empty gap item in a bar or list. EllesmereUI, 2026-12-04." }
E{ id = "ui.divider", en = "Divider", uk = "Роздільник", note = "A line between items in a bar or list. EllesmereUI, 2026-12-04." }
E{ id = "ui.override", en = { "Override", "Overrides" }, uk = "Перевизначення", note = "A setting that replaces another, more general one (many: перевизначення). EllesmereUI, lead's choice 2026-12-04." }
E{ id = "ui.sync", en = "Sync", uk = "Синхронізація", note = "Copying settings or data between characters or accounts. EllesmereUI, lead's choice 2026-12-04." }
E{ id = "ui.debug_mode", en = "Debug Mode", uk = "Режим налагодження", note = "A mode that prints extra information for finding bugs. EllesmereUI, lead's choice 2026-12-04." }
-- EllesmereUI bag category headers (UALL Forever's UI.lua words; ClassicUA has none), 2026-12-04
E{ id = "bag.quest_items", en = "Quest Items", uk = "Предмети завдань", note = "Bag category header (UALL Forever). EllesmereUI, 2026-12-04." }
E{ id = "bag.weapons_trinkets", en = "Weapons / Trinkets", uk = "Зброя / Дрібнички", note = "Bag category header: gear.weapon plural-free «Зброя», UALL Forever's «Дрібнички». EllesmereUI, 2026-12-04." }
E{ id = "bag.armor", en = "Armor", uk = "Броня", note = "Bag category header (UALL Forever); same word as gear.armor. EllesmereUI, 2026-12-04." }
E{ id = "bag.consumables", en = "Consumables", uk = "Витратні матеріали", note = "Bag category header (UALL Forever); item.consumable is one such item. EllesmereUI, 2026-12-04." }
E{ id = "bag.trade_goods", en = "Trade Goods", uk = "Товари для ремесел", note = "Bag category header (UALL Forever); vendor.trade_goods «Ремісничі товари» is the vendor type. EllesmereUI, 2026-12-04." }
E{ id = "bag.professions", en = "Professions", uk = "Професії", note = "Bag category header (UALL Forever). EllesmereUI, 2026-12-04." }
E{ id = "bag.reagent_bag", en = "Reagent Bag", uk = "Торба реагентів", note = "Bag category header (UALL Forever); item.bag is «Торба». EllesmereUI, 2026-12-04." }
E{ id = "bag.miscellaneous", en = "Miscellaneous", uk = "Різне", note = "Bag category header (UALL Forever); same word as item.misc. EllesmereUI, 2026-12-04." }
