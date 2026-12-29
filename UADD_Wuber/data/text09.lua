-- Made by tools/make_wub_text.py build from Wuber 2.9.29 (GPL-3.0-only). Do not edit: change the review files
-- (local/wub/review_NN.txt) and build again. T: Wuber's own locale key = our Ukrainian.
local _, ns = ...
local T = ns.T or {}; ns.T = T
T["Friendly nameplates are on"] = "Дружні таблички імен увімкнено"
T["Couldn't turn them on. Try the game's Interface options."] = "Не вдалося їх увімкнути. Спробуйте в налаштуваннях інтерфейсу гри."
T["Turn on friendly nameplates in the game's Interface options"] = "Увімкніть дружні таблички імен у налаштуваннях інтерфейсу гри"
T["The check isn't available in this version"] = "У цій версії перевірка недоступна"
T["Fine."] = "Гаразд."
T["Needs a look: see your Drive tab."] = "Варто глянути: див. вкладку За кермом."
T["Works in your game."] = "У Вашій грі працює."
T["unknown"] = "невідомо"
T["Not working: %s. Wuber carries on without it."] = "Не працює: %s. Wuber обходиться без цього."
T["Crew messages: %d sent, %d refused, %d heard"] = "Повідомлення екіпажу: надіслано %d, відхилено %d, почуто %d"
T["All %2$d game checks passed. %1$d driver line needs a look: see your Drive tab."] = "Усі перевірки гри пройдено (%2$d). Варто глянути на %1$d рядок водія: див. вкладку За кермом."
T["plural few: All %2$d game checks passed. %1$d driver lines need a look: see your Drive tab."] = "Усі перевірки гри пройдено (%2$d). Варто глянути на %1$d рядки водія: див. вкладку За кермом."
T["All %2$d game checks passed. %1$d driver lines need a look: see your Drive tab."] = "Усі перевірки гри пройдено (%2$d). Варто глянути на %1$d рядків водія: див. вкладку За кермом."
T["All %2$d game checks passed. %1$d line below needs a look."] = "Усі перевірки гри пройдено (%2$d). Нижче варто глянути на %1$d рядок."
T["plural few: All %2$d game checks passed. %1$d lines below need a look."] = "Усі перевірки гри пройдено (%2$d). Нижче варто глянути на %1$d рядки."
T["All %2$d game checks passed. %1$d lines below need a look."] = "Усі перевірки гри пройдено (%2$d). Нижче варто глянути на %1$d рядків."
T["All %d checks passed. Your game runs Wuber fully."] = "Усі перевірки пройдено (%d). У Вашій грі Wuber працює повністю."
T["%d passed, %d not working (Wuber works around them)"] = "Пройдено: %d, не працює: %d (Wuber обходиться без них)"
T["In your own words (empty: sends nothing)."] = "Своїми словами (порожньо: нічого не надсилається)."
T["Whispers your driver once after a paid or free ride, before Wuber leaves the group (never in combat, a raid or an instance)."] = "Шепоче водієві один раз після оплаченої чи безкоштовної поїздки, перш ніж Wuber покине групу (ніколи в бою, в рейді чи підземеллі)."
T["{driver} becomes your driver's name."] = "{driver} стає ім'ям Вашого водія."
T["Sent once by whisper after a paid or free ride. {driver} becomes your driver's name. Leave empty to send nothing."] = "Надсилається один раз шепотом після оплаченої чи безкоштовної поїздки. {driver} стає ім'ям Вашого водія. Залиште порожнім, щоб нічого не надсилати."
T["Puts the default thank-you message back."] = "Повертає типовий текст подяки."
T["A short line riders read on your row. Empty: none."] = "Короткий рядок, який пасажири читають біля Вас у списку. Порожньо: без нього."
T["A short line (32 letters at most) that rides on your regular beacon, so riders read it on your row and on the Confirm card before they ask you. Empty: nothing is added. Letters, digits and simple punctuation only; no links, no gold selling. Changing it sends no extra message: the next regular beacon" ..
	" carries it."] = "Короткий рядок (щонайбільше 32 літери), що їде разом із Вашим звичайним сигналом, тож пасажири читають його у Вашому рядку й на картці підтвердження ще до запиту. Порожньо: нічого не додається. Лише літери, цифри та прості розділові знаки; без посилань і без продажу золота. Зміна не надсилає зайвих " ..
	"повідомлень: новий рядок поїде з наступним сигналом."
