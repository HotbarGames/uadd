-- /uadd selftest and /uadd audit (UADD/SelfTest.lua): how UADD opens Road to Sixty's journey window and its pages by
-- itself, and puts them back. Road to Sixty's own calls only: its slash command "/rts map" (the player's own open,
-- Map.lua's Toggle) and the OnClick of its own tabs. An allow-list of exact clicks: the mode switch (nameless Buttons
-- on the window with a `.mode` of map, gear, stats or social, a `.text` and a `.bg`: Screens.lua Attach) and the side
-- panel's 3 text tabs (nameless Buttons with a `.label` and an `.underline`: Panel.lua Create). Nothing else is ever
-- clicked: no compare row, reset, checkbox, filter or replay button; no protected frame; nothing in a fight.
-- Pages: the panel's tabs in map mode (History, Characters, Friends), then the gear, stats and social modes.
-- Close puts back the panel tab and the mode that were on, and hides the window when open showed it. Road to Sixty
-- saves neither the mode nor the tab (both live for the session only), so nothing needs recover after a /reload.
-- Social's OnHide saves the "last looked" time (socialSeen); close puts the saved table back exactly.
-- Not stopped: the Friends tab's OnShow sends the addon's own hidden online-check whisper to the player's added
-- friends (FriendsPanel.lua:274 -> Friends.lua Hello), the same as opening that tab by hand.
-- Not opened: its options (the game's Settings window) and the compare window (it opens from a compare row).
local _, ns = ...
local U = UADD
if type(U.SelfTestRecipe) ~= "function" then return end

local MODES = { "map", "gear", "stats", "social" }   -- its mode switch, in tab order
local ALLOWED = { map = true, gear = true, stats = true, social = true }
local PANEL_TABS = 3                                  -- History, Characters, Friends

local function Call(o, method, ...)
    local fn = type(o) == "table" and o[method]
    if type(fn) ~= "function" then return nil end
    local ok, v = pcall(fn, o, ...)
    if ok then return v end
    return nil
end

local function Fight()
    local ok, yes = pcall(InCombatLockdown)
    return ok and yes and true or false
end

local function Window()
    local f = rawget(_G, "RoadToSixtyJourneyFrame")
    return type(f) == "table" and f or nil
end

local function Shown(f) return Call(f, "IsShown") and true or false end

local function Kids(f)                                -- the core's guarded list (lesson 73)
    if type(f) ~= "table" or type(U.Children) ~= "function" then return {} end
    local ok, t = pcall(U.Children, f)
    return ok and type(t) == "table" and t or {}
end

local function IsButton(b) return Call(b, "GetObjectType") == "Button" end

-- Not protected: our call of its OnClick is the player's own click, never a blocked action.
local function Free(b)
    if type(b) ~= "table" or type(b.IsProtected) ~= "function" then return false end
    local ok, p = pcall(b.IsProtected, b)
    return ok and not p
end

-- The mode switch: { [mode] = tab } of the allow-listed modes only.
local function ModeTabs()
    local out = {}
    for _, b in ipairs(Kids(Window())) do
        if IsButton(b) and type(b.mode) == "string" and ALLOWED[b.mode] and type(b.text) == "table"
            and type(b.bg) == "table" and not out[b.mode] then
            out[b.mode] = b
        end
    end
    return out
end

-- The side panel's text tabs, in their order: the one nameless frame on the window with exactly 3 of them.
local function PanelTabs()
    for _, p in ipairs(Kids(Window())) do
        if not IsButton(p) then
            local tabs = {}
            for _, b in ipairs(Kids(p)) do
                if IsButton(b) and b.mode == nil and type(b.label) == "table" and type(b.underline) == "table" then
                    tabs[#tabs + 1] = b
                end
            end
            if #tabs == PANEL_TABS then return tabs end
        end
    end
    return {}
end

local function ActiveMode()                           -- the lit tab: its plaque at full alpha (Screens.SetTabOn)
    for key, b in pairs(ModeTabs()) do
        local a = Call(b.bg, "GetAlpha")
        if type(a) == "number" and a > 0.85 then return key end
    end
    return nil
end

local function ActivePanel()                          -- the underlined tab (Panel.lua SelectTab)
    for i, b in ipairs(PanelTabs()) do
        if Call(b.underline, "IsShown") then return i end
    end
    return nil
end

local function Click(b)
    if Fight() or not Free(b) then return false end
    local fn = Call(b, "GetScript", "OnClick")
    if type(fn) ~= "function" then return false end
    return (pcall(fn, b, "LeftButton"))
end

-- Leaving the social screen writes the player's "last looked" time into the addon's saved socialSeen (its view OnHide,
-- keyed by the player's journey id; the key function is private). So open keeps a shallow copy of the whole table and
-- close puts it back exactly, nil included. Any error: nothing is done.
local function SavedSeen()
    local db = rawget(_G, "RoadToSixtyDB")
    return type(db) == "table" and db or nil
end

local function KeepSeen()
    local ok, snap = pcall(function()
        local db = SavedSeen()
        if not db then return nil end
        local t = rawget(db, "socialSeen")
        if t == nil then return { nilled = true } end
        if type(t) ~= "table" then return nil end
        local copy = {}
        for k, v in next, t do copy[k] = v end
        return { tbl = t, copy = copy }
    end)
    return ok and snap or nil
end

local function PutSeen(state)
    local snap = state.seen
    if type(snap) ~= "table" then return end
    local db = SavedSeen()
    if not db then return end
    if snap.nilled then
        rawset(db, "socialSeen", nil)
        return
    end
    local t = rawget(db, "socialSeen")
    if type(t) ~= "table" then t = snap.tbl rawset(db, "socialSeen", t) end
    for k in next, t do
        if snap.copy[k] == nil then t[k] = nil end
    end
    for k, v in next, snap.copy do t[k] = v end
end

local function Back(state)
    local f = Window()
    if not f then return end
    local tabs = PanelTabs()
    if state.tab and tabs[state.tab] and ActivePanel() ~= state.tab then Click(tabs[state.tab]) end
    local modes = ModeTabs()
    if state.mode and modes[state.mode] and ActiveMode() ~= state.mode then Click(modes[state.mode]) end
    if not state.shown and Shown(f) then pcall(f.Hide, f) end
end

U.SelfTestRecipe("rts", {
    on = function() return ns.On() end,
    open = function()
        local f = Window()
        local state = { shown = Shown(f), seen = KeepSeen() }
        if f then state.mode, state.tab = ActiveMode(), ActivePanel() end
        if not state.shown and not Fight() then
            local slash = rawget(_G, "SlashCmdList")
            local fn = type(slash) == "table" and slash.ROADTOSIXTY
            if type(fn) == "function" then pcall(fn, "map") end
        end
        return state, function() return Shown(Window()) end
    end,
    frames = function() return { Window() } end,
    pages = function(state)
        if type(state) == "table" then                -- a window built by open: its first mode and tab
            if state.mode == nil then state.mode = ActiveMode() end
            if state.tab == nil then state.tab = ActivePanel() end
        end
        local out, modes = {}, ModeTabs()
        if modes.map then
            for i = 1, #PanelTabs() do out[#out + 1] = "map: panel tab " .. i end
        end
        for _, key in ipairs(MODES) do
            if key ~= "map" and modes[key] then out[#out + 1] = "mode " .. key end
        end
        return out
    end,
    page = function(id)
        local i = tonumber(tostring(id):match("^map: panel tab (%d+)$"))
        if i then
            if ActiveMode() ~= "map" then Click(ModeTabs().map) end
            local t = PanelTabs()[i]
            if t then Click(t) end
            return function() return ActiveMode() == "map" and ActivePanel() == i end
        end
        local key = tostring(id):match("^mode (%a+)$")
        local b = key and ALLOWED[key] and ModeTabs()[key]
        if not b then return nil end
        Click(b)
        return function() return ActiveMode() == key end
    end,
    unopened = function()
        return { "options (the game's Settings window)", "compare window (opens from a compare row)" }
    end,
    close = function(state)
        if type(state) ~= "table" then return end
        if not Fight() then pcall(Back, state) end
        pcall(PutSeen, state)
    end,
})
