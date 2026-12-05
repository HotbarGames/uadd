-- UADD glossary: words first picked for Road to Sixty (UADD_RoadToSixty): its history, gear bar, Social screen,
-- range bar and level-up chat lines. Moved out of addons.lua on 2026-12-05 (size budget).
-- One line per meaning. Rules: docs/GLOSSARY.md.
local E = UADD.Glossary.Add

E{ id = "rts.zone_in", en = "In %s", uk = "Зона: %s", note = "Road to Sixty: a history row that says where (a zone name after the colon; the name stays nominative). Same colon form as rts.inside_in, 2026-12-01." }
E{ id = "rts.inside_in", en = "Inside %s", uk = "Усередині: %s", note = "Road to Sixty: a history row inside an instance or zone (colon form; «Усередині» + name gave the wrong case), 2026-12-01." }
E{ id = "rts.days_short", en = "d", uk = "дн.", note = "Road to Sixty: short unit for days in a duration («2 дн. 3 год»), 2026-12-01." }
E{ id = "rts.hours_short", en = "h", uk = "год", note = "Road to Sixty: short unit for hours («3 год 5 хв»), 2026-12-01." }
E{ id = "rts.minutes_short", en = "m", uk = "хв", note = "Road to Sixty: short unit for minutes, 2026-12-01." }
E{ id = "rts.got", en = "Got", uk = "Отримано", note = "Road to Sixty: how an item reached you, at the head of its history line. 2026-12-02." }
E{ id = "rts.worn_until", en = "Worn until", uk = "Знято", note = "Road to Sixty: the date an item was taken off (Знято: <дата>). 2026-12-02." }
E{ id = "rts.dropped_by", en = "Dropped by", uk = "Випало з", note = "Road to Sixty: the mob an item dropped from. 2026-12-02." }
E{ id = "rts.won_auction", en = "bought on the auction", uk = "Куплено на аукціоні", note = "Road to Sixty: an item bought on the auction (auction.house). 2026-12-02." }
E{ id = "rts.won_roll", en = "Won in a roll", uk = "Виграно в розіграші", note = "Road to Sixty: an item won in a group loot roll (game.need_greed). 2026-12-02." }
E{ id = "rts.enchanter", en = "Enchanted by", uk = "Зачаровувач", note = "Road to Sixty: who put the enchant on («Зачаровувач: <гравець>»). UALL Forever's word for an enchanter; ClassicUA has none. 2026-12-02." }
E{ id = "rts.auto_sync", en = "Automatic sync", uk = "Автоматична синхронізація", note = "Road to Sixty: its setting that shares data on its own. 2026-12-02." }
E{ id = "rts.played", en = "Played", uk = "Награно", note = "Road to Sixty: time played on a character («Награно: 3 год 5 хв»). 2026-12-02." }
E{ id = "rts.every_swap", en = "Every swap", uk = "Усі заміни", note = "Road to Sixty: the gear bar view that shows each item change. 2026-12-02." }
E{ id = "rts.kept_gear", en = "Kept gear", uk = "Сталі речі", note = "Road to Sixty: the gear bar view of items worn for long. 2026-12-02." }
E{ id = "rts.lv", en = "Lv", uk = "Рів.", note = "Road to Sixty: short level before a number («Рів. 20»). 2026-12-02." }

-- Road to Sixty 1.23.1: level-up chat lines, Social screen, range bar (lead's choices 2026-12-05)
E{ id = "rts.level_reached", en = "Level %d reached", uk = "Рівень %d досягнуто", note = "Road to Sixty: the level-up chat head («Рівень 54 досягнуто: <зона>»; the zone after a colon stays nominative). Lead 2026-12-05." }
E{ id = "rts.level_took", en = "Level %d took", uk = "Рівень %d зайняв", note = "Road to Sixty: how long a level took («Рівень 53 зайняв 5 год 49 хв»). Lead 2026-12-05." }
E{ id = "rts.faster_by", en = "%s faster", uk = "на %s швидше", note = "Road to Sixty: pace against the level before («на 30 хв швидше, ніж рівень 52»); slower: «на %s повільніше». Lead 2026-12-05." }
E{ id = "rts.yd_walked", en = "yd walked", uk = "ярдів пройдено", note = "Road to Sixty: distance walked; plural by the number (ярд / ярди / ярдів пройдено). Lead 2026-12-05." }
E{ id = "game.kill", en = { "kill", "kills" }, uk = "вбивство", note = "A creature killed (count); plural by the number (вбивство / вбивства / вбивств). Pattern of pvp.honorable_kills. Lead 2026-12-05." }
E{ id = "game.money_short", en = "g s c", uk = "з с м", note = "Short money letters after a number (золото, срібло, мідь): «+23з 88с 93м». Lead 2026-12-05, Road to Sixty." }
E{ id = "ui.open_map", en = "Open map", uk = "Відкрити карту", note = "A link or button that opens the map. Lead 2026-12-05, Road to Sixty." }
E{ id = "rts.range_from", en = "From", uk = "З", note = "Road to Sixty: the start of a date or session range on its range bar («З: …»). Lead 2026-12-05." }
E{ id = "rts.range_to", en = "To", uk = "До", note = "Road to Sixty: the end of a date or session range («До: …»); a route's destination is «Куди» (OpenMap, SENSE in word_allow.py). Lead 2026-12-05." }
E{ id = "rts.level_ups", en = "Level ups", uk = "Нові рівні", note = "Road to Sixty: the count of levels gained (Social screen). Lead 2026-12-05." }
E{ id = "rts.lately", en = "Lately", uk = "Нещодавно", note = "Road to Sixty: the recent-activity view (Social screen). Lead 2026-12-05." }
E{ id = "rts.together", en = "Together", uk = "Разом", note = "Road to Sixty: time or levels shared with a friend (Social screen). Lead 2026-12-05." }
