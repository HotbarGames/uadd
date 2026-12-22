-- UADD glossary: bag and bank addon words (Baganator, Syndicator): banks, bag views, categories, sorting,
-- item search, transfers, guild bank logs. Shared by every module. One line per meaning. Rules: docs/GLOSSARY.md.
-- Game names (professions, bag types, item classes) are not here: they come from UALL Forever at runtime.
local E = UADD.Glossary.Add
local N = "Baganator term picker, 2026-12-17."

E{ id = "bag.bank", en = "Bank", uk = "Банк", note = "The bank storage (in sentences: «у банку»). " .. N }
E{ id = "bag.guild_bank", en = "Guild Bank", uk = "Банк гільдії", note = "Guild storage. " .. N }
E{ id = "bag.character_bank", en = "Character Bank", uk = "Банк персонажа", note = "One character's own bank. Account-wide one: game.warbank «Банк ватаги». " .. N }
E{ id = "bag.reagent_bank", en = "Reagent Bank", uk = "Банк реагентів", note = "The old reagent storage in the bank. " .. N }
E{ id = "bag.warbound", en = "Warbound", uk = "Прив'язане до ватаги", note = "Item bound to the warband (game.warband «Бойова ватага»). " .. N }
E{ id = "bag.backpack", en = "Backpack", uk = "Наплічник", note = "The first, built-in bag (word of the landed EllesmereUI module; the picker had «Рюкзак»). " .. N }
E{ id = "bag.keyring", en = "Keyring", uk = "В'язка ключів", note = "The keyring bag (UALL Forever word first). " .. N }
E{ id = "bag.bag_slots", en = "Bag Slots", uk = "Комірки сумок", note = "The row of equipped bags (one place in a bag: game.bag_slot «комірка»). " .. N }
E{ id = "bag.category_groups", en = "Category groups", uk = "Групи категорій", note = "A view mode: items gathered by category (ui.category). " .. N }
E{ id = "bag.section", en = "Section", uk = "Розділ", note = "A header that holds several categories. " .. N }
E{ id = "bag.group_by", en = "Group by", uk = "Групувати за", note = "Choose how to gather items. " .. N }
E{ id = "bag.sort_button", en = "Sort", uk = "Сортувати", note = "The button that sorts the bag now (the word alone: ui.sorting «Сортування»). " .. N }
E{ id = "bag.sort_method", en = "Sort method", uk = "Спосіб сортування", note = "The order used. " .. N }
E{ id = "bag.sort_on_open", en = "Sort on open", uk = "Сортувати при відкритті", note = "Auto-sort when the bag opens. " .. N }
E{ id = "bag.manual", en = "Manual", uk = "Вручну", note = "No automatic order. " .. N }
E{ id = "bag.arrange_items", en = "Arrange items", uk = "Розташування предметів", note = "How items are laid out. " .. N }
E{ id = "bag.single_bag", en = "Single bag", uk = "Одна сумка", note = "One combined bag view (item.bag «Сумка»). " .. N }
E{ id = "bag.view_type", en = "Bag view type", uk = "Вигляд сумок", note = "The layout mode of the bags. " .. N }
E{ id = "bag.swap_layout", en = "Swap Layout", uk = "Змінити макет", note = "Switch the bag view (ui.layout «Макет»). " .. N }
E{ id = "ui.sizing", en = "Sizing", uk = "Розміри", note = "A settings tab: sizes of frames and cells. " .. N }
E{ id = "ui.theme", en = { "Theme", "Themes" }, uk = "Тема", note = "The look of a window (many: теми). " .. N }
E{ id = "bag.item_quality", en = "Item Quality", uk = "Якість предмета", note = "Rarity of an item. " .. N }
E{ id = "bag.item_type", en = "Item Type", uk = "Тип предмета", note = "A search or sort key. " .. N }
E{ id = "bag.item_name", en = "Item Name", uk = "Назва предмета", note = "A search or sort key. " .. N }
E{ id = "bag.item_detail", en = "Item Detail", uk = "Деталі предмета", note = "A search menu group. " .. N }
E{ id = "bag.icon_corners", en = "Icon Corners", uk = "Кутки значка", note = "Small widgets in the corners of an item icon; «кутки», small corners, was «Кути» (lead's nit, 2026-12-21). " .. N }
E{ id = "bag.corner_widget", en = "Corner widget", uk = "позначка в куті", note = "One small mark on an icon. " .. N }
E{ id = "bag.flash_duplicates", en = "Flash Duplicate Items", uk = "Блимання однакових предметів", note = "Flash copies of an item. " .. N }
E{ id = "bag.flashing", en = "Flashing animation", uk = "Блимання", note = "The effect for new items. " .. N }
E{ id = "bag.lock_items", en = "Lock Items", uk = "Заблокувати предмети", note = "Items cannot be moved. Windows: ui.lock_frame «Закріпити». " .. N }
E{ id = "bag.lock_windows", en = "Lock windows", uk = "Закріпити вікна", note = "Windows cannot be moved (as ui.lock_frame «Закріпити»). " .. N }
E{ id = "bag.reset_positions", en = "Reset Positions", uk = "Скинути позиції", note = "Button, fixed box of 20 letters. " .. N }
E{ id = "bag.change_anchors", en = "Change Window Anchors", uk = "Змінити прив'язки вікон", note = "Anchor: ui.anchor «Прив'язка». " .. N }
E{ id = "bag.attached_directly", en = "Attached directly", uk = "Прикріплено безпосередньо", note = "Docked to the bag. " .. N }
E{ id = "bag.transfer", en = { "Transfer", "Transfers" }, uk = "Перенести", note = "Move items between places (noun: Перенесення; Transferable = придатне до перенесення). " .. N }
E{ id = "bag.deposit", en = "Deposit", uk = "Покласти", note = "Put items into the bank (as Bagnon's button). Not auction.deposit «Застава». " .. N }
E{ id = "bag.withdraw", en = "Withdraw", uk = "Взяти", note = "Take items out of the bank (Bagnon's money line «Зняття»; for money: Зняти). " .. N }
E{ id = "bag.tab_logs", en = "Tab Logs", uk = "Журнал вкладки", note = "Guild bank tab log (ui.tab «Вкладка»). " .. N }
E{ id = "bag.money_logs", en = "Money Logs", uk = "Журнал грошей", note = "Guild bank money log. " .. N }
E{ id = "bag.transactions", en = "Transactions", uk = "Операції", note = "Log entries. " .. N }
E{ id = "bag.unlimited", en = "Unlimited", uk = "Без обмежень", note = "No limit. " .. N }
E{ id = "bag.auto_open", en = "Auto Open", uk = "Автовідкриття", note = "Fixed box of 13 letters. " .. N }
E{ id = "bag.crafting_window", en = "Crafting Window", uk = "Вікно ремесла", note = "Crafting: game.crafting «Ремесло». " .. N }
E{ id = "bag.character_panel", en = "Character Panel", uk = "Панель персонажа", note = "The character window. " .. N }
E{ id = "bag.upgrade_detection", en = "Upgrade detection", uk = "Визначення покращень", note = "Marks better gear (gear.upgrade «Покращення»). " .. N }
E{ id = "bag.bind_on_account", en = "Bind on Account", uk = "Прив'язується до облікового запису", note = "Pairs with game.bind_on_equip. " .. N }
E{ id = "bag.bind_on_use", en = "Bind on Use", uk = "Прив'язується при використанні", note = "Pairs with game.bind_on_equip. " .. N }
E{ id = "bag.crafted", en = "Crafted", uk = "Виготовлене", note = "Made by a profession (word of the landed What's Training? module). " .. N }
E{ id = "bag.recent", en = "Recent", uk = "Нещодавні", note = "The recent items category. " .. N }
E{ id = "bag.auto_category", en = "(Auto)", uk = "(авто)", note = "Marks an automatic category. " .. N }
E{ id = "bag.recent_timer", en = "Recent timer", uk = "Скільки предмет вважається новим", note = "How long an item counts as recent. " .. N }
E{ id = "bag.immediate", en = "Immediate", uk = "Негайно", note = "No delay. " .. N }
E{ id = "bag.raw_mode", en = "Raw Mode", uk = "Текстовий режим", note = "Plain text editing of a search. " .. N }
E{ id = "bag.visual_mode", en = "Visual Mode", uk = "Візуальний режим", note = "Builder editing of a search. " .. N }
E{ id = "bag.dragging", en = "Dragging", uk = "Перетягування", note = "Moving by dragging (ui.drag_to_move). " .. N }
E{ id = "ui.export", en = "Export", uk = "Експорт", note = "Button or tab that saves data out (pairs with ui.import). " .. N }
E{ id = "bag.saved_searches", en = "Saved Searches", uk = "Збережені пошуки", note = "Searches the player kept. " .. N }
E{ id = "bag.quick_search", en = "Quick Search", uk = "Швидкий пошук", note = "A fast search box. " .. N }
E{ id = "bag.keywords", en = "Keywords", uk = "Ключові слова", note = "Words a search understands. " .. N }
E{ id = "bag.operators", en = "Operators", uk = "Оператори", note = "Search operators. Search-builder chips (5-letter box, logical operators; lead's choice 2026-12-17): ANY = «АБО», ALL = «І», NOT = «НЕ»; not entries, as plain All = «Усі» is another meaning. " .. N }
E{ id = "bag.wrap_with", en = "Wrap with", uk = "Обгорнути в", note = "Search-builder menu row. " .. N }
E{ id = "bag.unwrap", en = "Unwrap", uk = "Прибрати обгортку", note = "Search-builder menu row. " .. N }
E{ id = "bag.insert", en = "Insert", uk = "Додати", note = "Search-builder menu row. " .. N }
E{ id = "bag.custom_search", en = "Custom search", uk = "Власний пошук", note = "A search the player wrote. " .. N }
E{ id = "bag.auction_value", en = "Auction value", uk = "Ціна на аукціоні", note = "Price on the auction house (auction.house «Аукціон»). " .. N }
E{ id = "bag.realm_gold", en = "Realm-wide gold", uk = "Золото реалму", note = "Gold on one realm (game.realm «Реалм»). " .. N }
E{ id = "bag.account_gold", en = "Account gold", uk = "Золото акаунта", note = "Gold of the whole account (word of the landed WoW Forever Fitness module). " .. N }
E{ id = "ui.plugins", en = "Plugins", uk = "Плагіни", note = "Many external modules (one: ui.plugin «Плагін»). " .. N }
E{ id = "bag.armor_type", en = "Armor Type", uk = "Тип броні", note = "Cloth, mail, plate (gear.armor «Броня»). " .. N }
E{ id = "bag.weapon_type", en = "Weapon Type", uk = "Тип зброї", note = "A search or sort key (gear.weapon «Зброя»). " .. N }
E{ id = "bag.damage_type", en = "Damage Type", uk = "Тип шкоди", note = "A search key. " .. N }
E{ id = "bag.profession_tool", en = "Profession Tool", uk = "Інструмент професії", note = "A tool worn for a profession. " .. N }
E{ id = "bag.spell_reagent", en = "Spell Reagent", uk = "Реагент заклять", note = "A reagent used by spells (item.reagent_class «Реагент»); short, it fits Baganator's section header (was «Реагент для заклять», cut in the game, 2026-12-21). " .. N }
