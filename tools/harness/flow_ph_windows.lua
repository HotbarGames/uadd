-- flow_ph.py's steps 5-8 (tooltips and the profession window), 14 (off and the hold key) and the box cases.
-- Run after flow_ph.lua (its helpers in M.h).
local H = HARNESS
local G = H.phg
local M, R = H.ph, H.ph.R
local h = M.h
local IT, Forget, CYR, Res, CyrFont, Uadd = h.IT, h.Forget, h.CYR, h.Res, h.CyrFont, h.Uadd
local Hold, Show, Same, Tip, TEN, PRICE, BAND, CAPE = h.Hold, h.Show, h.Same, h.Tip, h.TEN, h.PRICE, h.BAND, h.CAPE

-- 5: suffix variants
R[5] = function()
    M.inject()
    local out = {}
    G.data("main")
    local zap, zum = G.link(5001, "Plonk Band of Zap", BAND), G.link(5001, "Plonk Band of Zum", BAND)
    Tip(out, "a suffix variant with its own price", function() return G.item(zap) end, { false, PRICE })
    local t = G.tip()
    Res(out, "its listed count in our words", t[2] and t[2][2] and t[2][2]:find(", на аукціоні 3 шт.", 1, true), t[2] and t[2][2])
    H.keys.SHIFT = true
    Tip(out, "Shift adds the any-suffix range", function() return G.item(zap) end,
        { false, PRICE, "PH Усі варіанти" })
    H.keys.SHIFT = false
    Tip(out, "a suffix not priced: any suffix, a range", function() return G.item(zum) end,
        { false, "PH Усі варіанти" .. TEN })
    t = G.tip()
    Res(out, "the range keeps its dash and counts in our words", t[2] and t[2][2] and t[2][2]:find(" – ", 1, true)
        and t[2][2]:find(", на аукціоні 6 шт.", 1, true), t[2] and t[2][2])
    return out
end

-- 6: the last price of a variant not on sale now
R[6] = function()
    M.inject()
    local out = {}
    G.data("last")
    local cape = G.link(5002, "Plonk Cape of Zap", CAPE)
    Tip(out, "last price", function() return G.item(cape) end, { false, "PH Остання ціна (6 год тому)" })
    G.data("main")
    return out
end

-- 7: recipe tooltips
local NOPRICE = "Немає ціни на аукціоні: Плонкова нитка, Плонкова фарба"
R[7] = function()
    M.inject()
    local out = {}
    G.data("main")
    Tip(out, "no AH price, names known", function() return G.recipe(8001) end, { false, "PH " .. NOPRICE })
    Tip(out, "no AH price, one name unknown: the whole line English", function() return G.recipe(8002) end,
        { false, false })
    Tip(out, "recipe craft cost with profit", function() return G.recipe(8003) end,
        { false, "PH Вартість виготовлення" })
    G.hide()
    return out
end

-- 8: the profession window's line, its font after each update, off, hold, on
local function Window()
    local f = H.phns.CraftLine.frame()
    return f and f.text
end
local function WindowText(id)
    G.form(id)
    M.wait(0.3)
    local fs = Window()
    return fs and fs:GetText(), fs
end
R[8] = function()
    M.inject()
    local out = {}
    G.data("main")
    local none = WindowText(nil)                    -- the window opens on a recipe with no line; then one with a line
    local first, line = WindowText(8003)
    Res(out, "window: the first recipe has no line, the next one's is ours", (none or "") == "" and (first or ""):find(CYR)
        and CyrFont(line), tostring(none) .. " // " .. tostring(first))
    Uadd("off")
    local en3 = WindowText(8003)
    local en1 = WindowText(8001)
    local en2 = WindowText(8002)
    local offFont = Window() and Window():GetFont()
    Uadd("on")
    local money, profit = (en3 or ""):match("^[^\n]-: (|cffffffff.-|r)\n[^\n]-: (.*)$")
    local uk3 = money and ("Вартість виготовлення: " .. money .. "\nПрибуток на аукціоні: " .. profit)
    local t, fs = WindowText(8003)
    Res(out, "window: craft cost and profit, two lines", uk3 and t == uk3, tostring(t))
    Res(out, "window: in a Cyrillic font after the first update", CyrFont(fs), fs and tostring(fs:GetFont()))
    t = WindowText(8001)
    Res(out, "window: a second update at once: no price, ours", t == NOPRICE, tostring(t))
    t = WindowText(8001)
    Res(out, "window: the same recipe again, still ours and in a Cyrillic font", t == NOPRICE and CyrFont(fs), tostring(t))
    t = WindowText(8002)
    Res(out, "window: one unknown name, the whole text English", t == en2, tostring(t))
    t = WindowText(8003)
    Res(out, "window: ours again after an English one, Cyrillic font", uk3 and t == uk3 and CyrFont(fs), tostring(t))
    Hold(true)
    local held = fs:GetText()
    Hold(false)
    Res(out, "window: held key shows the English", held == en3, tostring(held))
    Res(out, "window: released, ours in a Cyrillic font", fs:GetText() == uk3 and CyrFont(fs), tostring(fs:GetText()))
    Uadd("off")
    Res(out, "window: off gives the exact English back", fs:GetText() == en3, tostring(fs:GetText()))
    Res(out, "window: off gives the addon's font back", fs:GetFont() == offFont and not CyrFont(fs),
        tostring(fs:GetFont()))
    Res(out, "window: the English texts differ from ours", en3 and en1 and not en3:find(CYR) and not en1:find(CYR), "")
    Uadd("on")
    Res(out, "window: on, ours again", fs:GetText() == uk3 and CyrFont(fs), tostring(fs:GetText()))
    local real = UADD.NameText
    UADD.NameText = function() return nil, true end  -- the names are not there yet
    Forget()
    t = WindowText(8001)
    UADD.NameText = real
    M.wait(1.3)
    Res(out, "window: a name that comes later: English, then ours by itself", t == en1 and fs:GetText() == NOPRICE,
        tostring(t) .. " // " .. tostring(fs:GetText()))
    return out
