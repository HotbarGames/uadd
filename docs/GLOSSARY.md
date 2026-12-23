# The word base (glossary)

Many addons use the same words. "Settings", "Quest", "Close". We want them to read the same in Ukrainian in every
module. So the words live in one place: the word base. Modules point at it. They do not copy the Ukrainian.

The base is sorted by **meaning**, not by English text. One English word can mean two things. Then it gets two
entries, with two ids.

```mermaid
flowchart LR
    A["UADD/glossary/*.lua<br/>E{ id = &quot;ui.settings&quot;, uk = &quot;Налаштування&quot; }"] --> B["UADD_Questie/ui/strings.lua<br/>[&quot;Settings&quot;] = G&quot;ui.settings&quot;"]
    A --> C["UADD_Other/ui/strings.lua<br/>[&quot;Options&quot;] = G&quot;ui.settings&quot;"]
```

## Where things are

- `UADD/Glossary.lua` – the code. It loads first, before every module.
- `UADD/glossary/*.lua` – the words, one line per meaning:
  - `ui.lua` – buttons, menus, settings, profiles, the minimap button.
  - `game.lua` – game words: quest, NPC, zone, level, classes, races.
  - `quests.lua` – quest states, quest tags, quest messages, tracker actions.
  - `professions.lua` – professions, trainers, ranks, weapon skills.
  - `world.lua` – town NPCs, vendor types, holidays, auction house words (lot, bid, buyout, undercut, stack).
  - `journal.lua` – Dungeon Journal words: loot filters, item stats, gear slots, favourites.
  - `loot.lua` – AtlasLoot Forever: difficulties, loot tables, calculators, content phases.
  - `map.lua` – map pins, waypoints, zoom, floors, TomTom's arrow and coordinates.
  - `rares.lua` – RareScanner: rares, treasures, the explorer, collections, its filters.
  - `gear.lua` – Pawn: scales, stat weights, upgrades, gems and sockets, more item stats; GearQuest Forever: spec, guide, hunt, log, simulator, score.
  - `rts.lua` – Road to Sixty: history, gear bar, Social screen, range bar, level-up chat lines.
  - `meter.lua` – Details! Damage Meter: meter columns, modes, window and bar settings (Segment, Healing Done, Uptime, Row, Title Bar, ...).
  - `raid.lua` – Deadly Boss Mods: boss-fight alerts, adds, phases, timers, raid checks.
  - `raid2.lua` – BigWigs: boss mechanics (knockback, pools, bombs), bar and message settings, sound channels, import and export.
  - `plates.lua` – Plater: nameplate bars, auras, glows, animations, hooks and mods, unit kinds.
  - `fitness.lua` – fitness addons (Flight Path Fitness, ...): exercises, muscles, body parts, workout gear (ids `fit.*`). General words a fitness addon uses in its own sense (Core, Start, Hard) are not here: they are SENSE entries in `tools/word_allow.py`.
  - `fitness2.lua` – fitness, part 2: the exercise words WoW Forever Fitness added (ids `fit.*`).
  - `bags.lua` – Baganator, Syndicator: banks, bag views, categories, sorting, item search chips, transfers, guild bank logs (ids `bag.*`).
- `tools/glossary.py` – the checker.

## One entry

```lua
E{ id = "ui.close", en = "Close", uk = "Закрити", note = "Button: close a window." }
E{ id = "ui.settings", en = { "Settings", "Options" }, uk = "Налаштування", note = "The addon's settings menu." }
```

- `id` – a name for the meaning: `area.name`, lower case, `_` between words. Never change it once a module uses it.
- `en` – the English text. A list when several wordings mean exactly the same thing.
- `uk` – the Ukrainian text. Exactly what the player sees.
- `note` – one short line: what it means and where it shows up. This is what keeps two meanings apart.

## Is it the same meaning?

Link two strings to one entry only when **all** of these are true:

1. The thing is the same. A quest you track is not a music track. A "Close" button is not "close" (near).
2. It sits in the same kind of place: a button, a heading, a setting name, a tag.
3. The Ukrainian form fits both. Ukrainian words change with gender and number. "Доступне" fits "завдання". It
   does not fit "предмет".
4. You looked at how the addon uses the string. Do not guess from the English alone.

If one is false, make a second entry with its own id and a note that says how it differs.

