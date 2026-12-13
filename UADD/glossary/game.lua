-- UADD glossary: core game words (quest, NPC, item, zone, level...), factions, classes, races.
-- One line per meaning. Rules: docs/GLOSSARY.md.
local E = UADD.Glossary.Add

-- Core concepts
E{ id = "game.quest", en = { "Quest", "Quests" }, uk = "Завдання", note = "A quest (one or many: the Ukrainian word is the same). Also a tab or heading." }
E{ id = "game.quest_log", en = "Quest Log", uk = "Журнал завдань", note = "The game's quest log window." }
E{ id = "game.npc", en = { "NPC", "NPCs" }, uk = "НІП", note = "Non-player character (one or many). Our fixed short word: НІП." }
E{ id = "game.item", en = "Item", uk = "Предмет", note = "One thing in bags or loot." }
E{ id = "game.items", en = "Items", uk = "Предмети", note = "Many items; also a tab or heading." }
E{ id = "game.object", en = "Object", uk = "Об'єкт", note = "A clickable thing in the world: a chest, a sign, a plant. Not 'the goal' (game.objective)." }
E{ id = "game.objects", en = "Objects", uk = "Об'єкти", note = "Many world objects; also a tab or heading." }
E{ id = "game.objective", en = "Objective", uk = "Ціль", note = "One step a quest asks for (kill 10 boars). Careful: ціль is also 'target'." }
E{ id = "game.objectives", en = "Objectives", uk = "Цілі", note = "The steps of a quest; also a heading." }
E{ id = "game.zone", en = "Zone", uk = "Зона", note = "An area of the world map (Elwynn Forest). Zone names themselves come from UALLF." }
E{ id = "game.server_layer", en = "Layer", uk = "Лейер", note = "A copy of the server's world: players on another layer do not see you (LayerSwap). Owner's word, 2026-11-18, for now: keep it one term so it can be swapped. Not «шар»: that is a drawn map layer (map.layer)." }
E{ id = "game.mount", en = "Mount", uk = "Маунт", note = "A creature or machine you ride or fly on (LiteMount). The owner's word, 2026-11-20: маунт, маунта, маунти, маунтів, на маунті. Not «їздова тварина» (UALL Forever) or «верхове створіння» (ClassicUA): a mechanostrider is no animal. RareScanner's older texts still say «їздові тварини»." }
E{ id = "game.mount_summon", en = "Summon", uk = "Викликати", note = "Call a mount (LiteMount): «викликати маунта», animate accusative. lead's choice 2026-11-20." }
E{ id = "game.mount_family", en = "Family", uk = "Родина", note = "LiteMount: a group of mounts with one model (all mechanostriders). Not a pet family. lead's choice 2026-11-20." }
E{ id = "game.mount_journal", en = "mount journal", uk = "журнал маунтів", note = "The game's collection of mounts (Collections window). Leatrix Sounds, 2026-12-01." }
E{ id = "game.pet_journal", en = "pet journal", uk = "журнал вихованців", note = "The game's collection of pets (Collections window); a pet is game.pet. Leatrix Sounds, 2026-12-01." }
E{ id = "ui.pets_tab", en = "Pets", uk = "Пети", note = "Box-only short form for a tab of 5 letters (Leatrix Sounds); elsewhere a pet is game.pet «Вихованець». Also «Маунти й пети» (Mounts & Pets, 13 letters). Leatrix Sounds, 2026-12-01." }
E{ id = "game.aggro", en = "Aggro", uk = "Агро", note = "A creature turning to attack you; here the sound it makes then. Leatrix Sounds, 2026-12-01." }
E{ id = "sound.role_taunt", en = "Taunt", uk = "Насмішка", note = "A creature's taunting voice line (a sound role). Not the warrior spell. Leatrix Sounds, 2026-12-01." }
E{ id = "sound.role_stun", en = "Stun", uk = "Оглуш.", note = "A creature's stunned sound (a sound role); short form for a box of 7 letters, full «Оглушення». Leatrix Sounds, 2026-12-01." }
E{ id = "sound.role_charge", en = "Charge", uk = "Наскок", note = "A creature's charging sound (a sound role). Not the warrior spell. Leatrix Sounds, 2026-12-01." }
E{ id = "sound.role_battle_shout", en = "Battle shout", uk = "Бойовий клич", note = "A creature's battle shout sound (a sound role). Leatrix Sounds, 2026-12-01." }
E{ id = "game.mount_flag", en = "Flag", uk = "Прапор", note = "LiteMount: a tag on a mount (Fly, Swim, Favorite). Not Questie's bit flags («Прапорці»). lead's choice 2026-11-20." }
E{ id = "game.level", en = "Level", uk = "Рівень", note = "Character, NPC or quest level (a number). Not sound volume." }
E{ id = "game.level_n", en = "Level %s", uk = "Рівень %s", note = "Level with its number." }
E{ id = "game.item_level", en = "Item Level", uk = "Рівень предмета", note = "An item's level (a number): a heading, a search range, a tooltip line. A narrow column header: game.item_level_short." }
E{ id = "game.item_level_short", en = "Item Level", uk = "Рівень", note = "Short form for a narrow column header (Auctionator's result lists: the column is about items); the full form is game.item_level." }
E{ id = "game.experience", en = "Experience", uk = "Досвід", note = "Experience points (XP)." }
E{ id = "game.reputation", en = "Reputation", uk = "Репутація", note = "Standing with a faction." }
E{ id = "game.health", en = "Health", uk = "Здоров'я", note = "Hit points of a character or NPC." }
E{ id = "game.spell", en = { "Spell", "Spells" }, uk = "Закляття", note = "A spell or ability you cast (one or many: same word). UALL's word (about 1190 uses against 12 of «заклинання»)." }
E{ id = "game.cooldown", en = "Cooldown", uk = "Перезарядка", note = "The wait before a spell or item can be used again." }
E{ id = "game.class", en = "Class", uk = "Клас", note = "Character class (warrior, mage...). Also a category of class quests." }
E{ id = "game.group", en = { "Group", "Party" }, uk = "Група", note = "A party of up to five players; a group quest tag; the party chat channel." }
E{ id = "game.raid", en = "Raid", uk = "Рейд", note = "A big group, a raid instance, a raid quest tag." }
E{ id = "game.dungeon", en = { "Dungeon", "Dungeons" }, uk = "Підземелля", note = "Five-player instance (one or many: same word); a dungeon quest tag." }
E{ id = "game.instance", en = "Instance", uk = "Підземелля", note = "A private copy of a dungeon or raid." }
E{ id = "game.scenario", en = "Scenario", uk = "Сценарій", note = "Scenario: a short instanced story for a few players." }
E{ id = "game.scenarios", en = "Scenarios", uk = "Сценарії", note = "Many scenarios; a category." }
E{ id = "game.battlegrounds", en = "Battlegrounds", uk = "Поля бою", note = "PvP battlegrounds; a category." }
E{ id = "game.pvp", en = "PvP", uk = "ПвП", note = "Player against player (Комплекти ПвП). Owner's choice 2026-11-23, OneForAll; Latin PvP is banned there." }
E{ id = "game.achievements", en = "Achievements", uk = "Досягнення", note = "Achievements; also a tab or heading." }
E{ id = "game.professions", en = "Professions", uk = "Професії", note = "Trade skills; a category or heading." }
E{ id = "game.recipes", en = "Recipes", uk = "Рецепти", note = "Profession recipes (patterns, plans, formulas)." }
E{ id = "game.event", en = "Event", uk = "Подія", note = "A world or holiday event; an event quest tag." }
E{ id = "game.events", en = "Events", uk = "Події", note = "Many world or holiday events; a category." }
E{ id = "game.map", en = "Map", uk = "Карта", note = "The world map; also the map settings tab." }
E{ id = "game.world_map", en = "World Map", uk = "Карта світу", note = "The game's world map window." }
E{ id = "game.minimap", en = "Minimap", uk = "Мінікарта", note = "The small round map; also the minimap settings tab. Owner chose мінікарта over мінімапа (2026-11-13)." }
E{ id = "game.nameplates", en = "Nameplates", uk = "Таблички імен", note = "The name bars over units' heads." }
E{ id = "game.battle_pets", en = "Battle Pets", uk = "Бойові вихованці", note = "Pet battle pets; a category." }
E{ id = "game.pet_battle", en = "Pet Battle", uk = "Битва вихованців", note = "A pet battle; an event or quest type." }

