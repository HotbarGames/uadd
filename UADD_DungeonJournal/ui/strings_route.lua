-- UADD: Ukrainian for the Route of ForeverDungeonJournal 4.0.3: the arrow that leads through a dungeon's quests,
-- its questions, its "you are ready" box (Systems/RouteReady.lua) and its two settings. Same rules as
-- ui/strings.lua; tools/test_dj_strings.py checks it. Merged into ns.uiStrings.
-- A %s is a quest's or a dungeon's name in its first form, so it stands after a colon or after «підземелля».
-- Names that stand in plain text come from ClassicUA.
local _, ns = ...
local S = {
    -- What the arrow says
    ROUTE_ELITE_GIANTS = "Убийте елітних велетнів 52+ рівня",
    ROUTE_ELITE_DRAKE = "Убийте елітного дракона 54 рівня",
    ROUTE_BUY_AH = "купіть на аукціоні",
    ROUTE_BUY_TITLE = "Дістаньтеся до аукціону",
    ROUTE_BUY_LINE = "Купити %d/%d: %s",
    ROUTE_BACK_IF = "Поверніться до Залізогарта, щоб здати: %s",
    ROUTE_BACK_MORGAN = "Поверніться до Сторожі Моргани, щоб здати: %s",
    ROUTE_BACK_ORG = "Поверніться до Орґріммара, щоб здати: %s",
    ROUTE_TURNIN_NOW = "Можна здати завдання й узяти наступний крок у підземеллі",
    ROUTE_MILK_POISONED = "Поспішайте до Джона Лахмітника, поки ви отруєні: не дайте нікому зняти отруту",
    ROUTE_DROP_KILL1 = "Вбийте: %s",
    ROUTE_DROP_KILL2 = "Вбийте: %s або %s",
    ROUTE_DROP_KILL3 = "Вбийте: %s, %s або %s",
    ROUTE_TELEPORTER = "Станьте на телепорт",
    ROUTE_READY = "Можна заходити!",
    ARROW_ON_WAY = "Дорогою:",
    ARROW_ON_WAY_LATER = "Не поспішайте: це можна закінчити згодом.",
    ARROW_ON_WAY_INSIDE = "Не поспішайте: це можна закінчити всередині.",
    ARROW_SHAREABLE = "Цим завданням із вами можуть поділитися.|r\n|cffff8040Його можна пропустити.",
    ARROW_SHARE_SKIP = "Пропустити",
    ARROW_SHARE_SKIP_TIP = "Прибрати це завдання з маршруту. Воно повернеться, щойно з'явиться у вашому журналі (хтось ним поділився) або коли ви знову ввімкнете маршрут.",

    -- A group for the dungeon
    ROUTE_PYRON_FIRST = "Зберіть групу в підземелля %s і вбийте повелителя Пірона, перш ніж заходити",
    ROUTE_GROUP_FIRST = "Знайдіть групу в підземелля %s і виконайте це завдання до входу",
    ROUTE_GROUP_NOW = "Уже шукайте групу в підземелля %s: це завдання візьмете біля входу",
    ROUTE_GROUP_RUNIN = "Тепер можна шукати групу й виконати це завдання дорогою до підземелля",

    -- Its questions
    ROUTE_ASK_TASTE = "%s: пройти ланцюжок %s чи пропустити його, убивши елітного дракона?",
    ROUTE_TASTE_CHAIN = "Пройти ланцюжок",
    ROUTE_TASTE_DRAKE = "Убити дракона",
    ROUTE_ASK_STEP = "Завдання %s має ланцюжок із кроком у підземеллі %s.\n\nДодати до маршруту крок у підземеллі %s?",
    ROUTE_LOW_ONE = "%s: пропускаємо, бо ваш рівень замалий (потрібен рівень %d).",
    ROUTE_LOW_MANY = "Ці завдання пропускаємо, бо ваш рівень замалий:",
    ROUTE_LOW_LEVEL = "рівень %d",
    ROUTE_LOW_ASK = "Продовжити?",
    ROUTE_LOW_GO = "Продовжити",
    ROUTE_LOW_NO = "Відхилити",

    -- The button and the list
    ROUTE_ON = "Веде маршрут",
    ROUTE_STOP = "Зупинити маршрут",
    ROUTE_TIP = "Йдіть за стрілкою, щоб узяти всі завдання перед підземеллям",
    ROUTE_NEXT = "Ваш маршрут:",
    ROUTE_NONE = "На маршруті нічого не лишилося.",
    ROUTE_BOX_ON = "На маршруті. Зніміть позначку, щоб пропустити це завдання.",
    ROUTE_BOX_OFF = "Не на маршруті. Поставте позначку, щоб додати.",

    -- Settings
    OPT_AUTO_ROUTE_QUESTS = "Автоматично брати завдання, коли веде маршрут",
    OPT_AUTO_ROUTE_QUESTS_TIP = "Поки веде маршрут, його завдання приймаються і здаються, коли ви говорите з НІП. Нагороду на вибір завжди обираєте ви.",
    OPT_AUTO_ROUTE_FLIGHTS = "Автоматично летіти, коли веде маршрут",
    OPT_AUTO_ROUTE_FLIGHTS_TIP = "Коли стрілка каже летіти, потрібний політ починається, щойно ви заговорите з майстром польотів.",
}
if ns then
    local all = ns.uiStrings or {}
    ns.slotKeys = ns.slotKeys or {}       -- the templates with a name or a number in them: Slots.lua keeps them whole
    for k, v in pairs(S) do
        all[k] = v
        if v:find("%%[sd]") then ns.slotKeys[k] = true end
    end
    ns.uiStrings = all
end
return S
