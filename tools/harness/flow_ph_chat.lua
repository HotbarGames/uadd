-- flow_ph.py's steps 9-13: the chat replies, the save button and the scan lines. Run after flow_ph.lua (M.h).
local H = HARNESS
local G = H.phg
local M, R = H.ph, H.ph.R
local h = M.h
local CYR, Res, CyrFont, Uadd, Hold, Show = h.CYR, h.Res, h.CyrFont, h.Uadd, h.Hold, h.Show
local Same, Printed, Ph, BAND, CAPE, ButtonTip = h.Same, h.Printed, h.Ph, h.BAND, h.CAPE, h.ButtonTip

-- 9: /ph, /ph help and the switches
-- The version comes from the pinned addon's own TOC: a new pin must not fail here.
local P = "|cff66ccffPriceHead|r: "
local PV = "|cff66ccffPriceHead " .. tostring(C_AddOns.GetAddOnMetadata("PriceHead", "Version")) .. "|r"
local APP = "Дані програми: Альянс #110 EU, предметів: 8, ціни оновлено 10 хв тому"
local SCAN = "повне сканування: доступне"
local HINT = "  /ph help: усі команди й налаштування."
local function Printout(out, name, msg, want)
    local got = Ph(msg)
    Res(out, name, Same(got, want), Show(got))
    return got
end
local function Help(rem, auto, loot, tip, craft, scan, msg)
    return {
        PV .. " команди:",
        " /ph: відкрити або закрити вікно PriceHead.",
        " Збереження",
        "  /ph save: зберегти записане й завантажити ціни програми (перезавантажить інтерфейс). Гра також зберігає дані під час виходу.",
        "  /ph reminder button|off: кнопка збереження у вікнах пошти, торговця й аукціону (зараз: " .. rem .. ").",
        "  /ph autosync on|off: автоматично перезавантажувати інтерфейс після пошти, торговця чи аукціону (зараз: " .. auto .. ").",
        " Підказки та вікно професії",
        "  /ph loot on|off: скільки коштує ваша здобич, після її рядка в чаті (зараз: " .. loot .. ").",
        "  /ph tooltip on|off: рядки PH у підказках предметів (зараз: " .. tip .. ").",
        "  /ph craft on|off: вартість виготовлення й прибуток у вікні професії (зараз: " .. craft .. ").",
        "  /ph why [itemId]: чому в підказці предмета немає рядків PH.",
        " Аукціон",
        "  /ph scan on|off: повне сканування, коли відкрито аукціон (зараз: " .. scan .. ").",
        "  /ph scanmsg on|off: рядки чату про сканування (зараз: " .. msg .. ").",
        " /ph status: вік цін, останнє сканування, скільки записано.",
        " /ph debug: подробиці для звіту про помилку.",
    }