-- Factions
E{ id = "game.alliance", en = "Alliance", uk = "Альянс", note = "The Alliance faction." }
E{ id = "game.horde", en = "Horde", uk = "Орда", note = "The Horde faction." }
E{ id = "game.neutral", en = "Neutral", uk = "Нейтральний", note = "Neither Alliance nor Horde (a neutral boat or zeppelin route, a neutral town); not the reputation standing rep.neutral. OpenMap, 2026-11-28." }

-- Classes
E{ id = "class.warrior", en = "Warrior", uk = "Воїн", note = "Class name." }
E{ id = "class.paladin", en = "Paladin", uk = "Паладин", note = "Class name." }
E{ id = "class.shaman", en = "Shaman", uk = "Шаман", note = "Class name." }
E{ id = "class.rogue", en = "Rogue", uk = "Розбійник", note = "Class name." }
E{ id = "class.mage", en = "Mage", uk = "Маг", note = "Class name." }
E{ id = "class.druid", en = "Druid", uk = "Друїд", note = "Class name." }
E{ id = "class.priest", en = "Priest", uk = "Жрець", note = "Class name." }
E{ id = "class.hunter", en = "Hunter", uk = "Мисливець", note = "Class name." }
E{ id = "class.warlock", en = "Warlock", uk = "Чорнокнижник", note = "Class name." }
E{ id = "class.death_knight", en = "Death Knight", uk = "Лицар смерті", note = "Class name." }
E{ id = "class.monk", en = "Monk", uk = "Монах", note = "Class name." }

