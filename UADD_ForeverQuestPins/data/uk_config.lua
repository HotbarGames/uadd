-- Ukrainian for Forever Quest Pins: the L keys used in its Config.lua (settings panel, map filter menu). Its chat
-- replies, toggle labels and /fqp help are in uk_chat.lua.
local _, ns = ...
local T = ns.UK or {}
ns.UK = T

-- World map filter list (since 1.1.3 under its own map button), and that button's tooltip
T["Quest start"] = "Початок завдання"
T["World and continent quest pins"] = "Значки на картах світу й континентів"
T["Quests in unexplored areas"] = "Завдання в недосліджених місцях"
T["Normal quest start"] = "Звичайні завдання"
T["Class quest"] = "Класові завдання"
T["Dungeon / raid quest"] = "Завдання підземель / рейдів"
T["PvP quest"] = "PvP-завдання"
T["Profession quest"] = "Професійні завдання"
T["Seasonal / holiday quest"] = "Сезонні / святкові завдання"
T["AQ war effort"] = "Воєнні зусилля Ан'Кіражу"
T["Always show AQ war effort pins"] = "Завжди показувати значки воєнних зусиль Ан'Кіражу"
T["Repeatable quest"] = "Повторювані завдання"
T["Collectible book quest"] = "Завдання колекційних книг"
T["Click pins to track quest starts"] = "Клік по значку відстежує початок завдання"
-- Since 1.5.1 (shown in the same menu, and its tip in the settings panel)
T["Quest chain in pin tooltips"] = "Ланцюжок завдань у підказках"
T["Hold Shift while hovering a quest pin to see its prerequisites and the quests that follow it."] = "Утримуйте Shift, наводячи курсор на значок завдання, щоб побачити, що треба виконати раніше і які завдання йдуть після нього."

-- Settings panel
T["Quest starts on your world map. Click a marker to track its location."] = "Початки завдань на вашій карті світу. Клацніть значок, щоб відстежити місце."
T["Map pins"] = "Позначки на карті"
T["Show quest start pins"] = "Показувати значки початку завдань"
T["Start markers on the world map for unaccepted quests."] = "Значки початку на карті світу для неприйнятих завдань."
T["Show quest pins on world and continent maps"] = "Показувати значки на картах світу й континентів"
T["When off, quest starts remain visible on zone, city, and dungeon maps."] = "Якщо вимкнено, початки завдань лишаються видимими на картах зон, міст і підземель."
T["When off, quest start pins in areas you have not discovered are hidden."] = "Якщо вимкнено, значки початку завдань у недосліджених місцях сховано."
T["Show normal quest start pins"] = "Показувати значки звичайних завдань"
T["Ordinary quest starts without repeatable, seasonal, AQ, class, profession, or dungeon / raid categories."] = "Звичайні завдання без категорій: повторювані, святкові, воєнні зусилля Ан'Кіражу, класові, професійні, підземель / рейдів."
T["Show class quest pins"] = "Показувати значки класових завдань"
T["Class-restricted quest starts, except dungeon / raid quests."] = "Завдання лише для певних класів, крім завдань підземель / рейдів."
T["Show dungeon / raid quest pins"] = "Показувати значки завдань підземель / рейдів"
T["Dungeon, raid, and attunement quest starts."] = "Початки завдань підземель, рейдів і допуску."
T["Player versus player quest starts, such as battleground call to arms."] = "Початки PvP-завдань, як-от заклик до зброї на полі бою."
T["Show profession quest pins"] = "Показувати значки професійних завдань"
T["Profession-restricted quest starts, except class and dungeon / raid quests."] = "Завдання лише для певних професій, крім класових і завдань підземель / рейдів."
T["Show seasonal / holiday quest pins"] = "Показувати значки сезонних / святкових завдань"
T["Event quests appear only while the event is live. Darkmoon Faire stays hidden on Forever."] = "Завдання подій з'являються лише під час події. Ярмарок Темного місяця на Forever лишається схованим."
T["Commodity turn-ins at Orgrimmar / Ironforge, shown after a war effort quest is offered or in your log."] = "Здача припасів у столицях. З'являється, коли вам запропоновано завдання воєнних зусиль або воно є в журналі."
T["Show AQ war effort pins even before a war effort quest confirms the phase."] = "Показувати значки воєнних зусиль Ан'Кіражу, навіть поки завдання воєнних зусиль не підтвердило фазу."
T["Show repeatable quest pins"] = "Показувати значки повторюваних завдань"
T["Blue start markers for repeatable, daily, weekly, and monthly quests."] = "Сині значки початку для повторюваних, щоденних, щотижневих і щомісячних завдань."
T["Show collectible book quest pins"] = "Показувати значки колекційних книг"
T["Library book pickup quests. Off hides their pins, NPC tooltips, nameplate icons, and auto-accept."] = "Завдання, що починаються з бібліотечної книги. Якщо вимкнено, сховано їхні значки, підказки НІП, значки на табличках імен і автоприйняття."
T["Show book icon for book quest pins"] = "Показувати книгу на значках колекційних книг"
T["Replaces the yellow marker with a book icon when every quest on the pin is a library book pickup."] = "Замінює жовтий значок на книгу, коли всі завдання на ньому починаються з бібліотечної книги."
T["Group nearby spawn points into one pin. Hovering shows the spawn count and every location on the map. When off, show one pin per quest."] = "Об'єднувати сусідні місця появи в один значок. Наведення показує кількість місць появи й усі місця на карті. Якщо вимкнено, один значок на завдання."
T["Show tint for quests new in WoW Forever"] = "Підфарбовувати завдання, нові у WoW Forever"
T["Yellow start markers for quests that were not in original Classic get the Forever yellow-to-blue gradient."] = "Жовті значки початку завдань, яких не було в оригінальному Classic, отримують градієнт Forever від жовтого до синього."
T["Show low-level quests"] = "Показувати завдання низького рівня"
T["When off, hides pins for quests too far below your level. Set how far with the slider below."] = "Якщо вимкнено, значки завдань, що надто нижчі за ваш рівень, сховано. Наскільки нижчі, задає повзунок нижче."
T["Hide quests %d+ levels below you"] = "Ховати завдання на %d+ рівнів нижче вашого"
T["Show all quests below you"] = "Показувати всі завдання нижче вашого рівня"
T["All"] = "Усі"
T["Show all quests above you"] = "Показувати всі завдання вище вашого рівня"
T["Hide quests %d+ levels above you"] = "Ховати завдання на %d+ рівнів вище вашого"
T["Pin size: %d%%"] = "Розмір значків: %d%%"
T["Show quests on NPC tooltips"] = "Показувати завдання в підказках НІП"
T["List quests you can accept or turn in from this NPC (accept eligibility matches start pins; turn-ins require an active, complete quest)."] = "Перелік завдань, які ви можете взяти або здати в цього НІП (умови прийняття збігаються зі значками початку; для здачі потрібне активне виконане завдання)."
T["Show quest icons on nameplates"] = "Показувати значки завдань на табличках імен"
T["Show a quest start, turn-in, or objective icon beside NPC nameplates."] = "Значок початку, здачі або цілі завдання поруч із табличками імен НІП."

