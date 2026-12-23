-- Lua helpers and steps 1-4 for flow_ph.py: the real pinned PriceHead (MIT) on tools/harness/ph/game.lua, with the real
-- UADD_PriceHead. Run before the game starts, after game.lua, then flow_ph_windows.lua (steps 5-8, 14, the box cases)
-- and flow_ph_chat.lua (steps 9-13). R[n]() runs step n and returns {name, ok, detail} rows.
-- The expected Ukrainian is the hand-off file's words (local/new-addon/PriceHead.md). The English is never written
-- here: it is what the addon shows with the module off. Item names are made up and translated by stubs of
-- UADD.UALL.Item (lesson 20: a game name comes only from a source; "Zorp Gizmo" has none).
local H = HARNESS
local G = H.phg
local M, R = {}, {}
H.ph, M.R = M, R

-- As in the game, only a tooltip has AddLine (U.Walk leaves a frame with AddLine to U.TipLines).
local create = CreateFrame
CreateFrame = function(kind, name, ...)
    local f = create(kind, name, ...)
    if kind ~= "GameTooltip" then rawset(f, "AddLine", false) end
    return f
end
ITEM_QUALITY_COLORS = { [0] = { hex = "|cff9d9d9d" }, [1] = { hex = "|cffffffff" }, [2] = { hex = "|cff1eff00" },
    [3] = { hex = "|cff0070dd" } }

function M.wait(seconds) for _ = 1, math.ceil(seconds / 0.05 - 1e-6) do H.step(0.05) end end

local IT = { ["Plonk Ore"] = "Плонкова руда", ["Plonk Cloth"] = "Плонкова тканина", ["Plonk Thread"] = "Плонкова нитка",
    ["Plonk Dye"] = "Плонкова фарба", ["Plonk Dust"] = "Плонковий пил", ["Plonk Shard"] = "Плонковий уламок" }
local U, ns, phns

local function Forget()
    if U.NameForget then U.NameForget() end
    ns.Words.Forget()
    if ns.Screen and ns.Screen.W and ns.Screen.W.Forget then ns.Screen.W.Forget() end
end
function M.inject()
    if U then return end
    U, ns, phns = UADD, H.ns.UADD_PriceHead, H.nsFor("PriceHead")
    H.phns = phns
    local RT = U.UALL
    RT.Item = function(en) return IT[en] end
    RT.IsAvailable = function() return true end
    -- UADD's hold key defaults to Shift, which PriceHead itself uses for stack totals: the steps hold Ctrl
    U.OriginalKey = function() return "CTRL" end
    Forget()
end

-- ── small helpers ───────────────────────────────────────────────────────────────────────────

