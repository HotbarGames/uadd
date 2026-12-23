-- UADD glossary: words first needed by the Pawn module (UADD_Pawn): item value scales, stat weights,
-- upgrades, gems and sockets, and the item stats Pawn lists. Stat names are UALL Forever's where it has them.
-- One line per meaning. Rules: docs/GLOSSARY.md.
local E = UADD.Glossary.Add

-- Pawn's own ideas (lead's proposal, 2026-11-20; the owner may change them)
E{ id = "gear.scale", en = "Scale", uk = "Шкала", note = "Pawn: a set of stat weights that gives an item a value. Not the window size («масштаб», UALL's word for UI scale)." }
E{ id = "gear.stat_weight", en = { "Stat weight", "Weight" }, uk = "Вага характеристики", note = "Pawn: how much one point of a stat is worth in a scale (the tab: «Вага»)." }
E{ id = "gear.upgrade", en = "Upgrade", uk = "Покращення", note = "An item better than the one you wear (UALL's word)." }
E{ id = "gear.gem", en = { "Gem", "Gems" }, uk = "Самоцвіт", note = "A gem for an item's socket (many: самоцвіти, UALL's word)." }
E{ id = "gear.socket", en = "Socket", uk = "Гніздо", note = "A slot on an item that holds a gem (many: гнізда)." }
E{ id = "gear.equipment_slot", en = "Equipment Slot", uk = "Слот спорядження", note = "Where one piece of gear is worn (head, trinket 1, ...; many: слоти). As GearQuest, OneForAll, Pawn, LiteMount say it. A bag's place is «комірка» (game.bag_slot). Lead 2026-12-05." }
E{ id = "gear.enchant", en = "Enchant", uk = "Зачарування", note = "An enchantment on an item. Not the profession (prof.enchanting «Накладання чарів», owner 2026-11-20)." }
E{ id = "gear.advisor", en = "Advisor", uk = "Порадник", note = "Pawn: the part that marks upgrades in loot, bags and quest rewards." }
E{ id = "gear.stats", en = "Stats", uk = "Характеристики", note = "An item's or a character's stats, together (UALL's word)." }

