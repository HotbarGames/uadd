-- UADD_Auctionator: item names in its lists and panels (part of Rows.lua, loaded right after it).
-- The item column (AuctionatorItemKeyCellTemplate: its Text next to its Icon; Shopping
-- and Cancelling lists) shows the item's name in its quality colour. That FontString asks UALL
-- Forever for the name (UADD.UALL.Item: UADD/uall.lua), the colour and a tail with no letters (an
-- item level " (35)", after the colour or inside it as Forever's Auctionator puts it) kept. No
-- answer, or a tail with letters: the whole text stays English. "Not now" from UALL: English for
-- now, asked again RETRY seconds later (never kept). In combat: names already found only. UALL
-- Forever itself never touches Auctionator's frames, so a name is never translated twice.
-- The same words on two more FontStrings that show one item's name (R.Item, met by Screen.lua's
-- walk): the Selling tab's item (SaleItem.lua: TitleArea.Text) and the buy panel's item
-- (Buying/ItemTooltip.lua: its Text).

local _, ns = ...
local U = UADD
local R = ns.Rows

local named = setmetatable({}, { __mode = "k" })    -- a frame whose item name FontString is hooked (R.Item)
local names = 0
local CYR = "[\208-\210]"
local RETRY, ITEM_MAX = 1, 2000
local items, itemCount = {}, 0                       -- a cell's item text -> its Ukrainian, or false
local waiting = setmetatable({}, { __mode = "k" })   -- FontStrings UALL said "not now" for
local retrying, availAt, avail = false, -10, false

-- Is UALL Forever there and on? Asked at most once a second (a row redraw must stay cheap).
local function Available()
    local now = GetTime()
    if now - availAt >= 1 then
        availAt = now
        local A = U.UALL
        local ok, yes = pcall(function() return A and A.IsAvailable and A.IsAvailable() end)
        avail = ok and yes == true
    end
    return avail
end

local Retry
-- The item column's text in Ukrainian, or nil (Texts.lua calls it in place of Words.lua).
local function ItemName(text, fs, combat)
    if type(text) ~= "string" or text == "" then return nil end
    local hit = items[text]
    if hit ~= nil then return hit or nil end
    if combat or not Available() then return nil end
    local c, name, rest = text:match("^(|c%x%x%x%x%x%x%x%x)(.-)|r(.*)$")
    if not c then name, rest = text, "" end
    local base, level = name:match("^(.-)( %(%d+%))$")   -- the item level inside the colour
    if base then name = base else level = "" end
    local uk, wait
    if name ~= "" and not name:find("|", 1, true) and not name:find(CYR) and not rest:find("[%a|\128-\255]") then
        local ok
        ok, uk, wait = pcall(U.UALL.Item, name)
        if not ok then uk, wait = nil, nil end
    end
    if wait then
        waiting[fs] = true
        Retry()
        return nil
    end
    uk = type(uk) == "string" and uk ~= "" and (uk .. level) or nil
    local out = uk and ((c and (c .. uk .. "|r") or uk) .. rest) or false
    if itemCount >= ITEM_MAX then wipe(items) itemCount = 0 end
    items[text], itemCount = out, itemCount + 1
    return out or nil
end
-- ItemName's "no" known without asking: a name kept as "none" (UALL had no name for it), or UALL Forever not there
-- (a ClassicUA-only player: nothing is kept then, so every fill asked again). A scrolled list's next fill of such a
-- name costs Texts.lua a lookup or two (lesson 87).
ns.Texts.Known(ItemName, function(t)
    local hit = items[t]
    if hit ~= nil then return hit == false end
    return not Available()
end)

-- UALL said "not now" (a loot window open, Shift held, combat): those names are asked again later.
Retry = function()
    if retrying then return end
    retrying = true
    C_Timer.After(RETRY, function()
        retrying = false
        if not ns.On() then return end
        local list = {}
        for fs in pairs(waiting) do list[#list + 1] = fs end
        wipe(waiting)
        for _, fs in ipairs(list) do
            if fs:IsVisible() then U.SafeCall(ns.Texts.Apply, fs, false, ns.Screen.WaitCombat()) end
        end
    end)
end

-- The item column's words: Rows.lua hooks the item cells with it.
R.ItemName = ItemName

-- Frames that show one item's name, known by their mixin: { mixin, one of its functions (the frame
-- holds that very function), the path from the frame to its FontString }.
local NAMED = { { "AuctionatorSaleItemMixin", "SetItemName", "TitleArea", "Text" },
    { "AuctionatorBuyingItemTooltipMixin", "ReceiveEvent", "Text" } }

-- Screen.lua's walk met f inside a root: when f shows one item's name, that FontString gets the item
-- column's words (hooked here; the walk puts them on it when it meets it, and its next SetText too).
function R.Item(f)
    if named[f] then return end
    for _, n in ipairs(NAMED) do
        local m = rawget(_G, n[1])
        local fn = type(m) == "table" and rawget(m, n[2]) or nil
        if fn ~= nil and rawget(f, n[2]) == fn then
            local g = f
            for i = 3, #n do g = type(g) == "table" and rawget(g, n[i]) or nil end
            if type(g) ~= "table" or not (g.GetObjectType and g:GetObjectType() == "FontString") then return end
            named[f] = true
            ns.Texts.Hook(g, nil, ItemName, true)
            names = names + 1
            return
        end
    end
end

-- For the checks: one-item name FontStrings hooked here (R.Item).
function R.Names() return names end