Real cases from Questie (the two Layer rows: OpenMap and LayerSwap):

| English | Meaning | Entry |
| --- | --- | --- |
| Minimap Icons | quest marks drawn on the minimap | `map.minimap_pins` |
| Minimap Button | the addon's own button on the minimap | `ui.minimap_button` |
| Default | the name of the first profile ("Типовий") | `ui.profile_default` |
| default (value) | the value a setting has before you change it | not this entry |
| Legendary | a quest tag ("Легендарне") | `quest.tag_legendary` |
| Legendary | item quality ("Легендарний") | would be a new entry |
| Drink, Repair | what a vendor sells (nouns) | `vendor.drink`, `vendor.repair` |
| Layer | a drawn layer of the map, OpenMap ("Шар") | `map.layer` |
| Layer | a copy of the server's world, LayerSwap ("Лейер": the owner's word, 2026-11-18) | `game.server_layer` |
| Mount | what you ride or fly on, LiteMount ("Маунт": the owner's word, 2026-11-20; RareScanner's older texts: «їздові тварини») | `game.mount` |
| Flag | LiteMount: a tag on a mount, Fly or Favorite ("Прапор": lead's choice, 2026-11-20) | `game.mount_flag` |
| Flags | Questie's debug bit flags ("Прапорці") | not this entry |
| Pinpoint | Waypoint UI: the waypoint once the player is close ("Мітка": the owner's word, 2026-11-20; «точна позначка» banned in UADD_WaypointUI) | `map.pinpoint` |
| Pin | a pin the player drops on the map ("Позначка") | `map.pin`, not `map.pinpoint` |
| Navigator | Waypoint UI: the arrow at the screen's edge ("Навігатор": the owner's word, 2026-11-20; «покажчик» banned there) | `map.navigator` |
| Pathfinding | Waypoint UI: a route built to the target ("Прокладання маршруту": the owner's word, 2026-11-20; «пошук шляху» banned there) | `map.pathfinding` |
| Context Icon | Waypoint UI: the icon above the target ("Значок цілі": the owner's word, 2026-11-20; «контекстний значок» banned there) | `map.context_icon` |
| Camping | UALL Forever's camp system, Mastercraft ("Табір": lead's choice, 2026-11-19) | `game.camping` |
| Camping | waiting at a spawn for a mob | not this entry («чатування» is banned in UADD_Mastercraft) |
| Lure | a fishing lure, Mastercraft ("приманка", never «принада») | `prof.lure` |
| Map Icons | marks an addon draws on the map, RareScanner's too ("Значки") | `map.map_pins` |
| Resistance | one resistance to a spell school, AutoPotion ("Опір") | `stat.resistance` |
| Attack Power In Forms | attack power only in druid animal forms, Pawn ("Сила атаки у формах": ClassicUA's wording) | `stat.feral_attack_power`, not `stat.attack_power` |
| Resistances | a filter heading for all of them, Dungeon Journal ("Опори") | `game.resistances` |
| Tip | money a buyer adds for the crafter, Mastercraft ("чайові") | `prof.tip` |
| Tip | a hint ("порада") | not this entry |
| Defaults | a button that puts settings back, LiteMount ("Типові") | `ui.defaults` |
| default (value) | the value before you change it | not this entry |
| Vignettes | the game's own map marks for rares and treasures ("Ігрові позначки") | `rare.vignettes` |
| Map pin | a pin the player drops, OpenMap ("Позначка") | `map.pin` |
| Quest start pin | Forever Quest Pins: the icon it draws where a quest is given ("Значок початку завдання": lead's choice, 2026-11-20) | `quest.start_pin`, not `map.pin` |
| Breadcrumb quest | a short quest that sends you to another quest giver ("Вступне завдання": lead's choice, 2026-11-20; never «хлібні крихти») | `quest.breadcrumb` |
| Repeatable | a quest tag ("Повторюване") | `quest.tag_repeatable` |
| Repeatable | a rare that comes back, RareScanner ("Що з'являється знову") | `rare.repeatable` |
| Scale | Pawn: a set of stat weights that values an item ("Шкала") | `gear.scale` |
| Scale | the size of a window or the UI (UALL's «Масштаб») | not this entry («масштаб» is banned in UADD_Pawn) |
| Node | GatherMate2: a spot to gather from, a herb, vein or fish pool ("Точка збору": lead's choice, 2026-11-20) | `prof.node` |
| Treasure | GatherMate2: a kind of node, chests ("Скарби") | `prof.node_treasure` |
| Nameplates | the name bars over units' heads ("Таблички імен", never «індикатор імені») | `game.nameplates` |
| Enchanting | the profession ("Накладання чарів": UALL Forever's word; owner 2026-11-20) | `prof.enchanting` |
| Enchant | an enchantment put on an item ("Зачарування") | `gear.enchant` |
| Legendary | an item's quality ("Легендарний"), not the quest tag ("Легендарне") | `gear.quality_legendary`, `quest.tag_legendary` |
| Epic | an item's quality ("Епічний"), not the quest tag ("Епічне") | `gear.quality_epic`, `quest.tag_epic` |
| Rare | an item's quality ("Рідкісний"), not a rare mob, nor OpenMap's map filter for rare NPCs (same word) | `gear.quality_rare`, `map.filter_rare` |
| Soulbound | an item bound to you ("Персональний": ClassicUA's word, before UALL Forever's «Прив'язаний до душі») | `gear.soulbound` |
| Trainer | any trainer, in an addon's own text ("Тренер": UALL Forever's NpcNames, ClassicUA's «тренер ...»; lead 2026-12-05) | `npc.trainer` |
| Skinning Trainer, ... | the title over a named trainer, as UALL Forever shows it ("Тренер Білування"; owner 2026-11-20) | `npc.trainer_*` |
| Guide | Mastercraft's levelling guide ("Посібник"; UALL Forever's «Наставник» is a person who guides) | `prof.guide` |
| Guide | GearQuest Forever's talking guide that shows the way ("Гід": a person, гіда, гіду) | `gear.guide` |
| Pin | a mark the player drops on the map ("Позначка") | `map.pin` |
| Pin to top | keep a conversation at the top of a list ("Закріпити"; WhatTheWhisper) | `ui.pin_item` |
| Report | tell the addon's author about a bug ("Повідомити про помилку") | `ui.report_bug` |
| Report | report a player to the game ("Поскаржитися"; WhatTheWhisper) | `chat.report` |
| Tabbed, Tabs | a window layout with tabs ("З вкладками") is not the Tabs page ("Вкладки") | `ui.layout_tabbed` |
| Remove | take an entry off a list, the thing stays ("Прибрати"; DeleteCheapestItem Reloaded), not Delete ("Видалити", for good) | `ui.remove_from_list` |
| Markers | small marks on list rows ("Мітки"; WhatTheWhisper), not Waypoint UI's pinpoint ("Мітка", one waypoint) | `ui.markers` |
| Bug | a Lua error an addon caught and keeps, BugSack ("Помилка") | `ui.bug` |
| Error | the tag of an error message ("Помилка"): same word, its own entry | `ui.error` |
| Wipe | delete saved entries for good, BugSack ("Стерти") | `ui.wipe` |
| Clear | empty a field or a list on screen ("Очистити") | `ui.clear` |
| Family | a hunter pet's family, OneForAll ("Родина"; lead's choice 2026-11-23) | `game.pet_family`, not `game.mount_family` |
| Pet | a hunter's or warlock's pet, OneForAll ("Вихованець": ClassicUA's word; «улюбленець» banned there) | `game.pet` |
| Ability | a pet's ability, OneForAll ("Вміння") | `game.pet_ability` |
| Skill | a profession's skill points, OneForAll ("Навичка") | `game.skill_points`, not `game.pet_ability` |
| Flare | a marker put on the ground for a group, Leatrix Plus ("Мітка"), not list-row Markers nor a waypoint | `ui.flare` |
| Border | the edge line of a frame or the screen ("Рамка": UALL Forever's word); "Frame Border" is one word «Рамка» (no «рамка рамки»; lead 2026-12-05, EllesmereUI's «кайма» is banned) | `ui.border`, `ui.frame` |
| Bar | a bar that fills: health, XP, cast ("Смуга"; lead 2026-12-05) | `ui.status_bar`, `ui.cast_bar` |
| Bar | a row of buttons ("Панель дій") | `ui.action_bar`, not `ui.status_bar` |
| Bag | an item bag ("Сумка": the owner's word, 2026-12-05; «торба» and «торбинка» banned; a pouch is «сумочка») | `item.bag`, `bag.reagent_bag` |
| Zeppelin, Airship | the flying ride between continents ("Дирижабль": the owner's word, 2026-12-05; «цепелін» banned) | `map.zeppelin`, `map.zeppelins` |
| Spell ID | the label before a spell's number ("ID закляття", as «Закляття») | `id.spell`, `game.spell` |
| Option | one option of an addon, a checkbox or slider ("Параметр", plural «параметри»; never «опція», banned in Leatrix Plus; 2026-12-21) | `ui.option` |
| You (address) | how every text speaks to the player: «Ви», «ваш», «Натисніть» (never «Ти», «Натисни»; 2026-12-21, 3402 texts against 45) | `ui.address_you` |
| Settings, Options | an addon's settings ("Налаштування"; «параметри» only for an Options tab inside Settings) | `ui.settings`, `ui.options_tab` |
| Equipped | an item is worn ("Вдягнено"; lead 2026-12-05) | `ui.equipped` |
| Select, Choose | pick from a list ("Вибрати", "Виберіть ..."; not «обрати») | `ui.select` |
| Strata | the layer a frame draws on ("Шар"; not «ярус») | `ui.strata` |
| Swipe | the sweep over a cooling icon ("Анімація", "анімація перезарядки") | `ui.cooldown_swipe` |
| Hash Line | a mark line on a bar ("Лінія-позначка"; pips are «поділки») | `ui.hash_line` |
| More UI terms (Spark, Tick, Gap, Ring, Pass, Talking Head, ...) | more rows in `docs/GLOSSARY-UI2.md` (same meaning rules) | `UADD/glossary/ui2.lua` |
| Loot terms (AtlasLoot Forever: Heroic, Dungeon Sets, Plans, Set Favourite, ...) | more rows in `docs/GLOSSARY-LOOT.md` (same meaning rules) | `UADD/glossary/loot.lua` and others |
| Meter terms (Segment, Healing Done, Uptime, Row, Title Bar, ...) | Details! Damage Meter words | `UADD/glossary/meter.lua` |
| Plater terms (Health Bar, Hook, Mod, Aura Frame, Pixel Glow, Execute Range, ...) | nameplate words | `UADD/glossary/plates.lua` |
| Bag terms (Bank, Guild Bank, Backpack, Section, Sort method, Deposit, Withdraw, ANY/ALL/NOT chips «АБО»/«І»/«НЕ», ...) | bag and bank addon words; warband is «ватага» (`game.warband`), bag «сумка» | `UADD/glossary/bags.lua` |
| Fitness terms (Workout, Reps, Plank, Glute Bridge, Dead Bug, ...) | exercise, muscle and body-part words | `UADD/glossary/fitness.lua`, `fitness2.lua` |
| Equipment Slot | where one piece of gear is worn ("Слот спорядження"; a bag's place is «комірка») | `gear.equipment_slot` |
| Click (verb) | "Клацніть, щоб ..."; the noun stays «клік» («Лівий клік») | `ui.click`, `ui.left_click` |
| Drag to move | "Перетягніть, щоб перемістити" | `ui.drag_to_move` |
| Undo | "Скасувати" | `ui.undo` |
| Hidden | "Сховано" (the verb: «Сховати») | `ui.hidden`, `ui.hide` |
| Orientation, Location, Width | "Орієнтація", "Розташування", "Ширина" | `ui.orientation`, `ui.location`, `ui.width` |
| Again | "Ще раз" (not «знову») | `ui.again` |
| About | the addon's about page ("Про аддон": UALL Forever's «Про ...») | `ui.about` |
| Roleplay | a setting or realm kind ("Рольова гра": UALL Forever; the realm tag is «РП») | `ui.roleplay`, `realm.rp` |
| Abilities | what a unit can do ("Здібності": UALL Forever); a pet's one ability stays «Вміння» | `game.abilities`, `game.pet_ability` |
| Waypoints | "Точки маршруту" (not «маршрути») | `map.waypoints`, `map.waypoint` |
| Whisper | the private message ("Шепіт"), not the button ("Шепнути") | `chat.whisper_noun`, `chat.whisper_verb` |
| Sells (price) | sold a day on the auction: «Купують»; a vendor «Продає» | `auction.*` |
| Inn, Host | "Таверна" (ClassicUA; not UALL Forever's «корчма»), "Господар": a rare's finder or a teleport's target player | `game.inn`, `rare.host`, `game.teleport_host` |
| Ammo | arrows and bullets ("Набої"; not «боєприпаси») | `vendor.ammo`, `gear.projectile` |
| Not known | "Невідомо" | `ui.unknown` |
| Stripes | a texture pattern, EllesmereUI ("Смужки"; lead's choice 2026-12-04), not a bar that fills («Смуга») | `ui.stripes`, not `ui.status_bar` |
| Patch Notes | the menu entry that opens an addon's news, EllesmereUI ("Список змін"; lead's choice 2026-12-04); the news stays English | `ui.patch_notes` |
| Group | a quest tag ("Групове", neuter like the other tags; UALL Forever's QuestieHooks) | `quest.tag_group` |
| Group | a party of players ("Група") | `game.group`, not `quest.tag_group` |
| Complete | the button that finishes a quest and takes the reward, Dialogue UI ("Завершити": UALL Forever's word for the same button; 2026-12-12), not the quest's state ("Виконано") nor handing it in ("Здати") | `quest.complete_verb`, not `quest.state_complete`, `quest.turn_in` |
| Failed | a quest's state in lists and tags ("Провалено") | `quest.state_failed` |
| Fail | a kind of alert, GTFO ("Провал": a noun), not a quest's state | `raid.fail_alert`, not `quest.state_failed` |
| Fatigue, Drowning | deep-water fatigue ("Втома", as EllesmereUI; UALL Forever labels the timer bar «Виснаження») and running out of breath ("Утоплення"), GTFO | `game.fatigue`, `game.drowning` |
| seconds | a unit after a number on a slider ("3 сек.", as "Мана за 5 сек."), GTFO | `ui.seconds_unit` |
| Failed | the "- Failed" line under a quest in the objectives tracker ("Не вдалося": UALL Forever's UI.lua word for the same line; ClassicUA has none), EllesmereUI | `quest.tracker_failed` |
| Focus | the focus target ("Фокус"), not the hunter pet's resource ("Концентрація") | `game.focus_unit`, `game.focus_resource` |
| Appearance | how one piece of gear looks ("Вигляд"), not a settings group | `gear.appearance`, `ui.appearance` |
| Release Spirit | the button after death ("Покинути тіло": UALL Forever's word; «звільнити дух» is not used) | `game.release_spirit` |
| Key | a keyboard key ("Клавіша"), not an item key ("Ключ") | `ui.keyboard_key`, `item.key` |
| Rank | a spell's rank ("Ранг") | `game.spell_rank`, not a profession rank (`prof.rank_*`) |
| Lock | keep a window from moving, OneForAll ("Закріпити") | `ui.lock_frame`, not `ui.locked` ("Замкнено") |
| Battleground | one PvP battleground ("Поле бою"); the category is "Поля бою" | `game.battleground`, `game.battlegrounds` |
| Gear | Road to Sixty's tab of what you wear ("Спорядження") | `gear.gear` |
| Equipment | what a character wears ("Спорядження"); workout gear in the fitness modules is "Інвентар" | `gear.equipment` |
| Gear set | a saved set of worn gear, Mastercraft ("набір спорядження") | `gear.equipment_set`, not the Pawn scale |
| Inside, In | Road to Sixty: a place after the colon, name stays nominative ("Усередині: ", "Зона: "; not «Усередині» + name) | `rts.inside_in`, `rts.zone_in`; `map.inside` is a rare inside a cave |
| Area | OpenMap: open ground ("Місцевість"), not a zone | `map.area` |
| Net | Mastercraft: profit after costs ("Чисте") | `mc.net` |
| Waylaid Supplies, Cultivation, bundle (Mastercraft 2.4.7, 2026-12-21) | Mastercraft's own feature words: "Перехоплені припаси" (the crates), "Вирощування" (herb cultivation), "набір" (a bundle of materials) | Mastercraft module data only (no entry) |
| change | the amount a value changed ("зміна"), not an option set to "Change" | `ui.change` |
| Opacity, Alpha | how solid a frame is drawn ("Непрозорість", 100% = solid; «прозорість» banned; lead 2026-12-05) | `ui.opacity` |
| Session | "Сесія" (not «сеанс») | `ui.reset_session`, `ui.time_this_session` |
| Hide ... | "Сховати ..." in labels, "Ховати" only for a key binding (not «приховати») | `ui.hide`, `ui.hide_icons` |
| Remove (friend, character) | take off a list ("Прибрати"; «видалити з друзів» banned) | `ui.remove_friend`, `ui.remove_character` |
| Test, Any, Keep, Resume | "Тест", "Будь-які", "Залишити", "Далі" | `ui.test`, `ui.any`, `ui.keep`, `ui.resume` |
| Compact view, Hold Shift, Mute | "Стислий вигляд", "Утримуйте Shift" (not «тримайте»), "Вимкнути звук" | `ui.compact_view`, `ui.hold_shift`, `ui.mute_toggle` |
| Icons | "Значки" («іконки» banned) | `ui.icons`, `ui.round_icons` |
| Default font, Corner radius | "Типовий шрифт" (not «стандартний»), "Закруглення кутів" (not «радіус кутів») | `ui.default_font`, `ui.corner_radius` |
| Loot rolls, Target marker | "Розподіл здобичі" (not «розіграш»), "Маркер цілі" (raid marker; EllesmereUI's «позначка цілі» banned) | `game.loot_rolls`, `game.target_marker` |
| Aurora, Gathering, Cooldowns | "Полярне сяйво" (not «північне»), "Збирання", "Перезарядки професій" (not «відновлення») | `world.aurora`, `prof.gathering`, `prof.cooldowns` |
| Patterns | tailoring and leatherworking recipes ("Викрійки": UALL Forever's «Викрійка: ...»; «візерунки» banned) | `item.patterns` |
| Flight | a taxi flight ("Політ"; ForeverXPBar's «переліт» banned) | `map.flight` |
| Dock | Shortest Path Forever's boat stop ("Причал"; «пірс» banned there) | `spf.dock` |
| RFD, BRD, Scholo, ... Key | Attune's left list: short dungeon names, and "Key" after them, stay English (owner 2026-11-20) | not an entry: never translate |

Long sentences stay in the module. The base is for short words and phrases that many places share.

## Add a word

1. Pick the file by topic. Add one line with `E{ ... }`. Fill in all four fields.
2. A game name (a profession, rank, trainer title, weapon skill) takes UALL Forever's exact word: where UALL
   Forever has it, we use its word (owner 2026-11-20; `python3 -m unittest tools.test_glossary_uallf` checks
   `professions.lua`). Prefer UALL's words for other game terms too. Our own terms: завдання (quest), НІП
   (NPC), предмети (items), місця (zones).
3. Keep `%s`, `%d` and `|c...|r` codes the same in `en` and `uk`. The checker fails if they differ.
4. Run `python3 tools/glossary.py`. Then `python3 -m unittest discover -s tools`.

A new data file must be listed in `UADD/UADD.toc` after `Glossary.lua`, and added to git.

## Use the base in a module

At the top of the module's strings file:

```lua
local _, ns = ...
local G = UADD and UADD.Glossary and UADD.Glossary.Text or function() return nil end
ns.uiStrings = {
    ["Settings"] = G"ui.settings",            -- from the base
    ["Show quest levels"] = "Показувати рівень завдань", -- only this addon
}
```

The module's TOC must list `UADD` in `## Dependencies`, so the base loads first. In other code use
`UADD.Glossary.Text("ui.close")`. It gives the Ukrainian, or `nil` if the id is not there.

Before you write a new Ukrainian string, look in the base: `python3 tools/glossary.py --list`. If the meaning is
there, link it. If the meaning is new but other addons will need it too, add it to the base first.

## What the checker says

`python3 tools/glossary.py` (also run by `tools/check_repo.py` and the tests).

Fails (must fix):

- a module asks for an id that is not in the base;
- the same id twice;
- an entry without `id`, `en`, `uk` or `note`, or with a bad id;
- `%s`/`%d` or `|` codes that differ between English and Ukrainian.

Warns (look, then decide):

- the same English has different Ukrainian in two places, and one of them is a module string with its own
  Ukrainian. Link it if the meaning is in the base. If not, add a second entry and link that. Two entries with
  the same English (two meanings) do not warn, nor do module strings linked to them.
- a module string is exactly an entry, but not linked. Link it if the meaning is the same.
- a string is linked to an entry that does not list its English. Add the wording to `en`, or unlink.