-- Navigation
T["Navigation"] = "Навігація"
T["Waypoint provider"] = "Джерело точки маршруту"
T["Blizzard Map Pins"] = "Позначки карти Blizzard"
T["TomTom (optional addon)"] = "TomTom (необов'язковий аддон)"
T["Show in-world destination marker"] = "Показувати позначку цілі у світі"
T["Show Blizzard's floating destination marker and distance for the tracked quest or map pin. This changes the game's shared navigation setting."] = "Показувати плаваючу позначку цілі від Blizzard і відстань для відстежуваного завдання або позначки на карті. Це змінює спільне налаштування навігації гри."
T["When off, clicks pass through quest start pins to the map. Tooltips remain available, but Shift-click hiding is unavailable. By default, tracking is available on zone maps."] = "Якщо вимкнено, кліки проходять крізь значки початку до карти. Підказки лишаються, але сховати Shift-кліком не можна. Типово відстеження доступне на картах зон."
T["Track from world and continent maps"] = "Відстежувати з карт світу й континентів"
T["Allow clicks on quest start pins to track them on world and continent maps. When off, tooltips remain available, but Shift-click hiding is unavailable on those maps."] = "Дозволити відстеження кліком по значках початку на картах світу й континентів. Якщо вимкнено, підказки лишаються, але сховати Shift-кліком на цих картах не можна."

-- Quest automation
T["Quest automation"] = "Автоматизація завдань"
T["Hold Shift at an NPC to skip automation once."] = "Утримуйте Shift біля НІП, щоб один раз пропустити автоматизацію."
T["Accept quests automatically when you talk to an NPC. Hold Shift to skip."] = "Брати завдання автоматично, коли ви говорите з НІП. Утримуйте Shift, щоб пропустити."
T["Warn on skipped breadcrumbs"] = "Попереджати про пропущені вступні завдання"
T["Show a dialog when you accept a quest before you complete or pick up its breadcrumb quest."] = "Показувати вікно, коли ви берете завдання, не виконавши й не взявши його вступного завдання."
T["Limit auto-accept quest level"] = "Обмежити рівень завдань для автоприйняття"
T["Only auto-accept quests within the level range around your level. Unknown quest levels are left for manual acceptance."] = "Автоматично брати лише завдання в межах рівнів навколо вашого. Завдання з невідомим рівнем беріть вручну."
T["Don't auto-accept grey quests"] = "Не приймати автоматично сірі завдання"
T["Skip quests the game shows as grey (trivial) for your level. You can still accept them manually."] = "Пропускати завдання, які гра показує сірими (низькорівневими) для вашого рівня. Їх усе одно можна взяти вручну."
T["Turn in completed quests automatically. Does not pick when there are multiple rewards. Hold Shift to skip."] = "Автоматично здавати виконані завдання. Не здає, якщо є кілька нагород. Утримуйте Shift, щоб пропустити."