T["No note"] = "Без нотатки"
T["Every Wuber user on your realm and faction sees this while you are open."] = "Поки Ви на лінії, це бачить кожен користувач Wuber на Вашому реалмі у Вашій фракції."
T["Not sent right now: your beacon is full"] = "Зараз не надсилається: у сигналі немає місця"
T["it has a word Wuber doesn't allow (gold selling, links)"] = "там є слово, яке Wuber не пропускає (продаж золота, посилання)"
T["it has a long number in it"] = "там є довге число"
T["it has a web address in it"] = "там є веб-адреса"
T["it has a colour code or a picture code in it"] = "там є код кольору чи картинки"
T["it has nothing Wuber can send (letters, digits and . , ! ? : ( ) ' - only)"] = "там немає нічого, що Wuber міг би надіслати (лише літери, цифри та . , ! ? : ( ) ' -)"
T["the spam filter refused it"] = "його не пропустив фільтр спаму"
T["While you are open as a driver, every Wuber user on your realm and faction can see: your character's name and service name, that you are online, the place you stand in and where on its map, your price, whether you are free, busy or paused, how many are waiting and whether your group is full, who sum" ..
	"mons for you when that is another character, your PvP danger warning while there is one, your badge, your average summon time and summon count, your note, which Wuber version you use, and, with List me on, your name in the next release's starter list. While you are closed, your Wuber sends nothing a" ..
	"bout you. Riders who heard you in the last 14 days remember your name and the place you were at, so they can ask you again. Their Wuber also passes your name to other Wuber users so those can ask whether you are open (they see you only if you answer): for 30 minutes after it last heard you and, unle" ..
	"ss you turn off \"List me in Wuber's starter list\", for 24 hours (a Wuber founder's for 30 days). That switch also keeps the place (never your name) out of \"Seen in the last 48 hours\" on their screen."] =
	"Поки Ви водій на лінії, кожен користувач Wuber на Вашому реалмі у Вашій фракції бачить: ім'я Вашого персонажа й назву служби, що Ви в мережі, місце, де Ви стоїте, і точку на його карті, ціну, чи Ви вільні, зайняті чи на паузі, скільки людей чекає і чи повна група, хто викликає замість Вас, якщо це і" ..
	"нший персонаж, ПвП-попередження про небезпеку, поки воно діє, відзнаку, середній час виклику та кількість викликів, нотатку, Вашу версію Wuber і, якщо увімкнено запис у список, Ваше ім'я в стартовому списку наступного випуску. Поки Ви не на лінії, Ваш Wuber нічого про Вас не надсилає. Пасажири, які " ..
	"чули Вас за останні 14 днів, пам'ятають Ваше ім'я та місце, де Ви були, щоб звернутися знову. Їхній Wuber також передає Ваше ім'я іншим користувачам Wuber, щоб вони могли запитати, чи Ви на лінії (вони побачать Вас, лише коли Ви відповісте): 30 хвилин після того, як востаннє Вас чув, або 24 години, " ..
	"якщо Ви не вимкнете «Вписати мене в стартовий список Wuber» (для засновника Wuber 30 днів). Цей самий перемикач прибирає місце (ім'я туди не потрапляє ніколи) з «Бачили за останні 48 годин» на їхньому екрані."
T["While you are open with \"Guild rides on the house\" on, every Wuber user on your realm and faction can also see that rides with you are on the house for your guild."] = "Поки Ви на лінії з увімкненим «Поїздки гільдії за рахунок закладу», кожен користувач Wuber на Вашому реалмі у Вашій фракції також бачить, що для Вашої гільдії поїздки з Вами за рахунок закладу."
T["The short line a driver adds under their place."] = "Короткий рядок водія під його місцем."
T["On: a driver's note shows on their row, in its tooltip and on the Confirm card. Off: no notes are shown. Hiding a driver hides their note too. Drivers set their own notes; Wuber can't check them."] =
	"Увімк.: нотатку водія видно в його рядку, в підказці та на картці підтвердження. Вимк.: нотатки не показуються. Разом зі схованим водієм ховається і його нотатка. Водії пишуть нотатки самі; Wuber не може їх перевірити."
T["Not saved: %s"] = "Не збережено: %s"
T["Tell me when riders are waiting"] = "Сповіщати, коли пасажири чекають"
T["When you are not driving and two or more riders are waiting where no driver is open, shows a gold dot on the minimap button and the Drive tab, and at most one note every 2 hours (twice a day), never in combat or in an instance. Off: no dot or note."] =
	"Коли Ви не за кермом, а двоє чи більше пасажирів чекають там, де немає водія на лінії, показує золоту крапку на кнопці на мінікарті та вкладці За кермом і щонайбільше одне сповіщення на 2 години (двічі на день), ніколи в бою чи в підземеллі. Вимк.: без крапки та сповіщень."
