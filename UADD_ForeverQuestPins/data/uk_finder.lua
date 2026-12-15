-- Ukrainian for Forever Quest Pins: the L keys of its Quest Finder window (QuestFinder.lua, since 1.2).
-- These fill ns.UK_FINDER, never ns.UK, so Locale.lua writes none of them into its L (lesson 14: the window
-- copies some at load and compares one, "In log"). Only Finder.lua draws them, on the texts it shows, with
-- game names from the routes, our font, and a dash where its tags have a dot (lesson 51).
-- stays English: "Loremaster %d / %d (%d%%)" and its tooltip lines (a game title, no source checked yet),
-- "PvP" (the same word), "  /fqp finderdebug ..." (debug).
local _, ns = ...
local T = ns.UK_FINDER or {}
ns.UK_FINDER = T

-- Title, tabs, captions, drop-downs, the count line
T["Find breadcrumbs, available quests, and dungeon chains."] = "Пошук вступних завдань, доступних завдань і ланцюжків підземель."
T["Breadcrumbs"] = "Вступні завдання"
T["Available quests"] = "Доступні завдання"
T["Dungeon quests"] = "Завдання підземель"
T["Current zone"] = "Поточна зона"
T["Unknown zone"] = "Невідома зона"
T["All zones"] = "Усі зони"
T["All levels"] = "Усі рівні"
T["All dungeons"] = "Усі підземелля"
T["Zone"] = "Зона"
T["Dungeon"] = "Підземелля"
T["Level %s"] = "Рівень %s"
T["quests"] = "завдань"
T["quest"] = "завдання"
T["available"] = "доступно"
T["remaining"] = "лишилось"
T["locations"] = "місць"
T["Click to choose a start zone."] = "Клацніть, щоб вибрати зону початку."
T["Click to show this dungeon's full quest list and chains."] = "Клацніть, щоб показати всі завдання й ланцюжки цього підземелля."

-- Show-all checkbox (labels and tooltips copied at load)
T["Show all breadcrumbs"] = "Показати всі вступні завдання"
T["Show all zone quests"] = "Показати всі завдання зони"
T["Show all dungeon quests"] = "Показати всі завдання підземель"
T["Lists all breadcrumbs for the zone, including completed and in-log breadcrumbs."] = "Усі вступні завдання зони, разом із виконаними та тими, що в журналі."
T["Lists every dungeon quest, including completed and unavailable quests."] = "Усі завдання підземель, разом із виконаними та недоступними."

-- Row tags and status (compared at runtime: "In log")
T["Available"] = "Доступне"
T["Unavailable"] = "Недоступне"
T["Complete"] = "Виконано"
T["In log"] = "У журналі"
T["In dungeon"] = "У підземеллі"
T["Unknown"] = "Невідоме"
T["Book"] = "Книга"
T["Breadcrumb"] = "Вступне"
T["Class"] = "Клас"
T["Profession"] = "Професія"
T["Repeatable"] = "Повторюване"
T["Seasonal"] = "Сезонне"
T["No start map"] = "Немає карти початку"
T["%d pre-quests"] = "Попередніх завдань: %d"
T["Chain #%d of %d"] = "Ланцюжок %d з %d"
T["Leads to %s"] = "Веде до: %s"
T["Leads to %s."] = "Веде до: %s."
T["Dungeon chain step %d of %d."] = "Крок %d з %d ланцюжка підземелля."
T["Required pre-quest %d of %d for %s."] = "Потрібне попереднє завдання %d з %d для: %s."
T["Dungeon quest."] = "Завдання підземелля."

-- Unavailable reasons (copied at load) and hidden reasons
T["Above your configured level range."] = "Вище за налаштований діапазон рівнів."
T["Another version of this quest was completed."] = "Іншу версію цього завдання вже виконано."
T["Not available to your class."] = "Недоступне вашому класу."
T["Not available to your faction."] = "Недоступне вашій фракції."
T["Not available yet."] = "Поки недоступне."
T["Requires a higher level."] = "Потрібен вищий рівень."
T["Requires a profession."] = "Потрібна професія."
T["Requires another quest first."] = "Спершу потрібне інше завдання."
T["Too low level for your character."] = "Надто низький рівень для вашого персонажа."
T["The event window is unknown."] = "Час події невідомий."
T["The war effort phase is not confirmed."] = "Етап воєнних зусиль не підтверджено."
T["Excluded from quest pins."] = "Виключено зі значків завдань."
T["Hidden by the current map filters."] = "Сховано поточними фільтрами карти."
T["Hidden with Shift-click."] = "Сховано через Shift-клік."
T["Book quests are hidden."] = "Завдання книг сховано."
T["Repeatable quest pins are hidden."] = "Значки повторюваних завдань сховано."
T["Seasonal quest pins are hidden."] = "Значки сезонних завдань сховано."
T["War effort quest pins are hidden."] = "Значки завдань воєнних зусиль сховано."