end
-- the line of /ph debug that counts the entries and the mails
local COUNT = "^" .. PV:gsub("%W", "%%%0") .. ": записів: %d+ %(записуються у файл під час /reload або виходу%)%. Переглянуто листів: 0, знайдено угод на аукціоні: 0%.$"
local function Debug(out, name, want)                  -- /ph debug: these lines, then the count
    local got = Ph("debug")
    local head = {}
    for i = 1, #want do head[i] = got[i] end
    Res(out, name, Same(head, want) and (got[#want + 1] or ""):find(COUNT), Show(got))
    return got
end
R[9] = function()
    M.inject()
    local out = {}
    local ON, OFF = "увімк.", "вимк."
    G.data("main")
    Debug(out, "/ph debug: nothing new, app data, scan ready",
        { PV .. ": Нових записів немає.", "  " .. APP .. "; " .. SCAN .. ".", HINT })
    Printout(out, "/ph help with the defaults", "help", Help(OFF, OFF, ON, ON, ON, ON, ON))
    Printout(out, "a word it does not know: its help", "reminder popup", Help(OFF, OFF, ON, ON, ON, ON, ON))
    PriceHeadAppData.at = G.now() - 14430
    local got = Ph("debug")
    Res(out, "/ph debug: old app data", got[2] == "  Дані програми: Альянс #110 EU, ціни оновлено 4 год тому. Запустіть програму, потім /reload; "
        .. SCAN .. ".", got[2])
    local data = PriceHeadAppData
    PriceHeadAppData = nil
    got = Ph("debug")
    Res(out, "/ph debug: no prices yet", got[2] == "  Цін ще немає: встановіть аддон PriceHead Data або запустіть програму PriceHead і введіть /reload; "
        .. SCAN .. ".", got[2])
    PriceHeadAppData = data
    G.data("main")
    Printout(out, "loot off", "loot off", { P .. "ціну здобичі в чаті вимкнено." })
    Printout(out, "tooltip off", "tooltip off", { P .. "рядки в підказках вимкнено." })
    Printout(out, "craft off", "craft off", { P .. "вартість виготовлення у вікні професії вимкнено." })
    Printout(out, "scan off", "scan off", { P .. "сканування аукціону вимкнено." })
    Printout(out, "scanmsg off", "scanmsg off", { P .. "рядок у чаті після сканування аукціону вимкнено." })
    Printout(out, "autosync on", "autosync on", { P .. "автозбереження після пошти, торговця чи аукціону ввімкнено." })
    Printout(out, "reminder button", "reminder button",
        { P .. "нагадування про збереження: кнопка у вікнах пошти й торговця." })
    Debug(out, "/ph debug with every switch changed", {
        PV .. ": Нових записів немає.", "  " .. APP .. "; " .. SCAN .. ".",
        "  Змінено: ціни здобичі в чаті вимкнено (/ph loot on); рядки PH у підказках вимкнено (/ph tooltip on); "
        .. "вартість виготовлення у вікні професії вимкнено (/ph craft on); "
        .. "повне сканування вимкнено (/ph scan on); рядки сканування в чаті вимкнено (/ph scanmsg on); "
        .. "автозбереження ввімкнено (/ph autosync off); нагадування про збереження: кнопка (/ph reminder off).", HINT })
    Printout(out, "/ph help with every switch changed", "help", Help("кнопка", ON, OFF, OFF, OFF, OFF, OFF))
    Printout(out, "loot on", "loot on", { P .. "ціну здобичі в чаті ввімкнено." })
    Printout(out, "reminder off", "reminder off",
        { P .. "нагадування про збереження: вимкнено (дані все одно збережуться після виходу з гри або /ph save)." })
    Printout(out, "tooltip on", "tooltip on", { P .. "рядки в підказках увімкнено." })
    Printout(out, "craft on", "craft on", { P .. "вартість виготовлення у вікні професії ввімкнено." })
    Printout(out, "scan on", "scan on", { P .. "сканування аукціону ввімкнено." })
    Printout(out, "scanmsg on", "scanmsg on", { P .. "рядок у чаті після сканування аукціону ввімкнено." })
    Printout(out, "autosync off", "autosync off", { P .. "автозбереження після пошти, торговця чи аукціону вимкнено." })
    Uadd("off")
    got = Ph("debug")
    local help = Ph("help")
    Uadd("on")
    local english = #got >= 4 and #help == 16
    for _, l in ipairs(got) do english = english and not l:find(CYR) end
    for _, l in ipairs(help) do english = english and not l:find(CYR) end
    Res(out, "off: /ph debug and /ph help are English", english, Show(got))
    return out
end

-- 10: /ph why
R[10] = function()
    M.inject()
    local out = {}
    G.data("main")
    local PLAIN = ": ціна як у звичайного предмета (зачарування й самоцвіти її не змінюють)"
    local VAR = ": варіант (інше закінчення назви або бонуси), ціна не така, як у звичайного предмета"
    local function Data(line) return line and line:find(P .. "дані програми: разом 8 предметів, Альянс #110 eu", 1, true) == 1
        and line:find("цей предмет у них є", 1, true) and line:find("сканування в грі: ні", 1, true) end
    local got = Ph("why 1001")
    Res(out, "why by id: a plain item", got[1] == P .. "предмет 1001, посилання немає" .. PLAIN, got[1])
    Res(out, "why: the data line", Data(got[2]), got[2])
    Res(out, "why: the count of PH lines", got[#got] == P .. "рядків PH: 3.", got[#got])
    got = Ph("why 5009")
    Res(out, "why: an item not in the data", got[2] and got[2]:find("цього предмета в них НЕМАЄ", 1, true), got[2])
    local function After(id, bound) G.hide() G.item(id, nil, bound) G.hide() return Ph("why") end
    local zap = G.link(5001, "Plonk Band of Zap", BAND)
    got = After(zap)
    Res(out, "why: a variant, its raw link with ||", got[1] == P .. "предмет 5001, посилання " .. zap:gsub("|", "||") .. VAR, got[1])
    Res(out, "why: step 2", got[3] == P .. "ціна варіанта: крок 2, дані програми або PriceHead Data", got[3])
    got = After(G.link(5001, "Plonk Band of Zum", BAND))
    Res(out, "why: step 4", got[3] == P .. "ціна варіанта: крок 4, лише ціна всіх варіантів (саме цього немає на аукціоні)", got[3])
    got = After(G.link(5002, "Plonk Cape of Zap", CAPE))
    Res(out, "why: none of the steps", got[3] == P .. "ціна варіанта: жоден із чотирьох кроків її не знайшов", got[3])
    got = After(3003, true)
    Res(out, "why: a bound item", got[3] == P ..
        "прив'язаний предмет: ціна для довідки, рядка \"Купують\" немає (його не можна продати)", got[3])
    G.data("last")
    got = After(G.link(5002, "Plonk Cape of Zap", CAPE))
    Res(out, "why: step 3", got[3] == P ..
        "ціна варіанта: крок 3, його остання ціна (зараз його немає на аукціоні, але ще добу тому був)", got[3])
    G.data("main")
    Ph("tooltip off")
    got = Ph("why 1001")
    local last = got[#got] or ""
    Res(out, "why: PH lines off", last:find("рядків PH: 0", 1, true)
        and last:find("(рядки в підказках вимкнено: /ph tooltip on)", 1, true) and not last:find("tooltip lines", 1, true), last)
    Ph("tooltip on")
    return out
end

-- 11: the save button with unsaved entries: on, off, on in a fight, held
local TIP1 = "Записує нові дані для програми Market Intelligence і завантажує її найновіші ціни. Гра робить це лише під час перезавантаження інтерфейсу або виходу, тому кнопка перезавантажить інтерфейс (кілька секунд)."
R[11] = function()
    M.inject()
    local phns = H.phns
    local out = {}
    G.data("main")
    Ph("reminder button")
    for _ = 1, 3 do phns.Noted() end
    G.mail()
    phns.host = "mail"
    phns.Save.update()
    M.wait(0.3)
    local s = PriceHeadSaveButton
    local ours = "Зберегти записи (" .. phns.unsaved() .. ")"
    Res(out, "save button with a count", s and s:IsShown() and s:GetText() == ours and CyrFont(s:GetFontString()),
        s and s:GetText())
    if not s then return out end
    local title, long = ButtonTip()
    Res(out, "its tip with unsaved entries", title == "PriceHead" and long == TIP1, tostring(long))
    Uadd("off")
    local en, cyr = s:GetText(), CyrFont(s:GetFontString())
    Uadd("on")
    Res(out, "save button off: English, the addon's font", en and not en:find(CYR) and not cyr, tostring(en))
    Res(out, "save button on again: ours", s:GetText() == ours, s:GetText())
    Uadd("off")
    local fight = InCombatLockdown
    InCombatLockdown = function() return true end
    Uadd("on")
    local during = s:GetText()
    InCombatLockdown = fight
    H.fire("PLAYER_REGEN_ENABLED")
    M.wait(0.1)
    Res(out, "save button: on in a fight waits, ours as the fight ends", during == en and s:GetText() == ours, tostring(during))
    M.wait(1.5)
    Hold(true)
    local held = s:GetText()
    Hold(false)
    Res(out, "save button: held shows English, ours on release", held == en and s:GetText() == ours, tostring(held))
    Ph("reminder off")
    return out
end

-- 12: /ph status
R[12] = function()
    M.inject()
    local out = {}
    G.data("main")
    Printout(out, "status: prices, scan, entries, errors", "status", { PV, "  Ціни: Альянс #110 EU, 10 хв тому",
        "  Сканування аукціону: ще не було. Відкрийте аукціон",
        "  Записано для Tester: 0 (продажі, покупки й платежі)", "  Помилок немає" })
    PriceHeadAppData.at = G.now() - 14430
    local got = Ph("status")
    Res(out, "status: old prices", got[2] == "  Ціни: Альянс #110 EU, 4 год тому. Запустіть застосунок PriceHead, потім /reload", got[2])
    G.data("main")
    Uadd("off")
    local en = table.concat(Ph("status"), "\n")
    Uadd("on")
    Res(out, "status off: English", not en:find(CYR), en)
    H.phns.Noted()
    got = Ph("debug")
    local n = H.phns.unsaved()
    Res(out, "debug: unsaved", n > 0 and (got[1] or ""):find("%d") and not (got[1] or ""):gsub(PV:gsub("%W", "%%%0"), ""):gsub("/ph save", ""):find("%a%a"),
        got[1])
    return out
end

-- 13: the scan lines and the autosync line
R[13] = function()
    M.inject()
    local out = {}
    G.data("main")
    local ownClock = debugprofilestop
    G.lots(3)
    local got = Printed(function() H.fire("AUCTION_HOUSE_SHOW") M.wait(0.3) end)
    Res(out, "scan started", got[#got] == P .. "сканую аукціон. Не закривайте його, це може тривати хвилину.", Show(got))
    got = Printed(function() H.fire("REPLICATE_ITEM_LIST_UPDATE") M.wait(0.5) end)
    Res(out, "scan done with the item count", got[#got] == P ..
        "|cff40ff40сканування завершено, аукціон можна закрити|r (предметів: 1).", Show(got))
    local lines = Ph("debug")
    Res(out, "/ph debug after a scan: the next one", lines[2] and lines[2]:find("; наступне повне сканування через %d+ хв%.$"), lines[2])
    H.fire("AUCTION_HOUSE_CLOSED")
    PriceHeadDB.ownScanAt, PriceHeadDB.scan = 0, nil
    local t = 0
    debugprofilestop = function() t = t + 100 return t end
    G.lots(5000)
    got = Printed(function()
        H.fire("AUCTION_HOUSE_SHOW")
        M.wait(0.1)
        H.fire("REPLICATE_ITEM_LIST_UPDATE")
        H.fire("AUCTION_HOUSE_CLOSED")
        G.lots(0)
        M.wait(1)
    end)
    debugprofilestop = ownClock
    local cut = got[#got] or ""
    Res(out, "the list went away: its line", cut:find("^" .. P:gsub("%W", "%%%0") .. "список лотів зник до кінця сканування %(%d+%%%): нічого не збережено%. Не закривайте аукціон, доки PriceHead не напише, що сканування завершено%.$"), cut)
    Ph("autosync on")
    H.phns.Noted()
    PriceHeadDB.lastAuto = nil
    H.reloadRequested = nil
    got = Printed(function() H.fire("MAIL_CLOSED") M.wait(2) end)
    local said = false
    for _, l in ipairs(got) do
        said = said or l == P .. "зберігаю дані для програми й завантажую її найновіші ціни (інтерфейс перезавантажиться). Вимкнути це: /ph autosync off"
    end
    Res(out, "autosync: its line before the reload", said and H.reloadRequested, Show(got))
    H.reloadRequested = nil
    Ph("autosync off")
    return out
end