-- Quest tracker (its settings page and the tracker header's right-click menu until 1.4.0 dropped the tracker; its
-- L still has these keys, so they stay here, but no code of it draws them now).
-- stays English: L["Other"], the tracker's group for quests with no zone. It is also the key of that group's
-- collapsed state, which Forever Quest Pins saves; the zone groups' names are game names (UALL Forever's tracker).
T["Quest tracker"] = "Трекер завдань"
T["Group tracked quests by zone and add sort and filter options to Blizzard's tracker."] = "Групувати відстежувані завдання за зонами й додати сортування та фільтри до трекера Blizzard."
T["Enhance quest tracker"] = "Покращений трекер завдань"
T["Sort quests"] = "Сортувати завдання"
T["Blizzard order"] = "Порядок Blizzard"
T["Distance"] = "Відстань"
T["Level"] = "Рівень"
T["Title"] = "Назва"
T["Show quests"] = "Показувати завдання"
T["All tracked quests"] = "Усі відстежувані завдання"
T["Current zone only"] = "Лише поточна зона"
T["Instance quests"] = "Завдання в підземеллях"
T["Completed quests only"] = "Лише виконані завдання"
T["No tracked quests match this filter."] = "Жодне відстежуване завдання не відповідає фільтру."
T["The quest tracker is unavailable in gamepad UI."] = "Трекер завдань недоступний в інтерфейсі геймпада."
T["Bottom spacing: %dpx"] = "Відступ знизу: %d пкс"
T["Select nearest quest"] = "Вибирати найближче завдання"
T["Super-track the closest tracked quest and update it as you move."] = "Робити найближче відстежуване завдання пріоритетним і оновлювати вибір, поки ви рухаєтеся."

-- Interface
T["Interface"] = "Інтерфейс"
T["Show quest item sparkles"] = "Показувати блиск предметів завдань"
T["Keeps the game's quest item sparkle on. The same setting also makes quest givers sparkle. Turning it off requires a full game restart; /reload is not enough."] = "Тримає ввімкненим ігровий блиск предметів завдань. Це саме налаштування додає блиск і тим, хто видає завдання. Щоб вимкнути блиск, потрібен повний перезапуск гри; /reload не досить."

-- Other
-- Only 1.1.4 to 1.1.6 glue this one after the quest tracker page's help line: kept, so that line stays whole.
T["Beta feature, off by default."] = "Бета-функція, типово вимкнена."
T["Hide quest tracker in combat"] = "Ховати трекер завдань у бою"
T["Makes the default objective tracker transparent while you are in combat and restores its opacity afterward. Keeps your manual collapse setting."] = "Робить стандартний трекер цілей прозорим у бою й повертає непрозорість після нього. Ваше ручне згортання зберігається."
T["Debug tooltips"] = "Підказки налагодження"
T["Show quest IDs, NPC IDs, map coordinates, and pin-parent diagnostics on hover."] = "Показувати ID завдань і НІП, координати на карті й діагностику значків при наведенні."
T["Reset hidden quest pins"] = "Скинути сховані значки завдань"
T["%d hidden on this character. Shift-click a map pin to hide it."] = "Сховано на цьому персонажі: %d. Shift-клік по значку на карті ховає його."
T["Show every quest pin you hid with Shift-click on this character. Other characters keep their hidden pins."] = "Показати всі значки, які ви сховали Shift-кліком на цьому персонажі. Інші персонажі зберігають свої сховані значки."
T["Type /fqp for commands and troubleshooting."] = "Введіть /fqp, щоб побачити команди й поради щодо несправностей."

-- Since 1.2 / 1.3: item drop quests, book icon size, minimap button, Questie chat links (settings and the World
-- Map tracking menu's filter list, which copies L at load: see local/update-1.4.1/ForeverQuestPins.md)
T["Item drop quest"] = "Завдання з предметів зі здобичі"
T["Show item drop quest pins"] = "Показувати значки завдань з предметів зі здобичі"
T["Quests you start by looting an item, except class, profession, and dungeon / raid quests."] = "Завдання, які починаються з предмета зі здобичі, крім класових, професійних і завдань підземель / рейдів."
T["Book icon size: %d%%"] = "Розмір значків книг: %d%%"
T["Show minimap button"] = "Показувати кнопку на мінікарті"
T["The minimap button opens Quest Finder on left-click and addon settings on right-click."] = "Кнопка на мінікарті: лівий клік відкриває пошук завдань, правий — налаштування аддона."
T["Turns Questie's plain-text quest links into the game's own clickable quest links. Does nothing while Questie is loaded."] = "Перетворює текстові посилання Questie на завдання на клікабельні посилання гри. Не діє, поки Questie завантажено."
-- Its tracker's filter names (its TrackerFilterLabels table until 1.4.0)
T["All quests"] = "Усі завдання"
T["Tracked only"] = "Лише відстежувані"