local CYR = "[\208-\210]"
local function Res(out, name, ok, d) out[#out + 1] = { name, ok and true or false, d ~= nil and tostring(d) or "" } end
local function CyrFont(fs) local p = fs and fs:GetFont() return p and U.IsCyrFont(p) and true or false end
local function Uadd(cmd) SlashCmdList.UADD("ph " .. cmd) M.wait(0.4) end
local function Shift(down)
    H.keys.SHIFT = down
    H.fire("MODIFIER_STATE_CHANGED", "LSHIFT", down and 1 or 0)
    M.wait(0.4)
end
local function Hold(down)
    H.keys.CTRL = down
    H.fire("MODIFIER_STATE_CHANGED", "LCTRL", down and 1 or 0)
    M.wait(0.6)
end
local function Show(list) return table.concat(list, " // ") end
local function Same(a, b)
    if #a ~= #b then return false end
    for i = 1, #a do if a[i] ~= b[i] then return false end end
    return true
end
-- the lines one call prints
local function Printed(fn)
    local from = #H.chat
    fn()
    local out = {}
    for i = from + 1, #H.chat do out[#out + 1] = H.chat[i] end
    return out
end
local function Ph(msg) return Printed(function() SlashCmdList.PRICEHEAD(msg) end) end
-- money, percents and ranges have no words: the right side is the English one with these glued words replaced
local function RightUk(s)
    if not s then return nil end
    s = s:gsub("%+/day", "+/день"):gsub("%+/week", "+/тиждень"):gsub(" · ([%d,]+) listed", ", на аукціоні %1 шт.")
    return s
end

-- hover() draws a tooltip and returns its lines {left, right}. lefts[i]: our left text; false: the line as in English.
-- Off first (that is the English), then on.
local function Tip(out, name, hover, lefts)
    Uadd("off")
    G.hide()
    local en = hover()
    Uadd("on")
    G.hide()
    local uk = hover()
    local bad = {}
    if #uk ~= #lefts or #en ~= #lefts then bad[#bad + 1] = "lines: " .. #uk .. " / English " .. #en .. " / want " .. #lefts end
    for i = 1, #lefts do
        local e, u = en[i] or {}, uk[i] or {}
        local want = lefts[i] or e[1]
        if u[1] ~= want then bad[#bad + 1] = i .. " left [" .. tostring(u[1]) .. "]" end
        if u[2] ~= RightUk(e[2]) then bad[#bad + 1] = i .. " right [" .. tostring(u[2]) .. "]" end
        for _, side in ipairs({ "Left", "Right" }) do
            local fs = _G["GameTooltipText" .. side .. i]
            local t = fs and fs:GetText()
            if t and t:find(CYR) and not CyrFont(fs) then bad[#bad + 1] = i .. " " .. side .. ": not a Cyrillic font" end
        end
        if lefts[i] and (e[1] or ""):find(CYR) then bad[#bad + 1] = i .. " off: still ours" end
    end
    Res(out, name, #bad == 0, Show(bad))
end

local BLUE = "|cff66b3ff"
local function Times(label, n) return label .. " " .. BLUE .. "×" .. n .. "|r" end
local TEN = " (10 хв тому)"
local PRICE, SELLS, SOLD = "PH Ціна" .. TEN, "PH Купують","PH Ви продали (1 год тому)"
local function Lefts(id) return function() return G.item(id) end end

-- what the other two files use
M.h = { IT = IT, Forget = Forget, CYR = CYR, Res = Res, CyrFont = CyrFont, Uadd = Uadd, Hold = Hold, Show = Show,
    Same = Same, Printed = Printed, Ph = Ph, Tip = Tip, TEN = TEN, PRICE = PRICE,
    BAND = ":0:0:0:0:0:17:0:60", CAPE = ":0:0:0:0:0:0:0:60:0:0:0:1:700" }

-- ── steps ───────────────────────────────────────────────────────────────────────────────────

-- 1: lines that begin "PH " but are not PriceHead's; /ph why before any item
R[1] = function()
    M.inject()
    local out = {}
    G.hide()
    GameTooltip:SetOwner(UIParent)
    GameTooltip:AddLine("PH Not seen on the AH")
    GameTooltip:AddDoubleLine("PH Price (10 min ago)", "PH Sells")
    H.runFile("OtherAddon", "Other.lua", 'GameTooltip:AddLine("PH Craft cost")')
    GameTooltip:Show()
    M.wait(0.2)
    local t = G.tip()
    Res(out, "a game line that begins PH stays", t[1] and t[1][1] == "PH Not seen on the AH" and t[2]
        and t[2][1] == "PH Price (10 min ago)" and t[2][2] == "PH Sells", t[1] and tostring(t[1][1]))
    Res(out, "another addon's line that begins PH stays", t[3] and t[3][1] == "PH Craft cost", t[3] and t[3][1])
    local p = Printed(function() print("PH Sells") end)
    Res(out, "a print that begins PH stays", p[1] == "PH Sells", p[1])
    local bare = "  full scan: ready"               -- a whole text of its, no name in it: only its files' prints are ours
    p = Printed(function() print(bare) end)
    Res(out, "another addon's print of a text we know stays", p[1] == bare and (ns.Words.Translate(bare) or ""):find(CYR), p[1])
    G.hide()
    local why = Ph("why")
    Res(out, "/ph why with no item yet", Same(why, {
        "|cff66ccffPriceHead|r: спершу наведіть курсор на предмет (або /ph why <itemId>)." }), Show(why))
    return out
end

-- 2: the save button when only the app's prices are old (nothing unsaved yet), and its tip
function M.h.ButtonTip()
    local b = PriceHeadSaveButton
    G.hide()
    b:GetScript("OnEnter")(b)
    M.wait(0.2)
    local t = G.tip()
    local font = CyrFont(GameTooltipTextLeft2)
    G.hide()
    return t[1] and t[1][1], t[2] and t[2][1], font
end
local ButtonTip = M.h.ButtonTip
local function Tip2(ago) return "Ціни програми у ваших підказках оновлено " .. ago .. " тому. Новіші ціни гра читає лише після перезавантаження, тому кнопка перезавантажить інтерфейс (кілька секунд)." end
R[2] = function()
    M.inject()
    local out = {}
    G.data("main")
    PriceHeadAppData.written = G.now() - 7230
    Ph("reminder button")
    G.mail()
    phns.host = "mail"
    phns.Save.update()
    M.wait(0.3)
    local b = PriceHeadSaveButton
    Res(out, "the button is there", b and b:IsShown(), "")
    if not b then return out end
    Res(out, "load button: ours, in a Cyrillic font", b:GetText() == "Оновити ціни" and CyrFont(b:GetFontString()), b:GetText())
    local title, long, font = ButtonTip()
    Res(out, "its tip, hours", title == "PriceHead" and long == Tip2("2 год") and font, tostring(long))
    PriceHeadAppData.written = G.now() - 5430
    local _, long2 = ButtonTip()
    Res(out, "its tip, minutes", long2 == Tip2("90 хв"), tostring(long2))
    Uadd("off")
    local offText, offFont, _, offLong = b:GetText(), CyrFont(b:GetFontString()), ButtonTip()
    Res(out, "off: the button and its tip are English", not offText:find(CYR) and offLong and not offLong:find(CYR), offText)
    Res(out, "off: the addon's font back on the button", not offFont, "")
    Uadd("on")
    Res(out, "on: the button is ours again", b:GetText() == "Оновити ціни", b:GetText())
    MailFrame:Hide()
    phns.Save.update()
    Ph("reminder off")
    G.data("main")
    return out
end

-- 3: every line kind of an item tooltip
R[3] = function()
    M.inject()
    local out = {}
    G.data("main")
    Tip(out, "price, sells per day with the listed count, you sold", Lefts(1001),
        { false, PRICE, SELLS, SOLD })
    local t = G.tip()
    Res(out, "per day and listed words", t[3] and t[3][2] == "42+/день, на аукціоні 214 шт.", t[3] and t[3][2])
    Tip(out, "sells per week, you bought days ago", Lefts(1002), { false, PRICE, SELLS, "PH Ви купили (3 дн. тому)" })
    t = G.tip()
    Res(out, "per week and listed words", t[3] and t[3][2] == "3+/тиждень, на аукціоні 8 шт.", t[3] and t[3][2])
    Tip(out, "the vendor beats the auction house", Lefts(1003),
        { false, PRICE, "PH Торговець дасть більше, ніж аукціон" })
    Tip(out, "bound: disenchant value at least, the vendor beats disenchant", function() return G.item(3003, nil, true) end,
        { false, false, PRICE, "PH Розчаклування дасть",
          "PH Торговець дасть більше, ніж розчаклування" })
    Tip(out, "craft cost with the profit", Lefts(3001), { false, PRICE, "PH Вартість виготовлення" })
    Tip(out, "disenchant value about", Lefts(3002), { false, PRICE, "PH Розчаклування дасть" })
    Tip(out, "not seen on the auction house", Lefts(2001), { false, "PH На аукціоні не помічено" .. TEN })
    return out
end

-- 4: Shift: stack totals, the disenchant parts, the rebuild by the key
R[4] = function()
    M.inject()
    local out = {}
    G.data("main")
    H.keys.SHIFT = true
    Tip(out, "a stack of 20 with Shift", function() return G.item(1001, 20) end,
        { false, "PH " .. Times("Ціна", 20) .. TEN, SELLS, SOLD })
    Tip(out, "craft cost of a stack of 5", function() return G.item(3001, 5) end,
        { false, "PH " .. Times("Ціна", 5) .. TEN, "PH " .. Times("Вартість виготовлення", 5) })
    local mark = "PH    |T134400:0|t "
    Tip(out, "disenchant parts on Shift, their names ours", function() return G.item(3002, 1) end,
        { false, PRICE, "PH Розчаклування дасть", mark .. "|cffffffffПлонковий пил|r",
          mark .. "|cff0070ddПлонковий уламок|r" })
    local hex = ITEM_QUALITY_COLORS[3].hex
    ITEM_QUALITY_COLORS[3].hex = "|cnIQ3:"
    Tip(out, "disenchant parts, a colour given by its name", function() return G.item(3002, 1) end,
        { false, PRICE, "PH Розчаклування дасть", mark .. "|cffffffffПлонковий пил|r", mark .. "|cnIQ3:Плонковий уламок|r" })
    ITEM_QUALITY_COLORS[3].hex = hex
    H.keys.SHIFT = false
    G.hide()
    G.item(1001, 20)
    local before = G.tip()
    Shift(true)
    local down = G.tip()
    Shift(false)
    local up = G.tip()
    Res(out, "Shift rebuilds the tooltip: ours both ways", before[2] and before[2][1] == PRICE and down[2]
        and down[2][1] == "PH " .. Times("Ціна", 20) .. TEN and up[2] and up[2][1] == PRICE,
        tostring(down[2] and down[2][1]) .. " // " .. tostring(up[2] and up[2][1]))
    IT["Plonk Shard"] = nil
    Forget()
    H.keys.SHIFT = true
    G.hide()
    local t = G.item(3002, 1)
    H.keys.SHIFT = false
    IT["Plonk Shard"] = "Плонковий уламок"
    Forget()
    Res(out, "a part with no Ukrainian name: that line as it was", t[5] and t[5][1] == mark .. "|cff0070ddPlonk Shard|r",
        t[5] and t[5][1])
    return out
end