-- Playable races (the race name, not the male/female voice names)
E{ id = "race.human", en = "Human", uk = "Людина", note = "Race name." }
E{ id = "race.orc", en = "Orc", uk = "Орк", note = "Race name." }
E{ id = "race.dwarf", en = "Dwarf", uk = "Дворф", note = "Race name." }
E{ id = "race.night_elf", en = "Night Elf", uk = "Нічний ельф", note = "Race name." }
E{ id = "race.undead", en = "Undead", uk = "Нежить", note = "Race name (the Forsaken)." }
E{ id = "race.tauren", en = "Tauren", uk = "Таурен", note = "Race name." }
E{ id = "race.gnome", en = "Gnome", uk = "Гном", note = "Race name." }
E{ id = "race.troll", en = "Troll", uk = "Троль", note = "Race name." }
E{ id = "race.goblin", en = "Goblin", uk = "Гоблін", note = "Race name." }
E{ id = "race.draenei", en = "Draenei", uk = "Дреней", note = "Race name." }
E{ id = "race.blood_elf", en = "Blood Elf", uk = "Ельф крові", note = "Race name." }
E{ id = "race.worgen", en = "Worgen", uk = "Ворген", note = "Race name." }
E{ id = "race.pandaren", en = "Pandaren", uk = "Пандарен", note = "Race name." }
E{ id = "creature.elemental", en = "Elemental", uk = "Елементаль", note = "A kind of creature (an NPC's kind in Attune). Other sense: the shaman's spec, spec.elemental «Стихії». 2026-12-02." }