end

-- 14: a shown tooltip when UADD goes off, the hold key, on again
-- a text put back under UADD's font keeps the bullet for the middle dot our file lacks (lesson 51)
local function Dots(list)
    for i = 1, #list do list[i] = list[i]:gsub("•", "·") end
    return list
end

R[14] = function()
    M.inject()
    local out = {}
    G.data("main")
    local function Texts()
        local list = {}
        for _, l in ipairs(G.tip()) do list[#list + 1] = tostring(l[1]) .. " ~ " .. tostring(l[2]) end
        return list
    end
    Uadd("off")
    G.hide()
    G.item(1001)
    local en = Texts()
    local enFont = GameTooltipTextLeft2:GetFont()
    Uadd("on")
    G.hide()
    G.item(1001)
    local uk = Texts()
    Res(out, "a tooltip is ours", uk[2] and uk[2]:find(PRICE, 1, true) == 1, Show(uk))
    Hold(true)
    local held = Texts()
    Res(out, "held key: a shown tooltip shows the English", Same(Dots(held), en), Show(held))
    G.hide()
    G.item(1001)
    local heldNew = Texts()
    Res(out, "held key: a new tooltip is English", Same(heldNew, en), Show(heldNew))
    Hold(false)
    G.hide()
    G.item(1001)
    Res(out, "released: ours again", Same(Texts(), uk), Show(Texts()))
    Uadd("off")
    local off = Texts()
    Res(out, "off with a shown tooltip: exact English", Same(off, en), Show(off))
    Res(out, "off: the game's font back on the line", GameTooltipTextLeft2:GetFont() == enFont
        and not CyrFont(GameTooltipTextLeft2), tostring(GameTooltipTextLeft2:GetFont()))
    Uadd("on")
    G.hide()
    G.item(1001)
    Res(out, "on again: ours", Same(Texts(), uk), Show(Texts()))
    G.hide()
    return out
end

-- Box cases: a game name from a source may carry marks our fonts lack. It reaches the profession window (the addon's
-- copied font) and a recipe tooltip. boxes.lua judges the glyphs after each call.
M.BOX_MARKS = { "Гаджет « 5", "Гаджет » 5", "Гаджет ’ 5", "Гаджет № 5", "Гаджет … 5", "Гаджет ʼ 5", "Гаджет · 5", "Гаджет − 5" }
M.BOX_LONG = string.rep("Хитка дошка гаджетів плонкає «тихо» — №5… ", 4)
M.BOX_CASES = {
    { risk = "fontcopy", at = "Tooltip.lua:757", text = M.BOX_LONG },
    { risk = "setfont", at = "Tooltip.lua:758", text = "Плонкова нитка · «5» …" },
}
function M.boxcase(text)
    M.inject()
    G.data("main")
    local was = IT["Plonk Thread"]
    IT["Plonk Thread"] = text
    Forget()
    local window, fs = WindowText(8001)
    local ours = (window or ""):find(CYR) and CyrFont(fs)
    G.recipe(8001)
    local line = GameTooltipTextLeft2:GetText()
    ours = ours and (line or ""):find(CYR) and CyrFont(GameTooltipTextLeft2)
    G.hide()
    IT["Plonk Thread"] = was
    Forget()
    return window ~= nil and line ~= nil, ours and true or false
end
