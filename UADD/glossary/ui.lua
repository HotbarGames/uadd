-- UADD glossary: words of addon windows (buttons, tabs, settings). One line per meaning. Rules: docs/GLOSSARY.md.
local E = UADD.Glossary.Add

-- Buttons and actions
E{ id = "ui.close", en = "Close", uk = "Закрити", note = "Button that closes a window. Not 'near' (that is 'Поруч')." }
E{ id = "ui.back", en = "Back", uk = "Назад", note = "Button that returns to the previous page. Not the gear slot (that is gear.cloak)." }
E{ id = "ui.cancel", en = "Cancel", uk = "Скасувати", note = "Button that stops an action and closes the dialog." }
E{ id = "ui.accept", en = "Accept", uk = "Прийняти", note = "Button that agrees to the question and closes the dialog. UALL Forever's word for the game's Accept (UALLF/UI.lua); first used in Auctionator's dialogs, 2026-11-21." }
E{ id = "ui.ok", en = { "OK", "Okay" }, uk = "Гаразд", note = "Button that agrees and closes the dialog." }
E{ id = "ui.yes", en = "Yes", uk = "Так", note = "Answer button in a yes/no dialog." }
E{ id = "ui.no", en = "No", uk = "Ні", note = "Answer button in a yes/no dialog." }
E{ id = "ui.never", en = "Never", uk = "Ніколи", note = "A choice: the feature does not happen (UALL Forever's word for the game's Never); DeleteCheapestItem Reloaded's confirm choice, 2026-12-03." }
E{ id = "ui.enable", en = "Enable", uk = "Увімкнути", note = "Action: turn a feature on." }
E{ id = "ui.disable", en = "Disable", uk = "Вимкнути", note = "Action: turn a feature off." }
E{ id = "ui.show", en = "Show", uk = "Показати", note = "Action: make a frame or icon visible." }
E{ id = "ui.hide", en = "Hide", uk = "Сховати", note = "Action: make a frame or icon invisible. Not 'a hiding place'." }
E{ id = "ui.reset", en = "Reset", uk = "Скинути", note = "Action: put settings or a frame back to the start values." }
E{ id = "ui.reject", en = "Reject", uk = "Відхилити", note = "Button that says no to an invite or offer and closes the dialog. UALL Forever's word for the game's Reject (UALLF/UI.lua); first used in Attune's raid invite, 2026-11-21." }
E{ id = "ui.save", en = "Save", uk = "Зберегти", note = "Button that keeps what was typed or changed. UALL Forever's word for the game's Save (UALLF/UI.lua); first used in Attune's raid rename dialog, 2026-11-21." }
E{ id = "ui.empty", en = "Empty", uk = "Порожньо", note = "State: a list or slot holds nothing. UALL Forever's word for the game's EMPTY (UALLF/UI.lua); first used on Auctionator's shopping lists, 2026-11-21." }
E{ id = "ui.unlock", en = "Unlock", uk = "Відкрити", note = "Button that unlocks something locked (Bagnon's vault). UALL Forever's word for the game's UNLOCK (UALLF/UI.lua), 2026-11-21." }
E{ id = "ui.leave", en = "Leave", uk = "Покинути", note = "Button that leaves a place or a group (Bagnon's vault). UALL Forever's word for the game's CHAT_LEAVE (UALLF/UI.lua), 2026-11-21." }
E{ id = "ui.delete", en = "Delete", uk = "Видалити", note = "Button that removes something for good (a profile, a note)." }
E{ id = "ui.remove_from_list", en = "Remove", uk = "Прибрати", note = "Button that takes an entry off a list; the thing itself stays (not ui.delete). DeleteCheapestItem Reloaded, 2026-11-22." }
E{ id = "ui.ignore_list", en = "Ignore List", uk = "Список ігнорування", note = "Items an addon skips (\"Ignored Items\": «Ігноровані предмети»). DeleteCheapestItem Reloaded, 2026-11-22." }
E{ id = "ui.import", en = "Import", uk = "Імпорт", note = "Button or tab that loads data from somewhere else." }
E{ id = "ui.search", en = "Search", uk = "Пошук", note = "Search button, search box label or search tab." }
E{ id = "ui.name", en = "Name", uk = "Назва", note = "Label over the box where a thing's name is typed (Baganator's category editor, the game's NAME, 2026-12-21). A person's name is «Ім'я»." }
E{ id = "ui.reload_ui", en = "Reload UI", uk = "Перезавантажити інтерфейс", note = "Button or action that runs /reload." }
E{ id = "ui.reload_ui_short", en = "Reload UI", uk = "Перезавантажити", note = "Short form for a narrow pop-up button; the full form is ui.reload_ui." }
E{ id = "ui.dont_show_again", en = "Don't show again", uk = "Більше не показувати", note = "Checkbox or button on a notice." }
E{ id = "ui.more_info", en = "More Info", uk = "Докладніше", note = "Link or label that leads to more details." }

