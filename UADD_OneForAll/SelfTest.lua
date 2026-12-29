-- /uadd selftest (UADD/SelfTest.lua): how UADD opens OneForAll's window and each of its tabs by itself, and puts
-- them back. Only OneForAll's own calls: FLT:ToggleUI (its first open is built step by step), UI.PrepareWindow (a
-- page built step by step), FLT:OpenPanel. Never a tab the player hid (OpenPanel would show it in their settings).
-- Close puts back the tab that was open, the window's shown state and the last tab OneForAll saves.
local _, ns = ...
local U = UADD
if type(U.SelfTestRecipe) ~= "function" then return end

local gen = 0                 -- a late PrepareWindow callback of an earlier visit opens nothing

local function Ofa()
    local F = rawget(_G, "OneForAll")
    if type(F) ~= "table" then return nil, nil end
    local UI = rawget(F, "UI")
    return F, type(UI) == "table" and UI or nil
end

local function Call(fn, ...)
    if type(fn) ~= "function" then return nil end
    local ok, v = pcall(fn, ...)
    return ok and v or nil
end

local function Main() return rawget(_G, "OneForAllFrame") end

local function Shown()
    local _, UI = Ofa()
    if UI and type(UI.IsWindowShown) == "function" then return Call(UI.IsWindowShown) and true or false end
    local f = Main()
    return type(f) == "table" and Call(f.IsShown, f) and true or false
end

local function Saved()
    local d = rawget(_G, "OneForAllCharDB")
    return type(d) == "table" and d or nil
end

local function Visible(UI, key)
    if type(UI.IsTabVisible) ~= "function" then return true end
    return Call(UI.IsTabVisible, key) and true or false
end

local function Open(F, key)
    if type(F.OpenPanel) == "function" then pcall(F.OpenPanel, F, key) end
end

-- Its Auto switch window (UI/GearSwitch.lua, 6.23.0): GearSwitch.Toggle opens it, Close hides it; it saves nothing.
local SWITCH = "gearswitch"
local function Switch() return rawget(_G, "OneForAllGearSwitch") end
local function SwitchShown()
    local w = Switch()
    return type(w) == "table" and Call(w.IsShown, w) and true or false
end
local function Switcher(F)
    local g = type(F) == "table" and rawget(F, "GearSwitch")
    return type(g) == "table" and type(rawget(g, "Toggle")) == "function" and g or nil
end

U.SelfTestRecipe("oneforall", {
    on = function() return ns.On() end,
    open = function()
        local F, UI = Ofa()
        local d = Saved()
        local state = { shown = Shown(), tab = UI and Call(UI.ActiveTab), saved = d ~= nil, last = d and d.lastTab,
            switch = SwitchShown() }
        gen = gen + 1
        if not state.shown and F and type(F.ToggleUI) == "function" then pcall(F.ToggleUI, F) end
        return state, Shown
    end,
    frames = function()
        local out = { Main() }
        if SwitchShown() then out[#out + 1] = Switch() end
        return out
    end,
    pages = function()
        local F, UI = Ofa()
        local out, met = {}, {}
        if not UI then return out end
        -- its tabs, then its pages with no tab of their own (Settings; Community, 6.23.0): in UI.panels only
        for _, list in ipairs({ Call(UI.OrderedPanels) or false, UI.panels or false }) do
            for _, spec in ipairs(type(list) == "table" and list or {}) do
                local key = type(spec) == "table" and not met[spec.key or ""] and spec.key
                if type(key) == "string" and Visible(UI, key) then out[#out + 1] = key end
                if key then met[key] = true end
            end
        end
        if Switcher(F) then out[#out + 1] = SWITCH end
        return out
    end,
    page = function(key)
        local F, UI = Ofa()
        if key == SWITCH then
            local g = Switcher(F)
            if g and not SwitchShown() then pcall(g.Toggle) end
            return SwitchShown
        end
        if not F or not UI or not Visible(UI, key) then return nil end
        if type(UI.PrepareWindow) == "function" then
            local mine, done = gen, false
            pcall(UI.PrepareWindow, key, function()
                done = true
                if mine == gen then Open(F, key) end
            end)
            return function() return done end
        end
        Open(F, key)
    end,
    close = function(state)
        gen = gen + 1
        local F, UI = Ofa()
        if not F or type(state) ~= "table" then return end
        if not state.switch and SwitchShown() then pcall(Switch().Hide, Switch()) end
        if state.tab and UI and Call(UI.ActiveTab) ~= state.tab and Visible(UI, state.tab) then Open(F, state.tab) end
        if not state.shown and Shown() and type(F.ToggleUI) == "function" then pcall(F.ToggleUI, F) end
        local d = Saved()
        if d and state.saved and d.lastTab ~= state.last then d.lastTab = state.last end
    end,
    unopened = function()                         -- they need an item of a gear set at a merchant or on the cursor
        return { "gear set questions (sell, disenchant, buy back, put on)", "gear set note over the delete question" }
    end,
    -- A /reload or crash before close: the last tab OneForAll saves goes back at the next login (UADD's Recover).
    saved = function(state)
        if type(state) == "table" and state.saved then return { last = state.last } end
    end,
    recover = function(data)
        local d = Saved()
        if d and type(data) == "table" and d.lastTab ~= data.last then d.lastTab = data.last end
    end,
})
