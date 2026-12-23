-- UADD glossary: town services (NPC roles), what vendors sell, holidays and world events, auction house words.
-- One line per meaning. Rules: docs/GLOSSARY.md.
local E = UADD.Glossary.Add

-- Town services: NPC roles and service objects
E{ id = "npc.townsfolk", en = "Townsfolk", uk = "Міські служби", note = "All town service NPCs together (bank, inn, trainers); a map filter." }
E{ id = "npc.auctioneer", en = "Auctioneer", uk = "Аукціоніст", note = "NPC role: auction house." }
E{ id = "npc.banker", en = "Banker", uk = "Банкір", note = "NPC role: bank." }
E{ id = "npc.battlemaster", en = "Battlemaster", uk = "Розпорядник битв", note = "NPC role: queues for battlegrounds." }
E{ id = "npc.flight_master", en = "Flight Master", uk = "Майстер польотів", note = "NPC role: flight paths." }
E{ id = "npc.innkeeper", en = "Innkeeper", uk = "Корчмар", note = "NPC role: inn, hearthstone." }
E{ id = "npc.spirit_healer", en = "Spirit Healer", uk = "Цілитель душ", note = "NPC role: brings a dead player back at the graveyard." }
E{ id = "npc.stable_master", en = "Stable Master", uk = "Конюх", note = "NPC role: keeps hunter pets." }
E{ id = "npc.vendor", en = "Vendor", uk = "Торговець", note = "NPC who sells things." }
E{ id = "npc.vendors", en = "Vendors", uk = "Торговці", note = "Many vendors; a heading." }
E{ id = "npc.weapon_master", en = "Weapon Master", uk = "Майстер зброї", note = "NPC role: teaches weapon skills." }
E{ id = "npc.transmogrifier", en = "Transmogrifier", uk = "Трансмогрифікатор", note = "NPC role: changes how gear looks." }
E{ id = "npc.arcane_reforger", en = "Arcane Reforger", uk = "Таємний перековувач", note = "NPC role: reforging." }
E{ id = "npc.barber", en = "Barber", uk = "Перукар", note = "NPC role: barber shop." }
E{ id = "obj.mailbox", en = "Mailbox", uk = "Поштова скринька", note = "World object: the mailbox." }
E{ id = "obj.meeting_stone", en = "Meeting Stone", uk = "Камінь зустрічей", note = "World object at a dungeon entrance." }
E{ id = "obj.meeting_stones", en = "Meeting Stones", uk = "Камені зустрічей", note = "Many meeting stones; a map filter." }
-- Profession stations (Questie 12.12 map filters): ClassicUA's object and zone words, first letter capital;
-- UALL Forever says the same, except Moonwell («Місячна криниця» in its UI, «Місячний Колодязь» in its World).
E{ id = "obj.anvil", en = "Anvil", uk = "Ковадло", note = "World object: a smith's anvil. ClassicUA and UALL Forever." }
E{ id = "obj.forge", en = "Forge", uk = "Кузня", note = "World object: a smith's forge. ClassicUA and UALL Forever." }
E{ id = "obj.alchemy_lab", en = "Alchemy Lab", uk = "Алхімічна лабораторія", note = "World object for some alchemy recipes. ClassicUA and UALL Forever." }
E{ id = "obj.moonwell", en = "Moonwell", uk = "Місячний колодязь", note = "Night elf moonwell, a station for some recipes. ClassicUA's word." }

