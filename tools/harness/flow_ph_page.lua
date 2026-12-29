-- flow_ph.py's steps 16-17: the real window of PriceHead 0.32.0 (tools/harness/ph/window.lua gives it its sizes, bags
-- and trades), its gold and trades pages; steps 18-20: flow_ph_set.lua. Run after flow_ph.lua (M.h). The English is never written here: it is
-- what the addon shows with the module off. Each page goes through Cycle: every text shown is ours or has a reason to
-- stay, in a font with its letters; off and held it is the addon's own text, font and width again.
local H = HARNESS
local G = H.phg
local M, R = H.ph, H.ph.R
local h = M.h
local CYR, Res, CyrFont, Uadd, Hold, Show = h.CYR, h.Res, h.CyrFont, h.Uadd, h.Hold, h.Show

-- Latin words that may stand in the window as they are: its name, the player's names, a region, and item names no
-- source has (PriceHead's own sample items on the settings page, and the made-up ones IT leaves out).
local STAY = { PriceHead = 1, PH = 1, Tester = 1, Harness = 1, Zed = 1, Bloggs = 1, EU = 1 }
local NAMES = { "Plonk Widget", "Plonk Helm", "Plonk Junk", "Wildvine", "Runed Copper Belt", "Wool Cloth", "Cracked Bill" }

local GAME = "^Ваша здобич: "                         -- the game's part of a loot line, in the settings' sample

local function Win() return rawget(_G, "PriceHeadWindow") end
local function Bare(t)
    return (t:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|T.-|t", ""):gsub("|A.-|a", ""))
end
-- The English words left in a text; "" when none.
local function Left(t)
    t = Bare(t):gsub(GAME, "")
    for _, n in ipairs(NAMES) do t = t:gsub(n, "") end
    local out = {}
    for w in t:gmatch("%a%a+") do if not STAY[w] then out[#out + 1] = w end end
    return table.concat(out, " ")
end
local function Named(t) for _, n in ipairs(NAMES) do if Bare(t):find(n, 1, true) == 1 then return true end end end

local function Sorted(...)
    local list = { ... }
    table.sort(list, function(a, b) return a.__id < b.__id end)
    return list
end
local function Look(f, out)
    if f.__type == "EditBox" then return end                     -- what the player typed
    for _, r in ipairs(Sorted(f:GetRegions())) do
        local t = r.__type == "FontString" and r:IsShown() and r:GetText()
        if t and t ~= "" then out[#out + 1] = { fs = r, text = t, font = (r:GetFont()), wide = f:GetWidth() } end
    end
    for _, c in ipairs(Sorted(f:GetChildren())) do if c:IsShown() then Look(c, out) end end
end
function M.look()
    local out = {}
    if Win() and Win():IsShown() then Look(Win(), out) end
    return out
end

local function Ph(msg) SlashCmdList.PRICEHEAD(msg or "") M.wait(0.3) end
local function Open() if not (Win() and Win():IsShown()) then Ph("") end end
local function Go(page)
    for _, nav in ipairs({ Win().side:GetChildren() }) do
        for _, row in ipairs(rawget(nav, "rows") or {}) do
            if rawget(row, "id") == page then row:GetScript("OnClick")(row) end
        end
    end
    M.wait(0.3)
end
-- a choice or a tab of the page shown, by its id
local function Press(kind, id)
    local function look(f)
        if rawget(f, "kitKind") == kind then
            for _, b in ipairs(f.buttons) do
                if b.id == id and b:IsVisible() then b:GetScript("OnClick")(b) return true end
            end
        end
        for _, c in ipairs(Sorted(f:GetChildren())) do if c:IsShown() and look(c) then return true end end
    end
    local ok = look(Win())
    M.wait(0.3)
    return ok
end
M.win = { Win = Win, Open = Open, Go = Go, Press = Press }

local function Marks(t)                              -- held, its marks our font lacks are others (U.Glue)
    return (t:gsub(" \194\183 ", ", "):gsub("\194\183", "."):gsub("\226\136\146", "-"):gsub("\226\128\148", "-"))
end
local function Differ(a, b, marks)                     -- texts, fonts and widths of two looks; "" when the same
    local bad = {}
    if #a ~= #b then bad[1] = #a .. " texts, then " .. #b end
    for i = 1, math.min(#a, #b) do
        local x, y = a[i], b[i]
        if x.fs ~= y.fs then bad[#bad + 1] = "another text at " .. i break end
        local s, t = x.text, y.text
        if marks then s, t = Marks(s), Marks(t) end
        if s ~= t then bad[#bad + 1] = "[" .. x.text .. "] now [" .. y.text .. "]"
        elseif not marks and x.font ~= y.font then bad[#bad + 1] = "font of [" .. x.text .. "] now " .. tostring(y.font)
        elseif not marks and math.abs(x.wide - y.wide) > 0.01 then
            bad[#bad + 1] = ("width of [%s] %.0f now %.0f"):format(x.text, x.wide, y.wide)
        end
    end
    return Show({ bad[1], bad[2], bad[3], bad[4] })
end
local function Ours(list)                              -- what is not ours of a look; "" when all is
    local bad = {}
    for _, x in ipairs(list) do
        local left = Left(x.text)
        if left ~= "" and (Named(x.text) and not x.text:find(CYR)) then   -- a name with no Ukrainian: all of it stays
        elseif left ~= "" then bad[#bad + 1] = "[" .. x.text .. "]"
        elseif x.text:find(CYR) and not CyrFont(x.fs) then bad[#bad + 1] = "font of [" .. x.text .. "]" end
    end
    return Show(bad)
end
M.win.Ours, M.win.Differ = Ours, Differ

-- Texts that run into each other, out of the window, or are cut by their own width; "" when none.
local function Fits(list)
    local bad, box = {}, {}
    local wl, _, wr = G.Rect(Win())
    for i, x in ipairs(list) do
        local l, b, r, t = G.Rect(x.fs)
        local w = x.fs:GetStringWidth()
        if x.fs:CanWordWrap() == false and w > r - l + 1 then bad[#bad + 1] = ("cut [%s] %.0f in %.0f"):format(x.text, w, r - l) end
        box[i] = { l, b, r, t }
        if l < wl or r > wr then bad[#bad + 1] = "outside [" .. x.text .. "]" end
        for k = 1, i - 1 do
            local o = box[k]
            -- a sum in the addon's own font is measured by the byte here, its colour codes too: only pairs with ours
            if (x.text:find(CYR) or list[k].text:find(CYR)) and not (x.text .. list[k].text):find("%d|c")
                and math.min(t, o[4]) - math.max(b, o[2]) > 4 and math.min(r, o[3]) - math.max(l, o[1]) > 1 then
                bad[#bad + 1] = ("[%s] over [%s] by %.0f"):format(x.text, list[k].text, math.min(r, o[3]) - math.max(l, o[1]))
            end
        end
    end
    return Show(bad)
end
M.win.Fits = Fits
local function Pads(list)                              -- a choice and a button are as wide as the text in them now
    local bad = {}
    for _, x in ipairs(list) do
        local f = x.fs:GetParent()
        if rawget(f, "label") == x.fs and (rawget(f, "kitKind") == "Button" or rawget(f:GetParent(), "kitKind") == "Choice")
            and math.abs(f:GetWidth() - math.ceil(x.fs:GetStringWidth()) - 26) > 1.01 then
            bad[#bad + 1] = ("[%s] %.0f in %.0f"):format(x.text, x.fs:GetStringWidth(), f:GetWidth())
        end
    end
    return Show(bad)
end

-- The page as it is drawn now, then held, off and on.
local function Cycle(out, name)
    local first = M.look()
    Res(out, name .. ": every text ours at once", #first > 5 and Ours(first) == "", Ours(first))
    Uadd("off")
    local en = M.look()
    local pads = Pads(en)
    local cyr = {}
    for _, x in ipairs(en) do if x.text:gsub(GAME, ""):find(CYR) or x.font:upper():find("UADD", 1, true) then cyr[#cyr + 1] = x.text end end
    Res(out, name .. ": off, all English in its own fonts", #cyr == 0, Show(cyr))
    Uadd("on")
    local uk = M.look()
    Res(out, name .. ": on again, as before", Differ(first, uk) == "", Differ(first, uk))
    Hold(true)
    local held = M.look()
    Res(out, name .. ": held, the English text", Differ(en, held, true) == "", Differ(en, held, true))
    Hold(false)
    Res(out, name .. ": released, ours", Differ(uk, M.look()) == "", Differ(uk, M.look()))
    Uadd("off")
    Res(out, name .. ": off again, exact text, font and width", Differ(en, M.look()) == "", Differ(en, M.look()))
    Uadd("on")
    Res(out, name .. ": ours fits its places", Fits(uk) == "", Fits(uk))
    Res(out, name .. ": buttons as wide as their text, ours and off", Pads(uk) .. pads == "", Pads(uk) .. " / " .. pads)
    return uk, en
end
M.win.Cycle = Cycle
local function Has(list, text) for _, x in ipairs(list) do if x.text == text then return x end end end
M.win.Has = Has

local function Start()
    M.inject()
    G.data("main")
    if not G.filled then G.filled = true G.fill() end
    Open()
end
M.win.Start = Start

local function Like(list, pat) for _, x in ipairs(list) do if x.text:find(pat) then return x end end end
local function Want(out, name, list, texts)            -- each of these texts is shown
    local bad = {}
    for _, t in ipairs(texts) do if not Has(list, t) then bad[#bad + 1] = t end end
    Res(out, name, #bad == 0, "not there: " .. Show(bad))
end
M.win.Like, M.win.Want = Like, Want

-- 16: the gold page: its days, its charts, the card over a bar, the hint of the corner
R[16] = function()
    local out = {}
    Start()
    Go("gold")
    local uk = Cycle(out, "gold")
    Want(out, "gold: its words", uk, { "Облік золота", "Tester Harness, Альянс", "Ціни: 10 хв тому", "Дохід за днями",
        "Плонкова руда", "за 30 дн.",
        "Дохід вище: +8g інше; Частина золота з продажів може ще бути в поштовій скриньці" })
    Res(out, "gold: a part with its date", Like(uk, "^Інше з %d+ \208[^ ]+$"), "")
    Press("Choice", 7)
    Cycle(out, "7 days")
    Press("Choice", 0)
    Press("Choice", "expenses")
    uk = Cycle(out, "expenses")
    Want(out, "expenses: lines made only now", uk, { "Тренери", "Поштовий збір" })
    Press("Choice", "gold")
    uk = Cycle(out, "gold chart")
    Want(out, "gold chart: whose", uk, { "Золото: Tester" })
    Res(out, "gold chart: the change since a date", Like(uk, "^%+%d+ з %d+ \208[^ ]+$"), "")
    Press("Choice", "income")
    local bars = {}
    local function Bars(f)
        for _, c in ipairs(Sorted(f:GetChildren())) do
            if type(rawget(c, "data")) == "table" and c:IsShown() and c:GetScript("OnEnter") then bars[#bars + 1] = c end
            Bars(c)
        end
    end
    Bars(Win().page)
    local seen, bad = 0, {}
    for _, b in ipairs(bars) do
        b:GetScript("OnEnter")(b)
        local all = M.look()
        if Ours(all) ~= "" then bad[#bad + 1] = Ours(all) end
        if Has(all, "Аукціон 18g") or Like(all, "^Аукціон %d+g, Торговець %d+s$") or Like(all, "^Торговець %d+s$") then seen = seen + 1 end
        b:GetScript("OnLeave")(b)
    end
    Res(out, "the card over a bar: ours, no half line", #bars > 5 and #bad == 0 and seen > 0, #bars .. " " .. seen .. " " .. Show(bad))
    local grip = Win().grip
    grip:GetScript("OnEnter")()
    M.wait(0.3)
    local all = M.look()
    local hint = Like(all, "^Перетягніть, щоб")
    Res(out, "the corner's hint: ours, its card as wide as ours", hint and Ours(all) == ""
        and math.abs(hint.wide - math.ceil(hint.fs:GetStringWidth()) - 24) < 1.01, hint and hint.wide or Ours(all))
    grip:GetScript("OnLeave")()
    return out
end

-- 17: the trades: names, transfers, a filter, a sort, a search, a new sale while it is open
R[17] = function()
    local out = {}
    Start()
    Go("trades")
    local uk = Cycle(out, "trades")
    Want(out, "trades: its words", uk, { "Плонкова тканина", "До: Zed", "Від: Банк ватаги", "Вчитель професії", "Учора",
        "Записів: 11", "Перекази не враховано. Показано тут", "Plonk Widget" })
    Press("Choice", "sales")
    uk = Cycle(out, "sales")
    local foot = Like(uk, "^Записів: %d+$")
    Res(out, "sales: the foot, fewer than all", foot and foot.text ~= "Записів: 11", foot and foot.text)
    local heads = {}
    local function Heads(f)
        for _, c in ipairs(Sorted(f:GetChildren())) do
            if rawget(c, "label") and c.label:GetText() == "Предмет" then heads[1] = c end
            Heads(c)
        end
    end
    Heads(Win().page)
    if heads[1] then heads[1]:GetScript("OnClick")(heads[1]) end
    M.wait(0.3)
    Res(out, "sorted by the item: ours", heads[1] and Ours(M.look()) == "", Ours(M.look()))
    local box
    local function Box(f)
        for _, c in ipairs(Sorted(f:GetChildren())) do
            if c:IsVisible() and rawget(c, "box") and rawget(c, "hint") then box = c.box end
            Box(c)
        end
    end
    Box(Win().page)
    box:SetText("Wobbly")
    box:GetScript("OnTextChanged")(box, true)
    M.wait(0.3)
    uk = M.look()
    Res(out, "nothing found: ours; what was typed stays", Ours(uk) == "" and #uk > 5 and box:GetText() == "Wobbly", Ours(uk))
    box:SetText("ore")
    box:GetScript("OnTextChanged")(box, true)
    M.wait(0.3)
    uk = M.look()
    Res(out, "found by the game's own name", Has(uk, "Плонкова руда") and not Has(uk, "Plonk Junk"), "")
    box:SetText("")
    box:GetScript("OnTextChanged")(box, true)
    Press("Choice", "all")
    local db = PriceHeadDB
    db.log[#db.log + 1] = table.concat({ G.now(), "vs", 1002, "Plonk Cloth", 3, 700, 0, 0, "Tester Harness" }, "|")
    H.fire("PLAYER_MONEY")
    M.wait(1.6)
    uk = M.look()
    Res(out, "a new sale while it is open: ours", Has(uk, "Записів: 12") and Ours(uk) == "", Ours(uk))
    return out
end
