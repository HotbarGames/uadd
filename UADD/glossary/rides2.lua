-- UADD glossary, ride words, part 2: Wuber (adverts, network, badges, recaps, deliveries, states, buttons).
-- Shared by every module. One line per meaning. Rules: docs/GLOSSARY.md. All picked for Wuber, 2026-12-24.
local E = UADD.Glossary.Add

-- Adverts, chat, network
E{ id = "ride.advert", en = { "Advert", "Adverts" }, uk = "Оголошення", note = "A line in public chat that sells something (many: оголошення, оголошень)." }
E{ id = "ride.advertise", en = "Advertise", uk = "Оголосити", note = "Button: post the advert now." }
E{ id = "ride.posted", en = "Posted", uk = "Опубліковано", note = "State: the line is in chat. Not the date an order was added (prof.order_posted)." }
E{ id = "prof.order_posted", en = "Posted", uk = "Додано", note = "Mastercraft: when an order was added. Not a line sent to chat (ride.posted)." }
E{ id = "ride.not_listed", en = "Not listed", uk = "Не в списку", note = "State: other players cannot see you in the list." }
E{ id = "ride.public_chat", en = "Public chat", uk = "Загальний чат", note = "Trade, LookingForGroup and other channels anyone reads." }
E{ id = "ride.raid_chat", en = "Raid chat", uk = "Чат рейду", note = "The raid's channel." }
E{ id = "ride.party_chat", en = "Party chat", uk = "Чат групи", note = "The party's channel (ui.group_chat is a chat of friends)." }
E{ id = "ride.chat_channels", en = "Chat channels", uk = "Канали чату", note = "Setting: which channels are used." }
E{ id = "ride.heard_in_chat", en = "Heard in chat", uk = "Почуто в чаті", note = "Heading: sellers the addon found in chat lines." }
E{ id = "ride.messages", en = "Messages", uk = "Повідомлення", note = "Page or group with the texts that are sent." }
E{ id = "ride.greeting", en = "Greeting", uk = "Привітання", note = "The message that says hello (Leatrix Sounds has the same word). The heading Welcome is ui.welcome." }
E{ id = "ride.thank_you", en = { "Thanks", "Thank-you message" }, uk = "Подяка", note = "The message after a ride is paid." }
E{ id = "ride.reply", en = "Reply", uk = "Відповісти", note = "Button: answer a message." }
E{ id = "ride.no_answer", en = "No answer", uk = "Без відповіді", note = "State: nobody replied." }

-- Offers and invites
E{ id = "ride.offer", en = { "Offer", "Offers" }, uk = "Пропозиція", note = "What is offered (many: пропозиції, пропозицій). The button is ride.offer_verb." }
E{ id = "ride.offer_verb", en = "Offer", uk = "Запропонувати", note = "Button: make an offer. The thing itself is ride.offer." }
E{ id = "ride.crew_offer", en = "Crew offer", uk = "Запрошення в екіпаж", note = "Asks a player to join the crew." }
E{ id = "ride.invite", en = "Invite", uk = "Запросити", note = "Button: ask a player into the group." }
E{ id = "ride.invites", en = "Invites", uk = "Запрошення", note = "Group invites (one and many are the same)." }
E{ id = "ride.invited", en = "Invited", uk = "Запрошено", note = "State: the invite is sent." }
E{ id = "ride.auto_invite", en = { "Auto-invite", "Auto-invites" }, uk = "Автозапрошення", note = "The addon invites by itself." }
E{ id = "ride.declined", en = "Declined", uk = "Відхилено", note = "State: the answer was no." }
E{ id = "ride.cancelled", en = "Cancelled", uk = "Скасовано", note = "State: it was called off." }
E{ id = "ride.skipped", en = "Skipped", uk = "Пропущено", note = "State: passed over." }
E{ id = "ride.join", en = "Join", uk = "Приєднатися", note = "Button: enter a group, a channel or a community." }
E{ id = "ride.unblock", en = "Unblock", uk = "Розблокувати", note = "Button: take a player off the block list (chat.block)." }
E{ id = "ride.blocked", en = "Blocked", uk = "Заблоковано", note = "State: this player is on the block list. The page of them: «Заблоковані»." }
E{ id = "ride.reason", en = "Reason", uk = "Причина", note = "Why a player is blocked." }
E{ id = "ride.enemy_players", en = "Enemy players", uk = "Ворожі гравці", note = "Players of the other faction." }
E{ id = "ride.danger", en = "Danger", uk = "Небезпека", note = "Warning: a fight near the place." }

