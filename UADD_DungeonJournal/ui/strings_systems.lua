-- UADD: Ukrainian for strings that ForeverDungeonJournal's feature files (Systems/*.lua) add to its
-- language tables themselves. Each file adds them only to the languages that exist when it loads, and
-- ukUA is not one of them, so a key that is missing here shows in English (FDJ.L falls back).
-- Same rules as ui/strings.lua; tools/test_dj_strings.py checks both files. Merged into ns.uiStrings.
-- Left out on purpose: texts with game names in them (Onyxia, the Sleeping Bag quest), which must
-- come from UALL, and the large Run Log, RPG mode and export screens (still English).
local _, ns = ...
local G = UADD and UADD.Glossary and UADD.Glossary.Text or function() return nil end
local S = {
    -- Systems/Favourites.lua: the star button on the home page, its window, the item menu
    FAVOURITES = G"ui.favourites",
    FAVOURITES_EMPTY = "Клацніть предмет правою кнопкою, щоб додати його до обраного.",
    FAV_ADD_ITEM = "Додати до обраного",
    FAV_REMOVE_ITEM = "Прибрати з обраного",
    FAV_REMOVE_HINT = "Лівий клік — показати, звідки предмет. Правий клік — прибрати з обраного",
    FAV_SEARCH = "Пошук в обраному",
    FAV_NO_MATCH = "Серед обраного нічого не знайдено.",

    -- Systems/ItemSource.lua: a quest item a boss drops
    LOOTED_FROM = "Випадає з: %s, %s",
    ITEM_CLICK_BOSS = "Клацніть, щоб показати",
    ITEM_OPENS = "<Правий клік — відкрити>",

    -- Core/Journal.lua: the row under an item that is joined with another into a third (Built.lua)
    LOOT_COMBINE_WITH = "Поєднайте з: %s",
    LOOT_MADE_FROM = "Створюється поєднанням: %s і %s.",

    -- Systems/QuestText.lua and Systems/OnyxiaAttunement.lua: the home page icons' menu
    SLEEPING_BAG_HIDE = G"ui.hide",
    SLEEPING_BAG_HIDE_TIP = "Правий клік — сховати",
    ONYXIA_HIDE = G"ui.hide",
    ONYXIA_HIDE_TIP = "Правий клік — сховати",
    ONYXIA_POPUP_CLICK = "Клацніть, щоб відкрити в журналі.",

    -- Localization.lua (2.1.2): the loot filter's level range label
    LF_LEVEL_RANGE = "Діапазон рівнів",

    -- Core/Journal.lua: the strip of a whole set under an item
    SET_CLICK_SHOW = "Клацніть, щоб показати весь комплект",
    SET_CLICK_HIDE = "Клацніть, щоб сховати комплект",

    -- Systems/CharacterExport.lua: the character code for the website
    OPT_HIDE_EXPORT = "Сховати кнопку експорту на головній сторінці",
    OPT_HIDE_EXPORT_TIP = "Ховає кнопку «Експорт» угорі журналу, ліворуч від «Повідомити». Код вашого персонажа лишається на вкладці «Експорт» у налаштуваннях.",
    EXPORT_TITLE = "Журнал підземель - код персонажа",
    EXPORT_COPY = "Натисніть Ctrl+A, потім Ctrl+C і вставте код на сайті.",
    EXPORT_HINT = "%s - завдань виконано: %d. Хочете бачити свій прогрес, коли ви не в грі? Вставте цей код на сайті.",
    EXPORT_ERROR = "Не вдалося створити код персонажа.",
    EXPORT_SITE = "Вставте код тут:",
    RUNLOG_EXPORT = "Експорт",
    OPT_EXPORT = "Експорт на сайт",
    OPT_EXPORT_TIP = "Створює код цього персонажа, який можна скопіювати й вставити на сайті. Також можна ввести /dj export.",

    -- Systems/GamePad.lua: the button hints under the journal (the only texts it shows)
    PAD_OPEN = "Відкрити",
    PAD_BACK = G"ui.back",
    PAD_TABS = "Карта / Боси / Завдання",
    PAD_SCROLL = "Прокрутка",
    PAD_FAV = G"ui.favourites",
    PAD_CLOSE = G"ui.close",
    MAP_PAD_MARKED = "%s позначено на карті. Відкрийте карту, щоб побачити.",

    -- 3.0.3: the quest arrow. A place, an item or an NPC name in %s always stands after a colon.
    ARROW_NEXT_SPAWN = "Не знайшли? Наступна точка (%d/%d)",
    ARROW_USE_ITEM = "Щоб почати завдання, скористайтеся предметом із сумок: %s",
    ARROW_DISTANCE = "%d ярдів",
    ARROW_TIP_MOVE = "Перетягніть, щоб перемістити.",
    ARROW_TIP_HIDE = "Shift + правий клік, щоб сховати стрілку.",
    ARROW_BOAT = "Сідайте на корабель: %s",
    ARROW_ZEPPELIN = "Сідайте на дирижабль: %s",
    ARROW_FLY = "Політ до: %s",
    ARROW_FLY_FROM = "Політ звідки: %s, куди: %s",
    ARROW_TELEPORT = "Телепорт: %s",
    ARROW_TALK_TO = "Поговоріть із персонажем: %s",
    ARROW_DIVE_DOWN = "Пірніть прямо вниз",
    ARROW_PICK_UP_BOTTOM = "Підберіть його на дні",
    ARROW_SWIM_UNDER = "Пливіть під водою",
    ARROW_PICK_UP = "Підберіть його",
    ARROW_GET_TO = "Дістаньтеся: %s",
    ARROW_FLYING = "Політ: %s",
    ARROW_BELOW = "Під землею: знайдіть шлях униз",
    ARROW_ABOVE = "Нагорі: знайдіть шлях угору",
    ARROW_TIP_MAP = "Клацніть, щоб показати на карті.",
    ARROW_PORTAL = "Скористайтеся порталом: %s",
    ARROW_HEARTH = "Повернення додому: %s",
    ARROW_ELEVATOR = "Їдьте ліфтом нагору",
    ARROW_SKIP_NOW = "Пропустити поки що",
    ARROW_SKIP_NOW_TIP = "Залишає це завдання поза маршрутом поки що й веде до наступного. Якщо знову ввімкнути маршрут, завдання повернеться.",
    ARROW_DIE_LAVA = "Помріть у лаві біля ланцюга",
    ARROW_TALK_GHOST = "Поговоріть із персонажем у вигляді привида: %s",

    -- Systems/MapMarkers.lua: the arrow that leads to a quest spot. A place or an item name in %s
    -- always stands after a colon, so it needs no case ending.

    -- Six statues on a map; %s is a boss name after a colon
    ST_STATUE = "Статуя %d з 6",
    ST_STATUE_TIP = "Скористайтеся шістьма статуями в цьому порядку, від 1 до 6. Тоді внизу в ямі з'явиться: %s.",

    -- The quest list, the Forever filter's tooltip
    OPT_HIDE_CHAIN_GLOW = "Прибрати сяйво завдання на кроці «Підберіть це»",
    OPT_HIDE_CHAIN_GLOW_TIP = "Завдання, ланцюжок до якого ви пройшли і яке вже можна взяти, сяє золотом у списку завдань. Позначте, щоб прибрати сяйво (напис «Підберіть це» лишається).",
    FOREVER_ONLY_VIEW = "Лише підземелля Forever",
    FOREVER_ONLY_RCLICK = "Правий клік — вимкнути",

    -- 2.1.7: map notes. Names (a dungeon, a ring, a boss) in a text stay as the addon shows them.
    MAP_WALK_STOP = "Правий клік — зупинити його рух",
    MAP_WALK_GO = "Правий клік — знову пустити його в рух",
    MAP_GROUP_SHOW = "Клацніть, щоб показати його босів",
    MAP_GROUP_HIDE = "Клацніть, щоб сховати їх",
    MAP_PAD_ELSEWHERE = "%s позначено на карті. Карта показує зону, де ви є: перейдіть на ній до тієї зони, щоб побачити.",

    -- 2.1.7: the PvP page (Systems/PvP*.lua). Texts with a battleground, an NPC, a currency or a rank
    -- reward name in plain text stay English (the names come from UALL).
    PVP_TITLE = G"game.pvp",
    PVP_BATTLEGROUNDS = G"game.battlegrounds",
    PVP_ICON_TIP = "Поля бою, на які ви можете потрапити на своєму рівні.",
    OPT_HIDE_PVP = "Сховати ПвП",
    OPT_HIDE_PVP_TIP = "Ховає значок ПвП на головній сторінці журналу. До 10 рівня він схований; зніміть позначку, щоб показати його раніше. Також можна клацнути значок правою кнопкою й вибрати «Сховати».",
    OPT_PVP = G"game.pvp",
    OPT_PVP_SHOW_ALL = "Показувати всі поля бою",
    OPT_PVP_SHOW_ALL_TIP = "Сторінка ПвП показує всі поля бою, а не лише ті, на які можна потрапити на вашому рівні.",
    PVP_BACK = "Назад до полів бою",
    PVP_QUARTERMASTER = "Інтендант: %s",
    PVP_QUEST_REWARDS = "Нагороди за завдання",
    PVP_MOUNTS = "Маунти",
    PVP_SUPPLIES = "Припаси",
    PVP_QUESTS = G"game.quest",
    PVP_LEVEL = G"game.level_n",
    PVP_RANK = "Ранг %d",
    PVP_RANK_REWARDS = "Нагороди за ранги",
    PVP_STRIP_SHOW = "Клацніть, щоб показати всі рівні",
    PVP_STRIP_HIDE = "Клацніть, щоб сховати рівні",
    PVP_BACK_REWARDS = "Назад до нагород",
    PVP_CLICK_QUEST = "Клацніть, щоб побачити завдання",
    PVP_SEARCH_BG = "Поле бою",
    PVP_Q_HERO = "Поговоріть: %s. Виберіть одну з нагород.",
    PVP_Q_XP = "%s досвіду",
    OPT_SHOW_PVP = "Показати ПвП",
    OPT_SHOW_PVP_TIP = "Показує значок ПвП на головній сторінці журналу. До 10 рівня він не позначений; позначте, щоб побачити значок раніше. Зніміть позначку, щоб сховати значок; також можна клацнути значок правою кнопкою й вибрати «Сховати».",

    -- 2.1.9: Systems/DarkMode.lua and the new options
    OPT_DARK_MODE = "Темний режим",
    OPT_DARK_MODE_TIP = "Затемнює журнал. Сторінки завдань стають не пергаментними, а темними зі світлим текстом: так легше для очей.",
    OPT_MAPS = "Карти",
    OPT_HIDE_MAP_BOSS_BUTTON = "Сховати кнопку значків босів",
    OPT_HIDE_MAP_BOSS_BUTTON_TIP = "Ховає поле значків босів (- і +) унизу ліворуч на картах підземель. Значки босів лишаються того розміру, який ви задали.",
    OPT_HIDE_MAP_QUESTS_BUTTON = "Сховати кнопку завдань",
    OPT_HIDE_MAP_QUESTS_BUTTON_TIP = "Ховає поле, яким ховають завдання на картах підземель. Завдання лишаються показаними чи схованими, як ви їх залишили.",
    OPT_HIDE_BREADCRUMBS = "Сховати вступні завдання",
    OPT_HIDE_BREADCRUMBS_TIP = "Прибирає необов’язкові вступні завдання: розділ «Вступні завдання» внизу списку завдань підземелля і вступні завдання перед кроком 1 у ланцюжках завдань.",

    -- 2.1.9: Data/Breadcrumbs.lua (one table per key) and Core/Journal.lua: breadcrumb quests
    BREADCRUMB_NOTE = "Це вступне завдання. Воно необов’язкове: брати його не треба.",
    BREADCRUMB_LABEL = "Вступне завдання (необов’язкове)",
    BREADCRUMB_SHOW = "Показати вступні завдання (%d)",
    BREADCRUMB_HIDE = "Сховати вступні завдання (%d)",

    -- Core/Journal.lua's own table of the same form: the optional part of a quest chain, dungeon places kept on
    CHAIN_OPTIONAL = "Необов’язковий ланцюжок",
    OPT_ALWAYS_PLACES = "Завжди показувати місця підземель",
    OPT_ALWAYS_PLACES_TIP = "Місце кожного підземелля лишається на карті світу, також після /reload і виходу з гри. Клацніть позначку на карті правою кнопкою, щоб прибрати лише її.",
    ALWAYS_PLACES_ASK = "Завжди показувати місця підземель?",
    -- 3.0.0: Systems/LFGButton.lua (two side tables; the later one, the share button, wins for
    -- OPT_HIDE_POST_QUESTS*, so ours means that button)
    POST_QUESTS = "Надіслати завдання в чат",
    POST_QUESTS_TIP = "Дає посилання на завдання цього підземелля в чат вашої групи.",
    POST_QUESTS_SOLO = "Ви не в групі: їх побачите лише ви, у своєму вікні чату.",
    SHARE_QUESTS = "Поділитися завданнями",
    SHARE_QUESTS_TIP = "Ділиться з вашою групою, одне за одним, завданнями цього підземелля з вашого журналу завдань.",
    SHARE_QUESTS_SOLO = "Ви не в групі.",
    SHARE_QUESTS_NONE = "Жодним завданням цього підземелля з вашого журналу не можна поділитися.",
    OPT_HIDE_POST_QUESTS = "Сховати кнопку «Поділитися завданнями»",
    OPT_HIDE_POST_QUESTS_TIP = "Ховає кнопку поруч із «Завдання» на сторінках підземель, яка ділиться з вашою групою завданнями підземелля з вашого журналу.",

    -- 3.0.10. Left English: the Taldramir steps (LEGEND_TAL_S*: NPC and place names no source gives us),
    -- the raid page names (HYJAL, BARROW, ONYXIA: game names), TIER1Q_HEAD (an NPC name), the Reals
    -- tracking texts and REALS_DROPS (the currency's and a dungeon's name).
    -- Systems/LootFilter.lua: the raid items boxes (narrow: no longer than the English)
    LF_RAID_ONLY = "Лише предмети рейдів",
    LF_RAID_ITEMS = "І предмети рейдів",
    -- Systems/Raids.lua: the raid home cards and their pages
    FUNNY_ITEMS = "Кумедні предмети",
    FUNNY_COUNT = "Предметів: %d",
    BACK_TO_FUNNY = "До кумедних предметів",
    LEGEND_BACK = "До рейдів",
    LEGENDARIES = "Легендарні предмети",
    LEGENDARY_ONE = "Предметів: %d",
    LEGENDARY_MANY = "Предметів: %d",
    -- Systems/SettingsPanel.lua (OPT_LIVE_POSITION_OFF is that box's own label)
    OPT_HIDE_MAP_LIVE_BUTTON = "Сховати кнопку «Вимкнути поточну позицію»",
    OPT_HIDE_MAP_LIVE_BUTTON_TIP = "Ховає поле «Вимкнути поточну позицію» на картах підземель. Сама поточна позиція не змінюється.",
    -- Core/Journal.lua and Systems/QuestText.lua: a chain step that gives one quest of several
    CHAIN_GIVEN_ONE = "Ви отримаєте 1 з цих завдань:",
    -- Systems/Tier1Quests.lua and Systems/TierSets.lua
    TIER1Q_TITLE = "Завдання за жетони тіру 1",
    TIER1Q_TIP = "Завдання, які очищують ваші осквернені жетони тіру 1 і дають за них речі вашого класу.",
    BACK_TO_BOSS = "До боса",
    TIER_1 = "Тір 1",
    -- Systems/UndermineReals.lua: the crate's list
    REALS_CRATE_CONTAINS = "Може містити",
    REALS_CRATE_CLICK = "Клацніть, щоб побачити, що там може бути.",
    -- 3.0.14: the loot filter's new stats and its weapon skill menu (UALL Forever's words: glossary weapon.*;
    -- the druid skill: UALLF's «Дикий бій»; written out where the English differs from the glossary's, so the
    -- coverage gate sees them). MAP_OBJ_ROL_EDWARD and MAP_BARROW_BROOCH name an NPC and an item no source has:
    -- they stay English (lesson 9; tools/dj_rules.py).
    LF_STAT_WSKILL = "Володіння зброєю",
    LF_WSKILLS = "Володіння зброєю",
    LF_STAT_DODGE = "Ухиляння/Парирування",
    LF_STAT_REFLECT = "Відбиття шкоди",
    LF_STAT_REFLECT_TIP = "Шкода, яку отримують нападники, коли вас б'ють або коли ви блокуєте",
    LF_WS_DAGGER = G"weapon.daggers",
    LF_WS_FIST = G"weapon.fist_weapons",
    LF_WS_AXE = "Одноручні сокири",
    LF_WS_MACE = "Одноручні булави",
    LF_WS_SWORD = "Одноручні мечі",
    LF_WS_AXE2 = G"weapon.two_handed_axes",
    LF_WS_MACE2 = G"weapon.two_handed_maces",
    LF_WS_SWORD2 = G"weapon.two_handed_swords",
    LF_WS_POLEARM = G"weapon.polearms",
    LF_WS_BOW = G"weapon.bows",
    LF_WS_FERAL = "Дикий бій",
    -- Systems/SettingsPanel.lua: the raid maps' kill marks box (the box itself is MAP_HIDE_KILL_MARKS)
    OPT_HIDE_MAP_KILLS_BUTTON = "Сховати кнопку позначок убивств",
    OPT_HIDE_MAP_KILLS_BUTTON_TIP = "Ховає поле позначок убивств на картах рейдів. Позначки лишаються показаними чи схованими, як ви їх залишили.",
    -- Systems/ItemPreview.lua: the last line of an item's preview tooltip
    ITEM_PREVIEW_NOTE = "Попередній перегляд — коли сервер побачить цей предмет, з'явиться звичайна підказка гри.",
}
if ns then
    local all = ns.uiStrings or {}
    for k, v in pairs(S) do all[k] = v end
    ns.uiStrings = all
end
return S
