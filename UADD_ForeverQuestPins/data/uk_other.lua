-- Ukrainian for Forever Quest Pins: the L keys of its other files and Setup's pages.
local _, ns = ...
local T = ns.UK or {}
ns.UK = T

-- Breadcrumbs.lua
-- stays English (debug only): "Skipped breadcrumb notice for %s: the dialog queue is full.",
-- "Quest %d skipped breadcrumbs: %s", "none"
T["Preview only. Accept a quest that skips its breadcrumb to use this action."] = "Лише перегляд. Щоб скористатися цією дією, прийміть завдання, що пропускає своє вступне завдання."
T["No waypoint is available for this quest."] = "Для цього завдання немає точки маршруту."
T["You accepted %s without completing its breadcrumb quest %s."] = "Ви прийняли %s, не виконавши вступне завдання %s."
-- Since 1.1.9 glued after that sentence ("\n" between): built whole with it in Breadcrumb.lua, never in L (Lc.NAMES).
T["Abandon it from the quest log to set a waypoint to the breadcrumb."] = "Покиньте його в журналі завдань, щоб поставити точку маршруту до вступного завдання."
T["Breadcrumb Quest Skipped"] = "Пропущене вступне завдання"
T["Ignore"] = "Ігнорувати"
T["Set Waypoint"] = "Поставити точку маршруту"
T["Could not create a waypoint for this quest."] = "Не вдалося створити точку маршруту для цього завдання."

-- MapPins.lua
-- stays English: "(Repeatable)", glued after "[level] <quest title>" (a game name) in a pin's tooltip line.
T["Quest"] = "Завдання"
T["Breadcrumb quest"] = "Вступне завдання"
T["Includes a breadcrumb quest"] = "Містить вступне завдання"
T["Its follow-up quest is complete or in your quest log."] = "Наступне завдання вже виконане або є у вашому журналі завдань."
T["Quest giver NPC "] = "НІП, що видає завдання, "
T["%d possible spawn locations"] = "Можливих місць появи: %d"
T["Click to track this quest start."] = "Клацніть, щоб відстежувати початок цього завдання."
T["Shift-click to hide this marker."] = "Shift+клік, щоб сховати цей значок."
-- Since 1.5.1: quest chain in a pin's tooltip (QuestChain.lua); the quest titles under these lines are game names.
T["Hold Shift to see the quest chain."] = "Утримуйте Shift, щоб побачити ланцюжок завдань."
T["Requires:"] = "Потрібно:"
T["Requires one of:"] = "Потрібне одне з:"
T["Quest chain:"] = "Ланцюжок завдань:"
T["  (more quests not shown)"] = "  (решту завдань не показано)"
T["|cffffd100Forever Quest Pins:|r Hid %d quest(s). Use Reset hidden quest pins in options or /fqp unhide to restore."] = "|cffffd100Forever Quest Pins:|r Сховано завдань: %d. Щоб відновити, скористайтеся «Скинути сховані значки завдань» у налаштуваннях або /fqp unhide."

-- Waypoints.lua
T["TomTom is not loaded. Choose Blizzard Map Pins or enable TomTom."] = "TomTom не завантажено. Виберіть позначки карти Blizzard або увімкніть TomTom."
T["TomTom could not create this waypoint."] = "TomTom не зміг створити цю точку маршруту."
T["Blizzard quest tracking is unavailable on this client."] = "Відстеження завдань Blizzard недоступне в цьому клієнті."
T["No quest location is available yet."] = "Місце завдання ще невідоме."
T["Blizzard Map Pins are unavailable on this client. TomTom can be selected in options."] = "Позначки карти Blizzard недоступні в цьому клієнті. TomTom можна вибрати в налаштуваннях."
T["Blizzard does not allow a map pin in this zone."] = "Blizzard не дозволяє ставити позначку на карті в цій зоні."

T["Quest tracking is unavailable in combat."] = "Відстеження завдань недоступне в бою."

-- HiddenQuests.lua
T["Restored %d hidden quest pin(s)."] = "Відновлено схованих значків завдань: %d."
T["No hidden quest pins on this character."] = "У цього персонажа немає схованих значків завдань."
T["Hidden quest pins on this character (%d):"] = "Сховані значки завдань цього персонажа (%d):"
T["  /fqp unhide <id> or /fqp unhide all to restore"] = "  /fqp unhide <id> або /fqp unhide all, щоб відновити"
T["Usage: /fqp unhide <id> or /fqp unhide all"] = "Використання: /fqp unhide <id> або /fqp unhide all"
T["Restored quest %d."] = "Відновлено завдання %d."
T["Quest %d is not hidden on this character."] = "Завдання %d не сховане в цього персонажа."

-- QuestLinks.lua
T["Copy Wowhead URL\nPress Cmd+C or Ctrl+C to copy the selected link."] = "Копіювати посилання Wowhead\nНатисніть Cmd+C або Ctrl+C, щоб скопіювати виділене посилання."
T["Copy Wowhead URL"] = "Копіювати посилання Wowhead"

-- NPCTooltips.lua
T["Quest %d (title unavailable)"] = "Завдання %d (назва недоступна)"

-- Setup.lua: window texts, buttons and the four pages
T["Choose your options"] = "Виберіть налаштування"
T["Choose what works for you. You can change these later in the addon options."] = "Виберіть, що вам підходить. Пізніше це можна змінити в налаштуваннях аддона."
T["Set up quest pins, use the defaults, or keep your current settings."] = "Налаштуйте значки завдань, залиште типові або збережіть поточні налаштування."
T["Apply"] = "Застосувати"
T["Back"] = "Назад"
T["Next"] = "Далі"
T["Use Defaults"] = "Типові налаштування"
T["Use Current Settings"] = "Поточні налаштування"
T["Choose Options"] = "Вибрати налаштування"
-- The page labels that Config.lua uses too are in uk_config.lua (one wording for both).
T["Quest categories"] = "Категорії завдань"

-- Sparkle.lua
T["Quest item sparkles are off. Restart the game to remove them; /reload is not enough."] = "Блиск предметів завдань вимкнено. Щоб він зник, перезапустіть гру; /reload не досить."

-- MinimapButton.lua (its tooltip, drawn from L at each hover)
T["Left-click: Quest Finder"] = "Лівий клік: пошук завдань"
T["Right-click: addon settings"] = "Правий клік: налаштування аддона"
T["Drag to move around the minimap."] = "Переперетягніть, щоб пересунути по краю мінікарти."

-- Its quest tracker's line when no quest matches its filter (1.4.0 dropped the tracker; its L still has the key)
T["No quests match this filter."] = "Жодне завдання не відповідає цьому фільтру."

-- What's New (WhatsNew.lua lines, and its login header): none of ours. It stays English (lesson 43).
