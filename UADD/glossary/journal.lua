-- UADD glossary: words first needed by the Dungeon Journal module (UADD_DungeonJournal):
-- bosses and loot, quest tracking, item stats, spell schools, gear slots, dungeon wing names.
-- One line per meaning. Rules: docs/GLOSSARY.md.
local E = UADD.Glossary.Add

-- Dungeons, bosses, loot
E{ id = "game.dungeon_journal", en = "Dungeon Journal", uk = "Журнал підземель", note = "The journal of dungeons, bosses and loot; a window title." }
E{ id = "game.bosses", en = "Bosses", uk = "Боси", note = "The bosses of a dungeon; a tab or heading." }
E{ id = "game.loot", en = "Loot", uk = "Здобич", note = "Items that drop from bosses and monsters; a tab or heading." }
E{ id = "game.trash_loot", en = "Trash Drops", uk = "Здобич зі звичайних ворогів", note = "Loot from a dungeon's ordinary (non-boss) monsters; a row in the boss list." }
E{ id = "ui.favourites", en = { "Favourites", "Favorites" }, uk = "Обране", note = "The items a player marked to keep an eye on; a button and window title." }
E{ id = "ui.favourite", en = { "Favourite", "Favorite" }, uk = "Обране", note = "One favourite mark, its icon or tab (ui.favourites; not «улюблене»; lead 2026-12-05)." }
E{ id = "game.raids", en = "Raids", uk = "Рейди", note = "Raid instances, many; a list title or icon label." }
E{ id = "game.reward", en = "Reward", uk = "Нагорода", note = "What a quest gives; a heading." }
E{ id = "game.rewards", en = "Rewards", uk = "Нагороди", note = "Many rewards; a heading." }
E{ id = "game.entrance", en = "Entrance", uk = "Вхід", note = "Map label: the way into a dungeon or a cave." }
E{ id = "game.resistances", en = "Resistances", uk = "Опори", note = "Resistance to spell schools (fire, frost...); a filter heading." }
E{ id = "map.route", en = "Route", uk = "Маршрут", note = "A drawn path on the map that leads to a place; a button." }

-- Quests
E{ id = "quest.turn_in", en = "Turn in", uk = "Здати", note = "Action or label: hand in a finished quest." }
E{ id = "quest.quest_giver", en = "Quest giver", uk = "Видає завдання", note = "The NPC who gives a quest; a map pin label." }
E{ id = "quest.track", en = "Track", uk = "Стежити", note = "Button: start showing quests and progress on screen." }
E{ id = "quest.tracking", en = { "Tracking", "Tracked" }, uk ="Відстежується", note = "State of that button: these quests are shown on screen now." }
E{ id = "quest.description", en = "Description", uk = "Опис", note = "The story text of a quest; a heading." }

-- Small UI words
E{ id = "ui.done", en = "Done", uk = "Готово", note = "Button that ends an edit mode." }
E{ id = "ui.copy", en = "Copy", uk = "Копіювати", note = "Button: copy a text or link." }
E{ id = "ui.clear", en = "Clear", uk = "Очистити", note = "Button: untick or empty all choices." }
E{ id = "ui.notes", en = "Notes", uk = "Примітки", note = "Extra hints written by the addon; a heading." }
E{ id = "ui.locked", en = "Locked", uk = "Замкнено", note = "State: a page or feature is not open yet." }
E{ id = "ui.coming_soon", en = "Coming Soon", uk = "Незабаром", note = "Label on something that is not ready yet." }
E{ id = "ui.not_bound", en = "Not Bound", uk = "Не призначено", note = "Key binding state: no key is set." }
E{ id = "ui.report_bug", en = "Report a Bug", uk = "Повідомити про помилку", note = "Button or title: tell the authors about a bug." }
E{ id = "ui.version_n", en = "Version: %s", uk = "Версія: %s", note = "Addon version with its number." }
E{ id = "ui.language_n", en = "Language: %s", uk = "Мова: %s", note = "The current language with its name." }