-- What a vendor sells (vendor type). Nouns, not actions: "Drink" is drinks for sale, not "to drink".
E{ id = "vendor.ammo", en = { "Ammo", "Ammunition" }, uk = "Набої", note = "Vendor type: arrows and bullets. SPF's town-service label too (not gear.projectile «Боєприпаси», the item class), 2026-12-03." }
E{ id = "vendor.bags", en = "Bags", uk = "Сумки", note = "Vendor type: bags." }
E{ id = "vendor.drink", en = "Drink", uk = "Напої", note = "Vendor type: drinks." }
E{ id = "vendor.food", en = "Food", uk = "Їжа", note = "Vendor type: food." }
E{ id = "vendor.pet_food", en = "Pet Food", uk = "Їжа для вихованців", note = "Vendor type: food for hunter pets." }
E{ id = "vendor.poisons", en = "Poisons", uk = "Отрути", note = "Vendor type: rogue poisons." }
E{ id = "vendor.potions", en = "Potions", uk = "Зілля", note = "Vendor type: potions." }
E{ id = "vendor.reagents", en = "Reagents", uk = "Реагенти", note = "Vendor type: spell reagents." }
E{ id = "vendor.repair", en = "Repair", uk = "Ремонт", note = "Vendor type: repairs gear. Noun (the service)." }
E{ id = "vendor.trade_goods", en = "Trade Goods", uk = "Ремісничі товари", note = "Vendor type: profession materials." }

-- Holidays and world events
E{ id = "event.darkmoon_faire", en = "Darkmoon Faire", uk = "Ярмарок Темного Місяця", note = "Monthly fair event." }
E{ id = "event.lunar_festival", en = "Lunar Festival", uk = "Місячний фестиваль", note = "Holiday (new year)." }
E{ id = "event.love_is_in_the_air", en = "Love is in the Air", uk = "Кохання в повітрі", note = "Holiday (February)." }
E{ id = "event.noblegarden", en = "Noblegarden", uk = "Шляхетний сад", note = "Holiday (spring, eggs)." }
E{ id = "event.childrens_week", en = "Children's Week", uk = "Дитячий тиждень", note = "Holiday (orphans)." }
E{ id = "event.midsummer", en = "Midsummer", uk = "Свято Сонцестояння", note = "Holiday (Midsummer Fire Festival)." }
E{ id = "event.brewfest", en = "Brewfest", uk = "Свято пива", note = "Holiday (autumn)." }
E{ id = "event.harvest_festival", en = "Harvest Festival", uk = "Свято врожаю", note = "Holiday (autumn)." }
E{ id = "event.hallows_end", en = "Hallow's End", uk = "Хелловін", note = "Holiday (October)." }
E{ id = "event.timewalking", en = "Timewalking", uk = "Мандрівка часом", note = "Timewalking events: UALL Forever's word (UI.lua); ClassicUA lacks it." }
E{ id = "event.day_of_the_dead", en = "Day of the Dead", uk = "День мертвих", note = "Holiday (November)." }
E{ id = "event.pilgrims_bounty", en = "Pilgrim's Bounty", uk = "Щедрість пілігрима", note = "Holiday (November)." }
E{ id = "event.winter_veil", en = "Winter Veil", uk = "Зимовий Покров", note = "Holiday (December)." }
E{ id = "event.pirates_day", en = "Pirates' Day", uk = "День піратів", note = "Holiday (September)." }

