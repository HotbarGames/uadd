-- /uadd selftest and /uadd audit (UADD/SelfTest.lua): how UADD shows PriceHead's texts by itself, and puts them back.
-- PriceHead has no window of its own. Shown here: the game's item tooltip for items in the bags (PriceHead adds its
-- lines as for a mouse over them) and its save plate (PriceHead.offer, only when something is unsaved). The plate shows
-- only with "/ph reminder popup": that setting is switched for the one call and put back in the same call, so nothing is
-- left to recover. No button is pressed: the plate's and the save button's clicks reload the interface.
local _, ns = ...
local U = UADD
if type(U.SelfTestRecipe) ~= "function" then return end

local MAX_ITEMS, PROMPT = 8, "PriceHeadSavePrompt"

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
local function Plate() return rawget(_G, PROMPT) end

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

local function Unsaved()
    local api = rawget(_G, "PriceHead")
    if type(api) ~= "table" or type(api.unsaved) ~= "function" then return 0 end
    local ok, n = pcall(api.unsaved)
    return ok and type(n) == "number" and n or 0
end

local function Offer()
    local api, db = rawget(_G, "PriceHead"), rawget(_G, "PriceHeadDB")
    if type(api) ~= "table" or type(api.offer) ~= "function" then return false end
    local opt = type(db) == "table" and db.opt
    if type(opt) ~= "table" then return false end
    local was = opt.save
    opt.save = "popup"
    local ok = pcall(api.offer)
    opt.save = was
    return ok and Shown(Plate())
end

U.SelfTestRecipe("ph", {
    on = function() return ns.On() end,
    open = function() return { plate = Shown(Plate()), items = Items(), tip = false } end,
    frames = function()
        local out = {}
        if Shown(Tip()) then out[#out + 1] = Tip() end
        if Shown(Plate()) then out[#out + 1] = Plate() end
        return out
    end,
    pages = function(state)
        local out = {}
        for i = 1, #state.items do out[#out + 1] = "item " .. i end
        if Unsaved() > 0 then out[#out + 1] = "save plate" end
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
        if id == "save plate" then
            if state.tip then Call(tip, "Hide") state.tip = false end
            if not Offer() then return nil end
            return function() return Shown(Plate()) end
        end
        return nil
    end,
    unopened = function()
        local out = {
            "profession window: the craft cost line (open a profession and pick a recipe)",
            "save button in the mailbox, merchant or auction house window, and its tooltip",
            "chat replies: /ph, /ph help, /ph status, /ph why, the switches",
            "auction house scan lines (at an auction house)",
        }
        if Unsaved() < 1 then out[#out + 1] = "save plate (nothing unsaved)" end
        return out
    end,
    close = function(state)
        if type(state) ~= "table" then return end
        if state.tip then Call(Tip(), "Hide") state.tip = false end
        if not state.plate then Call(Plate(), "Hide") end
    end,
})