-- Empty lists and the status line
T["No available quests in %s."] = "Немає доступних завдань у зоні %s."
T["No breadcrumbs in %s."] = "Немає вступних завдань у зоні %s."
T["No available dungeon quests."] = "Немає доступних завдань підземель."
T["No available quests match these filters."] = "Жодне доступне завдання не відповідає цим фільтрам."
T["No breadcrumbs match these filters."] = "Жодне вступне завдання не відповідає цим фільтрам."
T["Choose another zone or check Map pins settings."] = "Виберіть іншу зону або перевірте налаштування «Значки на карті»."
T["Check the Dungeon chains database or choose another dungeon."] = "Перевірте базу ланцюжків підземель або виберіть інше підземелля."
T["Turn on Show low-level quests, or use Show all zone quests, to see every quest assigned to this zone."] = "Увімкніть «Показувати завдання низького рівня» або «Показати всі завдання зони», щоб бачити всі завдання цієї зони."
T["Click a quest to set a Blizzard map pin. Right-click for the Wowhead URL."] = "Клік по завданню ставить позначку на карті Blizzard. Правий клік — посилання Wowhead."

-- Row tooltips, the pin menu, pin replies
T["Click to set a Blizzard map pin."] = "Клацніть, щоб поставити позначку на карті Blizzard."
T["Right-click to open the Wowhead URL."] = "Правий клік відкриває посилання Wowhead."
T["Set pin: %s"] = "Позначка: %s"
T["Map pin set for %s."] = "Позначку на карті поставлено: %s."
T["Could not create a map pin for this quest."] = "Не вдалося поставити позначку на карті для цього завдання."
T["No map location is available for %s."] = "Місце на карті невідоме: %s."
T["No map location is available for this quest."] = "Для цього завдання немає місця на карті."
T["%s starts inside the dungeon, so a map pin is not available."] = "%s починається в підземеллі, тож позначка на карті недоступна."
T["This quest starts inside the dungeon, so a map pin is not available."] = "Це завдання починається в підземеллі, тож позначка на карті недоступна."
T["Quest Finder error: "] = "Помилка пошуку завдань: "

-- Since 1.5.2: its reworked rows, the Pin button, the Show all box, the context line, empty lists and the cap.
-- "No matches for %s.": its slot holds the player's search in quotes, kept as typed (FinderWords.lua, kind p).
T["Pin"] = "Позначка"
T["Show all"] = "Усе"                 -- its box beside the count: short (lesson 5); "Усі" is "All" (uk_config)
T["Step %d of %d"] = "Крок %d з %d"
T["1 pre-quest"] = "1 попереднє завдання"
T["%d available of %d in zone"] = "%d доступно з %d у зоні"
T["Click to collapse this dungeon."] = "Клацніть, щоб згорнути це підземелля."
T["Click to expand this dungeon."] = "Клацніть, щоб розгорнути це підземелля."
T["Click a row or Pin for a map pin. Right-click for Wowhead."] = "Клік по рядку чи кнопці — позначка на карті. Правий клік — Wowhead."
T["No matches for %s."] = "Нічого не знайдено за запитом %s."
T["Clear the search to see the current list again."] = "Очистьте пошук, щоб знову побачити поточний список."
T["Clear search"] = "Очистити пошук"
T["The current filters hide this zone's breadcrumbs."] = "Поточні фільтри ховають вступні завдання цієї зони."
T["Show all breadcrumbs to include completed and in-log breadcrumbs."] = "Покажіть усі вступні завдання, щоб бачити й виконані, і ті, що в журналі."
T["No breadcrumbs lead to %s."] = "Немає вступних завдань, що ведуть до зони %s."
T["Choose another zone."] = "Виберіть іншу зону."
T["Choose another dungeon."] = "Виберіть інше підземелля."
T["No dungeon quests match these filters."] = "Жодне завдання підземель не відповідає цим фільтрам."
T["No dungeon quests are available for your character."] = "Для вашого персонажа немає доступних завдань підземель."
T["Turn on Show all dungeon quests."] = "Увімкніть «Показати всі завдання підземель»."
T["Showing first %d of %d quests. Choose a zone or narrow the search."] = "Показано перші %d з %d завдань. Виберіть зону або уточніть пошук."
T["The all-zones list is capped. Choose a zone or search to find quests beyond the first results."] = "Список «Усі зони» обмежено. Щоб знайти інші завдання, виберіть зону або скористайтеся пошуком."

-- Its three tabs: short words, no longer than its English (lesson 5).
ns.UK_FINDER_TAB = {
    ["Breadcrumbs"] = "Вступні",
    ["Available quests"] = "Доступні",
    ["Dungeon quests"] = "Підземелля",
}

-- Counts ("5 quests", "(3 locations)"): Ukrainian forms for 1, 2-4 and the rest.
ns.UK_FINDER_FORMS = {
    quest = { "завдання", "завдання", "завдань" },
    locations = { "місце", "місця", "місць" },
}