-- Item stats (as in item filters and tooltips)
E{ id = "stat.strength", en = "Strength", uk = "Сила", note = "Item stat." }
E{ id = "stat.agility", en = "Agility", uk = "Спритність", note = "Item stat." }
E{ id = "stat.stamina", en = "Stamina", uk = "Витривалість", note = "Item stat." }
E{ id = "stat.intellect", en = "Intellect", uk = "Інтелект", note = "Item stat." }
E{ id = "stat.spirit", en = "Spirit", uk = "Дух", note = "Item stat." }
E{ id = "stat.attack_power", en = "Attack Power", uk = "Сила атаки", note = "Item stat." }
E{ id = "stat.feral_attack_power", en = "Attack Power In Forms", uk = "Сила атаки у формах", note = "Item stat: attack power only in druid animal forms (ClassicUA's wording)." }
E{ id = "stat.spell_damage", en = "Spell Damage", uk = "Шкода від заклять", note = "Item stat: more damage from spells." }
E{ id = "stat.healing", en = "Healing", uk = "Зцілення", note = "Item stat: stronger heals." }
E{ id = "stat.crit", en = "Critical Strike", uk = "Критичний удар", note = "Item stat: chance of a critical hit." }
E{ id = "stat.hit", en = "Hit", uk = "Влучання", note = "Item stat: chance to hit. Not 'a blow'." }

-- Spell schools (resistance filters)
E{ id = "school.fire", en = "Fire", uk = "Вогонь", note = "Spell school; also its resistance." }
E{ id = "school.frost", en = "Frost", uk = "Мороз", note = "Spell school; also its resistance." }
E{ id = "school.nature", en = "Nature", uk = "Природа", note = "Spell school; also its resistance." }
E{ id = "school.shadow", en = "Shadow", uk = "Тінь", note = "Spell school; also its resistance." }
E{ id = "school.arcane", en = "Arcane", uk = "Таємна магія", note = "Spell school; also its resistance." }
E{ id = "school.holy", en = "Holy", uk = "Святість", note = "Spell school." }