-- Attunes, standings, roles, NPC ranks (first used by UADD_Attune)
E{ id = "game.attunement", en = "Attunement", uk = "Допуск", note = "Access to a raid or dungeon earned by a quest chain; one chain in Attune." }
E{ id = "game.attunements", en = { "Attunes", "Attunements" }, uk = "Допуски", note = "Many attunements; a list title or column." }
E{ id = "game.attuned", en = "Attuned", uk = "Виконано", note = "State: the character has the attunement (a status column or tip); Attune and OneForAll. Lead 2026-12-05." }
E{ id = "game.step", en = "Step", uk = "Крок", note = "One step of a quest chain or attunement." }
E{ id = "game.character", en = "Character", uk = "Персонаж", note = "One of the player's characters; a column header." }
E{ id = "game.characters", en = "Characters", uk = "Персонажі", note = "Many characters; a list title." }
E{ id = "game.alt", en = "Alt", uk = "Альт", note = "A player's second (alternative) character." }
E{ id = "game.main_character", en = "Main", uk = "Основний", note = "A player's main character (a status label), not 'main menu'." }
E{ id = "rep.honored", en = "Honored", uk = "Почесний", note = "Reputation standing; feminine Почесна. ClassicUA's word (2026-11-29; ClassicUA before UALL Forever, whose word is banned in test_banned_words)." }
E{ id = "rep.revered", en = "Revered", uk = "Шанований", note = "Reputation standing; feminine Шанована. ClassicUA's word (2026-11-29). Before that it was Honored: check old texts by meaning." }
E{ id = "rep.exalted", en = "Exalted", uk = "Возвеличений", note = "Reputation standing; feminine Возвеличена. ClassicUA's word (2026-11-29; UALL Forever's is banned)." }
E{ id = "rep.hated", en = "Hated", uk = "Ненависний", note = "Reputation standing; feminine Ненависна by the player's sex. ClassicUA's word (2026-11-29; UALL Forever's is banned)." }
E{ id = "rep.hostile", en = "Hostile", uk = "Ворожий", note = "Reputation standing; feminine Ворожа. ClassicUA and UALL Forever agree." }
E{ id = "rep.unfriendly", en = "Unfriendly", uk = "Недружній", note = "Reputation standing; feminine Недружня. ClassicUA's word (2026-11-29; UALL Forever's is banned)." }
E{ id = "rep.neutral", en = "Neutral", uk = "Нейтральний", note = "Reputation standing; feminine Нейтральна. UALL Forever's Factions.lua." }
E{ id = "rep.friendly", en = "Friendly", uk = "Дружній", note = "Reputation standing; feminine Дружня. UALL Forever's Factions.lua." }
E{ id = "npc.rank_tag_elite", en = "elite", uk = "елітний", note = "NPC rank in brackets after a name in a drop line ('Name (elite), level 21'). An adjective: UALL Forever's NpcHooks RANK, ClassicUA's ELITE. Before a kind word it is npc.rank_elite «еліта» (Mastercraft, 2026-11-28)." }
E{ id = "npc.rank_tag_rare", en = "rare", uk = "рідкісний", note = "NPC rank in brackets after a name; UALL Forever's NpcHooks RANK." }
E{ id = "npc.rank_tag_rare_elite", en = "rare elite", uk = "рідкісний елітний", note = "NPC rank in brackets after a name; UALL Forever's NpcHooks RANK. Before a kind word: npc.rank_rare_elite." }
E{ id = "npc.rank_tag_boss", en = "boss", uk = "бос", note = "NPC rank in brackets after a name; lower case like the others. npc.rank_boss is the capitalised label." }
E{ id = "drop.few_reports", en = "few reports", uk = "мало звітів", note = "In place of a drop chance when too few players reported it (Mastercraft). Ours, 2026-11-28." }
E{ id = "ui.formerly", en = "formerly", uk = "раніше", note = "Before an addon's old name in brackets (Mastercraft credits). Ours, 2026-11-28." }
E{ id = "role.tank", en = "Tank", uk = "Танк", note = "Group role that takes the hits." }
E{ id = "role.healer", en = "Healer", uk = "Цілитель", note = "Group role that heals." }
E{ id = "role.melee_dps", en = "Melee DPS", uk = "Ближній бій", note = "Group role: damage dealer in melee; short form for narrow columns." }
E{ id = "role.ranged_dps", en = "Ranged DPS", uk = "Дальній бій", note = "Group role: damage dealer at range; short form for narrow columns." }
E{ id = "npc.rank_elite", en = "Elite", uk = "еліта", note = "NPC rank before the creature kind. A noun, so it has no gender and reads right next to any kind word: 'Рівень 60 еліта Людина'. A quest tag is quest.tag_elite." }
E{ id = "npc.rank_rare_elite", en = "Rare Elite", uk = "рідкісна еліта", note = "NPC rank before the creature kind (Attune). Noun, no gender, like npc.rank_elite. A map filter label is map.filter_rare_elite." }
E{ id = "map.filter_rare_elite", en = "Rare Elite", uk = "Рідкісний елітний", note = "Map filter label for rare elite NPCs (OpenMap); an adjective, read as a type of NPC. An NPC rank before a kind word is npc.rank_rare_elite." }
E{ id = "map.filter_rare", en = "Rare", uk = "Рідкісний", note = "Map filter label for rare NPCs (OpenMap). Not item quality (gear.quality_rare)." }
E{ id = "step.interact", en = "Interact", uk = "Взаємодіяти", note = "Attune step type; a verb like the other step types (Убити, Взяти, Здати). Questie's icon name is icon.interact." }
E{ id = "icon.interact", en = "Interact", uk = "Взаємодія", note = "Name of the Questie map icon for objectives where you interact with an object or NPC; a noun like 'Розмова'. A step type is step.interact." }
E{ id = "npc.rank_boss", en = "Boss", uk = "Бос", note = "NPC rank: a dungeon or raid boss." }
E{ id = "ui.survey", en = "Survey", uk = "Опитування", note = "Asking guild or group members for their progress; a button or tab." }

