-- /uadd selftest and /uadd audit (UADD/SelfTest.lua): how UADD opens BetterBlizzFrames's pages by itself, and puts them back.
-- Only its own public calls (BBF.LoadGUI, as its slash command), the game's Settings.OpenToCategory with the pages it
-- registered, and Show / Hide of its own plain windows; never a protected frame. Pages: each settings page, then each of
-- its small windows that was made this session (they are made on a right click on their setting: the others are listed as
-- not opened, never a pass). The settings never opened before on this account: its first open shows a greeting and saves
-- that it did, so nothing is opened then and that is said. Close hides what was opened and goes back to the page shown.
-- Nothing of it is saved by a look, so there is nothing to put back after a /reload.
local _, ns = ...
local U = UADD
if type(U.SelfTestRecipe) ~= "function" then return end

local function Get(name) local v = rawget(_G, name) return type(v) == "table" and v or nil end
local function Shown(f)
    local ok, v = pcall(function() if f.IsVisible then return f:IsVisible() end return f:IsShown() end)
    return ok and v and true or false
end
local function Fresh() local db = Get("BetterBlizzFramesDB") return not db or db.hasNotOpenedSettings and true or false end
local function Built() local f = Get("BetterBlizzFrames") return f ~= nil and rawget(f, "guiLoaded") == true end

-- Its pages in the order it registered them: { id = the game's page id, f = the page }.
local function Pages()
    local b, out = Get("BBF"), {}
    local cat = b and rawget(b, "category")
    if type(cat) ~= "table" then return out end
    local function Add(c)
        local ok, id = pcall(c.GetID, c)
        local f = ns.Screen.PageOf(c)
        if ok and id ~= nil and f then out[#out + 1] = { id = id, f = f } end
    end
    pcall(Add, cat)
    if not out[1] and Get("BetterBlizzFrames") then
        local ok, id = pcall(cat.GetID, cat)
        if ok then out[1] = { id = id, f = BetterBlizzFrames } end
    end
    local ok, subs = pcall(function() return cat:GetSubcategories() end)
    if ok and type(subs) == "table" then for i = 1, #subs do pcall(Add, subs[i]) end end
    return out
end
local function Window(name)                        -- one of its windows, made and plain; else nil
    local f = Get(name)
    if not f or U.WalkFrames and U.WalkFrames.Protected and U.WalkFrames.Protected(f) then return nil end
    return f
end
local SHOW = 4                                     -- small windows shown at once: the core looks at 20 pages at most
local function Made()
    local out = {}
    for _, name in ipairs(ns.Screen.WINDOWS) do out[#out + 1] = Window(name) end
    return out
end

U.SelfTestRecipe("bbf", {
    on = function() return ns.On() end,
    open = function()
        local panel = Get("SettingsPanel")
        local state = { panel = panel and Shown(panel) or false, opened = {} }
        if panel and state.panel and panel.GetCurrentCategory then
            local ok, cat = pcall(panel.GetCurrentCategory, panel)
            state.cat = ok and cat or nil
        end
        local b = Get("BBF")
        if Fresh() or not b or type(b.LoadGUI) ~= "function" then return state, function() return false end end
        pcall(b.LoadGUI)
        return state, Built
    end,
    frames = function()
        local out = {}
        for _, f in ipairs(ns.Screen.Roots()) do if Shown(f) then out[#out + 1] = f end end
        for row in pairs(U.TreeRows.Rows("bbf")) do if Shown(row) then out[#out + 1] = row end end    -- its page names
        local box = ns.Pages.HintBox()
        if box and Shown(box) then out[#out + 1] = box end
        return out
    end,
    -- A text on two lines is no cut the core holds the key for: with its English at hand it is judged all the same.
    english = function(fs)
        local r = not (fs.IsTruncated and U.Yes(fs:IsTruncated())) and ns.Screen.W.Ours(fs)
        return type(r) == "table" and r.en or nil
    end,
    pages = function()
        local out = {}
        if not Built() then return out end
        for i = 1, #Pages() do out[#out + 1] = "page " .. i end
        for i = 1, math.ceil(#Made() / SHOW) do out[#out + 1] = "windows " .. i end
        return out
    end,
    page = function(id, state)
        id = tostring(id)
        local p = Pages()[tonumber(id:match("^page (%d+)$"))]
        if p then
            pcall(Settings.OpenToCategory, p.id)
            return function() return Shown(p.f) end
        end
        local n = tonumber(id:match("^windows (%d+)$"))
        if not n then return nil end
        for _, f in ipairs(state.opened) do pcall(f.Hide, f) end
        local list, made = {}, Made()
        for i = (n - 1) * SHOW + 1, math.min(n * SHOW, #made) do
            local f = made[i]
            list[#list + 1] = f
            if not Shown(f) then
                state.opened[#state.opened + 1] = f
                pcall(f.Show, f)
            end
        end
        return function()
            for _, f in ipairs(list) do if not Shown(f) then return false end end
            return #list > 0
        end
    end,
    unopened = function()
        if Fresh() then return { "settings never opened yet: open them once (/bbf)" } end
        local out = {}
        for _, name in ipairs(ns.Screen.WINDOWS) do
            if not Get(name) then out[#out + 1] = name .. " (made on a right click)" end
        end
        return out
    end,
    close = function(state)
        if type(state) ~= "table" then return end
        for _, f in ipairs(state.opened) do pcall(f.Hide, f) end
        local panel = Get("SettingsPanel")
        if not panel then return end
        if not state.panel then
            if Shown(panel) then pcall(panel.Hide, panel) end
        elseif type(state.cat) == "table" and state.cat.GetID then
            pcall(function() Settings.OpenToCategory(state.cat:GetID()) end)
        end
    end,
})