-- Gear kinds and slots (loot filter buttons, and the type line under each loot item: "Two-Hand, Axe").
-- The game's own words (UALL) where it has them; "Back" and "Finger" are the slots, not "назад"/"палець".
E{ id = "gear.armor", en = "Armor", uk = "Броня", note = "Gear kind: armor pieces." }
E{ id = "gear.weapon", en = { "Weapon", "Weapons" }, uk = "Зброя", note = "Gear kind: weapons (one or many: same word)." }
E{ id = "gear.ring", en = { "Ring", "Finger" }, uk = "Каблучка", note = "Gear slot: finger ring." }
E{ id = "gear.neck", en = "Neck", uk = "Шия", note = "Gear slot: the neck (amulets)." }
E{ id = "gear.trinket", en = "Trinket", uk = "Дрібничка", note = "Gear slot: trinket." }
E{ id = "gear.cloak", en = { "Cloak", "Back" }, uk = "Плащ", note = "Gear slot: cloak (back)." }
E{ id = "gear.head", en = "Head", uk = "Голова", note = "Gear slot: helmets." }
E{ id = "gear.shoulder", en = "Shoulder", uk = "Плечі", note = "Gear slot: shoulder pads." }
E{ id = "gear.chest", en = "Chest", uk = "Нагрудник", note = "Gear slot: chest armor." }
E{ id = "gear.shirt", en = "Shirt", uk = "Сорочка", note = "Gear slot: shirt." }
E{ id = "gear.wrist", en = "Wrist", uk = "Зап'ястя", note = "Gear slot: bracers." }
E{ id = "gear.hands", en = "Hands", uk = "Кисті", note = "Gear slot: gloves." }
E{ id = "gear.waist", en = "Waist", uk = "Пояс", note = "Gear slot: belts." }
E{ id = "gear.legs", en = "Legs", uk = "Ноги", note = "Gear slot: leg armor." }
E{ id = "gear.feet", en = "Feet", uk = "Стопи", note = "Gear slot: boots." }
E{ id = "gear.cloth", en = "Cloth", uk = "Тканина", note = "Armor type of an item: cloth. Not the trade good." }
E{ id = "gear.leather", en = "Leather", uk = "Шкіра", note = "Armor type of an item: leather. Not the trade good." }
E{ id = "gear.mail", en = "Mail", uk = "Кольчуга", note = "Armor type of an item: mail. Not letters." }
E{ id = "gear.plate", en = "Plate", uk = "Лати", note = "Armor type of an item: plate." }
E{ id = "gear.two_hand", en = "Two-Hand", uk = "Дворучна", note = "How a weapon is held: in both hands (agrees with зброя)." }
E{ id = "gear.one_hand", en = "One-Hand", uk = "Одноручна", note = "How a weapon is held: in either hand (agrees with зброя)." }
E{ id = "gear.main_hand", en = "Main Hand", uk = "Основна рука", note = "Weapon slot: the main hand only." }
E{ id = "gear.off_hand", en = "Off Hand", uk = "Друга рука", note = "Weapon slot: the off hand only." }
E{ id = "gear.held_off_hand", en = { "Held In Off-hand", "Held In Off-Hand" }, uk = "У другій руці", note = "Item slot: a book or orb held in the off hand." }
E{ id = "gear.ranged", en = "Ranged", uk = "Дальній бій", note = "Weapon slot: bows, guns, wands." }
E{ id = "gear.axe", en = "Axe", uk = "Сокира", note = "Weapon type of an item." }
E{ id = "gear.mace", en = "Mace", uk = "Булава", note = "Weapon type of an item." }
E{ id = "gear.sword", en = "Sword", uk = "Меч", note = "Weapon type of an item." }
E{ id = "gear.dagger", en = "Dagger", uk = "Кинджал", note = "Weapon type of an item." }
E{ id = "gear.staff", en = "Staff", uk = "Посох", note = "Weapon type of an item. Not the people at work." }
E{ id = "gear.polearm", en = "Polearm", uk = "Древкова зброя", note = "Weapon type of an item." }
E{ id = "gear.fist_weapon", en = "Fist Weapon", uk = "Кулачна зброя", note = "Weapon type of an item." }
E{ id = "gear.shield", en = "Shield", uk = "Щит", note = "Item type: shield. Not the spell." }
E{ id = "gear.bow", en = "Bow", uk = "Лук", note = "Weapon type of an item." }
E{ id = "gear.gun", en = "Gun", uk = "Рушниця", note = "Weapon type of an item." }
E{ id = "gear.crossbow", en = "Crossbow", uk = "Арбалет", note = "Weapon type of an item." }
E{ id = "gear.wand", en = "Wand", uk = "Чарівна паличка", note = "Weapon type of an item." }
E{ id = "gear.thrown", en = "Thrown", uk = "Метальна зброя", note = "Weapon type of an item (as weapon.thrown, the skill)." }
E{ id = "gear.relic", en = "Relic", uk = "Реліквія", note = "Item slot: relic (librams, totems, idols)." }
E{ id = "gear.libram", en = "Libram", uk = "Фоліант", note = "Relic type for paladins." }
E{ id = "gear.totem", en = "Totem", uk = "Тотем", note = "Relic type for shamans." }
E{ id = "gear.idol", en = "Idol", uk = "Ідол", note = "Relic type for druids." }
E{ id = "gear.projectile", en = "Projectile", uk = "Набої", note = "Item class: arrows and bullets. Lead 2026-12-05: «набої» as vendor.ammo (was «боєприпаси»)." }
E{ id = "gear.arrow", en = "Arrow", uk = "Стріла", note = "Ammo type: arrows for bows." }
E{ id = "gear.bullet", en = "Bullet", uk = "Куля", note = "Ammo type: bullets for guns." }