-- Auction house (first used by Auctionator). A lot is one thing put up for sale: "ваші лоти".
E{ id = "auction.house", en = "Auction House", uk = "Аукціон", note = "The auction house: the place and its window ('на аукціоні'). Not one lot (auction.lot)." }
E{ id = "auction.lot", en = "Auction", uk = "Лот", note = "One item or stack put up for sale on the auction house ('your auctions' = 'ваші лоти'). Not the place (auction.house)." }
E{ id = "auction.bid", en = { "Bid", "Bid Price" }, uk = "Ставка", note = "A bid on a lot (noun): a column, an input or a state. Fits 'Bid Price' too." }
E{ id = "auction.buyout", en = "Buyout", uk = "Викуп", note = "Buying a lot at once for its fixed price (noun)." }
E{ id = "auction.buyout_price", en = "Buyout Price", uk = "Ціна викупу", note = "The fixed price that buys a lot at once; a column or input." }
E{ id = "auction.unit_price", en = "Unit Price", uk = "Ціна за штуку", note = "Price of one item in a stack or lot. A narrow column may say 'Ціна за шт.'." }
E{ id = "auction.deposit", en = "Deposit", uk = "Застава", note = "The fee the auction house keeps when you post a lot; lost if you cancel it." }
E{ id = "auction.duration", en = "Duration", uk = "Тривалість", note = "How long a lot stays up (12, 24 or 48 hours)." }
E{ id = "auction.post", en = "Post", uk = "Виставити", note = "Button: put an item up for sale on the auction house. Not a forum post." }
E{ id = "auction.undercut", en = "Undercut", uk = "Зниження", note = "How much below the lowest price you post (noun, a setting). Someone posting cheaper than you is auction.undercut_state." }
E{ id = "auction.undercut_state", en = "Undercut?", uk = "Перебито?", note = "Column: someone posted the same item cheaper than your lot ('ваш лот перебили')." }
E{ id = "auction.shopping_list", en = "Shopping List", uk = "Список покупок", note = "A saved list of searches to run on the auction house." }
E{ id = "auction.shopping_lists", en = "Shopping Lists", uk = "Списки покупок", note = "Many shopping lists; a tab or heading." }
E{ id = "auction.full_scan", en = "Full Scan", uk = "Повне сканування", note = "Reading every lot on the auction house to record prices; a button or message." }
E{ id = "auction.stack", en = "Stack", uk = "Стос", note = "Many of the same item in one bag slot or one lot." }
E{ id = "auction.stack_size", en = "Stack Size", uk = "Розмір стосу", note = "How many items are in one stack." }
E{ id = "auction.stack_price", en = "Stack Price", uk = "Ціна стосу", note = "Price of a whole stack (one item: auction.unit_price)." }
E{ id = "auction.time_left", en = "Time Left", uk = "Лишилося", note = "Column: how long a lot stays up. The cells hold the time, so the header is one word." }
E{ id = "auction.quantity", en = "Quantity", uk = "Кількість", note = "How many items: a column or an input." }
E{ id = "auction.sellers", en = { "Seller(s)", "Sellers" }, uk = "Продавці", note = "Column: who put the lots up." }
E{ id = "auction.any_suffix", en = "Any suffix", uk = "Усі варіанти", note = "Prices of an item with every random name ending ('of the Bear'); not «суфікс», a grammar word. PriceHead, 2026-12-23." }
E{ id = "auction.last_price", en = "Last price", uk = "Остання ціна", note = "The price an item had when it was last on the auction house. PriceHead, 2026-12-23." }
E{ id = "auction.sells", en = "Sells", uk = "Купують", note = "How many are bought per day or week ('Купують 42+/день'); «продають» reads as offered. What a vendor sells is journal.sells. PriceHead, 2026-12-23." }
E{ id = "auction.ah_profit", en = "AH profit", uk = "Прибуток на аукціоні", note = "What is left after selling a crafted item on the auction house. PriceHead, 2026-12-23." }
E{ id = "auction.craft_cost", en = "Craft cost", uk = "Вартість виготовлення", note = "Price of all the reagents of a recipe (as Mastercraft's). PriceHead, 2026-12-23." }
E{ id = "auction.disenchant_value", en = "Expected Disenchant Value", uk = "Розчаклування дасть", note = "Average price of what disenchanting gives; «вартість» would read as a cost. PriceHead, 2026-12-23." }