-- Things an addon makes or is
E{ id = "ui.macro", en = { "Macro", "Macros" }, uk = "Макрос", note = "A game macro (/macro); many: макроси. UALL: «Загальні макроси» (first used by UADD_AutoPotion)." }
E{ id = "ui.addon", en = { "Addon", "AddOn", "Addons" }, uk = "Аддон", note = "A game addon (many: аддони); used by every module." }

-- States
E{ id = "ui.enabled", en = "Enabled", uk = "Увімкнено", note = "State: a feature is on. Also a choice in a drop-down." }
E{ id = "ui.disabled", en = "Disabled", uk = "Вимкнено", note = "State: a feature is off. Also a choice in a drop-down." }
E{ id = "ui.time_active", en = "Active", uk = "Активність", note = "A kind of play time in a time breakdown (next to Travelling, Idle, Flying), not a quest state (quest.state_active)." }

-- Messages
E{ id = "ui.error", en = "Error", uk = "Помилка", note = "Title or tag of an error message." }
E{ id = "ui.warning", en = "Warning", uk = "Попередження", note = "Title or tag of a warning message." }
E{ id = "ui.information", en = "Information", uk = "Інформація", note = "Title or tag of an info message." }

-- Settings windows: tabs and groups
E{ id = "ui.settings", en = { "Settings", "Options" }, uk = "Налаштування", note = "Noun: the settings window, tab or menu entry of an addon." }
E{ id = "ui.option", en = "Option", uk = "Параметр", note = "One option of an addon (a checkbox, a slider): «параметр», never «опція». Plural: параметри. 2026-12-21, LeatrixPlus and LeatrixMaps said it two ways." }
E{ id = "ui.address_you", en = "Address form (you)", uk = "Ви", note = "Every text speaks to the player as «Ви» (ви, ваш, Натисніть), never «Ти» (ти, твій, Натисни). 2026-12-21: 3402 texts say Ви, 45 said Ти; WoW Fitness and WoW Forever Fitness were changed." }
E{ id = "ui.options_tab", en = "Options", uk = "Параметри", note = "An Options tab or page inside a window that is itself called Settings, so the two names differ." }
E{ id = "ui.general", en = "General", uk = "Загальне", note = "Name of the first, general settings tab." }
E{ id = "ui.advanced", en = "Advanced", uk = "Розширені", note = "Name of the advanced settings tab (short for 'advanced settings')." }
E{ id = "ui.advanced_settings", en = { "Advanced Options", "Advanced Settings" }, uk = "Розширені налаштування", note = "Heading of the advanced settings group." }
E{ id = "ui.appearance", en = "Appearance", uk = "Вигляд", note = "Settings group about how something looks." }
E{ id = "ui.sounds", en = "Sounds", uk = "Звуки", note = "Settings group about sounds." }
E{ id = "ui.tooltips", en = "Tooltips", uk = "Підказки", note = "The small pop-up text boxes on mouse-over; also the settings tab about them." }
E{ id = "ui.icons", en = "Icons", uk = "Значки", note = "Small pictures (on maps, frames); also the settings tab about them." }
E{ id = "ui.background_color", en = "Background Color", uk = "Колір фону", note = "Colour of a frame's background." }
E{ id = "ui.font", en = "Font", uk = "Шрифт", note = "Typeface setting." }
E{ id = "ui.font_size", en = "Font Size", uk = "Розмір шрифту", note = "Text size setting." }
E{ id = "ui.size", en = "Size", uk = "Розмір", note = "How big a frame or icon is." }
E{ id = "ui.scale", en = "Scale", uk = "Масштаб", note = "Scale slider of a frame (x0.5 .. x2)." }