-- Item kinds (the same type line): bags, recipes, consumables
E{ id = "item.bag", en = "Bag", uk = "Сумка", note = "Item type: a bag. Owner's choice 2026-12-05 (was «торба»)." }
E{ id = "item.quiver", en = "Quiver", uk = "Сагайдак", note = "Item type: a bag for arrows." }
E{ id = "item.ammo_pouch", en = "Ammo Pouch", uk = "Сумка для набоїв", note = "Item type: a bag for bullets." }
E{ id = "item.recipe", en = "Recipe", uk = "Рецепт", note = "Item type: teaches a profession recipe; one item." }
E{ id = "item.leatherworking_recipe", en = "Leatherworking Recipe", uk = "Рецепт шкіряної справи", note = "Item type: a leatherworking pattern. Profession word as prof.leatherworking (owner 2026-11-20)." }
E{ id = "item.blueprint", en = "Blueprint", uk = "Креслення", note = "Item type: an engineering schematic." }
E{ id = "item.consumable", en = "Consumable", uk = "Витратне", note = "Item type: used up when used. UALL Forever's word (was «Витратний предмет», cut in a bag heading), 2026-12-28." }
E{ id = "item.enhancement", en = { "Item Enhancement", "Item Enhancements" }, uk = "Підсилення", note = "Item class: oils, stones, scopes put on gear; as prof.enhancements. Baganator, 2026-12-28." }
E{ id = "item.potion", en = "Potion", uk = "Зілля", note = "Item type: a potion." }
E{ id = "item.food", en = "Food", uk = "Їжа", note = "Item type: food (vendor.food is what a vendor sells)." }
E{ id = "item.drink", en = "Drink", uk = "Напій", note = "Item type: one drink (vendor.drink is the vendor kind)." }
E{ id = "item.bandage", en = { "Bandage", "Bandages" }, uk = "Пов'язка", note = "Item: a first aid bandage (one; many: пов'язки). UALL names them «... Пов'язка» (first used by UADD_AutoPotion)." }
E{ id = "item.healthstone", en = { "Healthstone", "Healthstones" }, uk = "Камінь Здоров'я", note = "Warlock-made healing item, as UALL names it (many: Камені Здоров'я)." }
E{ id = "item.mana_potion", en = "Mana Potion", uk = "Зілля мани", note = "A potion that restores mana (a kind, not one item name: UALL's item is «Зілля Мани»)." }
E{ id = "item.mana_gem", en = "Mana Gem", uk = "Самоцвіт мани", note = "Mage-made item that restores mana, as UALL names it." }
E{ id = "item.soul_shard", en = "Soul Shard", uk = "Уламок душі", note = "Warlock reagent, as UALL names it." }
E{ id = "item.junk", en = "Junk", uk = "Мотлох", note = "Grey items only worth selling to a vendor; UALL Forever's word (its UI.lua). First used by UADD_Scrap." }
E{ id = "item.conjured", en = "Conjured", uk = "Прикликаний", note = "Made by a spell (conjured food: прикликана їжа); UALL's verb is прикликати." }
E{ id = "item.quest", en = "Quest Item", uk = "Предмет завдання", note = "Item type: needed for a quest." }
E{ id = "item.key", en = "Key", uk = "Ключ", note = "Item type: opens a door or chest. Not a keyboard key." }
E{ id = "item.reagent", en = "Crafting Reagent", uk = "Реагент для ремесла", note = "Item type: used to make other items." }
E{ id = "item.reagent_class", en = "Reagent", uk = "Реагент", note = "Item class on its own (Righteous Orb, Skin of Shadow): a reagent for spells or crafting." }
E{ id = "item.misc", en = "Miscellaneous", uk = "Різне", note = "Item type: anything else." }
E{ id = "item.tier_set", en = "Tier Set", uk = "Комплект тіру", note = "Item type: a piece of a class tier set (Dungeon Journal 3.0.10 raid loot). As game.tier and game.tier_sets, 2026-12-15." }

-- Dungeon Journal 2.1.2 words (lead's choice, 2026-11-21; «тір» and «Шлях привида»: no word in UALL Forever
-- or ClassicUA, the owner may change them)
E{ id = "game.tier", en = "Tier", uk = "Тір", note = "A raid gear tier (T1, T2). Dungeon Journal, 2026-11-21." }
E{ id = "game.tier_sets", en = "Tier Sets", uk = "Комплекти тіру", note = "Class gear sets of a tier. Dungeon Journal, 2026-11-21." }
E{ id = "game.dungeon_run", en = "Run", uk = "Проходження", note = "One clear of a dungeon or raid (a noun). Dungeon Journal, 2026-11-21." }
E{ id = "game.trash", en = "Trash", uk = "Звичайні вороги", note = "The enemies in a dungeon that are not bosses (game.trash_loot). Dungeon Journal, 2026-11-21." }
E{ id = "game.character_logs", en = "Character Logs", uk = "Записи персонажа", note = "Dungeon Journal's page of a character's runs. 2026-11-21." }
E{ id = "game.death_walk", en = "Death Walk", uk = "Шлях привида", note = "The ghost's run back to the body after death. Dungeon Journal, 2026-11-21." }

