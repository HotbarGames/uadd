-- Lua side of tools/harness/load_bench_auc.py (run after load_bench.lua and load_bench_auc.lua, once the game has
-- started): what UADD_Auctionator costs in a minute of play, path by path, as the owner plays.
--   closed  the auction house closed: a bag item's tooltip with Auctionator's price lines refilled 60 times (12 s of
--           hovering at 5 fills a second), 120 other tooltips (a unit, a spell, a button: no item, other addons'
--           double lines, owned by a button 6 frames under UIParent), 10 s of frames (x6 in Python);
--   browse  the auction house open: one busy second of load_bench_auc.lua (LB.auction; x60 in Python).
-- The client's dear C work is counted too (the steps do not see it): Show calls, fonts put on texts, texts set,
-- timers made (C_Timer.After, NewTicker). The names and words are made up, or the stand-in's AUCTIONATOR_L_*.
local H = HARNESS
local LB = H.loadbench
local W = H.Widget
local loadchunk = loadstring or load

local C = { show = 0, font = 0, text = 0, timer = 0 }
-- The same calls made while a function of UADD_Auctionator is on the stack (ours: what the module makes the client
-- do), and where they came from (kind, the module's line nearest the call): LB.playWho.
local M = { show = 0, font = 0, text = 0, timer = 0 }
local who = {}
LB.playCalls, LB.playMine, LB.playWho = C, M, who
local on = false
local getinfo = debug and debug.getinfo
local function Count(kind)
    C[kind] = C[kind] + 1
    if not getinfo then return end
    if LB.playAll then             -- debugging: the nearest UADD line of every call (not only the module's)
        for lv = 3, 40 do
            local i = getinfo(lv, "Sl")
            if not i then break end
            local s = i.source or ""
            if s:find("UADD", 1, true) then
                local k = "all " .. kind .. " " .. s:sub(-30) .. ":" .. tostring(i.currentline)
                who[k] = (who[k] or 0) + 1
                break
            end
        end
    end
    for lv = 3, 40 do
        local i = getinfo(lv, "Sl")
        if not i then return end
        local s = i.source or ""
        if s:find("UADD_Auctionator", 1, true) then
            M[kind] = M[kind] + 1
            local k = kind .. " " .. (s:match("UADD_Auctionator[/\\](.*)$") or s) .. ":" .. tostring(i.currentline)
            who[k] = (who[k] or 0) + 1
            return
        end
    end
end
local tip = GameTooltip
local show = tip.Show
tip.Show = function(self, ...) if on then Count("show") end return show(self, ...) end
for _, m in ipairs({ "SetFont", "SetFontObject" }) do
    local fn = W[m]
    W[m] = function(self, ...)
        if on and rawget(self, "__type") == "FontString" then Count("font") end
        return fn(self, ...)
    end
end
local set = W.SetText
W.SetText = function(self, ...) if on then Count("text") end return set(self, ...) end
for _, m in ipairs({ "After", "NewTicker", "NewTimer" }) do
    local fn = C_Timer[m]
    if fn then C_Timer[m] = function(...) if on then Count("timer") end return fn(...) end end
end

-- The client's GetItem: the item while the tooltip shows one (SetBagItem), else nothing.
local setBag, clear = tip.SetBagItem, tip.ClearLines
tip.SetBagItem = function(self, ...) local r = setBag(self, ...) self.__benchItem = true return r end
tip.GetItem = function(self) if self.__benchItem then return "Band of the Quixling", "item:1234" end end
local setOwner = tip.SetOwner
tip.SetOwner = function(self, ...) self.__benchItem = nil return setOwner(self, ...) end
tip.ClearLines = function(self, ...) self.__benchItem = nil return clear(self, ...) end

local PRICES = loadchunk([[
local tip, k = ...
local S, L = AuctionatorStandIn, Auctionator.Locales.Apply
local function White(t) return "|cffffffff" .. t .. "|r" end
local count = Auctionator.Utilities.CreateCountString(5)
tip:AddDoubleLine(L("VENDOR") .. count, White(S.Money(500 + k)))
tip:AddDoubleLine(L("AUCTION") .. count, White(S.Money(12345 + k)))
tip:AddDoubleLine(AUCTIONATOR_L_AUCTION_AGE, White(AUCTIONATOR_L_X_DAYS:format(tostring(3))))
tip:AddDoubleLine(L("DISENCHANT"), White(S.Money(2500)))
tip:Show()]], "@AddOns/Auctionator/BenchPlayPrices.lua")

local ITEM = loadchunk([[
local tip, owner, B, k, prices = ...
tip:SetOwner(owner, "ANCHOR_NONE")
tip:SetBagItem(0, k)
for _, a in ipairs(B.adders) do a[1](tip, a.lines) end
prices(tip, k)]], "@Interface/FrameXML/BenchPlayBag.lua")

-- A unit, a spell, a button: no item; the game's lines, then two other addons' double lines, then Show.
local OTHER = loadchunk([[
local tip, owner, i = ...
tip:SetOwner(owner, "ANCHOR_RIGHT")
tip:SetText("Quixler the Wobbly " .. (i % 7))
tip:AddLine("Level " .. (i % 60) .. " Gizmo")
tip:AddDoubleLine("Wobble target:", "Quixler " .. (i % 5))
tip:AddDoubleLine("Gizmo score", tostring(i % 90))
tip:Show()]], "@AddOns/BenchOther/BenchPlayUnit.lua")

local owner, bagButton
function LB.playSetup()
    if type(rawget(_G, "AuctionatorStandIn")) ~= "table" then return false end
    H.fire("AUCTION_HOUSE_CLOSED")
    local f = UIParent
    for i = 1, 6 do f = CreateFrame(i == 6 and "Button" or "Frame", nil, f) end
    owner = f
    bagButton = CreateFrame("Button", nil, UIParent)
    LB.tooltip(0)                       -- the other addons' item lines (LB.adders)
    tip:Hide()
    H.pump(2, function() return false end, 1 / 60)
    -- The core's one-time glyph job (UADD/Glyphs.lua, 8 s after login, spread over frames) sets fonts on its own
    -- hidden texts: let it end first, so the counts are the play's, not the job's (it was 837 of 857 fonts).
    local db = rawget(_G, "UADD_DB")
    for _ = 1, 60 * 60 do
        local g = type(db) == "table" and type(db.health) == "table" and db.health.glyphs
        if type(g) == "table" and g.done then break end
        H.step(1 / 60)
    end
    return true
end

local function Counted(fn, ...)
    C.show, C.font, C.text, C.timer, on = 0, 0, 0, 0, true
    M.show, M.font, M.text, M.timer = 0, 0, 0, 0
    for k in pairs(who) do who[k] = nil end
    fn(...)
    on = false
    return C.show, C.font, C.text, C.timer
end

-- 60 fills of a bag item's tooltip, 5 a second (12 frames apart), then it hides.
function LB.playItem()
    tip:Hide()
    Counted(function()
        for f = 1, 720 do
            if f % 12 == 1 then ITEM(tip, bagButton, LB, 7, PRICES) end
            H.step(1 / 60)
        end
        tip:Hide()
    end)
end

-- 120 other tooltips, each shown for 10 frames, then hidden.
function LB.playOther()
    tip:Hide()
    Counted(function()
        for i = 1, 120 do
            OTHER(tip, owner, i)
            for _ = 1, 10 do H.step(1 / 60) end
            tip:Hide()
        end
    end)
end

-- 10 s of frames, the auction house closed, nothing shown.
function LB.playIdle()
    Counted(function() for _ = 1, 600 do H.step(1 / 60) end end)
end

-- The owner's idle minute (2026-12-11: the auction house and bags closed, UADD_Auctionator 0.5% in the game's CPU list):
-- 12 s of it (x5 in Python): the mouse on a bag item, its tooltip refilled 5 times a second with Auctionator's price
-- lines; a chat line every 0.5 s, another addon's print every second, the bag events every second.
local PRINT = loadchunk([[print("BenchOther: wobble " .. ...)]], "@AddOns/BenchOther/BenchPrint.lua")
function LB.playHover()
    tip:Hide()
    Counted(function()
        for f = 1, 720 do
            if f % 12 == 1 then ITEM(tip, bagButton, LB, 7, PRICES) end
            if f % 30 == 1 then LB.chat(1) end
            if f % 60 == 1 then
                PRINT(f)
                H.fire("BAG_UPDATE", 0) H.fire("BAG_UPDATE_DELAYED") H.fire("GET_ITEM_INFO_RECEIVED", 1234, true)
            end
            H.step(1 / 60)
        end
        tip:Hide()
    end)
end

-- One busy second with the auction house open (load_bench_auc.lua), after its setup.
function LB.playBrowse()
    Counted(LB.auction)
end

-- The shopping list as the Legacy AH (Classic) builds it (Source_LegacyAH/Tabs/DataProviders/Shopping.lua): price
-- (a MoneyDisplay), the item's coloured name, owned, top, the count; 200 results, 20 shown rows refilled 10 times a
-- second while scrolling. Names are made up, so no item name has a Ukrainian answer (all "no").
local SCROLL = loadchunk([[
local data, at, n = ...
local view = {}
for i = 1, n do view[i] = data[(at + i - 2) % #data + 1] end
AuctionatorStandIn.ShowResults("benchShop", view)]], "@AddOns/Auctionator/BenchPlayScroll.lua")
local rows = {}
function LB.playListSetup()
    local S = rawget(_G, "AuctionatorStandIn")
    local shop = rawget(_G, "AuctionatorShoppingFrame")
    if type(S) ~= "table" or not shop or not S.List then return false end
    if not S.lists.benchShop then
        S.List("benchShop", shop, { "minPrice", "item", "isOwned", "isTop", "totalQuantityString" })
        for i = 1, 200 do
            rows[i] = { minPrice = 1234 * i + 7, itemName = "|cff1eff00Quixly Band " .. i .. "|r",
                        isOwned = (i % 4 == 0) and AUCTIONATOR_L_UNDERCUT_YES or "", isTop = (i % 9 == 0) and "+" or "",
                        totalQuantityString = tostring(i % 37 + 1) }
        end
    end
    shop:Show()
    SCROLL(rows, 1, 20)
    H.pump(2, function() return false end, 1 / 60)
    return true
end

-- One second of scrolling the list: 10 steps, 6 frames apart.
function LB.playList()
    Counted(function()
        for f = 1, 60 do
            if f % 6 == 1 then SCROLL(rows, 1 + f * 3, 20) end
            H.step(1 / 60)
        end
    end)
end

function LB.playCounts() return C.show, C.font, C.text, C.timer end
function LB.playOurs() return M.show, M.font, M.text, M.timer end
-- "kind file:line\tn" per line, dearest first.
function LB.playWhere()
    local out = {}
    for k, n in pairs(who) do out[#out + 1] = { k, n } end
    table.sort(out, function(a, b) return a[2] > b[2] or (a[2] == b[2] and a[1] < b[1]) end)
    for i, p in ipairs(out) do out[i] = p[1] .. "\t" .. p[2] end
    return table.concat(out, "\n")
end