-- PvP (first used by Dungeon Journal 2.1.7's PvP page, 2026-11-28)
E{ id = "pvp.honor", en = "Honor", uk = "Честь", note = "PvP honor points. UALL Forever's word (UALLF/UI.lua)." }
E{ id = "pvp.marks_of_honor", en = "Marks of Honor", uk = "Відзнаки честі", note = "Battleground tokens. ClassicUA's item names (Відзнака честі ...)." }
E{ id = "pvp.insignia", en = "Insignia", uk = "відзнака", note = "PvP trinket that breaks control; ClassicUA's and UALL Forever's word. Not pvp.marks_of_honor." }
E{ id = "pvp.rank", en = "Rank", uk = "Ранг", note = "PvP rank (Rank 10). Same word as game.spell_rank, another meaning." }
E{ id = "pvp.season", en = "Season", uk = "Сезон", note = "PvP season, shown «Сезон 1». Dungeon Journal PvP (2026-11-29)." }
E{ id = "pvp.rank_line", en = "Rank %s - %s", uk = "Ранг %s — %s", note = "PvP rank line: number, then the title. UALL Forever's pattern; Dungeon Journal PvP (2026-11-29)." }
E{ id = "pvp.rank_points", en = "Rank Points", uk = "Очки рангу", note = "Points that move a PvP rank. UALL Forever's words." }
E{ id = "pvp.premier", en = "Premier", uk = "Добірне", note = "Premier PvP gear (rare level-55 items for Honor). UALL Forever's word for its Premier items («Добірні ...»); Dungeon Journal 2026-11-29." }
E{ id = "pvp.legacy_points", en = "Legacy Points", uk = "Очки спадщини", note = "Forever's PvP Legacy Points. No source has them: ours (2026-11-29), like pvp.rank_points." }
E{ id = "pet.diet", en = "Meat, Fish, Raw Fish, Fruit, Fungus, Bread, Cheese", uk = "М'ясо, Риба, Сира риба, Фрукти, Гриби, Хліб, Сир", note = "Hunter pet diets (OneForAll). No source has them: ours (2026-11-29)." }
E{ id = "npc.quartermaster", en = "Quartermaster", uk = "Інтендант", note = "NPC that sells for honor or reputation; already used in Dungeon Journal's strings_systems.lua." }

-- Words first picked for one addon (Mastercraft, What's Training?, Speedy AutoLoot, OneForAll, Road to Sixty): addons.lua
E{ id = "game.battleground", en = "Battleground", uk = "Поле бою", note = "One PvP battleground (plural: game.battlegrounds, «Поля бою»). OpenMap, Dungeon Journal, Road to Sixty, 2026-12-01." }
-- Leatrix Plus, 2026-12-01
E{ id = "game.release_spirit", en = { "Release Spirit", "release spirit" }, uk = "Покинути тіло", note = "The button after death (verb: покинути тіло, покиньте тіло). UALL Forever's word (UALLF/UI.lua); never «звільнити дух». Leatrix Plus, 2026-12-01." }
E{ id = "game.gossip", en = "Gossip Options", uk = "Розмова", note = "An NPC's talk window and its options (варіант розмови, вікно розмови). UALL Forever's «Варіанти розмови»; not «діалог». Leatrix Plus, 2026-12-01." }
E{ id = "game.dungeon_finder", en = "Dungeon Finder", uk = "Пошук підземелля", note = "The game's tool that queues for a dungeon. UALL Forever's word. Leatrix Plus, 2026-12-01." }
E{ id = "game.toy", en = { "Toy", "Toys" }, uk = "Іграшка", note = "A collectible toy item (many: іграшки). UALL Forever's «Скриня іграшок». Leatrix Plus, 2026-12-01." }
E{ id = "game.collected", en = { "Collected", "Not collected" }, uk = "Зібрано", note = "State of a collectible you own (Не зібрано: you do not). A status word, no gender. Leatrix Plus, 2026-12-01." }
E{ id = "game.guild_ranks", en = { "Guild Rank", "Guild Ranks", "guild ranks" }, uk = "Ранги гільдії", note = "A member's rank in a guild. UALL Forever's «Ранги гільдії». Not prof.rank_* nor pvp.rank. Leatrix Plus, 2026-12-01." }
E{ id = "pvp.honorable_kills", en = { "Honorable Kills", "honorable kills" }, uk = "Почесні вбивства", note = "PvP kills that give honor. UALL Forever's word. Leatrix Plus, 2026-12-01." }
E{ id = "game.connected_realms", en = { "Connected realms", "realms connected" }, uk = "Пов'язані реалми", note = "Realms joined into one world; realm itself is game.realm («реалм»). Ours. Leatrix Plus, 2026-12-01." }
E{ id = "game.sleeping_bag", en = { "Sleeping Bag", "sleeping bag" }, uk = "спальний мішок", note = "The game's sleeping bag (у спальному мішку). LayerSwap, Dungeon Journal, 2026-12-01." }
-- EllesmereUI words, lead's choice 2026-12-04 (here: addons.lua is at its size budget)
E{ id = "ui.glow", en = { "Glow", "Glows" }, uk = "Сяйво", note = "A light drawn around a button or icon (many: сяйва, gen. pl. сяйв; the tab «Сяйва»). EllesmereUI." }
E{ id = "ui.template", en = "Template", uk = "Шаблон", note = "A base look other items copy (the glow template). EllesmereUI." }
E{ id = "ui.patch_notes", en = "Patch Notes", uk = "Список змін", note = "The menu entry that opens an addon's news window; the window itself stays English (lesson 43). EllesmereUI." }
E{ id = "ui.gamepad", en = "Gamepad", uk = "Геймпад", note = "A game controller; the word Controller is «контролер». EllesmereUI." }
E{ id = "ui.stripes", en = "Stripes", uk = "Смужки", note = "A texture pattern; not ui.status_bar «Смуга» (a bar that fills). EllesmereUI." }
E{ id = "game.forces", en = "Forces", uk = "Ворожі сили", note = "The enemy forces count of a Mythic+ run («Смуга ворожих сил»). EllesmereUI." }
E{ id = "ui.breakdown", en = "Breakdown", uk = "Деталізація", note = "A damage meter's detail view («Смуга деталізації»). EllesmereUI." }
E{ id = "ui.number_smart", en = "Smart (3 Digits)", uk = "Розумний (3 цифри)", note = "A number format choice next to «Стандартний». EllesmereUI." }
E{ id = "ui.decimals", en = "Decimals", uk = "Знаки після коми", note = "Digits after the decimal point («1 знак після коми», «2 знаки після коми»). EllesmereUI." }
E{ id = "ui.slug", en = "Slug", uk = "Slug", note = "A font outline technique's name, kept as it is. EllesmereUI." }
E{ id = "ui.letter_case", en = "Letter Case", uk = "Регістр літер", note = "Upper or lower case of a text. EllesmereUI." }
E{ id = "ui.client_language", en = "Client Language", uk = "Мова клієнта", note = "The language the game client runs in. EllesmereUI." }
E{ id = "ui.dragonriding", en = "Dragonriding", uk = "Небесна їзда", note = "Flying on a dragon mount with its own speed bar (UALL Forever's word, as for Skyriding). EllesmereUI." }

-- Shared picks (lead, 2026-12-05)
E{ id = "game.abilities", en = "Abilities", uk = "Здібності", note = "A list of what a unit can do. UALL Forever's «Здібності»; a hunter pet's single ability stays game.pet_ability «Вміння». Lead 2026-12-05." }
E{ id = "game.hearthstone", en = "Hearthstone", uk = "Камінь повернення", note = "The item as a label or setting (OpenMap, Mastercraft, EllesmereUI); not travel.hearth (uses, said without the item). Lead 2026-12-05." }
E{ id = "game.campfire", en = "Campfire", uk = "Багаття", note = "A campfire in the world (ForeverXP Bar rested bonus). Lead 2026-12-05." }
E{ id = "game.gold", en = "Gold", uk = "Золото", note = "Money (a label or a cost). Lead 2026-12-05, Attune." }
E{ id = "game.fatigue", en = "Fatigue", uk = "Втома", note = "Deep-water fatigue (its timer bar; UALL Forever labels the bar «Виснаження»). EllesmereUI, GTFO, 2026-12-12." }
E{ id = "game.drowning", en = "Drowning", uk = "Утоплення", note = "Out of breath under water (the Breath bar = Подих, UALL Forever). GTFO, 2026-12-12." }
