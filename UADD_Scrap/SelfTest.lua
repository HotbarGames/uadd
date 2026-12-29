-- /uadd selftest and /uadd audit (UADD/SelfTest.lua): how UADD opens Scrap2's windows by itself, and puts them back.
-- Only Scrap2's own public calls: Scrap2:ToggleWindow() (its slash command), Scrap2.Welcome:Open() (its settings page's
-- button) with the window's own page buttons, and the game's Settings for its settings page. Pages: its window, the
-- popup that names a new tag (opened empty, never accepted), each page of the welcome window, its settings page. Its
-- buttons at the merchant and the bank show only at their NPC: listed as not opened, never a pass.
-- Its welcome window saves the last page seen; the number is put back at close (and at the next login after a crash).
local _, ns = ...
local U = UADD
if type(U.SelfTestRecipe) ~= "function" then return end

local PAGES = 3                                      -- the welcome window's (config/welcome.lua)

local function S() local a = rawget(_G, "Scrap2") return type(a) == "table" and a or {} end
local function Shown(f)
    if type(f) ~= "table" then return false end
    local ok, v = pcall(f.IsVisible, f)
    return ok and v and true or false
end
local function Window() return rawget(S(), "Frame") end
local function Popup() local w = Window() return type(w) == "table" and w.EditPopup or nil end
local function Panel() return rawget(_G, "SettingsPanel") end

local function Seen(n)
    local acc = rawget(_G, "Scrap2Account")
    if type(acc) ~= "table" then return nil end
    local was = acc.welcome
    if n ~= nil then acc.welcome = n or nil end
    return was
end

local function Toggle(on)
    if Shown(Window()) ~= on and type(S().ToggleWindow) == "function" then pcall(S().ToggleWindow, S()) end
end

local function LoadConfig()
    local fn = C_AddOns and C_AddOns.LoadAddOn or rawget(_G, "LoadAddOn")
    if type(fn) == "function" then pcall(fn, "Scrap_Config") end
end

local function Category()
    local panel, page = Panel(), ns.Screen.Page()
    for cat, layout in pairs(type(panel) == "table" and panel.categoryLayouts or {}) do
        if page and layout.frame == page then return cat end
    end
end

U.SelfTestRecipe("scrap", {
    on = function() return ns.On() end,
    open = function()
        LoadConfig()
        local state = { window = Shown(Window()), welcome = Shown(ns.Screen.Welcome()), panel = Shown(Panel()),
            back = { seen = Seen() or false } }
        Toggle(true)
        return state, function() return Shown(Window()) end
    end,
    frames = function()
        local out = {}
        for _, f in ipairs(ns.Screen.Roots()) do if Shown(f) then out[#out + 1] = f end end
        return out
    end,
    pages = function()
        local out = { "new tag" }
        for i = 1, PAGES do out[#out + 1] = "welcome " .. i end
        if ns.Screen.Page() then out[#out + 1] = "settings" end
        return out
    end,
    page = function(id)
        local p = Popup()
        if id == "new tag" then
            Toggle(true)
            p = Popup()
            if type(p) ~= "table" or type(p.Display) ~= "function" then return nil end
            pcall(p.Display, p)
            return function() return Shown(Popup()) end
        end
        if Shown(p) then pcall(p.Hide, p) end
        if id == "settings" then
            local w, cat = ns.Screen.Welcome(), Category()
            if Shown(w) then pcall(w.Hide, w) end
            if not cat then return nil end
            local panel = Panel()
            pcall(panel.Show, panel)
            pcall(panel.SelectCategory, panel, cat)
            return function() return Shown(ns.Screen.Page()) end
        end
        local i = tonumber(tostring(id):match("^welcome (%d+)$"))
        local wel = rawget(S(), "Welcome")
        if not i or type(wel) ~= "table" or type(wel.Open) ~= "function" then return nil end
        if not Shown(ns.Screen.Welcome()) then pcall(wel.Open, wel) end
        local w = ns.Screen.Welcome()
        for _ = 1, PAGES do                               -- its own page buttons
            local at = type(w) == "table" and tonumber(w.i) or i
            local b = at < i and w.Next or at > i and w.Prev or nil
            if type(b) ~= "table" then break end
            pcall(b.Click, b)
        end
        return function() local f = ns.Screen.Welcome() return Shown(f) and f.i == i end
    end,
    unopened = function()
        return { "merchant button (only at a merchant)", "bank buttons (only at a banker)" }
    end,
    close = function(state)
        if type(state) ~= "table" then return end
        local p, w, panel = Popup(), ns.Screen.Welcome(), Panel()
        if Shown(p) then pcall(p.Hide, p) end
        if not state.welcome and Shown(w) then pcall(w.Hide, w) end
        if not state.panel and Shown(panel) then
            local hide = rawget(_G, "HideUIPanel")
            if type(hide) == "function" then pcall(hide, panel) else pcall(panel.Hide, panel) end
        end
        Toggle(state.window)
        Seen(state.back.seen)
    end,
    saved = function(state)
        if type(state) == "table" then return state.back end
    end,
    recover = function(data)
        if type(data) == "table" and data.seen ~= nil then Seen(data.seen) end
    end,
})