-- Shared labels: one word in every module (lead 2026-12-05, local/glossary-unify.md). More in journal.lua.
E{ id = "ui.no_longer_available", en = "No longer available", uk = "Більше недоступно", note = "As ui.dont_show_again «Більше ...»." }
E{ id = "ui.join_us", en = "Join Us", uk = "Долучитися", note = "A link to the authors' community." }
E{ id = "ui.default_font", en = "Default Font", uk = "Типовий шрифт", note = "ui.profile_default «Типовий»; not «стандартний»." }
E{ id = "ui.recent_chat", en = "Recent Chat Window", uk = "Вікно нещодавнього чату", note = "The window of recent chats." }
E{ id = "ui.round_icons", en = "Round Icons", uk = "Круглі значки", note = "ui.icons; not «іконки»." }
E{ id = "ui.unclamp_chat", en = "Unclamp Chat Frame", uk = "Не обмежувати вікно чату", note = "Let the chat window go past the screen edges." }
E{ id = "ui.easy_resize", en = "Use Easy Resizing", uk = "Легка зміна розміру", note = "Option: resize a window by dragging its edges." }
E{ id = "ui.corner_radius", en = "Corner Radius", uk = "Закруглення кутів", note = "How round a frame's corners are." }
E{ id = "ui.never_suggested", en = "Never suggested", uk = "Ніколи не пропонувати", note = "A list of things the addon must not offer." }
E{ id = "ui.tint_unexplored", en = "Tint unexplored areas", uk = "Затемнити нерозвідане", note = "Map option: draw unexplored parts darker." }
E{ id = "ui.reset_defaults", en = "Reset to Defaults", uk = "Скинути до типових", note = "ui.default_value «Типово»." }
E{ id = "ui.right_click_clear", en = "Right-click to clear", uk = "Правий клік, щоб очистити", note = "ui.right_click, ui.clear." }
E{ id = "quest.mark_done", en = "Mark as done", uk = "Позначити виконаним", note = "quest.complete «Виконано»; not «пройдене»." }
E{ id = "quest.leftover_items", en = "Leftover quest items", uk = "Зайві предмети завдань", note = "Quest items no longer needed." }
E{ id = "realm.rp_pvp_long", en = "Roleplay PvP", uk = "Рольова гра ПвП", note = "Realm type in full: ui.roleplay + game.pvp «ПвП»; short tag realm.rppvp." }
E{ id = "game.loot_rolls", en = "Loot Rolls", uk = "Розподіл здобичі", note = "Group loot rolls (need, greed); not «розіграш»." }
E{ id = "game.target_marker", en = "Target Marker", uk = "Маркер цілі", note = "A raid icon set on a unit (skull, star)." }
E{ id = "game.mechanical", en = "Mechanical", uk = "Механічний", note = "Creature type. UALL Forever's word." }
E{ id = "game.fishing_skill", en = "Fishing skill", uk = "Навичка риболовлі", note = "game.skill_points «навичка»." }
E{ id = "map.flight", en = "Flight", uk = "Політ", note = "A taxi flight (map.flight_points); not «переліт»." }
E{ id = "world.aurora", en = "Aurora", uk = "Полярне сяйво", note = "The northern lights in the sky; not «північне сяйво». No source word." }
E{ id = "prof.gathering", en = "Gathering", uk = "Збирання", note = "Gathering professions (herbs, ore, skins); not «збір»." }
E{ id = "prof.cooldowns", en = "Profession cooldowns", uk = "Перезарядки професій", note = "game.cooldown «Перезарядка»." }
E{ id = "item.patterns", en = "Patterns", uk = "Викрійки", note = "Recipe items for tailoring and leatherworking. UALL Forever's «Викрійка: ...»." }
E{ id = "gear.feral_ap", en = "Feral Attack Power", uk = "Сила атаки в подобі звіра", note = "Druid stat. «подоба» as ClassicUA's «Подоба ведмедя»." }
E{ id = "gear.avg_item_level", en = "Average Item Level", uk = "Середній рівень предметів", note = "Mean item level of the gear worn." }

-- Resting and teleport words, Liminal Passage (lead 2026-12-10)
E{ id = "game.inn", en = { "Inn", "Inns" }, uk = "Таверна", note = "A town's inn (place to rest): ClassicUA's word (UALL Forever: корчма). Innkeeper the NPC title stays UALL Forever's." }
E{ id = "game.resting", en = "Resting", uk = "Відпочинок", note = "The game's rested state, in an inn or a city (він відпочиває)." }
E{ id = "game.teleport_host", en = "Host", uk = "Господар", note = "The player a mage teleports to with the Scroll of Liminal Passage; the same word as rare.host." }
E{ id = "chat.whisper_noun", en = "Whisper", uk = "Шепіт", note = "A private message (the noun); the button is chat.whisper_verb «Шепнути»." }