E{ id = "ui.edit_mode", en = "Edit Mode", uk = "Режим редагування", note = "Name of the mode where the player moves parts of a window. UALL Forever's word; on a narrow button: 'Редагування'. Dungeon Journal 2.1.5, 2026-11-25." }
E{ id = "game.wing", en = "Wing", uk = "Крило", note = "One wing of a dungeon, as a column head or label. OneForAll 6.2.16, 2026-11-25." }
E{ id = "game.solo", en = "Solo", uk = "Соло", note = "A run made alone, without a party. OneForAll 6.2.16, 2026-11-25." }
E{ id = "ui.history", en = "History", uk = "Історія", note = "Tab or title of a list of past runs. OneForAll 6.2.16, 2026-11-25." }

-- Dungeon wings with no game name of their own. Shown after the dungeon name and a colon,
-- "<dungeon>: <wing>", so the word stands alone in the nominative and agrees with nothing.
E{ id = "wing.living", en = "Living", uk = "Живі", note = "Stratholme wing of the living (Scarlet side): 'Стратгольм: Живі'." }
E{ id = "wing.undead", en = "Undead", uk = "Нежить", note = "Stratholme wing of the undead (Baron's side): 'Стратгольм: Нежить'." }

-- Shared picks (lead, 2026-12-05; local/glossary-unify.md): one word for every module
E{ id = "ui.width", en = "Width", uk = "Ширина", note = "Size across (ui.height is «Висота»). UALL Forever's word; EllesmereUI sheet, lead 2026-12-05." }
E{ id = "ui.equipped", en = "Equipped", uk = "Вдягнено", note = "State: an item is worn. UALL Forever's «Вдягнено»; lead 2026-12-05 (not «одягнено», «споряджено»)." }
E{ id = "ui.select", en = { "Select", "Choose", "Pick" }, uk = "Вибрати", note = "Action or prompt «Виберіть ...». Lead 2026-12-05 (not «обрати»)." }
E{ id = "ui.click", en = "Click", uk = "Клацніть", note = "Verb in «Клацніть, щоб ...». ClassicUA's «Клацніть»; lead 2026-12-05 (not «натисніть», «клікніть»). The noun in ui.left_click stays «клік»." }
E{ id = "ui.drag_to_move", en = "Drag to move", uk = "Перетягніть, щоб перемістити", note = "Hint on a movable frame. Pattern of UALL Forever's «Перетягнути»; lead 2026-12-05 (not «тягніть», «потягніть»)." }
E{ id = "ui.undo", en = "Undo", uk = "Скасувати", note = "Action: take back the last change. Lead 2026-12-05 (not «відмінити»)." }
E{ id = "ui.hidden", en = "Hidden", uk = "Сховано", note = "State: not shown (the verb is ui.hide «Сховати»). Lead 2026-12-05 (not «приховано»)." }
E{ id = "ui.orientation", en = "Orientation", uk = "Орієнтація", note = "Horizontal or vertical layout of a bar. UALL Forever's word; lead 2026-12-05 (not «положення»)." }
E{ id = "ui.location", en = "Location", uk = "Розташування", note = "Where something is placed or found. Lead 2026-12-05 (not «місцеперебування»)." }
E{ id = "ui.again", en = "Again", uk = "Ще раз", note = "«Try again», «once more». Lead 2026-12-05 (not «знову»)." }
E{ id = "ui.about", en = "About", uk = "Про аддон", note = "Heading of the page about the addon. UALL Forever's «Про ...» pattern, «аддон» as ui.addon_module; lead 2026-12-05." }
E{ id = "ui.roleplay", en = { "Roleplay", "Role Playing" }, uk = "Рольова гра", note = "Setting/realm kind. UALL Forever's «Рольова гра»; the short realm tag is realm.rp «РП». Lead 2026-12-05." }

