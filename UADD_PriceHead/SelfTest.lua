-- /uadd selftest and /uadd audit (UADD/SelfTest.lua): how UADD shows PriceHead's texts by itself, and puts them back.
-- Shown here: the game's item tooltip for items in the bags (PriceHead adds its lines as for a mouse over them), then
-- its window (0.32.0), as "/ph" opens it, with each page by a click on its row of the menu. The window opens afresh each
-- time, so a page left open changes nothing. No other button is pressed: the save button reloads the interface, and
-- the settings' buttons change settings.
local _, ns = ...
local U = UADD
if type(U.SelfTestRecipe) ~= "function" then return end

local MAX_ITEMS, WINDOW, SLASH = 8, "PriceHeadWindow", "PRICEHEAD"

local function Fight()
    local ok, yes = pcall(InCombatLockdown)
    return ok and yes and true or false
end

local function Call(o, method, ...)
    local fn = type(o) == "table" and o[method]
    if type(fn) ~= "function" then return nil end
    local ok, v = pcall(fn, o, ...)
    if ok then return v end
    return nil
end

local function Shown(f) return Call(f, "IsShown") and true or false end
local function Tip() return rawget(_G, "GameTooltip") end
local function Window() return rawget(_G, WINDOW) end

local function Items()                                -- one link per item in the bags
    local out, seen = {}, {}
    local C = rawget(_G, "C_Container")
    if type(C) ~= "table" or type(C.GetContainerNumSlots) ~= "function" then return out end
    for bag = 0, 4 do
        local ok, n = pcall(C.GetContainerNumSlots, bag)
        for slot = 1, (ok and type(n) == "number") and n or 0 do
            local okL, link = pcall(C.GetContainerItemLink, bag, slot)
            if okL and type(link) == "string" and not seen[link] and #out < MAX_ITEMS then
                seen[link] = true
                out[#out + 1] = link
            end
        end
    end
    return out
end

local function Open()                                 -- "/ph" shows and hides the window
    if Shown(Window()) then return true end
    local fn = type(SlashCmdList) == "table" and rawget(SlashCmdList, SLASH)
    if type(fn) ~= "function" then return false end
    pcall(fn, "")
    return Shown(Window())
end

-- The rows of its menu, by the frames' own fields: { { id, row }, ... }
local function Rows()
    local out = {}
    local side = Window()
    side = type(side) == "table" and rawget(side, "side")
    if type(side) ~= "table" then return out end
    for _, nav in ipairs(U.Children(side)) do
        local rows = rawget(nav, "kitKind") == "Nav" and rawget(nav, "rows")
        for _, row in ipairs(type(rows) == "table" and rows or {}) do
            if type(rawget(row, "id")) == "string" then out[#out + 1] = { row.id, row } end
        end
    end
    return out
end

U.SelfTestRecipe("ph", {
    on = function() return ns.On() end,
    open = function()                                 -- opened once here, so that its menu tells the pages
        local was = Shown(Window())
        local state = { was = was, items = Items(), tip = false, rows = {} }
        if not Fight() and Open() then state.rows = Rows() end
        if not was then Call(Window(), "Hide") end
        return state
    end,
    frames = function()
        local out = {}
        if Shown(Tip()) then out[#out + 1] = Tip() end
        if Shown(Window()) then out[#out + 1] = Window() end
        return out
    end,
    pages = function(state)
        local out = {}
        for i = 1, #state.items do out[#out + 1] = "item " .. i end
        for _, r in ipairs(state.rows) do out[#out + 1] = "window " .. r[1] end
        return out
    end,
    page = function(id, state)
        if Fight() then return nil end
        local tip = Tip()
        local i = tonumber(tostring(id):match("^item (%d+)$"))
        if i then
            local link = state.items[i]
            if not link or type(tip) ~= "table" then return nil end
            state.tip = true
            Call(tip, "SetOwner", UIParent, "ANCHOR_CURSOR")
            Call(tip, "SetHyperlink", link)
            Call(tip, "Show")
            return function() return Shown(Tip()) end
        end
        if state.tip then Call(tip, "Hide") state.tip = false end
        for _, r in ipairs(state.rows) do
            if id == "window " .. r[1] then
                local click = Open() and Call(r[2], "GetScript", "OnClick")
                if type(click) ~= "function" or not pcall(click, r[2]) then return nil end
                return function() return Shown(Window()) end
            end
        end
        return nil
    end,
    unopened = function()
        return {
            "the window's inventory tab of the bank (open the bank once), its filters, search and hover lines",
            "profession window: the craft cost line (open a profession and pick a recipe)",
            "save button in the mailbox, merchant or auction house window, and its tooltip",
            "chat replies: /ph help, /ph status, /ph why, the switches; the price after a loot line",
            "auction house scan lines (at an auction house)",
        }
    end,
    close = function(state)
        if type(state) ~= "table" then return end
        if state.tip then Call(Tip(), "Hide") state.tip = false end
        if not state.was then Call(Window(), "Hide") end
    end,
})
