-- /uadd selftest and /uadd audit (UADD/SelfTest.lua): how UADD opens Glowing Bars's windows by itself, and puts them back.
-- Only its own public calls: GlowingBarsAPI.OpenConfig (the settings window), its slash command /gb (the table: it toggles,
-- so it is called only on a hidden table), and the OnClick of an allow-list of exact buttons: the tab buttons (a window's
-- tab bar), the table's view button (Basic/Advanced) and the two top-left open buttons (Profiles on the settings window,
-- Added spells on the table). Never a checkbox, slider, reset, delete, defaults or a choice button; no drop-down; no
-- protected frame; nothing in a fight. The game's Settings window opens through Settings.OpenToCategory (the canvas).
-- Pages: each tab of the settings window but What's New (its notes are never translated: the audit does not visit it),
-- each of the table's 8 tabs, the table in its other view, the Profiles window, the Added spells window, the canvas
-- in Esc > Options > AddOns. It SAVES the table's last tab and its view (its settings tableTab, isTableAdvanced): close puts
-- both back with the same clicks; `saved`/`recover` do it after a /reload mid-run (the table is made then, and hidden again).
-- The settings window's last tab lives in memory only (nothing to recover).
-- Not opened: see unopened().
local _, ns = ...
local U = UADD
if type(U.SelfTestRecipe) ~= "function" then return end

local OPTIONS, LOOKS, PROFILES, ADDED = "GlowingBarsOptions", "GlowingBarsLooks", "GlowingBarsProfiles", "GlowingBarsAddedSpells"
local CATEGORY = "Glowing Bars"                      -- the title it registers its Settings category with
local OPT_TAB_Y, LOOK_TAB_Y, TOP_Y = -46, -42, -9    -- where its tab bars and top buttons sit (a tab bar is 24 high)
local LOOK_TABS = 8                                   -- Buffs, Debuffs, Cooldowns, Procs, Consumables, Old ranks, Sounds, Help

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

local function Win(name)
    local f = rawget(_G, name)
    return type(f) == "table" and f or nil
end
local function Shown(f) return Call(f, "IsShown") and true or false end

local function Kids(f)                                -- the core's guarded list (lesson 73)
    if type(f) ~= "table" or type(U.Children) ~= "function" then return {} end
    local ok, t = pcall(U.Children, f)
    return ok and type(t) == "table" and t or {}
end

local function Free(b)                                -- not protected: our click is the player's own, never a blocked action
    if type(b) ~= "table" or type(b.IsProtected) ~= "function" then return false end
    local ok, p = pcall(b.IsProtected, b)
    return ok and not p
end

local function Click(b)
    if Fight() or not Free(b) then return false end
    local fn = Call(b, "GetScript", "OnClick")
    if type(fn) ~= "function" then return false end
    return (pcall(fn, b, "LeftButton"))
end

-- A button on the window's own top-left or top-right corner row (y -9): "left", "right" (the settings/view side) by its anchor.
local function Placed(b)
    local ok, point, _, rel, x, y = pcall(b.GetPoint, b, 1)
    if not ok or type(x) ~= "number" or type(y) ~= "number" then return nil end
    return point, rel, x, y
end