-- Mouse
E{ id = "ui.left_click", en = "Left Click", uk = "Лівий клік", note = "Mouse action, in tooltips that list what a click does." }
E{ id = "ui.right_click", en = "Right Click", uk = "Правий клік", note = "Mouse action, in tooltips that list what a click does." }
E{ id = "ui.key_binding", en = "Key Binding", uk = "Прив'язка клавіші", note = "A key the player sets in the game's Key Bindings for an addon's action. lead's choice 2026-11-20, LiteMount." }
E{ id = "ui.rule", en = "Rule", uk = "Правило", note = "One line of an addon's if-then list the player builds (LiteMount's mount rules). lead's choice 2026-11-20." }
E{ id = "ui.condition", en = "Condition", uk = "Умова", note = "The 'if' part of a rule (LiteMount). lead's choice 2026-11-20." }
E{ id = "ui.action", en = "Action", uk = "Дія", note = "The 'then' part of a rule: what the addon does (LiteMount). lead's choice 2026-11-20." }

-- The addon's own button on the minimap (LibDBIcon). Not the quest pins on the minimap: see map.minimap_pins.
E{ id = "ui.minimap_button", en = { "Minimap Button", "Minimap Icon" }, uk = "Кнопка на мінікарті", note = "The addon's own round button at the edge of the minimap." }
E{ id = "ui.show_minimap_button", en = "Show Minimap Button", uk = "Кнопка на мінікарті", note = "Checkbox that shows or hides the addon's minimap button. The label names the thing." }
E{ id = "ui.hide_minimap_button", en = { "Hide Minimap Button", "Hide Minimap Icon" }, uk = "Сховати кнопку на мінікарті", note = "Action (for example Ctrl+Right Click) that hides the addon's minimap button." }

-- Map pins an addon draws
E{ id = "map.map_pins", en = "Map Icons", uk = "Значки на карті", note = "Markers an addon draws on the world map (quests, NPCs, nodes)." }
E{ id = "ui.addon_compartment", en = "Addon Compartment", uk = "Меню аддонів", note = "The game's button by the minimap that lists addons. Not «відсік», not «панель»." }
E{ id = "ui.data_feed", en = "Data feed", uk = "Стрічка даних", note = "A LibDataBroker (LDB) feed that a panel addon (Titan Panel, Bazooka) shows." }
E{ id = "map.minimap_pins", en = "Minimap Icons", uk = "Значки на мінікарті", note = "Markers an addon draws on the minimap. Not the addon's own button (ui.minimap_button)." }

-- Profiles (AceDB-style profile pages)
E{ id = "ui.profiles", en = "Profiles", uk = "Профілі", note = "Saved sets of settings; also the profiles tab." }
E{ id = "ui.profile_default", en = "Default", uk = "Типовий", note = "Name of the default profile (masculine: профіль). For 'default value' use another entry." }
E{ id = "ui.default_value", en = "Default", uk = "Типово", note = "By default: the value a setting has before you change it ('Default: 12'). Not the profile name (ui.profile_default)." }
E{ id = "ui.profile_new", en = "New", uk = "Новий", note = "Button or box that makes a new profile (masculine: профіль)." }
E{ id = "ui.profile_copy_from", en = "Copy From", uk = "Копіювати з", note = "Drop-down: copy settings from another profile." }
E{ id = "ui.profile_current", en = "Current Profile:", uk = "Поточний профіль:", note = "Label before the name of the profile in use." }
E{ id = "ui.profile_existing", en = "Existing Profiles", uk = "Наявні профілі", note = "Drop-down with the saved profiles." }
E{ id = "ui.profile_reset", en = "Reset Profile", uk = "Скинути профіль", note = "Button: put the current profile back to defaults." }
E{ id = "ui.profile_delete", en = "Delete a Profile", uk = "Видалити профіль", note = "Heading or drop-down for deleting a profile." }
E{ id = "ui.profile_manage", en = "Manage Profiles", uk = "Керування профілями", note = "Heading of the profiles page." }
E{ id = "ui.classic_look", en = "Classic", uk = "Класика", note = "Name of a look in a list of styles or themes (bar text layout, level card theme). A noun, so it fits any gender. Not the OpenMap map choice (map.classic_map)." }

