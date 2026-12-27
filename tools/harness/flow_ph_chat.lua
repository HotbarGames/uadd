-- flow_ph.py's steps 9-13: the chat replies, the save prompt and the scan lines. Run after flow_ph.lua (M.h).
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
local function Help(rem, auto, tip, craft, scan, msg)
    return {
        PV .. " команди:",
        " Збереження",
        "  /ph save: зберегти записане й завантажити ціни програми (перезавантажить інтерфейс). Гра також зберігає дані під час виходу.",
        "  /ph reminder button|popup|off: нагадування про збереження після пошти чи торговця (зараз: " .. rem .. ").",
        "  /ph autosync on|off: автоматично перезавантажувати інтерфейс після пошти, торговця чи аукціону (зараз: " .. auto .. ").",
        " Підказки та вікно професії",
        "  /ph tooltip on|off: рядки PH у підказках предметів (зараз: " .. tip .. ").",
        "  /ph craft on|off: вартість виготовлення й прибуток у вікні професії (зараз: " .. craft .. ").",
        "  /ph why [itemId]: чому в підказці предмета немає рядків PH.",
        " Аукціон",
        "  /ph scan on|off: повне сканування, коли відкрито аукціон (зараз: " .. scan .. ").",
        "  /ph scanmsg on|off: рядок у чаті, коли сканування завершено (зараз: " .. msg .. ").",
        " /ph status: подробиці й останні записи (для звіту про помилку).",
    }
end
R[9] = function()
    M.inject()
    local out = {}
    local ON, OFF = "увімк.", "вимк."
    G.data("main")
    Printout(out, "/ph: nothing new, app data, scan ready", "",
        { PV .. ": Нових записів немає.", "  " .. APP .. "; " .. SCAN .. ".", HINT })
    Printout(out, "/ph help with the defaults", "help", Help(OFF, OFF, ON, ON, ON, ON))
    PriceHeadAppData.at = G.now() - 7230
    local got = Ph("")
    Res(out, "/ph: old app data", got[2] == "  Дані програми: Альянс #110 EU, ціни оновлено 2 год тому. Запустіть програму, потім /reload; "
        .. SCAN .. ".", got[2])
    local data = PriceHeadAppData
    PriceHeadAppData = nil
    got = Ph("")
    Res(out, "/ph: no prices yet", got[2] == "  Цін ще немає: встановіть аддон PriceHead Data або запустіть програму PriceHead і введіть /reload; "
        .. SCAN .. ".", got[2])
    PriceHeadAppData = data
    G.data("main")
    Printout(out, "tooltip off", "tooltip off", { P .. "рядки в підказках вимкнено." })
    Printout(out, "craft off", "craft off", { P .. "вартість виготовлення у вікні професії вимкнено." })
    Printout(out, "scan off", "scan off", { P .. "сканування аукціону вимкнено." })
    Printout(out, "scanmsg off", "scanmsg off", { P .. "рядок у чаті після сканування аукціону вимкнено." })
    Printout(out, "autosync on", "autosync on", { P .. "автозбереження після пошти, торговця чи аукціону ввімкнено." })
    Printout(out, "reminder button", "reminder button",
        { P .. "нагадування про збереження: кнопка у вікнах пошти й торговця." })
    Printout(out, "/ph with every switch changed", "", {
        PV .. ": Нових записів немає.", "  " .. APP .. "; " .. SCAN .. ".",
        "  Змінено: рядки PH у підказках вимкнено (/ph tooltip on); вартість виготовлення у вікні професії вимкнено (/ph craft on); "
        .. "повне сканування вимкнено (/ph scan on); рядок про сканування в чаті вимкнено (/ph scanmsg on); "
        .. "автозбереження ввімкнено (/ph autosync off); нагадування про збереження: кнопка (/ph reminder off).", HINT })
    Printout(out, "/ph help with every switch changed", "help", Help("кнопка", ON, OFF, OFF, OFF, OFF))
    Printout(out, "reminder popup", "reminder popup",
        { P .. "нагадування про збереження: віконце після пошти чи торговця (не частіше ніж раз на 30 хв)." })
    got = Ph("")
    Res(out, "/ph: popup reminder", got[3] and got[3]:find("нагадування про збереження: віконце (/ph reminder off)", 1, true), got[3])
    Printout(out, "reminder off", "reminder off",
        { P .. "нагадування про збереження: вимкнено (дані все одно збережуться після виходу з гри або /ph save)." })
    Printout(out, "tooltip on", "tooltip on", { P .. "рядки в підказках увімкнено." })
    Printout(out, "craft on", "craft on", { P .. "вартість виготовлення у вікні професії ввімкнено." })
    Printout(out, "scan on", "scan on", { P .. "сканування аукціону ввімкнено." })
    Printout(out, "scanmsg on", "scanmsg on", { P .. "рядок у чаті після сканування аукціону ввімкнено." })
    Printout(out, "autosync off", "autosync off", { P .. "автозбереження після пошти, торговця чи аукціону вимкнено." })
    Uadd("off")
    got = Ph("")
    local help = Ph("help")
    Uadd("on")
    local english = #got == 3 and #help == 13
    for _, l in ipairs(got) do english = english and not l:find(CYR) end
    for _, l in ipairs(help) do english = english and not l:find(CYR) end
    Res(out, "off: /ph and /ph help are English", english, Show(got))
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