-- Badges, recaps, goals
E{ id = "ride.badges", en = "Badges", uk = "Відзнаки", note = "Marks of merit on a card or over a head (відзнака, відзнаки, відзнак). A small sign on a picture is «значок»." }
E{ id = "ride.emblem", en = { "Emblem", "Emblems" }, uk = "Емблема", note = "A sign over a player's head (many: емблеми, емблем)." }
E{ id = "ride.crown", en = { "Crown", "Crowns" }, uk = "Корона", note = "The founder's sign (many: корони, корон)." }
E{ id = "ride.medal", en = { "Medal", "Medals" }, uk = "Медаль", note = "A prize for a result (many: медалі, медалей)." }
E{ id = "ride.titles", en = "Titles", uk = "Звання", note = "What a player may be called, as the game's own titles (EllesmereUI). Not the title of a page." }
E{ id = "ride.star", en = { "Star", "Stars" }, uk = "Зірка", note = "One star of a rating (many: зірки, зірок)." }
E{ id = "ride.not_rated", en = "Not rated", uk = "Без оцінки", note = "The rider gave no stars." }
E{ id = "ride.verified_summon", en = { "Verified summon", "Verified summons" }, uk = "Перевірений виклик", note = "The rider who asked did arrive by it (many: перевірені виклики)." }
E{ id = "ride.earned", en = "Earned", uk = "Отримано", note = "State of a prize or a title. Money a player made is ui.money_earned." }
E{ id = "ui.money_earned", en = "Earned", uk = "Зароблено", note = "Money made in a time (EllesmereUI). A prize is ride.earned." }
E{ id = "ride.streak", en = "Streak", uk = "Серія", note = "Days in a row." }
E{ id = "ride.weekly_recap", en = "Weekly recap", uk = "Підсумки тижня", note = "Card with last week's numbers." }
E{ id = "ride.summary", en = "Summary", uk = "Підсумок", note = "The numbers of one shift or one run." }
E{ id = "ride.time_saved", en = "Time saved", uk = "Заощаджено часу", note = "All the time a player saved so far. How much one route wins is spf.time_saved." }
E{ id = "ride.goal", en = "Goal", uk = "Ціль", note = "How much a player wants to reach." }
E{ id = "ride.heatmap", en = "Heatmap", uk = "Теплова карта", note = "Table of hours and days coloured by a number." }
E{ id = "ride.peak", en = "Peak", uk = "Пік", note = "The highest value." }
E{ id = "ride.extras", en = "Extras", uk = "Додатково", note = "Group of things that fit nowhere else." }

-- Deliveries and Mages
E{ id = "ride.delivery", en = "Delivery", uk = "Доставка", note = "A Mage brings conjured food or water." }
E{ id = "ride.delivered", en = "Delivered", uk = "Доставлено", note = "State: the order or the message came." }
E{ id = "ride.out_of_stock", en = "Out of stock", uk = "Немає в наявності", note = "The seller has none left." }
E{ id = "ride.made_to_order", en = "Made to order", uk = "На замовлення", note = "Made only after somebody asks." }
E{ id = "ride.water", en = "Water", uk = "Вода", note = "Conjured drink; the vendor's list is vendor.drink." }
E{ id = "ride.hop", en = "Scroll Hop", uk = "Стрибок із сувоєм", note = "A Mage's scroll brings the rider; short «стрибок»." }
E{ id = "ride.rift", en = "Rift", uk = "Розлом", note = "A magic opening on screen." }

-- Buttons and states
E{ id = "ride.got_it", en = "Got it", uk = "Зрозуміло", note = "Button: closes a hint." }
E{ id = "ride.later", en = "Later", uk = "Пізніше", note = "Button: not this time." }
E{ id = "ride.try_again", en = "Try again", uk = "Спробувати ще раз", note = "Button: repeat what failed." }
E{ id = "ride.fold", en = "Fold", uk = "Згорнути", note = "Button: make a window small; back: meter.expand." }
E{ id = "ride.unpin", en = "Unpin", uk = "Відкріпити", note = "Button: undoes «Закріпити»." }
E{ id = "ride.start", en = "Start", uk = "Почати", note = "Button: begin." }
E{ id = "ride.pause", en = "Pause", uk = "Пауза", note = "Button: stop for a while; going on is ui.resume." }
E{ id = "ride.paused", en = "Paused", uk = "Призупинено", note = "State: stopped for a while." }
E{ id = "ride.stopped", en = "Stopped", uk = "Зупинено", note = "State: it no longer runs." }
E{ id = "ride.forget", en = "Forget", uk = "Забути", note = "Button: wipe what was remembered." }
E{ id = "ride.offline", en = "Offline", uk = "Не в мережі", note = "State of a player; the other one is ui.online." }
E{ id = "ride.just_now", en = "Just now", uk = "Щойно", note = "Less than a minute ago." }
E{ id = "ride.main_window", en = "Main window", uk = "Головне вікно", note = "The addon's big window." }
E{ id = "ride.realm_type", en = "Realm type", uk = "Тип реалму", note = "Normal, PvP, Hardcore and so on." }
E{ id = "ride.particles", en = "Particles", uk = "Частинки", note = "Small moving dots of a skin." }