-- Buttons and page names first needed by LiteMount (lead's choice, 2026-11-21; the owner may change them)
E{ id = "ui.add", en = "Add", uk = "Додати", note = "Button: add an item to a list. LiteMount, 2026-11-21." }
E{ id = "ui.edit", en = "Edit", uk = "Змінити", note = "Button: change the picked item. LiteMount, 2026-11-21." }
E{ id = "ui.revert", en = "Revert", uk = "Відкотити", note = "Button: undo changes not saved yet. LiteMount, 2026-11-21." }
E{ id = "ui.defaults", en = "Defaults", uk = "Типові", note = "Button: put settings back to defaults (short form of «Типові налаштування»). LiteMount, 2026-11-21." }
E{ id = "ui.rename", en = "Rename", uk = "Перейменувати", note = "Button or menu item: give a new name. LiteMount, 2026-11-21." }
E{ id = "ui.rules_page", en = "Rules", uk = "Правила", note = "Page of rules that pick what happens (LiteMount's mount rules). lead's choice, 2026-11-21." }

-- Chat and messenger words first needed by WhatTheWhisper (lead's choice, 2026-11-22; the owner may change them)
E{ id = "chat.toast", en = "Toast", uk = "Сповіщення", note = "A small pop-up that tells of a new whisper. WhatTheWhisper, 2026-11-22." }
E{ id = "ui.skin", en = "Skin", uk = "Скін", note = "A look for a window (its colours and frame). WhatTheWhisper, 2026-11-22." }
E{ id = "chat.spam", en = "Spam", uk = "Спам", note = "Unwanted mass messages. WhatTheWhisper, 2026-11-22." }
E{ id = "chat.report", en = "Report", uk = "Поскаржитися", note = "Button: report a player to the game. Not ui.report_bug. WhatTheWhisper, 2026-11-22." }
E{ id = "ui.layout_tabbed", en = "Tabbed", uk = "З вкладками", note = "A window layout with tabs; not the Tabs page («Вкладки»). WhatTheWhisper, 2026-11-22." }
E{ id = "ui.layout_hybrid", en = "Hybrid", uk = "Змішане", note = "A window layout that mixes two others. WhatTheWhisper, 2026-11-22." }
E{ id = "chat.emoticons", en = "Emoticons", uk = "Смайли", note = "Small faces typed in chat. WhatTheWhisper, 2026-11-22." }
E{ id = "game.realm", en = "Realm", uk = "Реалм", note = "A game server. UALL Forever's UI word (реалм, реалму). WhatTheWhisper, 2026-11-22." }
E{ id = "game.race", en = "Race", uk = "Раса", note = "A character's race (the field, not a race name). WhatTheWhisper, 2026-11-22." }
E{ id = "chat.whisper_verb", en = "Whisper", uk = "Шепнути", note = "Button or menu item: send a whisper. WhatTheWhisper, 2026-11-22." }
E{ id = "chat.nickname", en = "Nickname", uk = "Прізвисько", note = "A name the player gives another player in their own list. Not «псевдонім». WhatTheWhisper, 2026-11-22." }
E{ id = "ui.pop_out", en = "Pop out", uk = "Відокремити", note = "Move a tab into its own window. WhatTheWhisper, 2026-11-22." }
E{ id = "ui.dock", en = "Dock", uk = "Приєднати", note = "Put a separate window back as a tab. WhatTheWhisper, 2026-11-22." }
E{ id = "ui.pin_item", en = "Pin to top", uk = "Закріпити", note = "Keep a conversation at the top of a list. Not map.pin («Позначка»). WhatTheWhisper, 2026-11-22." }
E{ id = "chat.aka", en = "aka", uk = "або", note = "Before another name of the same player. WhatTheWhisper, 2026-11-22." }
E{ id = "chat.online", en = "Online", uk = "У мережі", note = "A friend's state: logged in. WhatTheWhisper, 2026-11-22." }
E{ id = "chat.muted", en = "Muted", uk = "Без звуку", note = "A conversation that plays no sound. WhatTheWhisper, 2026-11-22." }
E{ id = "ui.markers", en = "Markers", uk = "Мітки", note = "Small marks on list rows (unread, pinned). WhatTheWhisper, 2026-11-22." }
E{ id = "chat.messenger", en = "Messenger", uk = "Месенджер", note = "A chat window for private talks. WhatTheWhisper, 2026-11-22." }
E{ id = "chat.reaction", en = "Reaction", uk = "Реакція", note = "A small emoji put on a message. WhatTheWhisper, 2026-11-22." }
E{ id = "chat.request", en = "Request", uk = "Запит", note = "A message request from someone not in the list. WhatTheWhisper, 2026-11-22." }
E{ id = "chat.block", en = "Block", uk = "Заблокувати", note = "Button: stop a player's messages. WhatTheWhisper, 2026-11-22." }
E{ id = "chat.channel", en = "Channel", uk = "Канал", note = "A chat channel (Trade, General, a custom one). WhatTheWhisper, 2026-11-22." }
E{ id = "chat.group_chat", en = "Group chat", uk = "Груповий чат", note = "A party, raid or guild conversation. WhatTheWhisper, 2026-11-22." }
E{ id = "chat.seen", en = "Seen", uk = "Переглянуто", note = "Read receipt under a sent message. WhatTheWhisper, 2026-11-22." }
E{ id = "chat.typing", en = "typing...", uk = "пише...", note = "The other player is typing. WhatTheWhisper, 2026-11-22." }

-- Words first needed by BugSack (lead's choice, 2026-11-22; the owner may change them)
E{ id = "ui.bug", en = "Bug", uk = "Помилка", note = "A Lua error an addon caught and keeps in a list. Same Ukrainian as ui.error, another meaning: see docs/GLOSSARY.md. BugSack, 2026-11-22." }
E{ id = "ui.session", en = "Session", uk = "Сесія", note = "One run of the game, from login to logout. BugSack, 2026-11-22." }
E{ id = "ui.send", en = "Send", uk = "Надіслати", note = "Button: send something to another player. BugSack, 2026-11-22." }
E{ id = "ui.filter", en = "Filter", uk = "Фільтр", note = "Label of a search box that narrows a list. Not ui.filters (a page of filters). BugSack, 2026-11-22." }
E{ id = "ui.today", en = "Today", uk = "Сьогодні", note = "Before a clock time of today. BugSack, 2026-11-22." }
E{ id = "ui.next", en = "Next", uk = "Далі", note = "Button: the next item or page. Pairs with ui.back. BugSack, 2026-11-22." }
E{ id = "ui.sound", en = "Sound", uk = "Звук", note = "One sound to play. Not ui.sounds (a settings group). BugSack, 2026-11-22." }
E{ id = "ui.auto_popup", en = "Auto popup", uk = "Автовідкриття", note = "Option: open the window by itself when something happens. BugSack, 2026-11-22." }
E{ id = "ui.chat_output", en = "Chat frame output", uk = "Повідомлення в чат", note = "Option: also write a line to the chat window. BugSack, 2026-11-22." }
E{ id = "ui.master_channel", en = "Master", uk = "Загальний канал звуку", note = "The game's main sound channel (Master volume). BugSack, 2026-11-22." }
E{ id = "ui.wipe", en = "Wipe", uk = "Стерти", note = "Button: delete all saved entries for good. Not ui.clear (empty a field or a list on screen). BugSack, 2026-11-22." }
E{ id = "ui.addon_compartment_button", en = "Addon compartment button", uk = "Кнопка в меню аддонів", note = "Option: show the addon in the game's addon menu by the minimap (ui.addon_compartment). BugSack, 2026-11-22." }
E{ id = "ui.auto_leave", en = "Auto leave", uk = "Автовихід", note = "Option: leave the group by itself once the layer swap is done (LayerSwap). lead's choice 2026-11-27." }
E{ id = "ui.addon_module", en = "Module", uk = "Модуль", note = "A part of an addon the player can turn on or off (Mastercraft's Modules tab). lead's choice 2026-11-27." }
E{ id = "ui.dark_mode", en = "Dark Mode", uk = "Темний режим", note = "Option: dark look of a window. Dungeon Journal, 2026-12-01." }
E{ id = "ui.records", en = "Records", uk = "Рекорди", note = "Road to Sixty: the Stats screen heading of personal bests. Not a list of log entries, 2026-12-01." }
-- Leatrix Plus, 2026-12-01 (UALL Forever's word where it has one)
E{ id = "ui.info_card", en = { "Info card", "Info Cards" }, uk = "Картка інформації", note = "A small card with details about a pointed-at player, item or spell (many: картки інформації). Leatrix Plus, 2026-12-01." }
E{ id = "ui.flare", en = { "Flare", "Flares" }, uk = "Мітка", note = "A marker a player puts on the ground for a group. Not ui.markers (marks on list rows) nor map.pinpoint (a waypoint). Lead's word, Leatrix Plus, 2026-12-01." }
E{ id = "ui.border", en = { "Border", "Borders" }, uk = "Рамка", note = "The edge line of a frame or of the screen (many: рамки). UALL Forever's word. The frame itself (a unit frame) is also «рамка»: «Frame Border» = «Рамка» (one word, no «рамка рамки»). Lead 2026-12-05 (EllesmereUI's «кайма» is not used). Leatrix Plus, 2026-12-01." }
E{ id = "ui.anchor", en = "Anchor", uk = "Прив'язка", note = "Where a tooltip or window is fastened (to the cursor or a corner). Not a key binding. Leatrix Plus, 2026-12-01." }
E{ id = "ui.offset", en = "Offset", uk = "Зсув", note = "A shift of a position in pixels (Зсув по X). Leatrix Plus, 2026-12-01." }
E{ id = "ui.movie", en = { "Movie", "Movies" }, uk = "Відеоролик", note = "A game video (a cutscene). UALL Forever says «Ролик»; ours is the long form (many: відеоролики). Leatrix Plus, 2026-12-01." }
E{ id = "ui.chat_frame", en = "Chat Frame", uk = "Вікно чату", note = "The window the chat shows in. UALL Forever's word. Leatrix Plus, 2026-12-01." }
E{ id = "ui.dressing_room", en = "Dressing Room", uk = "Гардеробна", note = "The window that shows a character wearing items. UALL Forever's word (the other word is banned: tools/test_banned_words.py). Leatrix Plus, 2026-12-01." }
E{ id = "ui.sound_finder", en = { "Sound finder", "Sound Finder" }, uk = "Пошук звуків", note = "A tool that finds the file number of a playing sound. Ours. Leatrix Plus, 2026-12-01." }
E{ id = "ui.exceptions", en = "Exceptions", uk = "Винятки", note = "A tab or list of things that break the general rule. Leatrix Plus, 2026-12-01." }
E{ id = "ui.keyboard_key", en = "Key", uk = "Клавіша", note = "A key of the keyboard or the key an action is set to. Not item.key (a door key). Leatrix Plus, 2026-12-01." }
E{ id = "ui.sound_kit", en = { "Sound kit", "sound kit" }, uk = "набір звуків", note = "The game's group of sounds played together for one event (a spell, a creature's voice). Leatrix Sounds, 2026-12-01." }
E{ id = "ui.summon", en = { "Summon", "Summons" }, uk = "Виклик", note = "A request from a player to bring you to them (many: виклики). Not game.mount_summon. Leatrix Plus, 2026-12-02." }
E{ id = "ui.community", en = { "Community", "Communities" }, uk = "Спільнота", note = "A Blizzard chat community (many: спільноти; членів спільнот). Leatrix Plus, 2026-12-02." }
E{ id = "ui.mute", en = "Mute sound", uk = "Заглушити звук", note = "Stop a sound from playing in the game (Leatrix Plus says «Заглушити»). Undone by ui.unmute. Leatrix Sounds, 2026-12-01." }
E{ id = "ui.muted_sounds", en = "Muted", uk = "Заглушені", note = "Sounds the player muted (a list filter). Not chat.muted (a conversation without sound). Leatrix Sounds, 2026-12-01." }
E{ id = "ui.unmute", en = "Unmute sound", uk = "Зняти заглушення", note = "Undo ui.mute; «Увімкнути звук» is banned in this module (test_banned_words.py). Leatrix Sounds, 2026-12-01." }
E{ id = "ui.unplayable", en = "Unplayable", uk = "Недоступні", note = "Sounds that cannot play: locked, missing or with no audio (a list filter). Leatrix Sounds, 2026-12-01." }
E{ id = "ui.previous", en = "Previous", uk = "Назад", note = "Button: play or show the item before this one. Pairs with ui.next; the same word as ui.back. Leatrix Sounds, 2026-12-01." }
E{ id = "ui.change", en = "change", uk = "зміна", note = "A change, or the amount a value changed (зміна наявного золота). Road to Sixty, OneForAll, 2026-12-01." }
E{ id = "ui.colour_gold", en = "Gold", uk = "Золотий", note = "A colour (a pin or line colour list); not game.gold (money). OpenMap, lead 2026-12-05." }
E{ id = "ui.strata", en = "Strata", uk = "Шар", note = "Which layer a frame draws on (Frame Strata). Not «ярус». EllesmereUI, lead 2026-12-05." }
E{ id = "ui.cooldown_swipe", en = "Swipe", uk = "Анімація", note = "The dark sweep over an icon while it cools down (Cooldown Swipe = анімація перезарядки). Not «затемнення», «обертання». EllesmereUI, lead 2026-12-05." }
E{ id = "ui.hash_line", en = "Hash Line", uk = "Лінія-позначка", note = "A thin mark line on a bar at a set value. Not «лінія поділок» (pips are «поділки»). EllesmereUI, lead 2026-12-05." }