local function Tabs(win, y)                           -- the tab bar's buttons, in the order the addon made them
    local out = {}
    for _, b in ipairs(Kids(win)) do
        if Call(b, "GetObjectType") == "Button" then
            local point, _, x, py = Placed(b)
            if point == "TOPLEFT" and type(x) == "number" and math.abs(py - y) < 0.5 and Call(b, "GetHeight") == 24 then
                out[#out + 1] = b
            end
        end
    end
    return out
end

local function Top(win, side, order)                  -- the top-row buttons on one side, by their order of making
    local out = {}
    for _, b in ipairs(Kids(win)) do
        if Call(b, "GetObjectType") == "Button" then
            local point, _, x, py = Placed(b)
            if point == side and math.abs(py - TOP_Y) < 0.5 and Call(b, "GetHeight") == 22 then out[#out + 1] = { b = b, x = x } end
        end
    end
    table.sort(out, function(a, c) return a.x < c.x end)
    return out[order] and out[order].b or nil
end

local function Active(tabs)                           -- the selected tab is the disabled one
    for i, b in ipairs(tabs) do
        if Shown(b) and Call(b, "IsEnabled") == false then return i end
    end
    return nil
end

local function SkipTab(b)                              -- the What's New tab: its notes are never translated (lesson 43)
    local t = U.Plain(Call(b, "GetText"))
    return type(t) == "string" and t:find("^What.s New$") ~= nil
end

local function Slash(arg)
    local slash = rawget(_G, "SlashCmdList")
    local fn = type(slash) == "table" and slash.GLOWINGBARS
    if type(fn) == "function" then return (pcall(fn, arg)) end
    return false
end

local function OpenOptions()
    if Shown(Win(OPTIONS)) or Fight() then return end
    local api = rawget(_G, "GlowingBarsAPI")
    if type(api) == "table" and type(api.OpenConfig) == "function" then
        if pcall(api.OpenConfig) then return end
    end
    Slash("settings")
end

local function OpenLooks()                            -- /gb toggles: only on a hidden table
    if Shown(Win(LOOKS)) or Fight() then return end
    Slash("")
end

local function ViewButton()                           -- the table's Basic/Advanced toggle: the top-right button left of Settings
    return Top(Win(LOOKS), "TOPRIGHT", 1)
end

local function Category()
    local S = rawget(_G, "Settings")
    if type(S) ~= "table" or type(S.GetCategory) ~= "function" then return nil end
    local ok, cat = pcall(S.GetCategory, CATEGORY)
    return ok and type(cat) == "table" and cat or nil
end

local function PanelShown() return Shown(rawget(_G, "SettingsPanel")) end

-- What a close puts back: the table's tab and view (saved by the addon), the settings window's tab (kept in memory), what
-- was shown. The table's tab clicks need the table shown: it is opened for them and hidden again.
local function Restore(state)
    if Fight() then return end
    if state.canvas and PanelShown() then
        local hide = rawget(_G, "HideUIPanel")
        local panel = rawget(_G, "SettingsPanel")
        if type(hide) == "function" and type(panel) == "table" then pcall(hide, panel) elseif type(panel) == "table" then pcall(panel.Hide, panel) end
    end
    state.canvas = false
    local looks = Win(LOOKS)
    if looks then
        local view = state.back.swapped
        local tabs = Tabs(looks, LOOK_TAB_Y)
        local tab = state.back.tab
        local needTab = tab ~= nil and tabs[tab] and Active(tabs) ~= tab
        if view or needTab then
            local wasShown = Shown(looks)
            if not wasShown then OpenLooks() end
            if view and ViewButton() and Click(ViewButton()) then state.back.swapped = false end
            tabs = Tabs(looks, LOOK_TAB_Y)
            if needTab and tabs[tab] then Click(tabs[tab]) end
            if not wasShown then pcall(looks.Hide, looks) end
        end
    end
    local opt = Win(OPTIONS)
    if opt then
        local tabs = Tabs(opt, OPT_TAB_Y)
        local tab = state.optTab
        if tab and tabs[tab] and Active(tabs) ~= tab then Click(tabs[tab]) end
    end
    for _, name in ipairs({ PROFILES, ADDED }) do
        local w = Win(name)
        if w and Shown(w) and not state[name] then pcall(w.Hide, w) end
    end
    local o, l = Win(OPTIONS), Win(LOOKS)
    if o and Shown(o) and not state.options then pcall(o.Hide, o) end
    if l and Shown(l) and not state.looks then pcall(l.Hide, l) end
    -- the player's own window back (the addon shows one of the two at a time)
    if state.looks and l and not Shown(l) then OpenLooks()
    elseif state.options and o and not Shown(o) then OpenOptions() end
end

U.SelfTestRecipe("gb", {
    on = function() return ns.On() end,
    open = function()
        local state = { options = Shown(Win(OPTIONS)), looks = Shown(Win(LOOKS)), back = { swapped = false } }
        state[PROFILES], state[ADDED] = Shown(Win(PROFILES)), Shown(Win(ADDED))
        if not Fight() then
            if not state.looks then OpenLooks() end            -- made at its first open: its tab is read before any click
            local looks = Win(LOOKS)
            if looks then state.back.tab = Active(Tabs(looks, LOOK_TAB_Y)) end
            if not state.options then OpenOptions() end
            local opt = Win(OPTIONS)
            if opt then state.optTab = Active(Tabs(opt, OPT_TAB_Y)) or 1 end
        end
        return state, function() return Shown(Win(OPTIONS)) or Shown(Win(LOOKS)) end
    end,
    frames = function()
        local out = {}
        for _, name in ipairs({ OPTIONS, LOOKS, PROFILES, ADDED }) do
            local w = Win(name)
            if Shown(w) then out[#out + 1] = w end
        end
        if PanelShown() then out[#out + 1] = rawget(_G, "SettingsPanel") end
        return out
    end,
    pages = function()
        local out = {}
        local opt = Win(OPTIONS)
        if opt then
            for i, b in ipairs(Tabs(opt, OPT_TAB_Y)) do
                if Shown(b) and not SkipTab(b) then out[#out + 1] = "options tab " .. i end
            end
        end
        for i = 1, LOOK_TABS do out[#out + 1] = "table tab " .. i end
        out[#out + 1] = "table: other view"
        out[#out + 1] = "table: Added spells"
        out[#out + 1] = "options: Profiles"
        if Category() then out[#out + 1] = "canvas" end
        return out
    end,
    page = function(id, state)
        if Fight() then return nil end
        local i = tonumber(tostring(id):match("^options tab (%d+)$"))
        if i then
            OpenOptions()
            local tabs = Tabs(Win(OPTIONS), OPT_TAB_Y)
            local b = tabs[i]
            if not b or SkipTab(b) or not Click(b) then return nil end
            return function() return Shown(Win(OPTIONS)) and Active(Tabs(Win(OPTIONS), OPT_TAB_Y)) == i end
        end
        i = tonumber(tostring(id):match("^table tab (%d+)$"))
        if i then
            OpenLooks()
            local tabs = Tabs(Win(LOOKS), LOOK_TAB_Y)
            local b = tabs[i]
            if not b or not Shown(b) or not Click(b) then return nil end
            return function() return Shown(Win(LOOKS)) and Active(Tabs(Win(LOOKS), LOOK_TAB_Y)) == i end
        end
        if id == "table: other view" then
            OpenLooks()
            local b = ViewButton()
            if not b or not Click(b) then return nil end
            state.back.swapped = not state.back.swapped
            return function() return Shown(Win(LOOKS)) end
        end
        if id == "table: Added spells" then
            OpenLooks()
            local b = Top(Win(LOOKS), "TOPLEFT", 1)
            if not b or not Click(b) then return nil end
            return function() return Shown(Win(ADDED)) end
        end
        if id == "options: Profiles" then
            OpenOptions()
            local b = Top(Win(OPTIONS), "TOPLEFT", 1)
            if not b or not Click(b) then return nil end
            return function() return Shown(Win(PROFILES)) end
        end
        if id == "canvas" then
            local S, cat = rawget(_G, "Settings"), Category()
            if not cat or type(S.OpenToCategory) ~= "function" then return nil end
            local okId, cid = pcall(cat.GetID, cat)
            if not okId or cid == nil then return nil end
            if not PanelShown() then state.canvas = true end
            if not pcall(S.OpenToCategory, cid) then return nil end
            return function() return PanelShown() end
        end
        return nil
    end,
    unopened = function()
        return {
            "message look window (opens from a row's gear in the table)",
            "proc row window and rule-set editor (open from the Procs tab: gear, Rules column, add)",
            "restore-old-rules question and the reset question (they ask before they change settings)",
            "choice lists (open on a click of a row's choice button, which changes a setting)",
            "minimap button tooltip (needs the mouse over it)",
            "on-screen messages (need a reminder that is due)",
        }
    end,
    close = function(state)
        if type(state) ~= "table" then return end
        pcall(Restore, state)
    end,
    saved = function(state)
        if type(state) == "table" then return state.back end
    end,
    recover = function(data)
        if type(data) ~= "table" or Fight() then return end
        local looks = Win(LOOKS)
        local wasShown = Shown(looks)
        if not looks then OpenLooks() looks = Win(LOOKS) end
        if not looks then return end
        if data.swapped == true and ViewButton() then Click(ViewButton()) end
        local tabs = Tabs(looks, LOOK_TAB_Y)
        if data.tab and tabs[data.tab] and Active(tabs) ~= data.tab then Click(tabs[data.tab]) end
        if not wasShown then pcall(looks.Hide, looks) end
    end,
})