-- More item stats (UALL Forever's words; the first ones are in journal.lua, stat.*)
E{ id = "stat.armor", en = "Armor", uk = "Броня", note = "Item stat: the armor value. Not the gear kind (gear.armor)." }
E{ id = "stat.spell_power", en = "Spell Power", uk = "Сила заклять", note = "Item stat." }
E{ id = "stat.ranged_attack_power", en = "Ranged Attack Power", uk = "Сила дальнього бою", note = "Item stat." }
E{ id = "stat.haste", en = "Haste", uk = "Поспіх", note = "Item stat." }
E{ id = "stat.expertise", en = "Expertise", uk = "Вправність", note = "Item stat." }
E{ id = "stat.mastery", en = "Mastery", uk = "Майстерність", note = "Item stat." }
E{ id = "stat.versatility", en = "Versatility", uk = "Універсальність", note = "Item stat." }
E{ id = "stat.defense", en = "Defense", uk = "Захист", note = "Item stat (Classic tanks)." }
E{ id = "stat.dodge", en = "Dodge", uk = "Ухиляння", note = "Item stat." }
E{ id = "stat.parry", en = "Parry", uk = "Парирування", note = "Item stat." }
E{ id = "stat.block_chance", en = "Block Chance", uk = "Шанс блокування", note = "Item stat." }
E{ id = "stat.spell_penetration", en = "Spell Penetration", uk = "Проникнення чарів", note = "Item stat." }
E{ id = "stat.movement_speed", en = "Movement Speed", uk = "Швидкість пересування", note = "Item stat." }
E{ id = "stat.mp5", en = "Mana per 5 sec.", uk = "Мана за 5 сек.", note = "Item stat: mana back every 5 seconds." }
-- Stat groups first needed by AutoPotion 4.1.1 (lead's choice, 2026-11-21)
E{ id = "stat.primary", en = "Primary Stat", uk = "Основна характеристика", note = "The class's main stat (strength, agility or intellect). AutoPotion, 2026-11-21." }
E{ id = "stat.health_regen", en = "Health Regen", uk = "Відновлення здоров'я", note = "Health back over time. AutoPotion, 2026-11-21." }
E{ id = "stat.mana_regen", en = "Mana Regen", uk = "Відновлення мани", note = "Mana back over time. AutoPotion, 2026-11-21." }
E{ id = "stat.armor_penetration", en = "Armor Penetration", uk = "Пробиття броні", note = "Item stat. AutoPotion, 2026-11-21." }
E{ id = "stat.resistance", en = "Resistance", uk = "Опір", note = "One resistance to a spell school (many: game.resistances «Опори»). AutoPotion, 2026-11-21." }

-- GearQuest Forever's own features (lead's choices 2026-11-23)
E{ id = "game.spec", en = { "Spec", "spec" }, uk = "спеціалізація", note = "A talent spec of a class. lead's choice 2026-11-23, GearQuest Forever." }
E{ id = "gear.guide", en = "Guide", uk = "Гід", note = "GearQuest's talking guide that shows the way (a person: гіда, гіду). Not prof.guide. lead's choice 2026-11-23, GearQuest Forever." }
E{ id = "gear.hunt", en = { "Hunt", "hunt" }, uk = "Полювання", note = "GearQuest's tracked search for one item. lead's choice 2026-11-23, GearQuest Forever." }
E{ id = "gear.log", en = "Log", uk = "Журнал", note = "GearQuest's main window (its log of gear). lead's choice 2026-11-23, GearQuest Forever." }
E{ id = "gear.simulator", en = "Simulator", uk = "Симулятор", note = "GearQuest's tab that tries gear on. lead's choice 2026-11-23, GearQuest Forever." }
E{ id = "gear.score", en = "Score", uk = "Оцінка", note = "An item's number for your spec in GearQuest. lead's choice 2026-11-23, GearQuest Forever." }
E{ id = "gear.active_spec", en = "active spec", uk = "вибрана спеціалізація", note = "The spec the player has on now, in GearQuest's score line: «%s (вибрана спеціалізація): %s». lead's choice 2026-11-29. A spec name comes only from the sources (UADD.UALL.Text); a source word in another sense keeps its lines English (NO_WORD), or takes a spec.* word (SENSE)." }
E{ id = "spec.frost", en = "Frost", uk = "Мороз", note = "The mage's Frost spec (a talent tree), in GearQuest's and Pawn's spec lines: UALL Forever's spec word (UI.lua, UALL Forever 1.0.20). The route gives ClassicUA's spell «Іній» (another sense), and ClassicUA has no spec word. Same word as the school (school.frost), another meaning. 2026-11-29." }
E{ id = "spec.battle_mage", en = "Battle Mage", uk = "Бойовий маг", note = "GearQuest's own mage set, in labels «Бойовий маг (Мороз)»: ClassicUA's «бойовий маг» (NPC names), capital first as a label; UALL Forever writes «Бойовий Маг». 2026-11-29." }
E{ id = "gear.rank_for_level", en = "rank for your level", uk = "ранг для вашого рівня", note = "GearQuest's line «%s: ранг #%d для вашого рівня»: where an item stands among items for the player's level. lead's choice 2026-11-29." }
E{ id = "gear.unranked", en = "not ranked for your level", uk = "не входить у рейтинг для вашого рівня", note = "GearQuest: the item is not in the list for the player's level. lead's choice 2026-11-29." }
E{ id = "gear.bis", en = "BiS", uk = "БіС", note = "Best in slot: the best item for a slot (Список БіС). Owner's choice 2026-11-23, OneForAll; Latin BiS is banned there." }

-- Item quality and binding (game words; first needed by Simple Item Level, 2026-11-23)
E{ id = "gear.quality_poor", en = "Poor", uk = "Жалюгідний", note = "Item quality 0, grey (UALL Forever's word)." }
E{ id = "gear.quality_common", en = "Common", uk = "Звичайний", note = "Item quality 1, white (UALL Forever's word)." }
E{ id = "gear.quality_uncommon", en = "Uncommon", uk = "Незвичайний", note = "Item quality 2, green (UALL Forever's word)." }
E{ id = "gear.quality_rare", en = "Rare", uk = "Рідкісний", note = "Item quality 3, blue (UALL Forever's word). Not a rare mob (rare.*)." }
E{ id = "gear.quality_epic", en = "Epic", uk = "Епічний", note = "Item quality 4, purple (UALL Forever's word)." }
E{ id = "gear.quality_legendary", en = "Legendary", uk = "Легендарний", note = "Item quality 5, orange. Not the quest tag (quest.tag_legendary «Легендарне»)." }
E{ id = "gear.quality_artifact", en = "Artifact", uk = "Артефакт", note = "Item quality 6 (UALL Forever's word)." }
E{ id = "gear.quality_heirloom", en = "Heirloom", uk = "Реліквія роду", note = "Item quality 7 (UALL Forever's word)." }
E{ id = "gear.soulbound", en = "Soulbound", uk = "Персональний", note = "An item bound to you (ClassicUA's ITEM_SOULBOUND; UALL Forever says «Прив'язаний до душі»: ClassicUA's word first, owner 2026-11-20)." }
E{ id = "gear.gear", en = "Gear", uk = "Спорядження", note = "Road to Sixty: the Gear tab (what you wear). Same word as UALL Forever's gear, 2026-12-01." }
E{ id = "gear.equipment", en = "Equipment", uk = "Спорядження", note = "What a character wears (EllesmereUI). Workout gear in the fitness modules is «Інвентар» (word_allow SENSE), 2026-12-15." }
-- Leatrix Plus, 2026-12-01
E{ id = "gear.appearance", en = { "Appearance", "Appearances" }, uk = "Вигляд", note = "How one piece of gear looks (a transmog look; many: вигляди). UALL Forever's word. Not ui.appearance (a settings group). Leatrix Plus, 2026-12-01." }
E{ id = "gear.transmogrification", en = { "Transmogrify", "Transmogrification" }, uk = "Трансмогрифікація", note = "Changing how gear looks. UALL Forever's word. Leatrix Plus, 2026-12-01." }
E{ id = "gear.outfit", en = { "Outfit", "Outfits" }, uk = "Вбрання", note = "A saved look of worn gear (many: вбрання). UALL Forever's word; not «образ» (that is one appearance). Not gear.equipment_set. Leatrix Plus, 2026-12-01." }
E{ id = "gear.equipment_set", en = { "gear set", "Gear set", "gear sets" }, uk = "набір спорядження", note = "A saved set of worn gear (many: набори спорядження). Mastercraft Angler page, 2026-12-01." }
E{ id = "gear.bis_list", en = { "BiS list", "BiS lists" }, uk = "Список БіС", note = "A list of the best items per slot for a spec (many: Списки БіС). Built on gear.bis. OneForAll, 2026-12-02." }
E{ id = "spec.all", en = { "all specs", "All Specs" }, uk = "усі спеціалізації", note = "Every spec of a class («Воїн (усі спеціалізації)»). UALL Forever's word. OneForAll, 2026-12-02." }
E{ id = "spec.affliction", en = "Affliction", uk = "Гноблення", note = "The warlock's Affliction spec. UALL Forever's spec word (it also has «Лихо» for the spell school sense). OneForAll, 2026-12-02." }
E{ id = "spec.elemental", en = "Elemental", uk = "Стихії", note = "The shaman's Elemental spec. UALL Forever's spec word (not «Елементарне», its other sense). OneForAll, 2026-12-02." }
E{ id = "gear.pre_bis", en = "Pre-BiS", uk = "Пре-БіС", note = "Gear that is good before the best in slot (gear.bis). AtlasLoot, 2026-12-12." }
E{ id = "gear.equip_level", en = "Equip level", uk = "Рівень екіпірування", note = "The level needed to wear an item. AtlasLoot, 2026-12-12." }
E{ id = "gear.set_item", en = "Set item", uk = "Предмет комплекту", note = "One piece of a gear set. AtlasLoot, 2026-12-12." }
E{ id = "gear.sets", en = "Sets", uk = "Комплекти", note = "Armor sets as a heading. AtlasLoot, 2026-12-12." }
E{ id = "gear.dungeon_sets", en = "Dungeon Sets", uk = "Комплекти підземель", note = "Armor sets from dungeons (game.tier_sets is the tier kind). AtlasLoot, 2026-12-12." }
E{ id = "gear.class_sets", en = "Class Sets", uk = "Класові комплекти", note = "Armor sets of one class. AtlasLoot, 2026-12-12." }
E{ id = "gear.raid_sets", en = "Raid Sets", uk = "Рейдові комплекти", note = "Armor sets from raids. AtlasLoot, 2026-12-12." }
E{ id = "gear.non_set", en = "Non Set", uk = "Поза комплектом", note = "Items that belong to no set. AtlasLoot, 2026-12-12." }
E{ id = "gear.tabards", en = { "Tabards", "Tabard" }, uk = "Табарди", note = "Cosmetic chest pieces (many: табарди). AtlasLoot, 2026-12-12." }
E{ id = "gear.unobtainable", en = "Unobtainable", uk = "Недоступне", note = "An item that can no longer be got (rare.unobtained is 'not got yet'). AtlasLoot, 2026-12-12." }
E{ id = "gear.tokens", en = "tokens", uk = "жетони", note = "Items traded for gear; not game currencies. AtlasLoot, 2026-12-12." }
E{ id = "gear.companion", en = "Companion", uk = "Компаньйон", note = "A companion pet. AtlasLoot, 2026-12-12." }
E{ id = "gear.index_score", en = "GearQuest Index Score", uk = "Індекс оцінки GearQuest", note = "GearQuest Forever: the average of worn slots out of 100, 2026-12-23." }