T["Off: Wuber keeps its news quiet inside every dungeon, raid, battleground and arena. On: inside a battleground only, news that still reaches you there rings and shows as in the open world, such as a favourite driver coming online. Trade chat isn't there, and while a match runs the game keeps most cha" ..
	"t from addons, so possible buyers and riders' requests usually reach you only after you leave. Pop-ups wait until your fight ends. Arenas, dungeons and raids stay quiet, and Wuber never invites or whispers anyone for you in a battleground."] =
	"Вимк.: Wuber не турбує новинами в жодному підземеллі, рейді, на полі бою чи арені. Увімк.: лише на полі бою новини, які туди доходять, звучать і з'являються, як у відкритому світі, наприклад обраний водій у мережі. Торгового чату там немає, а під час матчу гра не віддає аддонам більшість чату, тож з" ..
	"апити покупців і пасажирів зазвичай доходять, лише коли Ви вийдете. Спливні вікна чекають кінця бою. На аренах, у підземеллях і рейдах тихо, а на полі бою Wuber нікого за Вас не запрошує й нікому не шепоче."
T["Press this key to click the big button, also with Wuber closed. Click Set, then press the key. Clear removes it."] = "Ця клавіша натискає велику кнопку, навіть коли Wuber закрито. Клацніть Задати й натисніть клавішу. Очистити прибирає її."
T["Set"] = "Задати"
T["After the fight"] = "Після бою"
T["Press..."] = "Натисніть..."
T["The big button is on %s"] = "Клавіша великої кнопки: %s"
T["Set a key"] = "Задати клавішу"
T["Click, then press the key you want (Shift, Ctrl or Alt with it is fine). Esc cancels."] = "Клацніть і натисніть потрібну клавішу (можна разом із Shift, Ctrl чи Alt). Esc скасовує."
T["No key for the big button."] = "Для великої кнопки немає клавіші."
T["Driving: inviting"] = "За кермом: Запрошення"
T["Public chat channels you read, not whispers."] = "Загальні канали, які Ви читаєте, не шепіт."
T["On: invites riders in the public chat channels you read (see Chat channels) who name your place. Wuber can misread chat, so it asks you once when you switch this on. Off: click a name to invite."] =
	"Увімк.: запрошує пасажирів із загальних каналів, які Ви читаєте (див. Канали чату), коли вони називають Ваше місце. Wuber може неправильно зрозуміти чат, тому під час увімкнення один раз перепитує. Вимк.: клацніть ім'я, щоб запросити."
T["Invite public chat riders: off (the warning can't be shown right now)."] = "Запрошувати пасажирів із загального чату: вимк. (зараз не можна показати попередження)."
T["Your name ships in the next Wuber release so new riders can find you."] = "Ваше ім'я увійде в наступний випуск Wuber, щоб нові пасажири могли Вас знайти."
T["On: your character's name may be written into the next Wuber release, as a driver new riders can ask. Off: it is left out of the next release; a release already out keeps it until the one after. New Wuber users start with a short list of drivers to ask. On: you can be on it (only your name; riders s" ..
	"till see you only when you answer them yourself). Off: you are never put on it. Off also keeps you out of riders' \"Seen in the last 48 hours\" counts."] =
	"Увімк.: ім'я Вашого персонажа можуть вписати в наступний випуск Wuber як водія, до якого звернуться нові пасажири. Вимк.: у наступному випуску його не буде; вже виданий випуск зберігає його до наступного. Нові користувачі Wuber починають із коротким списком водіїв. Увімк.: Ви можете бути в ньому (ли" ..
	"ше ім'я; пасажири все одно бачать Вас, тільки коли Ви самі відповісте). Вимк.: Вас туди не вписують ніколи. А ще Ви не потрапляєте в лічильники «Бачили за останні 48 годин» у пасажирів."
T["auto: 5, or 10 with a crew of 3+"] = "авто: 5, або 10 з екіпажем 3+"
T["One rider at a time; the next after the last pays. Size includes your crew. Over 5, the game asks once for a raid."] = "По одному пасажиру; наступного берете після оплати попереднього. Розмір враховує Ваш екіпаж. Понад 5 гра один раз запитає про рейд."
T["One at a time"] = "По одному"
T["Auto"] = "Авто"
T["%d people"] = "Людей: %d"
T["Take the next rider while one is on the way"] = "Брати наступного пасажира, поки один у дорозі"
T["Off: one rider at a time. On: up to 2 more riders can book while one is on the way."] = "Вимк.: по одному пасажиру. Увімк.: поки один у дорозі, можуть замовити ще до 2."
T["Off: the main Warlock summons until out of Soul Shards. On: the Warlock with the most Soul Shards summons next."] = "Вимк.: головний чорнокнижник викликає, доки є уламки душі. Увімк.: наступним викликає чорнокнижник, у якого найбільше уламків душі."
T["Join WUBER HOUR automatically (16:20-17:19 realm time, 67s cap)."] = "Автоматично долучатися до ГОДИНИ WUBER (16:20-17:19 за часом реалму, ліміт 67s)."
T["On: join WUBER HOUR every day from 16:20 to 17:19 realm time. Your fare caps at 67s during the hour and returns to your normal price at 17:20. Off: stay at your normal price unless you join for today."] =
	"Увімк.: щодня долучатися до ГОДИНИ WUBER з 16:20 до 17:19 за часом реалму. Протягом години плата за поїздку не вища за 67s, а о 17:20 повертається Ваша звичайна ціна. Вимк.: діє звичайна ціна, доки Ви самі не долучитеся на сьогодні."
