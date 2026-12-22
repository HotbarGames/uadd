-- /uadd selftest and /uadd audit (UADD/SelfTest.lua): how UADD opens Baganator's windows by itself, and puts them
-- back. Only Baganator's own public calls: its callback registry ("BagShow", "BagHide", "ShowCustomise"; its handler
-- picks the third tab whatever number it gets, so the tab is then set by the window's own SetIndex) and its own slash
-- command's swap (the button on its bag window does the same). Pages: the bag window in
-- its other view, then each tab of its options window, then the category editor with one default category in it
-- (its rows, its search builder's chips from Syndicator, its locations dropdown; emptied again at close). The bank and the guild bank open only at their NPC: listed as not opened,
-- never a pass. Close puts back the view (swapped back), the options window shown or not and its last tab, and the
-- bag window shown or not. A /reload or crash mid-run: the view is swapped back at the next login (recover).
local _, ns = ...
local U = UADD
if type(U.SelfTestRecipe) ~= "function" then return end

local GROUPS = { 1, 2, 3 }    -- the frame groups Baganator names its bag windows by (its skin's, else a number)

local function Reg()
    local B = rawget(_G, "Baganator")
    local R = type(B) == "table" and rawget(B, "CallbackRegistry")
    return type(R) == "table" and type(R.TriggerEvent) == "function" and R or nil
end

local function Fire(event, ...)
    local R = Reg()
    if R then return pcall(R.TriggerEvent, R, event, ...) end
    return false
end

local function Skin()
    local B = rawget(_G, "Baganator")
    local S = type(B) == "table" and type(B.API) == "table" and B.API.Skins
    if type(S) ~= "table" or type(S.GetCurrentSkin) ~= "function" then return nil end
    local ok, v = pcall(S.GetCurrentSkin)
    return ok and v or nil
end

local function Shown(f)
    if type(f) ~= "table" then return false end
    local ok, v = pcall(f.IsShown, f)
    return ok and v and true or false
end

-- Its bag windows, by view: { single = frame, category = frame } of each group that exists.
local function Bags()
    local out = {}
    local groups = { Skin() }
    for _, g in ipairs(GROUPS) do groups[#groups + 1] = g end
    for _, g in ipairs(groups) do
        for _, view in ipairs({ "Single", "Category" }) do
            local f = rawget(_G, "Baganator_" .. view .. "ViewBackpackViewFrame" .. tostring(g))
            if type(f) == "table" then out[#out + 1] = { view = view, f = f } end
        end
    end
    return out
end

local function View()                                 -- the view whose bag window shows now
    for _, b in ipairs(Bags()) do
        if Shown(b.f) then return b.view end
    end
end

local function Dialog()
    local s = Skin()
    return s and rawget(_G, "BaganatorCustomiseDialogFrame" .. tostring(s)) or nil
end

-- Its category editor: a child of the last tab's page (CustomiseDialog/Main.lua SetupCategoriesOptions) with its own
-- SetState and Return (Return empties it, so nothing of it is saved later: Editor.lua Save skips an empty name).
local EDIT = "default_hearthstone"             -- a default category whose search has a group and a game item's name
local function Editor(d)
    local views = type(d) == "table" and rawget(d, "Views")
    local v = type(views) == "table" and views[#views]
    if type(v) ~= "table" then return nil end
    for _, k in ipairs(U.Children(v)) do
        if type(k) == "table" and type(k.SetState) == "function" and type(k.Return) == "function"
            and k.CategorySearch ~= nil then return k end
    end
end
-- The page only when it changes nothing of the player's: the editor empty (its own state after a close, Editor.lua
-- Disable: no name, no category; a category or the new-category state open: skipped, as Baganator saves the open
-- one when another is picked) and the category in the player's profile (read only; private saved data: skipped).
local function Free(e)
    if type(e) ~= "table" or e.operationInProgress or e.currentCategory ~= "-1" then return false end
    local ok, name = pcall(function() return e.CategoryName:GetText() end)
    if not ok or name ~= "" then return false end
    local cfg, cur = rawget(_G, "BAGANATOR_CONFIG"), rawget(_G, "BAGANATOR_CURRENT_PROFILE")
    local p = type(cfg) == "table" and type(cfg.Profiles) == "table" and cfg.Profiles[cur]
    local order = type(p) == "table" and p.category_display_order
    if type(order) ~= "table" then return false end
    for _, v in ipairs(order) do if v == EDIT then return true end end
    return false
end

local function Swap()
    local slash = rawget(_G, "SlashCmdList")
    local fn = type(slash) == "table" and slash.Baganator
    if type(fn) == "function" then return pcall(fn, "swap") end
    return false
end

U.SelfTestRecipe("bgt", {
    on = function() return ns.On() end,
    open = function()
        local d = Dialog()
        local state = { bag = View() ~= nil, dialog = Shown(d), last = type(d) == "table" and d.lastIndex or nil,
                        back = { swapped = false } }
        if not state.bag then Fire("BagShow") end
        return state, function() return View() ~= nil end
    end,
    frames = function()
        local out = {}
        for _, b in ipairs(Bags()) do
            if Shown(b.f) then out[#out + 1] = b.f end
        end
        local d = Dialog()
        if Shown(d) then out[#out + 1] = d end
        return out
    end,
    pages = function(state)
        local out = { "bags: other view" }
        local d = Dialog()
        if type(d) ~= "table" then                    -- made at its first show: shown once to count its tabs
            Fire("ShowCustomise")
            d = Dialog()
        end
        if type(state) == "table" and type(d) == "table" and state.last == nil then state.last = d.lastIndex end
        local tabs = type(d) == "table" and type(d.Tabs) == "table" and #d.Tabs or 0
        for i = 1, tabs do out[#out + 1] = "options " .. i end
        if Free(Editor(d)) then out[#out + 1] = "options: category editor" end      -- its folder rows, chips, dropdowns
        return out
    end,
    page = function(id, state)
        if id == "bags: other view" then
            local was = View()
            if was and Swap() then
                state.back.swapped = not state.back.swapped
                return function() local now = View() return now ~= nil and now ~= was end
            end
            return nil
        end
        if id == "options: category editor" then
            local d = Dialog()
            local tabs = type(d) == "table" and type(d.Tabs) == "table" and #d.Tabs or 0
            if tabs == 0 or not Free(Editor(d)) then return nil end
            Fire("ShowCustomise", tabs)
            local dd = Dialog()
            if type(dd) == "table" and type(dd.SetIndex) == "function" then pcall(dd.SetIndex, dd, tabs) end
            if not Free(Editor(dd)) then return nil end
            state.editor = true                   -- set first: close empties it even if the call below throws
            Fire("EditCategory", EDIT)
            return function() local e = Editor(Dialog()) return e ~= nil and Shown(e) end
        end
        local i = tonumber(tostring(id):match("^options (%d+)$"))
        local d = Dialog()
        if not i or type(d) ~= "table" or type(d.Tabs) ~= "table" or i > #d.Tabs then return nil end
        Fire("ShowCustomise", i)              -- its handler shows the window but always picks its third tab
        local dd = Dialog()
        if type(dd) == "table" and type(dd.SetIndex) == "function" then pcall(dd.SetIndex, dd, i) end
        return function() local d2 = Dialog() return Shown(d2) and d2.lastIndex == i end
    end,
    unopened = function()
        return { "bank (opens only at a banker)", "guild bank (opens only at a guild banker)" }
    end,
    close = function(state)
        if type(state) ~= "table" then return end
        if state.back.swapped and Swap() then state.back.swapped = false end
        local d = Dialog()
        if state.editor then                      -- emptied first, as its back button does: its OnHide save then skips
            local e = Editor(d)
            if e then pcall(e.Return) end
            state.editor = nil
        end
        if type(d) == "table" then
            if not state.dialog and Shown(d) then pcall(d.Hide, d) end
            if state.last ~= nil then                 -- the player's tab: shown again when the window stays open
                if type(d.SetIndex) == "function" then pcall(d.SetIndex, d, state.last) else d.lastIndex = state.last end
            end
        end
        if not state.bag and View() ~= nil then Fire("BagHide") end
    end,
    saved = function(state)
        if type(state) == "table" then return state.back end
    end,
    recover = function(data)
        if type(data) == "table" and data.swapped == true then Swap() end
    end,
})
