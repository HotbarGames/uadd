"""Short labels whose Ukrainian may differ from the glossary or from the other modules (docs/LESSONS10.md, lesson 79).

Read by tools/word_consistency.py --follow and tools/test_glossary_follow.py. One entry per case:
(module without UADD_, hash of the label, our Ukrainian) -> (reason, why). The hash is H.djb2 of the label's
English, normalised as word_match.norm does (lower case, spaces and trailing .:!? aside); the report prints it as
h:<hash>. Our Ukrainian is normalised the same way. Never the English here: many of these addons are all rights
reserved (CLAUDE.md).

Reasons, and nothing else:
  SENSE  another meaning of the English (say which); a word the glossary lacks for it goes to the glossary later.
  FORM   another grammar form of the right word that the stem match does not merge (say which form).
  NAME   a proper name (an addon, a mode, a brand) kept or written as a name.
  SHORT  the same meaning, but the glossary's word does not fit the addon's fixed box (give both widths in letters).
A different word for the same meaning (drift) never goes here: fix the module's source (--follow names it).
An entry whose case is gone fails as stale: delete it.
"""

REASONS = ("SENSE", "FORM", "NAME", "SHORT")

ALLOW = {
    # NAME: the game's own name, as tools/test_game_names.py wants it (UALL Forever's word)
    ("EllesmereUI", "a0d346c2", "підвищення рівня"): ("NAME", "UALL Forever's name of the game's level-up spell effect; ForeverXP Bar's short label keeps its own word"),
    ("EllesmereUI", "105f2796", "рухливість"): ("SENSE", "the character sheet's movement speed stat, not how fast a window or animation runs"),
    ("EllesmereUI", "607de70e", "мобільність"): ("SENSE", "a settings-search term for movement abilities (blink, gap closers), not the fitness modules' range of motion"),
    ("EllesmereUI", "fde2e7f8", "слідувати"): ("SENSE", "follow a player (walk after them); the other module's word is the map tracking the player"),
    ("EllesmereUI", "7c97fd8e", "дім"): ("SENSE", "a dwelling (the hearth's home), not a start page"),
    ("EllesmereUI", "106daa27", "звання"): ("SENSE", "a player's title, not a thing's name"),
    ("EllesmereUI", "0fdccbc0", "лінії"): ("SENSE", "a glow style drawn as lines around a button, not rows of text (Details' report lines)"),
    ("EllesmereUI", "560e4db9", "скидання налаштувань"): ("FORM", "a section heading names the action as a noun; its button is a verb"),
    ("EllesmereUI", "9181842b", "налаштування панелі"): ("SENSE", "its data bars page (ui.databars), not BigWigs's timer bars (ui.status_bar)"),
    ("EllesmereUI", "a8afc51d", "камені повернення"): ("NAME", "the hearthstone items in its quick-draw bar, UALL Forever's item name; the glossary's word is going home without naming the item"),
    # SENSE: another meaning
    ("Baganator", "7c9a7f68", "пошта"): ("SENSE", "the in-game post (mailbox) as a bag source, not the armour type «Кольчуга»"),
    ("Baganator", "7c9df947", "слот спорядження"): ("SENSE", "the 'group by gear slot' option: a slot of the worn gear, not a place in a bag (glossary «комірка»); lead's plain-word pass, 2026-12-17"),
    ("Baganator", "f6e3feae", "загальні"): ("SENSE", "the options tab of general settings, not the item quality «Звичайний»"),
    ("Syndicator", "7c9a7f68", "пошта"):("SENSE", "the in-game post (mailbox) as a search source, not the armour type «Кольчуга»"),
    ("Syndicator", "46bd1758", "аукціон"): ("SENSE", "the auction house as a search source; the glossary's word is one listing"),
    ("Syndicator", "0b885e2d", "або"): ("SENSE", "the search builder's logical operator ANY (glossary note bag.operators), not the count word «Будь-які»"),
    ("Syndicator", "0b885dde", "і"): ("SENSE", "the search builder's logical operator ALL (glossary note bag.operators), not the count word «усі»"),
    ("Syndicator", "7c9e1981", "характеристика"): ("SENSE", "the search builder's keyword group of item stats (strength, stamina), not Attune's statistics page"),
    ("Baganator", "39451ebf", "прозорість"): ("SENSE", "its slider sets how see-through the window is (owner's word, 2026-12-17; EXEMPT_IN in test_banned_words), not ui.opacity"),
    ("Attune", "3f2a3809", "розгорнути"): ("SENSE", "restore a minimised window (expand it), not restore settings"),
    ("Mastercraft", "108d5742", "вартість"):("SENSE", "an item's money worth, not a number on a bar or counter"),
    ("Mastercraft", "0f35a363", "закидання"): ("SENSE", "casting a fishing line, not a count of spell casts"),
    ("EllesmereUI", "7c96f1d9", "від"): ("SENSE", "a threshold direction paired with «До» (up to), not the start of a date range"),
    ("DeleteCheapestItem", "46bd1758", "аукціон"): ("SENSE", "the auction house as a price source; the glossary's word is one listing"),
    ("Mastercraft", "46bd1758", "аукціон"): ("SENSE", "the auction house as a price source; the glossary's word is one listing"),
    ("Bagnon", "fe132c43", "вікна"): ("SENSE", "the bag windows; the glossary's word is a drawn border"),
    ("Bagnon", "0f74f1d0", "вікно"): ("SENSE", "a bag window; the glossary's word is a drawn border"),
    ("AtlasLoot", "0002b60d", "гер"): ("SENSE", "the Heroic difficulty mark on its loot pages, not hours (rts.hours_short)"),
    ("AtlasLoot", "fda6ae82", "сигнальні ракети"): ("SENSE", "the flare items in its loot lists (fireworks you shoot), "
                                                     "not a group's ground marker (ui.flare)"),
    ("AtlasLoot", "0f62a189", "екіпірування"): ("SENSE", "a loot list heading: wearable gear (a noun), not the button that "
                                                         "puts an item on (OneForAll's «Одягнути»)"),
    ("DungeonJournal", "192e1921", "повідомити"): ("SENSE", "send a bug report; the glossary's word is report a player"),
    ("ForeverXPBar", "192e1921", "повідомити"): ("SENSE", "send a bug report; the glossary's word is report a player"),
    ("DungeonJournal", "fe5a87a5", "приймає"): ("SENSE", "a column: the NPC who takes the quest in"),
    ("DungeonJournal", "10614a14", "статистика"): ("SENSE", "statistics of runs; the glossary's word is character stats"),
    ("RoadToSixty", "10614a14", "статистика"): ("SENSE", "statistics of the levelling; the glossary's word is character stats"),
    ("LootTriage", "1b6028b4", "сувій"): ("SENSE", "the item kind (a scroll you read), not scrolling"),
    ("WhatsTraining", "1b6028b4", "сувій"): ("SENSE", "the item kind (a scroll you read), not scrolling"),
    ("EllesmereUI", "c79b045f", "бракує"): ("SENSE", "a buff or enchant that is not there; the glossary's word is an uncollected item"),
    ("EllesmereUI", "c79b045f", "відсутнє"): ("SENSE", "a buff or enchant that is not there; the glossary's word is an uncollected item"),
    ("EllesmereUI", "7c9a7f68", "пошта"): ("SENSE", "the mailbox (letters), not the armour type"),
    ("EllesmereUI", "7c9b48bb", "прим"): ("SHORT", "narrow applicant-list column: English has 4 letters, the glossary's word has 7; the Russian locale also shortens it"),
    ("Mastercraft", "7c9979c1", "клавіші"): ("SENSE", "keyboard keys (its key bindings), not door keys as in OneForAll "
                                                       "and AtlasLoot (item.key)"),
    ("OneForAll", "c79b045f", "бракує"): ("SENSE", "a thing that is not there; the glossary's word is an uncollected item"),
    ("Mastercraft", "c79b045f", "відсутні"): ("SENSE", "reagents that are not there; the glossary's word is an uncollected item"),
    ("EllesmereUI", "0b88a75a", "виконати"): ("SENSE", "run a command (a verb); the glossary's word is a dungeon run"),
    ("EllesmereUI", "0bdce6b7", "закріплено"): ("SENSE", "a frame fixed in place; the glossary's word is a locked door or chest"),
    ("ForeverXPBar", "0bdce6b7", "закріплено"): ("SENSE", "the bar fixed in place; the glossary's word is a locked door or chest"),
    ("EllesmereUI", "196fcc82", "на маунті"): ("SENSE", "a state: on a mount; the glossary's word is the riding skill"),
    ("Mastercraft", "f7194eef", "відкликати"): ("SENSE", "take back a crafting order you posted, not take items out of a bank (bag.withdraw)"),
    ("EllesmereUI", "7c9df947", "слот"): ("SENSE", "a gear or button slot; the glossary's word is a bag cell"),
    ("GearQuestForever", "7c9df947", "слот"): ("SENSE", "a gear slot; the glossary's word is a bag cell"),
    ("OneForAll", "0b88a991", "набір"): ("SENSE", "the gear set you saved (its «Набори спорядження»), not an item set"),
    ("OneForAll", "7c9df947", "слот"): ("SENSE", "a gear or button slot; the glossary's word is a bag cell"),
    ("EllesmereUI", "7c9e1b4b", "стоп"): ("SENSE", "stop a sound or action (a button); the glossary's word is a stop on a route"),
    ("LeatrixSounds", "7c9e1b4b", "стоп"): ("SENSE", "stop the sound (a button); the glossary's word is a stop on a route"),
    ("EllesmereUI", "7c9b0c46", "ім'я"): ("SENSE", "a unit's or player's name, not a thing's name"),
    ("WhatTheWhisper", "7c9b0c46", "ім'я"): ("SENSE", "a player's name, not a thing's name"),
    ("EllesmereUI", "f7194eef", "зняти"): ("SENSE", "take money out of the bank"),
    ("ForeverXPBar", "7c9d3c80", "перегони"): ("SENSE", "a race (a contest), not a character's race"),
    ("WhatTheWhisper", "39036101", "копіювати ім'я"): ("SENSE", "a player's name"),
    ("LiteMount", "1b7b18ae", "пора року"): ("SENSE", "a season of the year, not a game season"),
    ("Mastercraft", "7c9a7f68", "пошта"): ("SENSE", "the mail (letters); the glossary's word is the armour kind"),
    ("Mastercraft", "0b885ec4", "попросити"): ("SENSE", "a button that asks a crafter for a craft (a request); "
                                                         "EllesmereUI's «Питати» is a setting: prompt each time"),
    ("ShortestPathForever", "34e4be30", "ваш порядок"): ("SENSE", "a sort order"),
    ("Questie", "0b889d4c", "шпилька"): ("SENSE", "a map pin (a noun)"),
    ("RareScanner", "97547efb", "скарби"): ("SENSE", "chests to loot on the map, not the item category of bags"),
    ("RareScanner", "0f3b7ecb", "клік"): ("SENSE", "a click (a noun, a key binding's name); the glossary's word is the verb"),
    ("RoadToSixty", "7c9c525b", "відтворити"): ("SENSE", "play a sound; not play the game"),
    ("WaypointUI", "c28c7547", "прослухати"): ("SENSE", "listen to a sound first; not look at a picture"),
    # Glossary agent 2 (2026-12-05): the glossary's entry for this English is another meaning
    ("Auctionator", "46bd1758", "аукціон"): ("SENSE", "a tooltip line: the auction house's price; the glossary's word is one listing"),
    ("Auctionator", "7c9e7799", "ранг"): ("SENSE", "a crafting reagent's quality tier; the glossary's word is a raid gear tier"),
    ("Auctionator", "101ac282", "ваш"): ("SENSE", "a column: is this listing yours; the other modules mean items you own"),
    ("DialogueUI", "b18d8c11", "розташування"): ("SENSE", "which side of the screen the window sits on (left, right); the glossary's word is horizontal or vertical"),
    ("DungeonJournal", "4270e3c2", "завершено"): ("SENSE", "a dungeon run that ended (the run log's state); the glossary's word is a quest done"),
    ("EllesmereUI", "14a35736", "розмір стаків"): ("SENSE", "the font size of an aura's stack count (game.stacks); the glossary's word is items in a stack"),
    ("Mastercraft", "7c9c616b", "подати"): ("SENSE", "send a crafting order; the glossary's word is put an item on the auction"),
    ("OneForAll", "1f423a60", "введення"): ("SENSE", "a settings group about typing in the chat box; the glossary's word is the other player is typing"),
    ("OpenMap", "7c95cc2b", "виконано"): ("SENSE", "a quest's state in a list; the glossary's word is the button that ends an edit mode"),
    ("Questie", "b6a3487b", "увага"): ("SENSE", "an exclamation before a chat warning line; the glossary's word is a warning's title"),
    ("RoadToSixty", "7c9dda30", "бачили"): ("SENSE", "last seen some time ago; the glossary's word is a read receipt"),
    ("ForeverXPBar", "641ee346", "працюють"): ("SENSE", "the played timers are running (a plural verb); the other module means a run in progress"),
    ("ForeverXPBar", "7c96a815", "притлумити"): ("SENSE", "a display mode: the bar drawn faint (beside Normal, Hide); the other module means chat text fading out"),
    # Fix agents (2026-12-05)
    ("EllesmereUI", "1072479a", "шлях"): ("SENSE", "a bag list column: an item's upgrade track; the glossary's word is to track a quest"),
    ("LayerSwap", "7c97fe63", "хост"): ("SENSE", "the player who invites others to a layer; the glossary's word is the one who found a rare"),
    ("Pawn", "ea2acf67", "середній рівень (без якості)"): ("SENSE", "the average item level ignoring quality, not the plain average"),
    # FORM: a grammar form of the right word that the stem match misses
    ("EllesmereUI", "10474288", "скидання"): ("FORM", "the noun of the glossary's verb"),
    ("EllesmereUI", "0d3aea83", "ручна"): ("FORM", "the adjective of the same word (a mode)"),
    ("ForeverQuestPins", "b7fa48df", "лишилось"): ("FORM", "the short form of the same verb"),
    ("GatherMate2", "9c96e401", "вибрати зону"): ("FORM", "the infinitive; the other module has the imperative"),
    ("Questie", "e726cea9", "обох фракцій"): ("FORM", "the genitive of the same words"),
    ("RareScanner", "7c97e2df", "ховати"): ("FORM", "the imperfective of the glossary's verb (a key binding)"),
    ("ShortestPathForever", "13113bde", "не відкрито"): ("FORM", "the participle of the glossary's adjective"),
    # NAME: a proper name
    ("Pawn", "0f11ede0", "про pawn"): ("NAME", "the about page names the addon itself"),
    # SHORT: the glossary's word does not fit the addon's fixed box (fix round, 2026-12-05)
    ("BugSack", "7c9ad5e0", "без звуку"): ("SHORT", "mute checkbox beside fixed buttons: the glossary's verb phrase is 4 letters longer and was cut"),
    ("Details", "560e4db9", "скинути параметри"): ("SHORT", "breakdown options button: box fits 18 letters, the glossary's phrase has 20"),
    ("Details", "5b794b7b", "надлишок"): ("SHORT", "breakdown spell column header: box fits 12 letters, the glossary's word has 19"),
    ("Details", "106d8b86", "час"): ("SHORT", "Spell List timer column head, 40 px: fits 5 letters, the glossary's word has 6 and runs into the next head"),
    ("Details", "0b88a991", "набір"): ("SENSE", "a numbered toolbar icon set (Set 1, Set 2), not a gear set"),
    ("Details", "2519f769", "без цілі"): ("SENSE", "a custom display option: no target unit chosen; Attune's line is the error that you have none"),
    ("TellMeWhen", "f8d1713a", "поділити"): ("SENSE", "a counter's arithmetic step (divide by a number), not splitting a bar"),
    ("TellMeWhen", "0b88a991", "задати"): ("SENSE", "a counter's step that sets a value (a verb), not an item set"),
    ("TellMeWhen", "3f29fc8a", "перезапустити"): ("SENSE", "a timer's step that starts it again from zero, not restarting a quest or route"),
    ("TellMeWhen", "0cdb73a0", "підказки"): ("SENSE", "the autocomplete list under an input box, not advice"),
    ("TellMeWhen", "9b169cb4", "налаштування розташування"): ("SENSE", "settings of a text layout (ui4 «розташування тексту»), not a frame layout"),
    ("TellMeWhen", "108252d8", "юніти"): ("SENSE", "unit slots to check (ui.unit «Юніт»: player, target, party1), not creatures on frames"),
    ("TellMeWhen", "96c2a171", "тип юніта"): ("SENSE", "a condition on a unit slot (ui.unit «Юніт»: player, target, party1), not a creature on a frame"),
    ("TellMeWhen", "36df69bd", "рівень юніта"): ("SENSE", "a condition on a unit slot (ui.unit «Юніт»), not a creature on a frame"),
    ("TellMeWhen", "570009c6", "назва юніта"): ("SENSE", "a condition on a unit slot (ui.unit «Юніт»), not a creature on a frame"),
    ("LeatrixSounds", "aad14930", "заклинання"): ("SENSE", "a group of sounds to mute (all spellcasting sounds), not one cast event (game.spell_cast)"),
    ("DBM", "0b889089", "хв"): ("SENSE", "the minutes unit after a number on a timer, not the glossary's label «Мін.» (minimum)"),
    ("DBM", "0fa33d61", "позначки"): ("SENSE", "raid target marks put on players (glossary raid.target_icon), not interface icons"),
    ("DBM", "fe132c43", "вікна"): ("SENSE", "separate windows the range check shows, not a frame border or layout"),
    ("DBM", "ca03e8d9", "пул через"): ("SENSE", "the pull countdown line «Pull in N sec», not a boss pull-in mechanic (raid.pull_in)"),
    ("BigWigs", "71f05091", "опції"): ("SHORT", "main window's Options tab, about 56 px of text room by the owner's screenshot of 2026-12-20 («Налаштування» 84 px was cut): «Опції» 31 px fits, the glossary's «Параметри» is 66 px"),
    ("BigWigs", "1070df36", "сервіс"): ("SHORT", "main window's Tools tab, about 41 px of text room by the owner's screenshot of 2026-12-20: «Сервіс» 39 px fits, «Інструменти» is 72 px (was cut)"),
    ("ForeverUwU", "7c9d77d9", "рик"): ("SENSE", "the UwU word for a roar sound, not a boss roar attack (raid.roar)"),
    ("WoWForeverFitness", "cdc15406", "усе тіло"): ("SENSE", "a workout focus (the whole body), not a fullscreen window"),
    ("WoWForeverFitness", "9bc475ed", "взірець"): ("SENSE", "a rank title in the fitness ranks (a model to follow), not the glossary's tie word"),
    ("WoWForeverFitness", "d41bae96", "дослідник"): ("SENSE", "an achievement title for someone who explores; the glossary's word is a guide"),
    ("WoWForeverFitness", "0f3b6d8c", "чисто"): ("SENSE", "a debt row's state: nothing owed; not the verb that empties a list"),
    ("WoWForeverFitness", "7c9aa2b1", "інше"): ("SENSE", "the bet category Other (owner's pick for the whole addon); the glossary's word is miscellaneous items"),
    ("WoWForeverFitness", "7c96f1d9", "від"): ("SENSE", "who a thing came from (a bet or a challenge from a player), not the origin place «З»"),
    ("WoWForeverFitness", "09201eba", "жертви"): ("SENSE", "the kill-on-sight card's list of guildies that player killed (victims), not meter.killed (a unit that died)"),
    ("WoWForeverFitness", "0bdce6b7", "закріплено"): ("SENSE", "a window fixed in place; the glossary's word is a locked door or chest"),
    ("WoWForeverFitness", "1e1ac62a", "ступінь 1"): ("SENSE", "a workout difficulty tier, not a raid gear set tier («Тір»)"),
    ("WoWForeverFitness", "1e1ac62b", "ступінь 2"): ("SENSE", "a workout difficulty tier, not a raid gear set tier («Тір»)"),
    ("WoWForeverFitness", "1e1ac62c", "ступінь 3"): ("SENSE", "a workout difficulty tier, not a raid gear set tier («Тір»)"),
    ("WoWForeverFitness", "7c9e7799", "ступінь"): ("SENSE", "a workout difficulty tier (a card row's label), not a raid gear set tier («Тір»)"),
    ("WoWForeverFitness", "f8bbf8b0", "головне"): ("SENSE", "a Live Feed view of the best moments, not marking items with a colour («Підсвічування»)"),
    ("WoWForeverFitness", "106148dd", "внесок"): ("SENSE", "the XP a player puts into a bet, kept apart from the bet itself («Ставка») in the same window"),
    ("TellMeWhen", "7c9d7ab0", "рядки"): ("SENSE", "rows of icons in a group, not the rowing exercise of the fitness modules («Тяга»)"),
    ("WaypointUI", "9df3caba", "наближення"): ("SENSE", "audio proximity: how near a sound source is, not a window of players standing too close (raid.proximity)"),
    ("FitCraft", "7c96292b", "правка"): ("SHORT", "Edit button, 50 px: «Правка» 42.6 px fits, the glossary's «Змінити» 47.1 px leaves no room for the insets"),
    ("FitCraft", "1304dc16", "опції"): ("SHORT", "Settings tab, 74 px: «Опції» 29.9 px fits, the glossary's «Налаштування» is 86.8 px"),
    ("FitCraft", "bc24fbec", "окремо"): ("SHORT", "Pop out button, 70 px, and its tip: «Окремо» 45.8 px fits, the glossary's «Відокремити» is 75.3 px"),
    ("FitCraft", "7c9f9060", "переглянути"): ("SENSE", "a popup button that opens a workout another player sent (a verb: look at it), not the look or appearance setting «Вигляд»"),
    ("WoWFitness", "0002b612", "м"): ("SENSE", "metres after a distance amount (a walk or a run), not minutes (the glossary's «хв»)"),
    ("WoWFitness", "641ee346", "біг"): ("SENSE", "the exercise (jogging), not a state of something in progress («триває»)"),
    ("WoWFitness", "7c94b233", "вага тіла"): ("SENSE", "the gear choice: exercises with your own body weight (fit.bodyweight_only), not the torso"),
    ("WoWFitness", "0f23738d", "еспандери"): ("SENSE", "resistance bands, the gear (fit.band), not value ranges"),
    ("WoWFitness", "5bb7bf9d", "інвентар"): ("SENSE", "workout gear the player owns (dumbbells, bands: sports «інвентар»), not a character's worn gear «Спорядження»"),
    ("FlightPathFitness", "7c9477da", "еспандер"): ("SENSE", "fitness: resistance band, not range"),
    ("FlightPathFitness", "2cbeb5fb", "просунутий"): ("SENSE", "fitness difficulty level"),
    ("FlightPathFitness", "0b889089", "хв"): ("SENSE", "minutes, not minimum"),
    ("FlightPathFitness", "fb2663c5", "зняти фільтри"): ("SHORT", "Clear Filters button, box 14 letters: «Зняти фільтри» 13 fits, Mastercraft's «Скинути фільтри» 15 does not"),
    ("FlightPathFitness", "7c95404e", "корпус"): ("SENSE", "fitness: body core"),
    ("FlightPathFitness", "68ed021d", "стоячи"): ("SENSE", "exercise position"),
    ("FlightPathFitness", "5bb7bf9d", "інвентар"): ("SENSE", "workout gear the player owns (dumbbells, a band: sports «інвентар»), not a character's worn gear «Спорядження»"),
    ("WoWFitness", "1070af06", "нині"): ("SHORT", "the quick panel's preset button, 100 px, the preset name after it: box 9 letters; «Нині: » is 6, the glossary's «Сьогодні: » is 10"),
    # the update of 2026-12-29
    ("PriceHead", "46bd1758", "аукціон"): ("SENSE", "the auction house as a price source and a ledger group; the glossary's word is one listing"),
    ("PriceHead", "bb42894a", "переказ"): ("SENSE", "a noun, money sent to another character in the ledger; the glossary's word moves items"),
    ("LeatrixMaps", "0ffc9579", "назви"): ("SENSE", "place names drawn on the map, not people's names"),
    ("WhatTheWhisper", "0ffc9579", "імена"): ("SENSE", "players' names in the chat window, not names of places"),
    ("LeatrixPlus", "e4ec42e8", "показувати звання"): ("SENSE", "a player's title beside the name (a rank earned in the game), not a window's heading"),
    ("LeatrixPlus", "92dbe118", "мене"): ("SENSE", "a switch for whose bar is drawn (your own character), not a button that shows a place"),
    ("Mastercraft", "1826a5ee", "спільне: %s"): ("SENSE", "a tracking list all characters of a side use together, not quests shared with the party"),
    ("OneForAll", "1826a5ee", "поділено: %s"): ("SENSE", "a chat line: a quest was shared with the party, not a list used together"),
}
from word_allow_text import ALLOW_TEXT  # noqa: E402  (lesson 109: sentences and slot texts)
ALLOW.update(ALLOW_TEXT)
from word_allow_gb import ALLOW_GB  # noqa: E402  (Glowing Bars, split for size)
ALLOW.update(ALLOW_GB)
from word_allow_lp import ALLOW_LP  # noqa: E402  (Leatrix Plus, split for size)
ALLOW.update(ALLOW_LP)
from word_allow_wub import ALLOW_WUB  # noqa: E402  (Wuber, split for size)
ALLOW.update(ALLOW_WUB)
from word_allow_bbf import ALLOW_BBF  # noqa: E402  (BetterBlizzFrames, split for size)
ALLOW.update(ALLOW_BBF)
from word_allow_rs import ALLOW_RS  # noqa: E402  (RareScanner, split for size)
ALLOW.update(ALLOW_RS)
