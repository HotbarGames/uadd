-- /uadd selftest and /uadd audit (UADD/SelfTest.lua): how UADD opens Wuber's windows by itself, and puts them back.
-- Only Wuber's own calls that open something: its window, its tabs, the driver's pages and sheets, Settings, the help
-- panel, the trophy shelf, the report sheets. Never a click on any of its buttons: nothing is sent, saved, bought,
-- traded, booked or cast. Never an Eats order (opening one asks the mages in chat), never the big drive button.
-- What Wuber itself notes on an open (tips seen, messages read, the open tab) is put back at the end.
local _, ns = ...
local U = UADD
if type(U.SelfTestRecipe) ~= "function" then return end

local TABS = { "Ride", "Drive", "Map", "Trips" }
local SCREENS = { "crew", "note", "customers", "demand", "places", "earnings", "messages", "blocked", "reach" }
local SHEETS = { "sheet", "menu", "shift" }

local function Fight()
    local ok, yes = pcall(InCombatLockdown)
    return ok and yes and true or false
end

local function Shown(f) return type(f) == "table" and f:IsShown() and true or false end
local function Phone() return rawget(_G, "WuberFrame") end

local function Call(owner, name, ...)
    local fn = type(owner) == "table" and owner[name]
    if type(fn) ~= "function" then return false end
    return (pcall(fn, ...))
end

-- A copy of Wuber's saved data, and the way back into the very same tables.
local function Copy(v, seen)
    if type(v) ~= "table" then return v end
    if seen[v] then return seen[v] end
    local t = {}
    seen[v] = t
    for k, x in pairs(v) do t[k] = Copy(x, seen) end
    return t
end

local function Back(live, was, seen)
    if seen[live] then return end
    seen[live] = true
    for k in pairs(live) do
        if was[k] == nil then live[k] = nil end
    end
    for k, v in pairs(was) do
        if type(v) == "table" and type(live[k]) == "table" then
            Back(live[k], v, seen)
        elseif live[k] ~= v then
            live[k] = v
        end
    end
end

local SAVES = { "WuberDB" }

local function Ready(f) return function() return Shown(f or Phone()) end end

U.SelfTestRecipe("wub", {
    on = function() return ns.On() end,
    open = function()
        local state = { shown = Shown(Phone()), was = {} }
        for _, name in ipairs(SAVES) do
            local t = rawget(_G, name)
            if type(t) == "table" then state.was[name] = Copy(t, {}) end
        end
        local UI = ns.W and ns.W.UI
        if UI and type(UI.CurrentTab) == "function" then
            local ok, tab = pcall(UI.CurrentTab)
            if ok and type(tab) == "string" then state.tab = tab end
        end
        if not Fight() and UI and not state.shown then Call(UI, "Show", "home", nil, true) end
        return state, Ready()
    end,
    frames = function()
        local out = {}
        if Shown(Phone()) then out[#out + 1] = Phone() end
        return out
    end,
    pages = function()
        local out = {}
        for _, t in ipairs(TABS) do out[#out + 1] = "tab " .. t end
        out[#out + 1] = "console"
        for _, s in ipairs(SCREENS) do out[#out + 1] = "page " .. s end
        for _, s in ipairs(SHEETS) do out[#out + 1] = "sheet " .. s end
        for _, s in ipairs({ "settings", "help", "shelf", "bug", "feedback" }) do out[#out + 1] = s end
        return out
    end,
    page = function(id)
        local W = ns.W
        if Fight() or not W then return nil end
        local UI, D = W.UI, W.Driver
        local kind, name = tostring(id):match("^(%a+) (%a+)$")
        local done
        if kind == "tab" then done = Call(UI, "SelectTab", name)
        elseif kind == "page" then done = Call(D, "ShowScreen", name)
        elseif kind == "sheet" then done = Call(D, "ShowSheet", name)
        elseif id == "console" then done = Call(UI, "ShowDrive", "console")
        elseif id == "settings" then done = Call(UI, "OpenSettings")
        elseif id == "help" then done = Call(UI, "OpenHelp")
        elseif id == "shelf" then done = Call(UI, "OpenShelf")
        elseif id == "bug" then done = Call(UI.Bug, "Open")
        elseif id == "feedback" then done = Call(UI.Bug, "OpenFeedback") end
        if not done then return nil end
        return Ready()
    end,
    unopened = function()
        return {
            "ride screens of a live ride (confirm, finding, found, done): they need a request",
            "Eats cards, shop, tracker and offers: opening an order asks mages in chat",
            "stowaway pages, the clickers tab, the big drive button, the crew and stay offers",
            "popups (public invites, alert character, close the shift): they ask before they change settings",
            "news, weekly, milestone, rank and tip cards: showing one marks it seen",
        }
    end,
    close = function(state)
        if type(state) ~= "table" or Fight() then return end
        local UI = ns.W and ns.W.UI
        if UI then
            if state.tab then Call(UI, "SelectTab", state.tab) end
            if not state.shown and Shown(Phone()) then
                if not Call(UI, "Toggle", false) or Shown(Phone()) then pcall(Phone().Hide, Phone()) end
            end
        end
        for _, name in ipairs(SAVES) do
            local live, was = rawget(_G, name), state.was and state.was[name]
            if type(live) == "table" and was then Back(live, was, {}) end
        end
    end,
})