-- 11: the save prompt and the save button with unsaved entries
local function Plural(n)
    local d, rest = n % 10, n % 100
    local w = (d == 1 and rest ~= 11) and "новий запис" or ((d >= 2 and d <= 4 and (rest < 12 or rest > 14))
        and "нові записи") or "нових записів"
    return n .. " " .. w
end
local function Buttons(frame)
    local t = {}
    for _, c in ipairs({ frame:GetChildren() }) do
        if c.GetFontString and c:GetText() then t[#t + 1] = c end
    end
    return t
end
local TIP1 = "Записує нові дані для програми Market Intelligence і завантажує її найновіші ціни. Гра робить це лише під час перезавантаження інтерфейсу або виходу, тому кнопка перезавантажить інтерфейс (кілька секунд)."
local function PromptText()
    return P .. Plural(H.phns.unsaved()) .. " ще не збережено для програми. Збереження перезавантажить інтерфейс (кілька секунд)."
end
R[11] = function()
    M.inject()
    local phns = H.phns
    local out = {}
    G.data("main")
    Ph("reminder popup")
    local p
    for _, more in ipairs({ 1, 2, 2 }) do
        for _ = 1, more do phns.Noted() end
        PriceHead.offer()
        M.wait(0.3)
        p = PriceHeadSavePrompt
        local t = p and p.text:GetText()
        Res(out, "prompt, " .. phns.unsaved() .. " unsaved: ours in a Cyrillic font",
            t == PromptText() and CyrFont(p.text), tostring(t))
    end
    if not p then return out end
    local b = Buttons(p)
    Res(out, "prompt buttons: ours", #b == 2 and b[1]:GetText() == "Зберегти" and b[2]:GetText() == "Пізніше"
        and CyrFont(b[1]:GetFontString()) and CyrFont(b[2]:GetFontString()),
        #b == 2 and (b[1]:GetText() .. " | " .. b[2]:GetText()) or #b)
    local ours = p.text:GetText()
    Uadd("off")
    local en, en1, en2, cyr = p.text:GetText(), b[1] and b[1]:GetText(), b[2] and b[2]:GetText(),
        CyrFont(p.text) or (b[1] and CyrFont(b[1]:GetFontString()))
    Uadd("on")
    Res(out, "prompt off: English texts, the addon's fonts", en and not en:find(CYR) and en1 and not en1:find(CYR)
        and en2 and not en2:find(CYR) and not cyr, tostring(en))
    Res(out, "prompt on again: ours", p.text:GetText() == ours and b[1]:GetText() == "Зберегти", p.text:GetText())
    Uadd("off")
    local fight = InCombatLockdown
    InCombatLockdown = function() return true end
    Uadd("on")
    local during = p.text:GetText()
    InCombatLockdown = fight
    H.fire("PLAYER_REGEN_ENABLED")
    M.wait(0.1)
    Res(out, "prompt: on in a fight waits, ours as the fight ends", during == en and p.text:GetText() == ours, tostring(during))
    M.wait(1.5)
    Hold(true)
    local held = p.text:GetText()
    Hold(false)
    Res(out, "prompt: held shows English, ours on release", held == en and p.text:GetText() == ours, tostring(held))
    p:Hide()
    Ph("reminder button")
    G.mail()
    phns.host = "mail"
    phns.Save.update()
    M.wait(0.3)
    local s = PriceHeadSaveButton
    Res(out, "save button with a count", s and s:IsShown() and s:GetText() == "Зберегти записи (" .. phns.unsaved() .. ")"
        and CyrFont(s:GetFontString()), s and s:GetText())
    local title, long = ButtonTip()
    Res(out, "its tip with unsaved entries", title == "PriceHead" and long == TIP1, tostring(long))
    Ph("reminder off")
    return out
end

-- 12: /ph status
R[12] = function()
    M.inject()
    local out = {}
    G.data("main")
    local n = H.phns.unsaved()
    local got = Ph("status")
    Res(out, "status: unsaved", got[1] == P .. "нових записів після останнього збереження: " .. n
        .. " (/ph save збереже їх).", got[1])
    Res(out, "status: app data and scan", got[2] == "  " .. APP .. "." and got[3] == "  " .. SCAN .. ".",
        tostring(got[2]) .. " // " .. tostring(got[3]))
    local c = got[4] or ""
    Res(out, "status: entries and mails", c:find("^" .. PV:gsub("%W", "%%%0") .. ": записів: %d+ %(записуються у файл під час /reload або виходу%)%. Переглянуто листів: 0, знайдено угод на аукціоні: 0%.$"), c)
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
    local lines = Ph("")
    Res(out, "/ph after a scan: the next one", lines[2] and lines[2]:find("; наступне повне сканування через %d+ хв%.$"), lines[2])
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