-- Shared labels: one word in every module (lead 2026-12-05, local/glossary-unify.md). More in world.lua.
E{ id = "ui.bar_height", en = "Bar Height", uk = "Висота смуги", note = "A status bar (ui.status_bar); «панель» is only ui.action_bar." }
E{ id = "ui.bar_width", en = "Bar Width", uk = "Ширина смуги", note = "As ui.bar_height." }
E{ id = "ui.bar_position", en = "Bar Position", uk = "Позиція смуги", note = "As ui.bar_height; ui.position." }
E{ id = "ui.xp_bar", en = "XP Bar", uk = "Смуга досвіду", note = "The experience bar (ui.status_bar)." }
E{ id = "ui.reputation_bar", en = "Reputation Bar", uk = "Смуга репутації", note = "The reputation bar (ui.status_bar)." }
E{ id = "ui.reset_session", en = "Reset Session", uk = "Скинути сесію", note = "ui.session; not «сеанс»." }
E{ id = "ui.time_this_session", en = "Time This Session", uk = "Час цієї сесії", note = "ui.session." }
E{ id = "ui.show_border", en = "Show Border", uk = "Показувати рамку", note = "ui.border; not «кайма»." }
E{ id = "ui.border_width", en = "Border Width", uk = "Ширина рамки", note = "ui.border, ui.width." }
E{ id = "ui.hide_icons", en = "Hide Icons", uk = "Сховати значки", note = "ui.hide, ui.icons; not «приховувати»." }
E{ id = "ui.hide_chat_buttons", en = "Hide Chat Buttons", uk = "Сховати кнопки чату", note = "ui.hide." }
E{ id = "ui.hide_macro_text", en = "Hide Macro Text", uk = "Сховати текст макросів", note = "ui.hide; on action buttons." }
E{ id = "ui.hide_keybind_text", en = "Hide Keybind Text", uk = "Сховати текст клавіш", note = "ui.hide; the key shown on action buttons." }
E{ id = "ui.background_opacity", en = "Background Opacity", uk = "Непрозорість фону", note = "ui.opacity; «фон», not «тло»." }
E{ id = "ui.search_again", en = "Search Again", uk = "Шукати ще раз", note = "ui.again." }
E{ id = "ui.send_again", en = "Send again", uk = "Надіслати ще раз", note = "ui.again." }
E{ id = "ui.general_options", en = "General Options", uk = "Загальні налаштування", note = "ui.settings; not «параметри»." }
E{ id = "ui.tooltip_options", en = "Tooltip Options", uk = "Налаштування підказок", note = "ui.settings." }
E{ id = "ui.search_options", en = "Search Options", uk = "Пошук налаштувань", note = "A search box over the settings. Options of a search read «Налаштування пошуку» (the same words)." }
E{ id = "ui.one_option_found", en = "1 option found", uk = "Знайдено 1 налаштування", note = "Settings search result; ui.settings." }
E{ id = "ui.display_options", en = "Display Options", uk = "Налаштування відображення", note = "ui.settings; a short heading may say «Відображення»." }
E{ id = "ui.remove_friend", en = "Remove Friend", uk = "Прибрати друга", note = "ui.remove_from_list." }
E{ id = "ui.remove_character", en = "Remove Character", uk = "Прибрати персонажа", note = "Takes a character off the addon's list (ui.remove_from_list)." }
E{ id = "ui.test", en = "Test", uk = "Тест", note = "Button: try a sound, alert or look once." }
E{ id = "ui.any", en = "Any", uk = "Будь-які", note = "A filter value: no limit (будь-який, будь-яка by gender)." }
E{ id = "ui.keep", en = "Keep", uk = "Залишити", note = "Keep an item or a choice; not «лишити», «зберегти»." }
E{ id = "ui.resume", en = "Resume", uk = "Далі", note = "Go on after a pause; as ui.next." }
E{ id = "ui.compact_view", en = "Compact view", uk = "Стислий вигляд", note = "A denser list; not «компактно»." }
E{ id = "ui.hold_shift", en = "Hold Shift", uk = "Утримуйте Shift", note = "Hint: keep the key pressed." }
E{ id = "ui.mute_toggle", en = "Mute", uk = "Вимкнути звук", note = "Option: the addon plays no sound. Not ui.mute (silence one game sound)." }
E{ id = "ui.share", en = "Share", uk = "Поділитися", note = "Button: send a link or data to others. Mastercraft's recipe sharing toggle is prof.share." }
E{ id = "ui.no_matches", en = "No matches", uk = "Нічого не знайдено", note = "Empty search result." }
E{ id = "ui.dismiss", en = "Dismiss", uk = "Закрити", note = "Button: close a notice." }
E{ id = "ui.help", en = "Help", uk = "Довідка", note = "A help page or button; not «інфо»." }
E{ id = "ui.each", en = "Each", uk = "За шт.", note = "A price per item; not «за 1», «кожен»." }
E{ id = "ui.dismiss_row", en = "Dismiss", uk = "Прибрати", note = "Button: take a finished order off the list, not closing a notice (ui.dismiss). Mastercraft, 2026-12-23." }