T["Advanced: one whisper, then they whisper you."] = "Розширене: один шепіт, далі шепочуть Вам."
T["Whisper back to public requests"] = "Відповідати шепотом на запити з чату"
T["Whispers once to a clear public request for your place. Once an hour per person; never in combat, a raid, an instance or a ride."] = "Шепоче один раз на чіткий запит із чату про Ваше місце. Раз на годину кожній людині; ніколи в бою, в рейді, в підземеллі чи під час поїздки."
T["Write to other players in English"] = "Писати іншим гравцям англійською"
T["Whispers and group lines Wuber writes for you go out in English, for realms with players of many languages."] = "Шепіт і рядки в групу, які Wuber пише за Вас, надсилаються англійською, для реалмів із гравцями різних мов."
T["Treats someone asking a mage for a portal to your place like any summon request: the same whisper and the same invite. Needs Whisper back to public requests."] = "Прохання до мага про портал у Ваше місце вважається звичайним запитом виклику: той самий шепіт і те саме запрошення. Потрібно увімкнути «Відповідати шепотом на запити з чату»."
T["Skip requests that offer less than my price"] = "Пропускати запити з меншою оплатою, ніж моя ціна"
T["Wuber does not invite or whisper someone in public chat or in a whisper who offers less than your price, like 70s when you ask 1g. A request with no price still counts."] = "Wuber не запрошує й не шепоче тим, хто в чаті чи шепотом пропонує менше за Вашу ціну, як-от 70s, коли Ви просите 1g. Запит без ціни все одно враховується."
T["Empty: off."] = "Порожньо: вимк."
T["Lowest price I accept"] = "Найнижча прийнятна ціна"
T["Someone in public chat or in a whisper who offers less than your price, but at least this, gets the ride for what they offered, and the whisper back names their price. Less than this is skipped. Needs Skip requests that offer less than my price off. Empty: off."] =
	"Хто в чаті чи шепотом пропонує менше за Вашу ціну, але не менше за цю, їде за свою суму, і відповідь шепотом називає саме її. Менші пропозиції пропускаються. Потрібно, щоб «Пропускати запити з меншою оплатою, ніж моя ціна» було вимкнено. Порожньо: вимк."
T["Give a lower price to a rider who has already had enough rides from you. Set both numbers: how many rides they need (1 to 99) and how much off your price, in percent (1 to 50). Wuber counts the rides in your own earnings log, never goes under its lowest fare, and a lower price the rider typed and yo" ..
	"u accepted still wins. The rider gets no new line about it: the lower price simply appears in your normal price message. Empty: off."] =
	"Нижча ціна для пасажира, у якого вже досить поїздок із Вами. Задайте обидва числа: скільки поїздок потрібно (від 1 до 99) і яка знижка у відсотках (від 1 до 50). Wuber рахує поїздки у Вашому журналі заробітку, ніколи не опускається нижче своєї найнижчої ціни, а прийнята Вами нижча ціна від самого па" ..
	"сажира все одно переважає. Окремого рядка пасажир не отримує: нижча ціна просто з'являється у Вашому звичайному повідомленні з ціною. Порожньо: вимк."
T["Regulars: rides needed"] = "Постійні клієнти: поїздок треба"
T["Regulars: percent off"] = "Постійні клієнти: відсоток знижки"
T["Pause driving when I am away, in an instance or on a flight"] = "Пауза, коли я відходжу, в підземеллі чи в польоті"
T["While you are away (AFK), inside a dungeon, raid, battleground or arena, or on a flight path, Wuber does not invite or whisper riders for you. It carries on by itself when you are back. Whether you are online as a driver is not changed."] =
	"Поки Ви відійшли, перебуваєте в підземеллі, рейді, на полі бою чи арені або летите, Wuber не запрошує пасажирів і не шепоче їм за Вас. Коли Ви повернетеся, він сам продовжить. Ваш статус водія в мережі не змінюється."
T["Pausing you when you are away"] = "Пауза, коли Ви відійшли"
