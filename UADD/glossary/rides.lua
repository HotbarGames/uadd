-- UADD glossary, ride words: Wuber (riders, drivers, crews, requests, money, tips). Part 2: rides2.lua.
-- Shared by every module. One line per meaning. Rules: docs/GLOSSARY.md. All picked for Wuber, 2026-12-24.
local E = UADD.Glossary.Add

-- People
E{ id = "ride.rider", en = { "Rider", "Riders" }, uk = "Пасажир", note = "A player who is summoned for a fare (many: пасажири, пасажирів)." }
E{ id = "ride.driver", en = { "Driver", "Drivers" }, uk = "Водій", note = "A Warlock who sells summons (many: водії, водіїв)." }
E{ id = "ride.clicker", en = { "Clicker", "Clickers" }, uk = "Клікер", note = "A player who clicks the summoning portal (many: клікери, клікерів)." }
E{ id = "ride.helper", en = { "Helper", "Helpers" }, uk = "Помічник", note = "A friend who helps with a summon (many: помічники). The app Wuber Helper keeps its name." }
E{ id = "ride.crew", en = { "Crew", "Crews" }, uk = "Екіпаж", note = "People who sell summons together (many: екіпажі, екіпажів)." }
E{ id = "ride.captain", en = "Captain", uk = "Капітан", note = "Who leads the crew." }
E{ id = "ride.raider", en = { "Raider", "Raiders" }, uk = "Рейдер", note = "A member of the raid (many: рейдери, рейдерів)." }
E{ id = "ride.summoners", en = { "Summoners", "Who summons?" }, uk = "Хто викликає", note = "Heading over the Warlocks who cast the summon; in a sentence «чорнокнижник»." }
E{ id = "ride.main_caster", en = "Main caster", uk = "Головний заклинач", note = "The Warlock who casts first in a crew." }
E{ id = "ride.runner", en = "Runner", uk = "Організатор", note = "Who runs the shift and gets the left-over silver. Not a person who runs." }
E{ id = "ride.customer", en = { "Customer", "Customers" }, uk = "Клієнт", note = "A rider the driver has served (many: клієнти, клієнтів)." }
E{ id = "ride.regulars", en = "Regulars", uk = "Постійні клієнти", note = "Customers who come back often." }
E{ id = "ride.buyer", en = "Buyer", uk = "Покупець", note = "Who buys a thing or a service." }
E{ id = "ride.founder", en = "Founder", uk = "Засновник", note = "Who made the addon or its community." }
E{ id = "ride.pioneer", en = "Pioneer", uk = "Першопроходець", note = "One of an addon's first users (many: першопрохідці). Not «піонер»." }

-- Rides
E{ id = "ride.ride", en = { "Rides", "Trip", "Trips" }, uk = "Поїздка", note = "One paid summon from the request to the arrival (many: поїздки, поїздок). The tab Ride is ride.tab_ride." }
E{ id = "ride.tab_ride", en = "Ride", uk = "Поїхати", note = "Tab where a rider books. The noun is ride.ride «поїздка»." }
E{ id = "ride.tab_drive", en = { "Drive", "Driving" }, uk = "За кермом", note = "Tab and settings group for drivers." }
E{ id = "ride.request_summon", en = { "Request summon", "Request a summon" }, uk = "Замовити виклик", note = "Button: a rider asks for a summon." }
E{ id = "ride.booking", en = "Booking", uk = "Замовлення", note = "A ride that is ordered." }
E{ id = "ride.cancel_request", en = { "Cancel request", "Cancel my request" }, uk = "Скасувати запит", note = "Button: the rider takes the request back." }
E{ id = "ride.cancel_ride", en = "Cancel ride", uk = "Скасувати поїздку", note = "Button: stop a ride that has begun." }
E{ id = "ride.raid_summons", en = "Raid summons", uk = "Виклик рейду", note = "Bringing your own raid to its place, one raider after another." }
E{ id = "ride.summon_next", en = "Summon next", uk = "Викликати наступного", note = "Button: this player is summoned next." }
E{ id = "ride.summoning", en = "Summoning", uk = "Викликаємо", note = "State: the summon is being cast." }
E{ id = "ride.where_to", en = "Where to?", uk = "Куди?", note = "The question over the box for the place." }
E{ id = "ride.place", en = "Place", uk = "Місце", note = "A town, an inn or a dungeon door riders go to (many: місця, місць)." }
E{ id = "ride.station", en = { "Station", "Stations" }, uk = "Точка", note = "One of several places where a crew summons (many: точки, точок). Not a tram station (map.station)." }
E{ id = "map.station", en = "Station", uk = "Станція", note = "A tram or train station (Shortest Path Forever). Not a crew's place (ride.station)." }
E{ id = "ride.queue", en = "Queue", uk = "Черга", note = "The line of riders. The state «in the queue» is ui.queued." }
E{ id = "ride.on_the_way", en = "On the way", uk = "У дорозі", note = "State: the ride or the delivery is coming." }
E{ id = "ride.arrived", en = "Arrived", uk = "На місці", note = "State: the rider is there. Says nothing about a gender." }
E{ id = "ride.portal_open", en = { "Portal open", "The portal is up" }, uk = "Портал відкрито", note = "State: the summoning portal can be clicked." }
E{ id = "ride.passphrase", en = "Passphrase", uk = "Кодова фраза", note = "Two words the rider and the driver both see." }
E{ id = "ride.raincheck", en = { "Raincheck", "Rainchecks" }, uk = "Талон", note = "One free summon later, after a ride that failed (many: талони, талонів)." }
E{ id = "ride.coupon", en = { "Coupon", "Coupons" }, uk = "Купон", note = "A discount a driver gives a customer (many: купони, купонів)." }
E{ id = "ride.bounty", en = { "Bounty", "Bounties" }, uk = "Заявка", note = "A rider's pinned wish: where to and how much they offer (many: заявки, заявок). Not a payment, so not «нагорода»." }
E{ id = "ride.wish", en = "Wish", uk = "Побажання", note = "What a rider would like; it promises nothing." }
E{ id = "ride.mid_flight_offer", en = "Mid-flight offer", uk = "Пропозиція в польоті", note = "A summon offered to a player who is on a flight." }

-- Shifts and the driver's state
E{ id = "ride.shift", en = { "Shift", "Shifts" }, uk = "Зміна", note = "A driver's working time (many: зміни, змін). Not the Shift key." }
E{ id = "ride.state_open", en = "Open", uk = "На лінії", note = "Driver's state: takes riders. A button that opens something is ui.open." }
E{ id = "ui.open", en = "Open", uk = "Відкрити", note = "Button: open a window, a page or a bag. A driver's state is ride.state_open." }
E{ id = "ride.open_up", en = "Open up", uk = "Вийти на лінію", note = "Button: a driver begins to take riders." }
E{ id = "ride.state_closed", en = "Closed", uk = "Не на лінії", note = "Driver's state: takes no riders." }
E{ id = "ride.open_hours", en = "Hours open", uk = "Години на лінії", note = "How long a driver took riders." }
E{ id = "ride.ready_to_drive", en = "Ready to drive", uk = "Можна їхати", note = "State: everything a driver needs is there." }
E{ id = "ride.take_turns", en = "Take turns", uk = "По черзі", note = "Setting: the crew's Warlocks summon one after another." }
E{ id = "ride.demand", en = "Demand", uk = "Попит", note = "How many riders want a place." }
E{ id = "ride.wanted", en = "Wanted", uk = "Попит", note = "Heading: places riders want now. Not a rare on the wanted list (rare.wanted)." }
E{ id = "ride.crowded", en = "Crowded", uk = "Багато водіїв", note = "A place with many drivers and few riders." }
E{ id = "ride.peak_hours", en = "Peak hours", uk = "Години пік", note = "When most riders ask." }

-- Money
E{ id = "ride.price", en = "Price", uk = "Ціна", note = "What is asked for a thing or a ride." }
E{ id = "ride.fare", en = { "Fare", "Fares" }, uk = "Плата за поїздку", note = "The money for one ride without the tip; short «плата»." }
E{ id = "ride.hop_fee", en = "Hop fee", uk = "Плата за стрибок", note = "What a Mage's scroll ride costs (ride.hop)." }
E{ id = "ride.price_limit", en = "Price limit", uk = "Ліміт ціни", note = "The most a rider wants to pay." }
E{ id = "ride.pay", en = "Pay", uk = "Заплатити", note = "Button: give the money." }
E{ id = "ride.paid", en = "Paid", uk = "Сплачено", note = "State: the money is given (OneForAll says it so too)." }
E{ id = "ride.mark_paid", en = "Mark as paid", uk = "Позначити сплаченим", note = "Button: the driver says the money came." }
E{ id = "ride.payment", en = "Payment", uk = "Оплата", note = "The act of paying." }
E{ id = "ride.no_charge", en = "No charge", uk = "Безкоштовно", note = "It costs nothing. One word everywhere, not «безплатно»." }
E{ id = "ride.nothing_to_pay", en = "Nothing to pay", uk = "Платити не треба", note = "The rider owes nothing this time." }
E{ id = "ride.on_the_house", en = "On the house", uk = "За рахунок закладу", note = "A free ride for the driver's guild." }
E{ id = "ride.gift", en = "Gift ride", uk = "Поїздка в подарунок", note = "A driver gives a ride for nothing." }
E{ id = "ride.gifted", en = "Gifted", uk = "Подаровано", note = "Stamp on a customer who got a gift ride." }
E{ id = "ride.no_tip", en = "No tip", uk = "Без чайових", note = "Choice: pay only the fare (prof.tip is the money)." }
E{ id = "ride.custom_tip", en = "Custom tip", uk = "Свої чайові", note = "Choice: type your own tip." }
E{ id = "ride.earnings", en = "Earnings", uk = "Заробіток", note = "Page with the money a driver made." }
E{ id = "ride.takings", en = "Today's takings", uk = "Виторг за сьогодні", note = "All the money that came in today." }
E{ id = "ride.fair_split", en = "Fair split", uk = "Чесний розподіл", note = "How a crew shares the gold." }
E{ id = "ride.trade_window", en = "Trade window", uk = "Вікно обміну", note = "The game's window where two players swap items and gold." }
E{ id = "ride.open_trade", en = "Open trade", uk = "Відкрити обмін", note = "Button: start a trade with a player." }
